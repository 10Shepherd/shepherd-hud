-- Based on nearest-postal by DevBlocky, MIT (postals/LICENSE)

local settings = Config.Postal
local route = nil

local function notify(message)
    TriggerEvent('chat:addMessage', {
        color = { 255, 0, 0 },
        args = { 'Postals', message },
    })
end

local function clearRoute()
    RemoveBlip(route.blip)
    route = nil
end

local function getByCode(code)
    code = code:upper()

    for _, postal in ipairs(Postal.list) do
        if postal.code:upper() == code then
            return postal
        end
    end
end

local function setRoute(postal)
    if route then
        clearRoute()
    end

    local blip = AddBlipForCoord(postal.coords.x, postal.coords.y, 0.0)
    SetBlipRoute(blip, true)
    SetBlipSprite(blip, settings.blip.sprite)
    SetBlipColour(blip, settings.blip.color)
    SetBlipRouteColour(blip, settings.blip.color)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentSubstringPlayerName(('Postal Route %s'):format(postal.code))
    EndTextCommandSetBlipName(blip)

    route = { blip = blip, postal = postal }
end

function Postal.getRoute()
    if route then
        return route.postal.code, #(GetEntityCoords(PlayerPedId()).xy - route.postal.coords)
    end
end

RegisterCommand(settings.command, function(_, args)
    if not args[1] then
        if route then
            TriggerEvent('nearest-postal:removedPostalBlip', route.postal.code)
            clearRoute()
            notify('Route deleted')
        end

        return
    end

    local postal = getByCode(args[1])

    if postal then
        setRoute(postal)
        notify(('Drawing a route to %s'):format(postal.code))
    else
        notify("That postal doesn't exist")
    end
end, false)

TriggerEvent('chat:addSuggestion', '/' .. settings.command, 'Set the GPS to a specific postal', {
    { name = 'Postal Code', help = 'The postal to go to. Leave empty to remove the route' },
})

exports('getPostal', function()
    return Postal.nearest and Postal.nearest.code
end)

exports('getDistance', function()
    return Postal.nearest and Postal.nearest.dist
end)

exports('getNearest', function()
    return Postal.nearest
end)

AddEventHandler('onClientResourceStop', function(resource)
    if resource == GetCurrentResourceName() and route then
        clearRoute()
    end
end)

CreateThread(function()
    local lastPosition

    while true do
        local coords = GetEntityCoords(PlayerPedId())
        local position = coords.xy

        -- Checks every postal, so skip it while standing still
        if position ~= lastPosition then
            lastPosition = position
            Postal.nearest = Postal.find(coords)
        end

        if route and #(position - route.postal.coords) < settings.blip.arrivalDistance then
            TriggerEvent('nearest-postal:arrivedAtPostal', route.postal.code)
            clearRoute()
            notify("You've reached your postal destination!")
        end

        Wait(settings.updateInterval)
    end
end)
