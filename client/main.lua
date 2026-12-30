local MPS_TO_MPH = 2.236936
local METRES_TO_FEET = 3.28084
local METRES_TO_MILES = 0.000621371
local AOP_KEY = 'shepherd-hud:aop'

-- headings go counter-clockwise
local DIRECTIONS = { 'N', 'NW', 'W', 'SW', 'S', 'SE', 'E', 'NE' }

local HIDDEN_COMPONENTS = { 6, 7, 8, 9 } -- vehicle name, area, vehicle class, street

local MINIMAP_BARS_DEFAULT = 0
local MINIMAP_BARS_HIDDEN = 3

local LAYOUT_INTERVAL = 1000 -- ms, only changes with the resolution or safe zone
local LOCATION_INTERVAL = 200 -- ms

local CLASS_CYCLE = 13

local OFF_ROAD_CLASSES = { [14] = true, [15] = true, [16] = true, [21] = true } -- boats, helis, planes, trains

local hiddenByPlayer = false
local hiddenByScript = false
local cinematic = false
local nuiReady = false
local inVehicle = false
local mapVisible = nil
local minimapScaleform = nil
local mapRefreshed = false
local showMapAt = 0
local fuelOverride = nil
local oxygenMax = nil
local lastState = nil
local lastLayout = nil
local nextLayoutAt = 0
local nextLocationAt = 0
local lastStreet, lastArea = '', ''

local function isEnabled()
    return not hiddenByPlayer and not hiddenByScript
end

local function round(value)
    return math.floor(value + 0.5)
end

local function getDirection(entity)
    local index = round(GetEntityHeading(entity) / 45.0) % #DIRECTIONS
    return DIRECTIONS[index + 1]
end

local function getLocation(coords)
    local now = GetGameTimer()

    if now < nextLocationAt then
        return lastStreet, lastArea
    end

    nextLocationAt = now + LOCATION_INTERVAL

    local streetHash = GetStreetNameAtCoord(coords.x, coords.y, coords.z)
    local area = GetLabelText(GetNameOfZone(coords.x, coords.y, coords.z))

    if area == 'NULL' then
        area = ''
    end

    lastStreet, lastArea = GetStreetNameFromHashKey(streetHash), area
    return lastStreet, lastArea
end

local function getPostal()
    return Postal.nearest and Postal.nearest.code or Config.Postal.fallback
end

local function getTime()
    return ('%02d:%02d'):format(GetClockHours(), GetClockMinutes())
end

local function getVoiceRange()
    local proximity = LocalPlayer.state.proximity
    local mode = type(proximity) == 'table' and proximity.mode

    if type(mode) ~= 'string' or mode == '' then
        return Config.VoiceFallback
    end

    return mode:sub(1, 1):upper()
end

local function getGear(vehicle, speed)
    if speed == 0 then
        return 'N'
    end

    local gear = GetVehicleCurrentGear(vehicle)
    return gear == 0 and 'R' or tostring(gear)
end

local function getPercentage(value, max)
    if max <= 0 then
        return 0
    end

    return round(math.max(0.0, math.min(1.0, value / max)) * 100)
end

local function getOxygen(ped)
    if not IsPedSwimmingUnderWater(ped) then
        oxygenMax = nil
        return false
    end

    -- lung capacity differs per player
    local remaining = GetPlayerUnderwaterTimeRemaining(PlayerId())
    oxygenMax = math.max(oxygenMax or 0.0, remaining)

    return getPercentage(remaining, oxygenMax)
end

local function addStatusState(state, ped)
    -- peds die at 100 health, not 0
    state.health = getPercentage(GetEntityHealth(ped) - 100, GetEntityMaxHealth(ped) - 100)
    state.armour = getPercentage(GetPedArmour(ped), GetPlayerMaxArmour(PlayerId()))
    state.oxygen = getOxygen(ped)
end

