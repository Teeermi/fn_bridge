FN_PHOTOS = {}

local P = FN_PHOTOS
local DOCS = 'https://docs.fivem.net/vehicles/%s.webp'
local KINDS = { vehicles = true, weapons = true, skins = true, clothes = true }
local PARTS = {
    component = { [1] = 'berd', [3] = 'uppr', [4] = 'lowr', [5] = 'hand', [6] = 'feet', [7] = 'teef', [8] = 'accs', [9] = 'task', [10] = 'decl', [11] = 'jbib' },
    prop = { [0] = 'p_head', [1] = 'p_eyes', [2] = 'p_ears', [6] = 'p_lwrist', [7] = 'p_rwrist' },
}
local NAMES = {}
for _, parts in pairs(PARTS) do
    for _, name in pairs(parts) do NAMES[name] = true end
end

local function text(v) return type(v) == 'string' and #v <= 120 and v:lower() or '' end
local function flat(v) return text(v):match('^[%l%d_%-]+$') end

local function whole(v)
    v = type(v) == 'number' and math.tointeger(v)
    return v and v >= 0 and v < 100000 and v or nil
end

function P.Key(kind, key)
    if kind == 'clothes' then
        key = text(key)
        local part, number, texture = key:match('^[mf]/([%l_]+)/[%l%d_%-]+/(%d%d?%d?%d?%d?)_(%d%d?%d?)$')
        return NAMES[part] and not number:find('^0%d') and not texture:find('^0%d') and key or nil
    end
    if kind == 'vehicles' then
        local frame = tonumber(text(key):match('^[%l%d_%-]+/(%d%d)$'))
        if frame and frame < 24 then return text(key) end
    end
    return KINDS[kind] and flat(key) or nil
end

function P.Clothes(sex, slot, id, collection, number, texture)
    id, number, texture = whole(id), whole(number), whole(texture)
    local part = id and PARTS[slot] and PARTS[slot][id]
    if not part or not number or not texture or type(sex) ~= 'string' or type(collection) ~= 'string' then return end
    return P.Key('clothes', ('%s/%s/%s/%d_%d'):format(sex, part, collection == '' and 'base' or collection, number, texture))
end

-- Each side brings its own state() and names(group), the rest is the same on both.
function P.Bind(state, names)
    P.Bind = nil

    local function split(kind, key)
        if kind == 'clothes' then return ('clothes/' .. key):match('^(clothes/[mf]/[%l_]+)/(.+)$') end
        return kind, (key:gsub('/%d%d$', '/'))
    end

    function P.Template(kind)
        local at = KINDS[kind] and state()
        return at and ('%s/%s/{key}.webp?v=%d'):format(at.base, kind, at.v) or nil
    end

    function P.Url(kind, key)
        key = P.Key(kind, key)
        local at = key and state()
        if not at then return end
        local group, name = split(kind, key)
        if at.any or names(group)[name] then return (P.Template(kind):gsub('{key}', key)) end
    end

    function P.Vehicle(model)
        model = flat(model)
        return model and (P.Url('vehicles', model) or DOCS:format(model)) or nil
    end

    function P.Frames(model)
        model = flat(model)
        return model and state() and names('vehicles')[model .. '/'] and 24 or 0
    end

    function P.List(kind, part)
        local group = kind
        if kind == 'clothes' then
            local sex, name = text(part):match('^([mf])/([%l_]+)$')
            group = NAMES[name] and ('clothes/%s/%s'):format(sex, name)
        end
        if not KINDS[kind] or not group or not state() then return end
        local list
        for name in pairs(names(group)) do
            if name:sub(-1) ~= '/' then
                list = list or {}
                list[name] = true
            end
        end
        return list
    end

    return split
end
