FN_VOICE = {}

local V = FN_VOICE

local Systems = { 'pma-voice', 'saltychat', 'yaca-voice', 'mumble-voip' }

for _, resource in ipairs(Systems) do FN_KNOWN[resource] = 'voice' end

local calls, callOf, muted, told, radioOf = {}, {}, {}, {}, {}

local function Started(resource)
    return GetResourceState(resource) == 'started'
end

local function Online(playerId)
    playerId = tonumber(playerId)

    return playerId and playerId > 0 and GetPlayerName(playerId) and playerId or nil
end

local function Hook()
    local hook = FN_BRIDGE.Setting('voice')

    return type(hook) == 'table' and hook or nil
end

local function HookFn(name)
    local hook = Hook()
    local fn = hook and hook[name]

    return FN_BRIDGE.Callable(fn) and fn or nil
end

V.Name = function()
    if Hook() then return 'hook' end

    local forced = Config.Voice
    if forced == 'none' then return false end
    if forced ~= 'auto' then return Started(forced) and forced or false end

    for _, resource in ipairs(Systems) do
        if Started(resource) then return resource end
    end

    return false
end

V.Mumble = function()
    local name = V.Name()
    if name == 'hook' then return Hook().mumble == true end

    return name == 'pma-voice' or name == 'mumble-voip'
end

local Pair = {
    saltychat = function(a, b, on)
        if on then exports.saltychat:EstablishCall(a, b) else exports.saltychat:EndCall(a, b) end
    end,
    ['yaca-voice'] = function(a, b, on) exports['yaca-voice']:callPlayer(a, b, on) end,
}

local Channel = {
    ['pma-voice'] = function(playerId, id)
        exports['pma-voice']:setPlayerCall(playerId, tonumber(id) or 0)
    end,
    ['mumble-voip'] = function(playerId, id) TriggerClientEvent('fn_bridge:voice', playerId, 'call', id or 0) end,
    hook = function(playerId, id)
        local fn = HookFn('call')
        if fn then fn(playerId, id) end
    end,
}

local Hush = {
    saltychat = function(speaker, listener, on)
        if on then TriggerClientEvent('SaltyChat_EndCall', listener, tostring(speaker)) else exports.saltychat:EstablishCall(speaker, listener) end
    end,
}