local function getRoute()
    local code, distance = Postal.getRoute()

    if not code then
        return ''
    end

    local miles = distance * METRES_TO_MILES

    if miles < 0.1 then
        return ('%s: %d ft'):format(code, round(distance * METRES_TO_FEET / 10) * 10)
    end

    return ('%s: %.1f mi'):format(code, miles)
end

local function getFuel(vehicle)
    local level = fuelOverride and fuelOverride.level or GetVehicleFuelLevel(vehicle)
    return round(math.max(0.0, math.min(100.0, level)))
end

local function addVehicleState(state, vehicle)
    local class = GetVehicleClass(vehicle)
    local speed = round(GetEntitySpeed(vehicle) * MPS_TO_MPH)
    local limits = Config.SpeedLimits

    state.speed = speed
    state.hasEngine = class ~= CLASS_CYCLE
    state.gear = getGear(vehicle, speed)
    state.fuel = getFuel(vehicle)
    state.lowFuel = state.hasEngine and state.fuel <= Config.LowFuel
    state.hasLimit = not OFF_ROAD_CLASSES[class]
    state.speedLimit = limits.streets[state.street] or limits.default
end

local function getLayout()
    local margin = (1.0 - GetSafeZoneSize()) * 0.5

    return {
        left = margin,
        bottom = margin,
        mapWidth = 1.0 / (4.0 * GetAspectRatio(false)),
        duration = Config.TransitionTime,
    }
end

-- The minimap stays blue after a resource restart until it's redrawn
local function refreshMap()
    CreateThread(function()
        while not minimapScaleform or not HasScaleformMovieLoaded(minimapScaleform) do
            Wait(0)
        end

        SetRadarBigmapEnabled(true, false)
        Wait(0)
        SetRadarBigmapEnabled(false, false)
    end)
end

local function setMinimapBars(scaleform, style)
    BeginScaleformMovieMethod(scaleform, 'SETUP_HEALTH_ARMOUR')
    ScaleformMovieMethodAddParamInt(style)
    EndScaleformMovieMethod()
end

local function hideMinimapBars()
    if minimapScaleform and HasScaleformMovieLoaded(minimapScaleform) then
        setMinimapBars(minimapScaleform, MINIMAP_BARS_HIDDEN)
    end
end

local function updateMap()
    local visible = isEnabled() and not cinematic and inVehicle and GetGameTimer() >= showMapAt

    -- only show it once so other scripts can still hide it
    if not visible or not mapVisible then
        if visible then
            hideMinimapBars()
        end

        DisplayRadar(visible)
    end

    mapVisible = visible

    if visible and not mapRefreshed then
        mapRefreshed = true
        refreshMap()
    end
end

local function hasChanged(previous, current)
    if not previous then
        return true
    end

    for key, value in pairs(current) do
        if previous[key] ~= value then
            return true
        end
    end

    return false
end

local function sendLayout()
    local now = GetGameTimer()

    if now < nextLayoutAt then
        return
    end

    nextLayoutAt = now + LAYOUT_INTERVAL

    local layout = getLayout()

    if hasChanged(lastLayout, layout) then
        lastLayout = layout
        SendNUIMessage({ action = 'shepherd-hud:layout', data = layout })
    end
end

local function sendState(state)
    if hasChanged(lastState, state) then
        lastState = state
        SendNUIMessage({ action = 'shepherd-hud:update', data = state })
    end
end

local function shouldDisplay()
    return isEnabled()
        and not cinematic
        and not IsPauseMenuActive()
        and not IsScreenFadedOut()
        and not IsPlayerSwitchInProgress()
        and not IsHudHidden()
end

