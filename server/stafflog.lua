-- Posts to a staff-only Discord channel. The URL is a secret: it is only read from the convar and never logged.

local CONVAR = 'shepherd_hud_log_webhook'
local SEND_INTERVAL_MS = 3000
local POST_TIMEOUT_MS = 15000
local MAX_BACKLOG = 200
local MAX_EMBEDS = 10 -- Discord's limit per message
local MAX_MESSAGE = 5500 -- Discord allows 6000 characters over all embeds of a message
local MAX_TRIES = 3

local BLUE = 3447003

local backlog = {} -- embeds, already encoded
local running = false
local url = GetConvar(CONVAR, '')

if url ~= '' and not url:match('^https://discord%.com/api/webhooks/%d+/[%w_%-]+$')
    and not url:match('^https://discordapp%.com/api/webhooks/%d+/[%w_%-]+$') then
    url = ''
    print(('^1[error]^7 %s is not a Discord webhook URL: nothing is posted to Discord'):format(CONVAR))
end

-- Players choose their names and texts: no colour codes, control characters or markdown.
local function escape(value, maxLength)
    local text = tostring(value):gsub('%^%d', ''):gsub('%c', ' ')
    if not utf8.len(text) then
        text = text:gsub('[\128-\255]', '?') -- Discord refuses the whole message otherwise
    end
    maxLength = maxLength or 200
    if utf8.len(text) > maxLength then
        text = text:sub(1, utf8.offset(text, maxLength + 1) - 1) .. '...'
    end
    return (text:gsub('([\\`*_~|>#%[%]()@<])', '\\%1'))
end

local function post(embeds)
    local pending, settled = promise.new(), false

    local function settle(status, wait)
        if not settled then
            settled = true
            pending:resolve({ status = status, wait = wait })
        end
    end

    -- allowed_mentions: names and mentions in a post ping nobody
    local body = ('{"username":%s,"allowed_mentions":{"parse":[]},"embeds":[%s]}'):format(
        json.encode(Config.StaffLog.username),
        table.concat(embeds, ',')
    )
    PerformHttpRequest(url, function(status, _, headers)
        local wait = 0
        for name, value in pairs(type(headers) == 'table' and headers or {}) do
            if tostring(name):lower() == 'retry-after' then
                wait = tonumber(value) or 0
            end
        end
        settle(tonumber(status) or 0, math.min(wait, 60))
    end, 'POST', body, { ['Content-Type'] = 'application/json' })
    SetTimeout(POST_TIMEOUT_MS, function()
        settle(0, 0)
    end)

    local result = Citizen.Await(pending)
    return result.status, result.wait
end

local function send()
    while #backlog > 0 do
        local embeds, size = {}, 0
        while backlog[1] and #embeds < MAX_EMBEDS and (#embeds == 0 or size + #backlog[1] <= MAX_MESSAGE) do
            size = size + #backlog[1]
            embeds[#embeds + 1] = table.remove(backlog, 1)
        end

        for try = 1, MAX_TRIES do
            local status, wait = post(embeds)
            if status >= 200 and status < 300 then
                break
            end
            local retry = status == 429 or status == 0 or status >= 500
            if not retry or try == MAX_TRIES then
                print(('^3[warn]^7 the staff log could not be posted to Discord (HTTP %d)'):format(status))
                break
            end
            Wait(math.ceil(math.max(wait, 2 * try) * 1000))
        end
        Wait(SEND_INTERVAL_MS)
    end
end

-- fields: { name, value } pairs, with values already escaped. Doesn't yield.
local function enqueue(title, color, fields)
    local list = {}
    for i, field in ipairs(fields) do
        list[i] = { name = field[1], value = field[2], inline = true }
    end
    if #backlog >= MAX_BACKLOG then
        table.remove(backlog, 1)
    end
    backlog[#backlog + 1] = json.encode({
        title = title,
        color = color,
        fields = #list > 0 and list or nil,
        timestamp = os.date('!%Y-%m-%dT%H:%M:%SZ'),
    })
    if not running then
        running = true
        CreateThread(function()
            Wait(500)
            local ok, err = pcall(send)
            running = false
            if not ok then
                print(('^1[error]^7 the staff log failed: %s'):format(tostring(err)))
            end
        end)
    end
end

local function playerLabel(src, name)
    local discord = GetPlayerIdentifierByType(src, 'discord')
    local id = discord and discord:match('^discord:(%d+)$')
    return ('%s (#%s)%s'):format(escape(name or GetPlayerName(src) or '?', 64), src, id and (' <@%s>'):format(id) or '')
end

function StaffLogAop(source, old, new)
    if url == '' then
        return
    end

    enqueue('AOP changed', BLUE, {
        { 'From', escape(old or '?') },
        { 'To', escape(new) },
        { 'By', source == 0 and 'Console' or playerLabel(source) },
    })
end
