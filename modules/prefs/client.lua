FN_PREFS = {}

local KVP = 'fn_bridge:prefs'
local KEYS = { lang = 'string', clock = 'string', units = 'string', streamer = 'boolean', motion = 'boolean', cb = 'boolean' }

local data = {}
do
    local ok, saved = pcall(json.decode, GetResourceKvpString(KVP) or '')
    for k, v in pairs(ok and type(saved) == 'table' and saved or {}) do
        if KEYS[k] and type(v) == KEYS[k] then data[k] = v end
    end
end

FN_PREFS.Keys = function()
    local out = {}
    for k in pairs(KEYS) do out[#out + 1] = k end
    table.sort(out)
    return out
end

FN_PREFS.Get = function(key)
    return data[key]
end

FN_PREFS.All = function()
    local out = {}
    for k, v in pairs(data) do out[k] = v end
    return out
end

FN_PREFS.Set = function(key, value)
    if not KEYS[key] then return false end
    if value ~= nil and (type(value) ~= KEYS[key] or (type(value) == 'string' and #value > 16)) then return false end
    if data[key] == value then return true end
    data[key] = value
    SetResourceKvp(KVP, json.encode(data))
    TriggerEvent('fn_bridge:prefs', key, value)
    return true
end

-- Per character values of the calling script, on the player's PC under <resource>:<charId>:<key>.
local function CharKvp(key)
    if type(key) ~= 'string' or not key:match('^[%w_%.%-]+$') or #key > 64 then return nil end
    local charId = FN_FRAMEWORK and FN_FRAMEWORK.GetCharId and FN_FRAMEWORK.GetCharId()
    if charId == nil or charId == '' then return nil end

    return ('%s:%s:%s'):format(GetInvokingResource() or GetCurrentResourceName(), tostring(charId), key)
end

FN_PREFS.GetChar = function(key, default)
    local kvp = CharKvp(key)
    local raw = kvp and GetResourceKvpString(kvp)
    if not raw then return default end
    local ok, value = pcall(json.decode, raw)
    if not ok or type(value) ~= 'table' or value.v == nil then return default end

    return value.v
end

FN_PREFS.SetChar = function(key, value)
    local kvp = CharKvp(key)
    if not kvp then return false end
    if value == nil then
        DeleteResourceKvp(kvp)
        return true
    end

    local ok, raw = pcall(json.encode, { v = value })
    if not ok or #raw > 4096 then return false end
    SetResourceKvp(kvp, raw)

    return true
end

local lastChar
AddStateBagChangeHandler('fn_charId', ('player:%d'):format(GetPlayerServerId(PlayerId())), function(_, _, charId)
    if charId == nil or charId == lastChar then return end
    lastChar = charId
    SetTimeout(0, function() TriggerEvent('fn_bridge:charPrefs', charId) end)
end)