local function Tell(listener)
    local id, list = callOf[listener], {}
    for member in pairs(id and calls[id] or {}) do
        if member ~= listener and muted[member] then list[#list + 1] = member end
    end
    table.sort(list)

    local key = table.concat(list, ',')
    if (told[listener] or '') == key then return end
    told[listener] = key ~= '' and key or nil
    if listener > 0 and GetPlayerName(listener) then TriggerClientEvent('fn_bridge:callmute', listener, list) end
end

local function Silence(id, speaker, on, name)
    if name == 'yaca-voice' then return pcall(function() exports['yaca-voice']:muteOnPhone(speaker, on) end) end

    local mute = name == 'hook' and HookFn('mute')
    if mute then
        local ok, done = pcall(mute, speaker, on)
        if ok and done == true then return true end
    end

    for member in pairs(calls[id] or {}) do
        if member ~= speaker then
            if Hush[name] then pcall(Hush[name], speaker, member, on) else Tell(member) end
        end
    end

    return true
end

V.SetCall = function(playerId, callId)
    playerId = tonumber(playerId)
    if not playerId then return false end
    if callId ~= nil and type(callId) ~= 'number' and type(callId) ~= 'string' then return false end

    local name = V.Name()
    if not name then return false end

    local old, pair, channel = callOf[playerId], Pair[name], Channel[name]
    if old == callId and not channel then return true end

    if old ~= callId then
        if old and muted[playerId] then
            muted[playerId] = nil
            Silence(old, playerId, false, name)
        end
        if old and calls[old] then
            calls[old][playerId] = nil
            for member in pairs(calls[old]) do
                if pair then
                    pcall(pair, playerId, member, false)
                    pcall(pair, member, playerId, false)
                end
                Tell(member)
            end
            if not next(calls[old]) then calls[old] = nil end
        end
        callOf[playerId] = callId
    end

    if channel then pcall(channel, playerId, callId) end

    if callId ~= nil and old ~= callId then
        calls[callId] = calls[callId] or {}
        for member in pairs(calls[callId]) do
            if pair then
                pcall(pair, playerId, member, true)
                pcall(pair, member, playerId, true)
            end
            if muted[member] and Hush[name] then pcall(Hush[name], member, playerId, true) end
        end
        calls[callId][playerId] = true
    end
    Tell(playerId)

    return true
end

V.GetCall = function(playerId)
    return callOf[tonumber(playerId)]
end

V.MuteCall = function(playerId, on)
    playerId = tonumber(playerId)
    local name, id = V.Name(), playerId and callOf[playerId]
    if not name or id == nil then return false end

    on = on == true
    if (muted[playerId] == true) == on then return true end

    muted[playerId] = on or nil
    if Silence(id, playerId, on, name) == false then
        muted[playerId] = (not on) or nil
        return false
    end

    return true
end

V.CallMuted = function(playerId)
    return muted[tonumber(playerId)] == true
end

local Radio = {
    ['pma-voice'] = {
        set = function(playerId, channel) exports['pma-voice']:setPlayerRadio(playerId, channel) end,
        get = function(playerId) return Player(playerId).state.radioChannel end,
        count = function(channel) return exports['pma-voice']:getPlayersInRadioChannel(channel) end,
    },
    saltychat = {
        set = function(playerId, channel)
            local current = exports.saltychat:GetPlayerRadioChannel(playerId, true)
            if current and current ~= '' then exports.saltychat:RemovePlayerRadioChannel(playerId, current) end
            if channel > 0 then exports.saltychat:SetPlayerRadioChannel(playerId, tostring(channel), true) end
        end,
        get = function(playerId) return exports.saltychat:GetPlayerRadioChannel(playerId, true) end,
        count = function(channel) return exports.saltychat:GetPlayersInRadioChannel(tostring(channel)) end,
    },
    ['yaca-voice'] = {
        set = function(playerId, channel) exports['yaca-voice']:setPlayerRadioChannel(playerId, 1, channel > 0 and tostring(channel) or '0') end,
    },
    ['mumble-voip'] = {
        set = function(playerId, channel) TriggerClientEvent('fn_bridge:voice', playerId, 'radio', channel) end,
    },
    hook = {
        set = function(playerId, channel)
            local fn = HookFn('radio')
            if not fn then error('the voice hook has no radio function') end
            if fn(playerId, channel) == false then error('the voice hook refused') end
        end,
        get = function(playerId)
            local fn = HookFn('getRadio')
            if fn then return fn(playerId) end
        end,
        count = function(channel)
            local fn = HookFn('radioCount')
            if fn then return fn(channel) end
        end,
    },
}

-- pma-voice keeps two decimals (100.25), every other voice script whole channels.
local function RadioChannel(value, name)
    if name ~= 'pma-voice' then return math.floor(value) end
    value = math.floor(value * 100 + 0.5) / 100

    return math.tointeger(value) or value
end

V.GetRadio = function(playerId)
    playerId = Online(playerId)
    local name = V.Name()
    if not playerId or not name then return false end

    local get = Radio[name] and Radio[name].get
    if get then
        local ok, channel = pcall(get, playerId)
        if ok and tonumber(channel) then return RadioChannel(tonumber(channel), name) end
    end

    return radioOf[playerId] or 0
end

local function RadioHook(playerId, channel)
    local fn = FN_BRIDGE.Setting('radio')
    if not FN_BRIDGE.Callable(fn) then return nil end
    local ok, done = pcall(fn, playerId, channel)
    if not ok then return false end

    return done
end

local RadioChecks, PmaChannels = {}, {}

local function RadioAllowed(playerId, channel)
    for _, check in ipairs(RadioChecks) do
        if channel >= check.from and channel <= check.to then
            local ok, allowed = pcall(check.fn, playerId, channel)
            if not ok or allowed ~= true then return false end
        end
    end

    return true
end

-- pma-voice looks a check up by the exact channel, so each channel in the range gets one.
-- shortcut: over 5000 channels only whole ones are registered in pma-voice, register them over several ticks if a server needs decimal checks on a wide range
local function PmaRegister(check)
    local step = (check.to - check.from) * 100 <= 5000 and 0.01 or 1
    if step == 1 and (check.to - check.from) > 5000 then
        print(('^3[fn_bridge] AddRadioCheck %s-%s is too wide for pma-voice, only VOICE.SetRadio checks it^7'):format(check.from, check.to))
        return false
    end

    local first = step == 1 and math.ceil(check.from) or math.floor(check.from * 100 + 0.5)
    local last = step == 1 and math.floor(check.to) or math.floor(check.to * 100 + 0.5)
    for i = first, last do
        local channel = step == 1 and i or RadioChannel(i / 100, 'pma-voice')
        if not PmaChannels[channel] then
            PmaChannels[channel] = true
            exports['pma-voice']:addChannelCheck(channel, function(playerId) return RadioAllowed(playerId, channel) end)
        end
    end

    return true
end

V.AddRadioCheck = function(from, to, fn)
    from, to = tonumber(from), tonumber(to)
    if not from or not to or from ~= from or to ~= to or from <= 0 or to < from or to > 100000 or not FN_BRIDGE.Callable(fn) then return false end

    local check = { from = from, to = to, fn = fn, resource = GetInvokingResource() or GetCurrentResourceName() }
    RadioChecks[#RadioChecks + 1] = check

    local name = V.Name()
    if name == 'pma-voice' then
        local ok, done = pcall(PmaRegister, check)
        if not ok then print('^1[fn_bridge] AddRadioCheck: ' .. tostring(done) .. '^7') end
        return ok and done
    end

    local hook = name == 'hook' and HookFn('radioCheck')
    if hook then
        local ok, done = pcall(hook, from, to, function(playerId, channel) return RadioAllowed(playerId, channel) end)
        return ok and done ~= false
    end

    return false
end

AddEventHandler('onResourceStop', function(resource)
    for i = #RadioChecks, 1, -1 do
        if RadioChecks[i].resource == resource then table.remove(RadioChecks, i) end
    end
end)

AddEventHandler('onServerResourceStart', function(resource)
    if resource ~= 'pma-voice' or V.Name() ~= 'pma-voice' then return end
    PmaChannels = {}
    for _, check in ipairs(RadioChecks) do pcall(PmaRegister, check) end
end)

V.SetRadio = function(playerId, channel)
    playerId, channel = Online(playerId), tonumber(channel)
    if not playerId or not channel or channel < 0 or channel > 100000 then return false end

    channel = RadioChannel(channel, V.Name())
    if channel > 0 and not RadioAllowed(playerId, channel) then return false end
    local hooked = RadioHook(playerId, channel)
    if hooked ~= nil then
        if hooked ~= false then radioOf[playerId] = channel > 0 and channel or nil end
        return hooked ~= false
    end

    local name = V.Name()
    if not name or not Radio[name] then return false end
    local ok = pcall(Radio[name].set, playerId, channel)
    if ok then radioOf[playerId] = channel > 0 and channel or nil end

    return ok
end

V.RadioCount = function(channel)
    channel = tonumber(channel)
    if not channel or channel <= 0 then return 0 end

    local count = Radio[V.Name() or ''] and Radio[V.Name()].count
    if count then
        local ok, list = pcall(count, RadioChannel(channel, V.Name()))
        if ok and type(list) == 'number' then return list end
        if ok and type(list) == 'table' then
            local n = 0
            for _ in pairs(list) do n = n + 1 end
            return n
        end
    end

    local n = 0
    for _, c in pairs(radioOf) do
        if c == channel then n = n + 1 end
    end

    return n
end

AddEventHandler('playerDropped', function()
    local playerId = source
    if callOf[playerId] ~= nil then V.SetCall(playerId, nil) end
    radioOf[playerId], told[playerId], muted[playerId] = nil, nil, nil
end)

FN_VOICE_PROBE = function()
    local name, pair, hush, channel = V.Name, Pair.saltychat, Hush.saltychat, Channel['pma-voice']
    local seen, got = {}, {}
    local function restore()
        V.Name, Pair.saltychat, Hush.saltychat, Channel['pma-voice'] = name, pair, hush, channel
    end

    local ok, err = pcall(function()
        V.Name = function() return 'saltychat' end
        Pair.saltychat = function(a, b, on) seen[#seen + 1] = ('%d%s%d'):format(a, on and '+' or '-', b) end
        V.SetCall(-1, 77)
        V.SetCall(-2, 77)
        V.SetCall(-1, nil)
        V.SetCall(-2, nil)
        assert(table.concat(seen, ' ') == '-2+-1 -1+-2 -1--2 -2--1', 'pairs ' .. table.concat(seen, ' '))

        Pair.saltychat = function() end
        Hush.saltychat = function(s, m, on) got[('%d%s%d'):format(s, on and 'x' or 'o', m)] = true end
        V.SetCall(-1, 77)
        V.SetCall(-2, 77)
        assert(V.MuteCall(-1, true) and V.CallMuted(-1) and got['-1x-2'], 'mute')
        V.SetCall(-3, 77)
        assert(got['-1x-3'], 'late joiner hears the mute')
        V.MuteCall(-1, false)
        assert(got['-1o-2'] and got['-1o-3'] and not V.CallMuted(-1), 'unmute')
        V.MuteCall(-2, true)
        V.SetCall(-2, nil)
        assert(not V.CallMuted(-2) and got['-2o-1'] and got['-2o-3'], 'leaving clears the mute')
        V.SetCall(-1, nil)
        V.SetCall(-3, nil)
        assert(not V.MuteCall(-1, true), 'mute outside a call')

        V.Name = function() return 'pma-voice' end
        Channel['pma-voice'] = function() end
        V.SetCall(-4, 78)
        V.SetCall(-5, 78)
        V.MuteCall(-4, true)
        local heard = told[-5]
        V.SetCall(-4, nil)
        local after = told[-5]
        V.SetCall(-5, nil)
        assert(heard == '-4' and after == nil and told[-4] == nil, 'client mute list')
    end)
    restore()

    return ok, err
end
