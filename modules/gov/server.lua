FN_GOV = {}

local G = FN_GOV
local Gov = 'fn_gov'

FN_KNOWN[Gov] = 'gov'

local function Top()
    local list = FN_BRIDGE.ProvidersOf('gov')
    for i = #list, 1, -1 do
        if type(list[i].value) == 'table' then return list[i] end
    end
end

local function Builtin()
    return GetResourceState(Gov) == 'started'
end

local function Entry(kind, amount, data)
    amount = type(amount) == 'number' and amount == amount and math.tointeger(math.floor(amount + 0.5)) or nil
    if type(kind) ~= 'string' or kind == '' or #kind > 32 or not amount or amount < 1 or amount > 1e12 then return nil end
    data = type(data) == 'table' and data or {}

    return kind, amount, {
        ref = type(data.ref) == 'string' and data.ref:sub(1, 64) or nil,
        note = type(data.note) == 'string' and data.note:sub(1, 128) or nil,
        resource = GetInvokingResource(),
    }
end

local function Record(key, export, kind, amount, data)
    kind, amount, data = Entry(kind, amount, data)
    if not kind then return false, 'invalid' end

    local ok, id, why
    local top = Top()
    if top then
        if not FN_BRIDGE.Callable(top.value[key]) then return false, 'none' end
        ok, id, why = pcall(top.value[key], kind, amount, data)
    elseif Builtin() then
        ok, id, why = pcall(function() return exports[Gov][export](exports[Gov], kind, amount, data) end)
    else
        return false, 'none'
    end
    if not ok then return false, 'failed' end
    if id == nil or id == false then return false, type(why) == 'string' and why or 'failed' end

    return id
end

G.Name = function()
    local top = Top()
    if top then return top.resource end

    return Builtin() and Gov or false
end

G.Provide = function(impl)
    return FN_BRIDGE.Provide('gov', impl)
end

G.RecordIncome = function(kind, amount, data)
    return Record('RecordIncome', 'RecordIncome', kind, amount, data)
end

G.RecordExpense = function(kind, amount, data)
    return Record('RecordExpense', 'RecordExpense', kind, amount, data)
end
