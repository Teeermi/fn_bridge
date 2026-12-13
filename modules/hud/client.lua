FN_HUD = {}

local Items = {}
local HUD = 'fn_hud'

local function Push(key, entry)
    if GetResourceState(HUD) ~= 'started' then return false end
    local ok, done = pcall(function() return exports[HUD]:setStatus(key, entry.data) end)
    return ok and done == true
end

local function Pull(key)
    if GetResourceState(HUD) ~= 'started' then return end
    pcall(function() exports[HUD]:clearStatus(key) end)
end

FN_HUD.SetStatus = function(id, data)
    if type(id) ~= 'string' or not id:match('^[%w_%.%-]+$') or #id > 32 or type(data) ~= 'table' then return false end
    local resource = GetInvokingResource() or GetCurrentResourceName()
    local key = resource .. ':' .. id
    Items[key] = { resource = resource, data = { value = data.value, icon = data.icon, tone = data.tone, steps = data.steps } }

    return Push(key, Items[key])
end

FN_HUD.ClearStatus = function(id)
    local key = (GetInvokingResource() or GetCurrentResourceName()) .. ':' .. tostring(id)
    if not Items[key] then return false end
    Items[key] = nil
    Pull(key)

    return true
end

AddEventHandler('onClientResourceStart', function(resource)
    if resource ~= HUD then return end
    for key, entry in pairs(Items) do Push(key, entry) end
end)

AddEventHandler('onClientResourceStop', function(resource)
    for key, entry in pairs(Items) do
        if entry.resource == resource then
            Items[key] = nil
            Pull(key)
        end
    end
end)
