FN_CRIME = {}

local C = FN_CRIME
local Crime = 'fn_crime'

FN_KNOWN[Crime] = 'crime'

local function Top()
    local list = FN_BRIDGE.ProvidersOf('crime')
    for i = #list, 1, -1 do
        if type(list[i].value) == 'table' then return list[i] end
    end
end

local function Builtin()
    return GetResourceState(Crime) == 'started'
end

local function Call(fn, ...)
    if not FN_BRIDGE.Callable(fn) then return nil end
    local ok, value = pcall(fn, ...)
    if ok then return value end
end

local function OrgKey(org)
    if type(org) == 'string' then return org ~= '' and #org <= 64 and org or nil end
    org = math.tointeger(org)
    return org and org > 0 and org or nil
end

local function Short(org)
    if type(org) ~= 'table' or (type(org.name) ~= 'string' and type(org.name) ~= 'number') then return nil end
    local name = tostring(org.name)
    return {
        name = name,
        label = type(org.label) == 'string' and org.label ~= '' and org.label or name,
        tag = type(org.tag) == 'string' and org.tag or nil,
        color = type(org.color) == 'string' and org.color or nil,
    }
end

C.Name = function()
    local top = Top()
    if top then return top.resource end

    return Builtin() and Crime or false
end

C.Provide = function(impl)
    return FN_BRIDGE.Provide('crime', impl)
end

C.Heat = function(org, kind)
    org = OrgKey(org)
    if not org or type(kind) ~= 'string' or kind == '' or #kind > 32 then return false end

    local value
    local top = Top()
    if top then
        value = Call(top.value.Heat, org, kind)
    elseif Builtin() then
        value = Call(function() return exports[Crime]:HeatEvent(org, kind) end)
    else
        return false
    end

    if type(value) == 'number' and value == value then return value end

    return value == true
end

C.Orgs = function()
    local list
    local top = Top()
    if top then
        list = Call(top.value.Orgs)
    elseif Builtin() then
        list = Call(function() return exports[Crime]:GetOrgs() end)
    else
        return nil
    end
    if type(list) ~= 'table' then return nil end

    local out = {}
    for _, org in ipairs(list) do out[#out + 1] = Short(org) end

    return out
end

local function Ask(key, export, ...)
    local top = Top()
    if top then return Call(top.value[key], ...) end
    if not Builtin() then return nil end
    local args = table.pack(...)

    return Call(function() return exports[Crime][export](exports[Crime], table.unpack(args, 1, args.n)) end)
end

local function Text(value, max)
    return type(value) == 'string' and value ~= '' and #value <= max and value or nil
end

C.RealPlate = function(plate)
    plate = Text(plate, 16)
    if not plate then return nil end

    return Text(Ask('RealPlate', 'realPlate', plate), 16)
end

C.OrgOfPlate = function(plate)
    plate = Text(plate, 16)
    if not plate then return nil end

    return Text(Ask('OrgOfPlate', 'orgOfPlate', plate), 64)
end

C.RealDocument = function(doc)
    if type(doc) ~= 'table' then return nil end
    local real = Ask('RealDocument', 'realDocument', doc)

    return (type(real) == 'string' or math.type(real) == 'integer') and real or nil
end

C.IsFakeDoc = function(serial)
    serial = Text(serial, 64)

    return serial ~= nil and Ask('IsFakeDoc', 'isFakeDoc', serial) == true
end

C.Seize = function(org, what, caseId)
    org, what = OrgKey(org), Text(what, 32)
    if not org or not what then return false end
    if caseId ~= nil and type(caseId) ~= 'string' and math.type(caseId) ~= 'integer' then caseId = nil end

    return Ask('Seize', 'Seize', org, what, caseId) == true
end

C.UnlockTablet = function(serial, warrant)
    serial = Text(serial, 64)
    if not serial then return nil end
    if type(warrant) ~= 'string' and math.type(warrant) ~= 'integer' then warrant = nil end
    local data = Ask('UnlockTablet', 'UnlockTablet', serial, warrant)

    return type(data) == 'table' and data or nil
end
