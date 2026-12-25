local AOP_KEY = 'shepherd-hud:aop'

if Config.Aop.enabled then
    -- keeps the current AOP when the resource restarts
    if not GlobalState[AOP_KEY] then
        GlobalState[AOP_KEY] = Config.Aop.default
    end

    RegisterCommand(Config.Aop.command, function(source, args)
        local aop = table.concat(args, ' ')

        if aop ~= '' then
            GlobalState[AOP_KEY] = aop
        elseif source == 0 then
            print(('Usage: %s <area>'):format(Config.Aop.command))
        end
    end, true)
end