local function updateHud()
    local ped = PlayerPedId()
    local vehicle = GetVehiclePedIsIn(ped, false)

    if vehicle ~= 0 and not inVehicle then
        showMapAt = GetGameTimer() + Config.TransitionTime
    end

    inVehicle = vehicle ~= 0
    updateMap()

    if fuelOverride and fuelOverride.vehicle ~= vehicle then
        fuelOverride = nil
    end

    if not shouldDisplay() then
        sendState({ visible = false, cinematic = cinematic and not IsPauseMenuActive() })
        return
    end

    local street, area = getLocation(GetEntityCoords(ped))

    local state = {
        visible = true,
        cinematic = false,
        inVehicle = inVehicle,
        direction = getDirection(inVehicle and vehicle or ped),
        postal = getPostal(),
        street = street,
        area = area,
        time = getTime(),
        route = getRoute(),
        voiceRange = getVoiceRange(),
        talking = NetworkIsPlayerTalking(PlayerId()),
    }

    addStatusState(state, ped)

    if inVehicle then
        addVehicleState(state, vehicle)
    end

    sendState(state)
end

local function setVisible(visible)
    hiddenByScript = visible ~= true
    updateMap()
end

local function getAop()
    if not Config.Aop.enabled then
        return nil
    end

    return GlobalState[AOP_KEY] or Config.Aop.default
end

local function setFuel(level)
    local vehicle = GetVehiclePedIsIn(PlayerPedId(), false)
    level = tonumber(level)
    fuelOverride = level and vehicle ~= 0 and { vehicle = vehicle, level = level } or nil
end

exports('setFuel', setFuel)
exports('setVisible', setVisible)
exports('isVisible', isEnabled)
exports('getAop', getAop)

RegisterNetEvent('shepherd-hud:setVisible', setVisible)
RegisterNetEvent('shepherd-hud:setFuel', setFuel)

RegisterCommand(Config.Command, function()
    local blocker = cinematic and ('Turn off /%s first'):format(Config.CinematicCommand)
        or hiddenByScript and 'Another script is hiding the HUD'

    if blocker then
        TriggerEvent('ox_lib:notify', Notification('HUD', blocker, 'error'))
        return
    end

    hiddenByPlayer = not hiddenByPlayer
    updateMap()
end, false)

TriggerEvent('chat:addSuggestion', '/' .. Config.Command, 'Show or hide the HUD')

RegisterCommand(Config.CinematicCommand, function()
    cinematic = not cinematic
    updateHud()
end, false)

TriggerEvent('chat:addSuggestion', '/' .. Config.CinematicCommand, 'Toggle cinematic mode')

if Config.Aop.enabled then
    RegisterCommand(Config.Aop.showCommand, function()
        TriggerEvent('ox_lib:notify', Notification('AOP', ('The current AOP is %s'):format(getAop())))
    end, false)

    TriggerEvent('chat:addSuggestion', '/' .. Config.Aop.showCommand, 'Show the current area of patrol')

    AddStateBagChangeHandler(AOP_KEY, 'global', function(_, _, aop)
        TriggerEvent('shepherd-hud:aopChanged', aop or Config.Aop.default)
    end)
end

RegisterNUICallback('shepherd-hud:ready', function(_, cb)
    lastState = nil
    lastLayout = nil
    nextLayoutAt = 0
    nuiReady = true
    cb('ok')
end)

AddEventHandler('onClientResourceStop', function(resource)
    if resource ~= GetCurrentResourceName() then
        return
    end

    DisplayRadar(true)

    if minimapScaleform then
        setMinimapBars(minimapScaleform, MINIMAP_BARS_DEFAULT)
    end
end)

CreateThread(function()
    while not nuiReady or not NetworkIsSessionStarted() do
        Wait(100)
    end

    while true do
        sendLayout()
        updateHud()
        Wait(inVehicle and Config.UpdateInterval.inVehicle or Config.UpdateInterval.onFoot)
    end
end)

CreateThread(function()
    minimapScaleform = RequestScaleformMovie('minimap')

    while true do
        for i = 1, #HIDDEN_COMPONENTS do
            HideHudComponentThisFrame(HIDDEN_COMPONENTS[i])
        end

        -- The game keeps bringing the bars back
        if not IsRadarHidden() then
            hideMinimapBars()
        end

        Wait(0)
    end
end)
