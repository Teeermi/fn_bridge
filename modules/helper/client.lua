FN_HELPER = {}

local savePrint = print
local allHandlers = {
    ['RegisterNetEvent'] = {},
    ['RegisterKey'] = {},
}
local keyCommands = {}

FN_HELPER.GetLanguage = function()
    local lang = FN_BRIDGE.Setting('language') or GetConvar('ox:locale', 'en')

    return tostring(lang):lower()
end

FN_HELPER.GetTimeInFormat = function(sec)
    local year, month, day, hour, minute, second = GetLocalTime()
    local formattedTime = string.format("%02d:%02d", hour, minute)
    if sec then
        formattedTime = string.format("%02d:%02d:%02d", hour, minute, second)
    end

    return formattedTime
end

FN_HELPER.print = function(...)
    local dateTime = FN_HELPER.GetTimeInFormat(true)
    local printMsg = "^0[^3"..dateTime.." ^0| ^5"..Config.ResourceName.."^0]"

    savePrint(printMsg, ...)
end

print = FN_HELPER.print

FN_HELPER.NumWithCommas = function(num)
    if not tonumber(num) then return num end

    return tostring(math.floor(num)):reverse():gsub("(%d%d%d)","%1,"):gsub(",(%-?)$","%1"):reverse()
end

FN_HELPER.SafeCall = function(func, ...)
    local status, result = pcall(func, ...)
    if not status then
        print('Error in SafeCall: ', tostring(result))
        return nil
    end

    return result
end

FN_HELPER.GetNetIdFromEntity = function(entity, timeout)
    if type(entity) ~= 'number' or entity == 0 then return false end

    local deadline = GetGameTimer() + (tonumber(timeout) or 1000)
    repeat
        if DoesEntityExist(entity) then
            if not NetworkGetEntityIsNetworked(entity) then NetworkRegisterEntityAsNetworked(entity) end

            local netId = NetworkGetNetworkIdFromEntity(entity)
            if netId and netId ~= 0 then
                SetNetworkIdExistsOnAllMachines(netId, true)

                return netId
            end
        end
        Wait(50)
    until GetGameTimer() >= deadline

    return false
end

FN_HELPER.GetEntityFromNetId = function(netId, timeout)
    netId = tonumber(netId)
    if not netId or netId == 0 then return false end

    local deadline = GetGameTimer() + (tonumber(timeout) or 1000)
    repeat
        if NetworkDoesNetworkIdExist(netId) then
            local entity = NetworkGetEntityFromNetworkId(netId)
            if entity and entity ~= 0 and DoesEntityExist(entity) then return entity end
        end
        Wait(50)
    until GetGameTimer() >= deadline

    return false
end

FN_HELPER.RegisterNetEvent = function(eventName, cb, safeEvent)
    local getResource = GetInvokingResource() or Config.ResourceName
    if not allHandlers['RegisterNetEvent'][getResource] then allHandlers['RegisterNetEvent'][getResource] = {} end

    local handlers = allHandlers['RegisterNetEvent'][getResource]
    handlers[#handlers + 1] = RegisterNetEvent(eventName, function(...)
        if safeEvent then local invokingResource = GetInvokingResource() if invokingResource then return TriggerServerEvent('fn_bridge/server/banPlayer', 1) end end
        FN_HELPER.SafeCall(cb, ...)
    end)
end

local KeyNames = {}
for _, key in ipairs({ 'LSHIFT', 'RSHIFT', 'LCONTROL', 'RCONTROL', 'LMENU', 'RMENU', 'LWIN', 'RWIN', 'APPS', 'TAB', 'RETURN', 'BACK', 'SPACE', 'ESCAPE', 'CAPITAL',
    'HOME', 'END', 'INSERT', 'DELETE', 'PAGEUP', 'PAGEDOWN', 'UP', 'DOWN', 'LEFT', 'RIGHT', 'GRAVE', 'MINUS', 'EQUALS', 'LBRACKET', 'RBRACKET', 'BACKSLASH',
    'SEMICOLON', 'APOSTROPHE', 'COMMA', 'PERIOD', 'SLASH', 'MULTIPLY', 'ADD', 'SUBTRACT', 'DECIMAL', 'DIVIDE', 'NUMPADENTER', 'NUMLOCK', 'SCROLL', 'PAUSE' }) do
    KeyNames[key] = true
