local P = FN_PHOTOS
local RES = GetCurrentResourceName()
local HERE = '/' .. RES .. '/photos'
local NONE = {}
local groups, turns, packed, have = {}, {}, {}, {}
local state, elsewhere, telling

local split = P.Bind(function() return state end, function(group) return groups[group] or NONE end)

local function add(path)
    local kind, key = tostring(path):match('^(%l+)/(.+)$')
    key = P.Key(kind, key)
    if not key then return end
    have[path] = true
    local group, name = split(kind, key)
    local frame = key:match('^[^/]+/(%d%d)$')
    if frame then
        turns[name] = turns[name] or {}
        turns[name][frame] = true
        for i = 0, 23 do
            if not turns[name][('%02d'):format(i)] then return end
        end
    end
    groups[group] = groups[group] or {}
    groups[group][name] = true
    packed[group] = nil
end

local function publish()
    GlobalState.fn_photos = state and (state.any or next(groups)) and state or nil
end

local function https(url) return url:find('^https://[%w%.%-]+:?%d*[%w%._~/%-]*$') and url or nil end

local function address()
    local own = GetConvar('fn_bridge:photos', ''):gsub('/+$', '')
    if https(own) then return own, own:sub(-#HERE) ~= HERE end
    if own ~= '' then print('^3[fn_bridge] fn_bridge:photos needs an https address, it is ignored^0') end
    local host = GetConvar('web_baseUrl', ''):gsub('^https?://', ''):gsub('/+$', '')
    return host ~= '' and not host:find('^deprecated%-') and https('https://' .. host .. HERE) or nil
end

CreateThread(function()
    local disk = exports[RES]:PhotosScan() or { keys = {}, v = 0 }
    local base, other = address()
    local function open(keys, any)
        for _, path in ipairs(keys) do add(path) end
        state = base and { base = base, v = disk.v, n = 0, any = any } or nil
        publish()
    end
    if not other then
        if not base and #disk.keys > 0 then
            print(('^3[fn_bridge] %d photos are on the disk, but players cannot see them: set web_baseUrl or setr fn_bridge:photos to an https address^0'):format(#disk.keys))
        end
        return open(disk.keys)
    end
    PerformHttpRequest(base .. '/index.json', function(code, body)
        local ok, keys = pcall(json.decode, body)
        if code == 200 and ok and type(keys) == 'table' then
            elsewhere = true
            open(keys)
            for _, path in ipairs(disk.keys) do have[path] = true end
        else
            open(disk.keys, #disk.keys == 0 or nil)
        end
    end)
end)

lib.callback.register('fn_bridge:photos', function(_, group)
    local set = groups[group]
    if not set then return '' end
    if not packed[group] then
        local list = {}
        for name in pairs(set) do list[#list + 1] = name end
        packed[group] = table.concat(list, ' ')
    end
    return packed[group]
end)

function P.Missing(kind, keys)
    local out = {}
    for _, key in ipairs(type(keys) == 'table' and keys or {}) do
        key = P.Key(kind, key)
        if key and not have[kind .. '/' .. key] then out[#out + 1] = key end
    end
    return out
end

function P.Kept(part)
    local start, out = ('clothes/%s/'):format(tostring(part)), {}
    for path in pairs(have) do
        if path:sub(1, #start) == start then out[#out + 1] = path:sub(#start + 1) end
    end
    return table.concat(out, ' ')
end

function P.Save(kind, key, b64)
    key = P.Key(kind, key)
    if not key or type(b64) ~= 'string' then return false end
    local path = kind .. '/' .. key
    if exports[RES]:PhotosSave(path, b64) ~= true then return false end
    if have[path] and state then state.v = state.v + 1 end
    if elsewhere then have[path] = true else add(path) end
    if not telling then
        telling = true
        SetTimeout(10000, function()
            telling = false
            if state then state.n = state.n + 1 end
            publish()
        end)
    end
    return true
end

function P.Serve(req, res)
    local path = type(req.path) == 'string' and req.path:match('^/photos/([^?]*)')
    if not path then return false end
    local kind, key = path:match('^(%l+)/([%l%d_/%-]+)%.webp$')
    local body
    if (req.method == 'GET' or req.method == 'HEAD') and key and P.Key(kind, key) and have[kind .. '/' .. key] then
        body = LoadResourceFile(RES, 'photos/' .. kind .. '/' .. key .. '.webp')
    end
    res.writeHead(body and 200 or 404, {
        ['Content-Type'] = body and 'image/webp' or 'text/plain',
        ['Cache-Control'] = body and 'public, max-age=86400' or 'no-store',
        ['Access-Control-Allow-Origin'] = '*',
        ['X-Content-Type-Options'] = 'nosniff',
    })
    res.send(req.method ~= 'HEAD' and body or '')
    return true
end
