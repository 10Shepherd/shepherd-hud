local MPS_TO_MPH = 2.236936
local AOP_KEY = 'shepherd-hud:aop'

-- headings go counter-clockwise
local DIRECTIONS = { 'N', 'NW', 'W', 'SW', 'S', 'SE', 'E', 'NE' }

local HIDDEN_COMPONENTS = { 6, 7, 8, 9 } -- vehicle name, area, vehicle class, street

local MINIMAP_BARS_DEFAULT = 0
local MINIMAP_BARS_HIDDEN = 3

local CLASS_CYCLE = 13

local OFF_ROAD_CLASSES = { [14] = true, [15] = true, [16] = true, [21] = true } -- boats, helis, planes, trains

local enabled = true
local nuiReady = false
local inVehicle = false
local mapVisible = nil
local minimapScaleform = nil
local mapRefreshed = false
local showMapAt = 0
local fuelOverride = nil
local lastState = nil
local lastLayout = nil

local function round(value)
    return math.floor(value + 0.5)
end

local function getDirection(entity)
    local index = round(GetEntityHeading(entity) / 45.0) % #DIRECTIONS
    return DIRECTIONS[index + 1]
end

local function getLocation(coords)
    local streetHash = GetStreetNameAtCoord(coords.x, coords.y, coords.z)
    local area = GetLabelText(GetNameOfZone(coords.x, coords.y, coords.z))

    if area == 'NULL' then
        area = ''
    end

    return GetStreetNameFromHashKey(streetHash), area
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

local function addStatusState(state, ped)
    -- peds die at 100 health, not 0
    state.health = getPercentage(GetEntityHealth(ped) - 100, GetEntityMaxHealth(ped) - 100)
    state.armour = getPercentage(GetPedArmour(ped), GetPlayerMaxArmour(PlayerId()))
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
    state.hasLimit = not OFF_ROAD_CLASSES[class]
    state.speedLimit = limits.streets[state.street] or limits.default
end

local function getLayout()
    local margin = (1.0 - GetSafeZoneSize()) * 0.5

    return {
        left = margin,
        bottom = margin,
        mapWidth = 1.0 / (4.0 * GetAspectRatio(false)),
        duration = Config.TransitionTime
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

local function updateMap()
    local visible = enabled and inVehicle and GetGameTimer() >= showMapAt

    -- only show it once so other scripts can still hide it
    if not visible or not mapVisible then
        DisplayRadar(visible)
    end

    mapVisible = visible

    if visible and not mapRefreshed then
        mapRefreshed = true
        refreshMap()
    end
end

local function setMinimapBars(scaleform, style)
    BeginScaleformMovieMethod(scaleform, 'SETUP_HEALTH_ARMOUR')
    ScaleformMovieMethodAddParamInt(style)
    EndScaleformMovieMethod()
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
    return enabled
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
        sendState({ visible = false })
        return
    end

    local street, area = getLocation(GetEntityCoords(ped))

    local state = {
        visible = true,
        inVehicle = inVehicle,
        direction = getDirection(inVehicle and vehicle or ped),
        postal = getPostal(),
        street = street,
        area = area,
        time = getTime(),
        voiceRange = getVoiceRange(),
        talking = NetworkIsPlayerTalking(PlayerId())
    }

    addStatusState(state, ped)

    if inVehicle then
        addVehicleState(state, vehicle)
    end

    sendState(state)
end

local function setVisible(visible)
    enabled = visible == true

    updateMap()
end

local function setFuel(level)
    local vehicle = GetVehiclePedIsIn(PlayerPedId(), false)
    level = tonumber(level)
    fuelOverride = level and vehicle ~= 0 and { vehicle = vehicle, level = level } or nil
end

exports('setFuel', setFuel)
exports('setVisible', setVisible)
exports('isVisible', function()
    return enabled
end)

RegisterNetEvent('shepherd-hud:setVisible', setVisible)
RegisterNetEvent('shepherd-hud:setFuel', setFuel)

RegisterCommand(Config.Command, function()
    setVisible(not enabled)
end, false)

TriggerEvent('chat:addSuggestion', '/' .. Config.Command, 'Show or hide the HUD')

if Config.Aop.enabled then
    RegisterCommand(Config.Aop.showCommand, function()
        TriggerEvent('chat:addMessage', {
            args = { 'AOP', ('The current AOP is %s'):format(GlobalState[AOP_KEY] or Config.Aop.default) }
        })
    end, false)

    TriggerEvent('chat:addSuggestion', '/' .. Config.Aop.showCommand, 'Show the current area of patrol')
end

RegisterNUICallback('shepherd-hud:ready', function(_, cb)
    lastState = nil
    lastLayout = nil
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
        for _, component in ipairs(HIDDEN_COMPONENTS) do
            HideHudComponentThisFrame(component)
        end

        if HasScaleformMovieLoaded(minimapScaleform) then
            setMinimapBars(minimapScaleform, MINIMAP_BARS_HIDDEN)
        end

        Wait(0)
    end
end)
