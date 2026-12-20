if type(lib) ~= 'table' then return end

local ox = lib.callback
local RES = GetCurrentResourceName()
local EVENT = 'fn_bridge:cb:' .. RES
local MISS = '__fn_bridge_miss'
local am = FnBridgeAmericasM == true

local isServer = TriggerClientEvent ~= nil
if IsDuplicityVersion then isServer = IsDuplicityVersion() end

if isServer then
    local handlers, spent, homes = {}, {}, {}
    local born, first, capped, channel = GetGameTimer(), nil, false, false

    local function home(name, own)
        if RES ~= 'fn_bridge' then
            local ok, res = pcall(function() return exports.fn_bridge:CallbackHome(name, own) end)
            return ok and res or nil
        end
        if own then homes[name] = own end
        return homes[name]
    end
    if am and RES == 'fn_bridge' then exports('CallbackHome', home) end

    local function reply(src, ...)
        local ok, packed = pcall(msgpack.pack, { ... })
        if ok and #packed > 65536 and pcall(TriggerLatentClientEvent, EVENT, src, 524288, ...) then return end
        TriggerClientEvent(EVENT, src, ...)
    end

    AddEventHandler('playerDropped', function() spent[source] = nil end)

    local function charge(src, n)
        local now = GetGameTimer() // 1000
        local s = spent[src]
        if not s or s.t ~= now then
            s = { t = now, n = 0 }
            spent[src] = s
        end
        s.n = s.n + n
        return s
    end

    local function refuse(src, s, batch, from)
        if s.n > 400 then return end
        local ids = {}
        for i = from, math.min(#batch, from + 63) do
            local r = batch[i]
            if type(r) == 'table' and math.type(r[1]) == 'integer' then ids[#ids + 1] = r[1] end
        end
        if #ids > 0 then TriggerClientEvent(EVENT, src, -1, ids) end
    end

    RegisterNetEvent(EVENT, function(batch)
        local src = source
        if type(batch) ~= 'table' then return end
        local s = charge(src, #batch)
        if s.n > 120 then return refuse(src, s, batch, 1) end
        if #batch > 40 then refuse(src, s, batch, 41) end
        for i = 1, math.min(#batch, 40) do
            local r = batch[i]
            if type(r) == 'table' and math.type(r[1]) == 'integer' and type(r[2]) == 'string' then
                local args = type(r[3]) == 'table' and r[3] or {}
                Citizen.CreateThreadNow(function()
                    local fn = handlers[r[2]]
                    while not fn and GetGameTimer() < (first and first + 2000 or born + 30000) do
                        Wait(100)
                        fn = handlers[r[2]]
                    end
                    if not fn and am then return TriggerClientEvent(EVENT, src, r[1], MISS, home(r[2])) end
                    if not fn then return TriggerClientEvent(EVENT, src, r[1], MISS) end
                    local res = table.pack(xpcall(fn, debug.traceback, src, table.unpack(args, 1, math.min(math.tointeger(args.n) or #args, 32))))
                    if not res[1] then
                        print(('^1SCRIPT ERROR: %s^0'):format(res[2]))
                        return TriggerClientEvent(EVENT, src, r[1])
                    end
                    reply(src, r[1], table.unpack(res, 2, res.n))
                end)
            end
        end
    end)

    local function serve(src, name, ...)
        local fn = handlers[name]
        if not fn or charge(src, 1).n > 120 then return { n = 0 } end
        local res = table.pack(xpcall(fn, debug.traceback, src, ...))
        if not res[1] then
            print(('^1SCRIPT ERROR: %s^0'):format(res[2]))
            return { n = 0 }
        end
        return { n = res.n - 1, table.unpack(res, 2, res.n) }
    end

    lib.callback = setmetatable({
        await = ox.await,
        register = function(name, fn)
            handlers[name] = fn
            first = first or GetGameTimer()
            if am then
                channel = channel or pcall(ox.register, EVENT, serve)
                home(name, RES)
                if capped then return true end
            end
            local ok, res = pcall(ox.register, name, function(src, ...)
                if charge(src, 1).n <= 120 then return fn(src, ...) end
            end)
            if ok then return am or res end
            if not capped then
                capped = true
                if not am then print(('^3[fn_bridge] %s: %s, so callbacks from %s on are served to its own client only^0'):format(GetCurrentResourceName(), tostring(res):match('[^\n]*'), name)) end
            end
            return am or nil
        end,
    }, getmetatable(ox))
    return
end

local TIMEOUT = GetConvarInt('ox:callbackTimeout', 300000)
local BIG = 4096
local lane = 0
local seq, waiting, queue, queued, timers, foreign, homes = 0, {}, nil, 0, {}, {}, {}

local function far(name, cb, args)
    if not am then return ox(name, false, cb, table.unpack(args, 1, args.n)) end
    local function reply(ok, res)
        if not ok or type(res) ~= 'table' then return cb() end
        local n, out = math.tointeger(tonumber(res.n)) or 0, {}
        for i = 1, n do
            out[i] = res[i]
            if out[i] == nil then out[i] = res[tostring(i)] end
        end
        cb(table.unpack(out, 1, n))
    end
    if not homes[name] then return ox(name, false, cb, table.unpack(args, 1, args.n)) end
    if not pcall(ox.trigger, 'fn_bridge:cb:' .. homes[name], reply, name, table.unpack(args, 1, args.n)) then cb() end
end

local function flush()
    local q = queue
    queue, queued = nil, 0
    if q then TriggerServerEvent(EVENT, q) end
end

local function due(name, delay)
    if type(delay) ~= 'number' or delay <= 0 then return true end
    local now = GetGameTimer()
    if (timers[name] or 0) > now then return false end
    timers[name] = now + delay
    return true
end

local function send(name, cb, late, ...)
    seq = seq + 1
    local id = seq
    waiting[id] = { name = name, cb = cb, late = late, args = table.pack(...) }
    local call = { id, name, waiting[id].args }
    local ok, packed = pcall(msgpack.pack, call)
    local size = ok and #packed or 0
    if size > BIG then
        local now = GetGameTimer()
        local at = math.max(lane, now)
        if at - now > 15000 then
            local w = waiting[id]
            waiting[id] = nil
            return w.cb()
        end
        lane = at + size // 120
        SetTimeout(at - now, function() TriggerLatentServerEvent(EVENT, 153600, { call }) end)
    else
        if not queue then
            queue = {}
            SetTimeout(0, flush)
        end
        queue[#queue + 1] = call
        queued = queued + size
        if #queue >= 32 or queued > BIG then flush() end
    end
    SetTimeout(TIMEOUT, function()
        local w = waiting[id]
        waiting[id] = nil
        if w and w.late then w.late() end
    end)
end

RegisterNetEvent(EVENT, function(id, ...)
    if source == '' then return end
    if id == -1 then
        local ids = ...
        for _, dropped in ipairs(type(ids) == 'table' and ids or {}) do
            local w = waiting[dropped]
            waiting[dropped] = nil
            if w then w.cb() end
        end
        return
    end
    local w = waiting[id]
    if not w then return end
    waiting[id] = nil
    if ... == MISS then
        foreign[w.name] = GetGameTimer() + 30000
        homes[w.name] = select(2, ...)
        return far(w.name, w.cb, w.args)
    end
    w.cb(...)
end)

local function await(name, delay, ...)
    if not due(name, delay) then return end
    if not am and (foreign[name] or 0) > GetGameTimer() then return ox.await(name, false, ...) end
    local p = promise.new()
    send(name, function(...) p:resolve(table.pack(...)) end, function()
        p:reject(("callback event '%s' timed out"):format(name))
    end, ...)
    local r = Citizen.Await(p)
    return table.unpack(r, 1, r.n)
end

lib.callback = setmetatable({ await = await, register = ox.register }, {
    __call = function(_, name, delay, cb, ...)
        if not cb then return await(name, delay, ...) end
        if not due(name, delay) then return end
        if (foreign[name] or 0) > GetGameTimer() then return far(name, cb, table.pack(...)) end
        send(name, cb, nil, ...)
    end,
})
