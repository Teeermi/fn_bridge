FN_VOICE = {}

local modes

local function Started(resource)
    return GetResourceState(resource) == 'started'
end

local function PmaModes()
    if modes then return modes end
    local list = {}
    local raw = LoadResourceFile('pma-voice', 'shared.lua')
    local env = setmetatable({}, { __index = _G })
    local fn = raw and load(raw, '@pma-voice/shared.lua', 't', env)
    if fn then pcall(fn) end
    local cfg = type(env.Cfg) == 'table' and type(env.Cfg.voiceModes) == 'table' and env.Cfg.voiceModes or {}
    for i, m in ipairs(cfg) do
        if type(m) == 'table' and tonumber(m[1]) then list[#list + 1] = { index = i, distance = tonumber(m[1]), name = tostring(m[2] or i) } end
    end
    modes = list
    return list
end

local function Proximity()
    local p = LocalPlayer.state.proximity
    return type(p) == 'table' and p or {}
end

local saltyModes

local function SaltyModes()
    if saltyModes then return saltyModes end
    local ok, cfg = pcall(json.decode, LoadResourceFile('saltychat', 'config.json') or '')
    local list = {}
    for i, d in ipairs(ok and type(cfg) == 'table' and type(cfg.VoiceRanges) == 'table' and cfg.VoiceRanges or {}) do
        if tonumber(d) then list[#list + 1] = { index = i, distance = tonumber(d) } end
    end
    saltyModes = list
    return list
end

local function SaltyIndex()
    local ok, range = pcall(function() return exports.saltychat:GetVoiceRange() end)
    range = ok and tonumber(range)
    for _, m in ipairs(SaltyModes()) do
        if range and math.abs(m.distance - range) < 0.01 then return m.index, range end
    end
    return nil, range
end

local Salty = {
    Get = function()
        local index, distance = SaltyIndex()
        local ok, radio = pcall(function() return exports.saltychat:GetRadioVolume() end)
        return {
            name = 'saltychat',
            modes = SaltyModes(),
            range = index,
            distance = distance,
            custom = not index and distance and true or nil,
            cycle = true,
            radio = ok and tonumber(radio) and math.min(100, math.floor(radio * 100 + 0.5)) or nil,
        }
    end,
    SetRange = function(index)
        local n, cur = #SaltyModes(), SaltyIndex()
        index = math.tointeger(tonumber(index))
        if not index or index < 1 or index > n or not cur then return false end
        for _ = 1, (index - cur) % n do ExecuteCommand('+voiceRange') end
        return SaltyIndex() == index
    end,
    SetVolume = function(kind, value)
        if kind ~= 'radio' then return false end
        return pcall(function() exports.saltychat:SetRadioVolume(value / 100) end)
    end,
}

local Systems = { 'pma-voice', 'saltychat', 'yaca-voice', 'mumble-voip' }

local function Hook(name)
    local hook = FN_BRIDGE.Setting('voice')
    local fn = type(hook) == 'table' and hook[name]
    return FN_BRIDGE.Callable(fn) and fn or nil
end

FN_VOICE.Name = function()
    if type(FN_BRIDGE.Setting('voice')) == 'table' then return 'hook' end
    local forced = Config.Voice
    if forced == 'none' then return false end
    if forced ~= 'auto' then return Started(forced) and forced or false end
    for _, resource in ipairs(Systems) do
        if Started(resource) then return resource end
    end
    return false
end

FN_VOICE.Get = function()
    if FN_VOICE.Name() == 'saltychat' then return Salty.Get() end
    if FN_VOICE.Name() ~= 'pma-voice' then return nil end
    local pv, p = exports['pma-voice'], Proximity()
    local okR, radio = pcall(function() return pv:getRadioVolume() end)
    local okC, call = pcall(function() return pv:getCallVolume() end)
    return {
        name = 'pma-voice',
        modes = PmaModes(),
        range = tonumber(p.index),
        distance = tonumber(p.distance),
        custom = p.mode == 'Custom' or nil,
        cycle = GetConvarInt('voice_enableProximityCycle', 1) == 1,
        radio = okR and tonumber(radio) and math.floor(radio + 0.5) or nil,
        call = okC and tonumber(call) and math.floor(call + 0.5) or nil,
    }
end

FN_VOICE.SetRange = function(index)
    if FN_VOICE.Name() == 'saltychat' then return Salty.SetRange(index) end
    if FN_VOICE.Name() ~= 'pma-voice' then return false end
    local n, cur = #PmaModes(), Proximity()
    index = math.tointeger(tonumber(index))
    if not index or index < 1 or index > n or cur.mode == 'Custom' or not tonumber(cur.index) then return false end
    for _ = 1, (index - cur.index) % n do ExecuteCommand('cycleproximity') end
    return Proximity().index == index
end

FN_VOICE.SetVolume = function(kind, value)
    value = tonumber(value)
    if not value or value < 0 or value > 100 then return false end
    if FN_VOICE.Name() == 'saltychat' then return Salty.SetVolume(kind, value) end
    if FN_VOICE.Name() ~= 'pma-voice' then return false end
    local fn = kind == 'radio' and 'setRadioVolume' or kind == 'call' and 'setCallVolume' or nil
    if not fn then return false end
    return pcall(function() exports['pma-voice'][fn](exports['pma-voice'], math.floor(value + 0.5)) end)
end

FN_VOICE.Ghost = function(on)
    local hook = Hook('ghost')
    if hook then
        local ok, done = pcall(hook, on == true)
        return ok and done == true
    end
    if FN_VOICE.Name() ~= 'pma-voice' then return false end
    if not on then return (pcall(function() exports['pma-voice']:resetProximityCheck() end)) end
    return (pcall(function()
        exports['pma-voice']:overrideProximityCheck(function(player)
            if Player(GetPlayerServerId(player)).state.fn_ghost ~= true then return false end
            local range = tonumber(Proximity().distance) or 3.0
            return #(GetEntityCoords(GetPlayerPed(player)) - GetEntityCoords(PlayerPedId())) < range
        end)
    end))
end

-- pma-voice keeps two decimals (100.25), every other voice script whole channels.
local function Channel(value, decimals)
    if not decimals then return math.floor(value) end
    value = math.floor(value * 100 + 0.5) / 100

    return math.tointeger(value) or value
end

FN_VOICE.GetRadio = function()
    local name = FN_VOICE.Name()
    if name == 'pma-voice' then return Channel(tonumber(LocalPlayer.state.radioChannel) or 0, true) end
    if name ~= 'saltychat' then return false end

    local ok, channel = pcall(function() return exports.saltychat:GetRadioChannel(true) end)

    return ok and tonumber(channel) or 0
end

FN_VOICE.SetRadio = function(channel)
    channel = tonumber(channel)
    local name = FN_VOICE.Name()
    if not channel or channel < 0 or channel > 100000 or not name then return false end

    if name == 'pma-voice' then
        return pcall(function() exports['pma-voice']:setRadioChannel(Channel(channel, true)) end)
    end
    if name ~= 'saltychat' then return false end
    channel = Channel(channel)

    return pcall(function() exports.saltychat:SetRadioChannel(channel > 0 and tostring(channel) or '', true) end)
end

FN_VOICE.RadioEnabled = function(on)
    local hook = Hook('radioEnabled')
    if hook then return pcall(hook, on == true) end
    if FN_VOICE.Name() ~= 'pma-voice' then return true end
    return pcall(function() exports['pma-voice']:setVoiceProperty('radioEnabled', on == true) end)
end

local Talk = { ['pma-voice'] = 'radiotalk', saltychat = 'primaryRadio' }

local function hasCommand(name)
    for _, command in ipairs(GetRegisteredCommands()) do
        if command.name == name then return true end
    end
    return false
end

FN_VOICE.RadioTalk = function(on)
    local hook = Hook('radioTalk')
    if hook then return pcall(hook, on == true) end
    local command = GetConvar('fn_bridge:radioTalk', '')
    if command == '' then command = Talk[FN_VOICE.Name() or ''] end
    if not command or not hasCommand('+' .. command) then return false end
    ExecuteCommand((on and '+' or '-') .. command)
    return true
end

AddStateBagChangeHandler('radioChannel', ('player:%d'):format(GetPlayerServerId(PlayerId())), function(_, _, value)
    TriggerEvent('fn_bridge:radioChannel', Channel(tonumber(value) or 0, true))
end)

AddEventHandler('SaltyChat_RadioChannelChanged', function(channel, primary)
    if primary ~= false then TriggerEvent('fn_bridge:radioChannel', math.floor(tonumber(channel) or 0)) end
end)

local function VoiceChanged()
    SetTimeout(0, function() TriggerEvent('fn_bridge/client/onVoiceChange', FN_VOICE.Get()) end)
end

AddStateBagChangeHandler('proximity', ('player:%d'):format(GetPlayerServerId(PlayerId())), VoiceChanged)
AddEventHandler('SaltyChat_VoiceRangeChanged', VoiceChanged)

AddEventHandler('pma-voice:setTalkingOnRadio', function(serverId, talking)
    TriggerEvent('fn_bridge:radioTalking', tonumber(serverId), talking == true)
end)

AddEventHandler('pma-voice:radioActive', function(talking)
    TriggerEvent('fn_bridge:radioTalking', nil, talking == true)
end)

RegisterNetEvent('fn_bridge:voice', function(key, value)
    if (key == 'call' or key == 'radio') and Started('mumble-voip') then TriggerServerEvent('mumble:SetVoiceData', key, tonumber(value) or 0) end
end)

local hushed, applied, hushing = {}, {}, false
local Near = 4.0

local function PmaMuted(serverId)
    if not Started('pma-voice') then return nil end
    local ok, was = pcall(function() return exports['pma-voice']:getMutedPerson(serverId) end)
    if ok then return was == true end
end

local function Hush(serverId, near)
    local kind = applied[serverId]
    if near == nil then
        applied[serverId] = nil
        if kind == 'pma' and PmaMuted(serverId) then exports['pma-voice']:toggleMutePlayer(serverId) end
        if kind == 'raw' then MumbleSetVolumeOverrideByServerId(serverId, -1.0) end
        local player = kind == 'pma' and GetPlayerFromServerId(serverId) or -1
        if player ~= -1 and MumbleIsPlayerTalking(player) then
            local ok, volume = pcall(function() return exports['pma-voice']:getCallVolume() end)
            if ok and tonumber(volume) then MumbleSetVolumeOverrideByServerId(serverId, tonumber(volume)) end
        end
        return
    end
    if not kind then
        local was = PmaMuted(serverId)
        if was == false then exports['pma-voice']:toggleMutePlayer(serverId) end
        kind = was == nil and 'raw' or was and 'held' or 'pma'
        applied[serverId] = kind
    end
    if kind == 'held' then return end
    MumbleSetVolumeOverrideByServerId(serverId, near and -1.0 or 0.0)
    if near then MumbleSetSubmixForServerId(serverId, -1) end
end

local function HushLoop()
    if hushing then return end
    hushing = true
    CreateThread(function()
        while next(hushed) or next(applied) do
            local me, raw = GetEntityCoords(PlayerPedId()), false
            for serverId in pairs(hushed) do
                local player = GetPlayerFromServerId(serverId)
                local ped = player ~= -1 and GetPlayerPed(player) or 0
                Hush(serverId, ped ~= 0 and #(GetEntityCoords(ped) - me) <= Near)
                raw = raw or applied[serverId] == 'raw'
            end
            for serverId in pairs(applied) do
                if not hushed[serverId] then Hush(serverId, nil) end
            end
            Wait(raw and 0 or 250)
        end
        hushing = false
    end)
end

RegisterNetEvent('fn_bridge:callmute', function(list)
    hushed = {}
    local me = GetPlayerServerId(PlayerId())
    for _, serverId in ipairs(type(list) == 'table' and list or {}) do
        serverId = math.tointeger(tonumber(serverId))
        if serverId and serverId > 0 and serverId ~= me then hushed[serverId] = true end
    end
    HushLoop()
end)

AddEventHandler('onResourceStop', function(resource)
    if resource ~= GetCurrentResourceName() then return end
    for serverId in pairs(applied) do Hush(serverId, nil) end
end)
