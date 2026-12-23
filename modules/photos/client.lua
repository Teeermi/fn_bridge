local version, sets = nil, {}

local function state()
    local now = GlobalState.fn_photos
    if now and now.n ~= version then version, sets = now.n, {} end
    return now
end

local function names(group)
    local into = sets
    if into[group] then return into[group] end
    local ok, list = pcall(lib.callback.await, 'fn_bridge:photos', false, group)
    if not ok or type(list) ~= 'string' then return {} end
    local set = {}
    for name in list:gmatch('%S+') do set[name] = true end
    into[group] = set
    return set
end

FN_PHOTOS.Bind(state, names)
for _, key in ipairs({ 'Save', 'Missing', 'Kept' }) do FN_PHOTOS[key] = FN_BRIDGE.UnsupportedFunction('PHOTOS', key, 'server side only') end