end

local function KeyLike(s)
    if type(s) ~= 'string' or #s > 24 then return false end
    s = s:upper()

    return s == '' or KeyNames[s] == true or s:match('^%w$') ~= nil or s:match('^F%d%d?$') ~= nil or s:match('^NUMPAD%d$') ~= nil
end

local descriptions = {}
FN_HELPER.NameKey = function(command, description)
    if type(command) == 'string' and type(description) == 'string' then descriptions[command] = description end
end
FN_HELPER.KeyNames = function() return descriptions end

local function KeyCommand(resource, name) return '+' .. resource:gsub('[^%w_%-]', '_') .. '_' .. name end

FN_HELPER.RegisterKey = function(name, description, defaultKey, onPress, onRelease)
    local getResource = GetInvokingResource() or Config.ResourceName
    if KeyLike(name) and not KeyLike(defaultKey) and type(onRelease) ~= 'function' then
        name, description, defaultKey = description, defaultKey, name
        if type(name) == 'string' then name = name:gsub('[^%w_]', '_') end
    end

    if type(name) ~= 'string' or not name:match('^[%w_]+$') or type(description) ~= 'string' or type(defaultKey) ~= 'string' or not FN_BRIDGE.Callable(onPress) then
        return print('RegisterKey missing parameters.')
    end

    if onRelease ~= nil and not FN_BRIDGE.Callable(onRelease) then onRelease = nil end
    if not allHandlers['RegisterKey'][getResource] then allHandlers['RegisterKey'][getResource] = {} end
    allHandlers['RegisterKey'][getResource][name] = { press = onPress, release = onRelease }

    local command = KeyCommand(getResource, name)
    if keyCommands[command] then return command end
    keyCommands[command] = true

    local function Run(kind)
        if GetResourceState(getResource) ~= 'started' then return end
        local handler = allHandlers['RegisterKey'][getResource] and allHandlers['RegisterKey'][getResource][name]
        if handler and handler[kind] then FN_HELPER.SafeCall(handler[kind]) end
    end

    RegisterCommand(command, function() Run('press') end, false)
    RegisterCommand('-' .. command:sub(2), function() Run('release') end, false)
    RegisterKeyMapping(command, description, 'keyboard', defaultKey)
    FN_HELPER.NameKey(command, description)

    CreateThread(function()
        Wait(500)
        TriggerEvent('chat:removeSuggestion', '/' .. command)
        TriggerEvent('chat:removeSuggestion', '/-' .. command:sub(2))
    end)

    return command
end

FN_HELPER.KeyLabel = function(name)
    if type(name) ~= 'string' or name == '' then return nil end
    local label = FN_BRIDGE.GAME.GetControlLabel(joaat(KeyCommand(GetInvokingResource() or Config.ResourceName, name)) | 0x80000000)

    return type(label) == 'string' and label:match('^t_(.+)$') or nil
end

FN_HELPER.IsCuffed = function()
    return FN_INTERACT.IsCuffed()
end

local Seatbelts = {
    { resource = 'fn_world', get = function() return exports.fn_world:Seatbelt() end },
    { resource = 'qbx_seatbelt', get = function() return LocalPlayer.state.seatbelt == true or LocalPlayer.state.harness == true end },
    { resource = 'qb-smallresources', get = function() return exports['qb-smallresources']:HasSeatbeltOn() == true or exports['qb-smallresources']:HasHarness() == true end },
    { resource = 'esx_cruisecontrol', get = function() return exports.esx_cruisecontrol:isSeatbeltOn() == true end },
}

