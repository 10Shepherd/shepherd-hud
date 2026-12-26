local AOP_KEY = 'shepherd-hud:aop'

local function reply(source, message)
    if source == 0 then
        print(message)
    else
        TriggerClientEvent('ox_lib:notify', source, Notification('AOP', message))
    end
end

if Config.Aop.enabled then
    -- keeps the current AOP when the resource restarts
    if not GlobalState[AOP_KEY] then
        GlobalState[AOP_KEY] = Config.Aop.default
    end

    RegisterCommand(Config.Aop.command, function(source, args)
        local aop = table.concat(args, ' ')

        if aop == '' then
            reply(source, ('Usage: /%s <area>'):format(Config.Aop.command))
            return
        end

        if #aop > Config.Aop.maxLength then
            reply(source, ('The AOP can be up to %d characters'):format(Config.Aop.maxLength))
            return
        end

        local old = GlobalState[AOP_KEY]
        GlobalState[AOP_KEY] = aop
        StaffLogAop(source, old, aop)

        local admin = source == 0 and 'console' or ('%s (%s)'):format(GetPlayerName(source), source)
        print(('AOP changed to "%s" by %s'):format(aop, admin))

        if Config.Aop.announce then
            TriggerClientEvent('ox_lib:notify', -1, Notification('AOP', ('The AOP is now %s'):format(aop)))
        elseif source ~= 0 then
            reply(source, ('AOP changed to %s'):format(aop))
        end
    end, true)
end