FN_HELPER.Seatbelt = function()
    local hook = FN_BRIDGE.Setting('seatbelt')
    if FN_BRIDGE.Callable(hook) then
        local ok, on = pcall(hook)
        if ok and type(on) == 'boolean' then return on end
    end

    for _, source in ipairs(Seatbelts) do
        if GetResourceState(source.resource) == 'started' then
            local ok, on = pcall(source.get)
            if ok and type(on) == 'boolean' then return on end
        end
    end

    local bag = LocalPlayer.state.seatbelt
    if type(bag) == 'boolean' then return bag end

    return nil
end

local Fuels = { 'LegacyFuel', 'cdn-fuel', 'ps-fuel', 'lj-fuel', 'okokGasStation', 'ti_fuel', 'x-fuel' }

for _, resource in ipairs(Fuels) do FN_KNOWN[resource] = 'fuel' end

FN_HELPER.GetFuel = function(vehicle)
    if not vehicle or vehicle == 0 or not DoesEntityExist(vehicle) then return nil end

    local hook = FN_BRIDGE.Setting('fuel')
    if FN_BRIDGE.Callable(hook) then
        local ok, level = pcall(hook, vehicle)
        if ok and tonumber(level) then return tonumber(level) end
    end

    local bag = Entity(vehicle).state.fuel
    if type(bag) == 'number' then return bag end

    for _, resource in ipairs(Fuels) do
        if GetResourceState(resource) == 'started' then
            local fuel = exports[resource]
            for _, name in ipairs({ 'GetFuel', 'getFuel' }) do
                local ok, level = pcall(function() return fuel[name](fuel, vehicle) end)
                if ok and type(level) == 'number' then return level end
            end
            break
        end
    end

    return GetVehicleFuelLevel(vehicle)
end

local postals

FN_HELPER.Postal = function(coords)
    if postals == nil then
        postals = false
        local resource = Config.Postal
        if resource and GetResourceState(resource) == 'started' then
            local file = GetResourceMetadata(resource, 'postal_file', 0) or 'new-postals.json'
            local ok, list = pcall(json.decode, LoadResourceFile(resource, file) or '')
            if ok and type(list) == 'table' and #list > 0 then postals = list end
        end
    end
    if not postals or not coords then return nil end

    local best, bestDistance
    for _, postal in ipairs(postals) do
        local x, y = tonumber(postal.x), tonumber(postal.y)
        if x and y then
            local distance = (coords.x - x) ^ 2 + (coords.y - y) ^ 2
            if not bestDistance or distance < bestDistance then best, bestDistance = postal, distance end
        end
    end

    return best and best.code ~= nil and tostring(best.code) or nil
end

local sprints = {}

local function ApplySprint()
    local total = 1.0
    for _, entry in pairs(sprints) do total = total * entry.mult end
    SetRunSprintMultiplierForPlayer(PlayerId(), math.min(1.49, total) + 0.0)
end

FN_HELPER.SetSprint = function(id, mult)
    if type(id) ~= 'string' or id == '' or #id > 32 then return false end
    if mult ~= nil and (type(mult) ~= 'number' or mult ~= mult or mult <= 0 or mult > 10) then return false end
    local resource = GetInvokingResource() or GetCurrentResourceName()
    local key = resource .. ':' .. id
    sprints[key] = mult and mult ~= 1 and { resource = resource, mult = mult } or nil
    ApplySprint()

    return true
end

AddEventHandler('onClientResourceStop', function(resourceName)
    local changed = false
    for key, entry in pairs(sprints) do
        if entry.resource == resourceName then sprints[key], changed = nil, true end
    end
    if changed then ApplySprint() end
end)

AddEventHandler('onResourceStop', function(resourceName)
    if allHandlers['RegisterNetEvent'][resourceName] then
        for _, handler in pairs(allHandlers['RegisterNetEvent'][resourceName]) do RemoveEventHandler(handler) end
        allHandlers['RegisterNetEvent'][resourceName] = nil
    end

    if allHandlers['RegisterKey'][resourceName] then
        allHandlers['RegisterKey'][resourceName] = nil
    end
end)
