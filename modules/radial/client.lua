FN_RADIAL = {}

local Items = {}
local Menus = { 'fn_hud', 'qb-radialmenu', 'ox_lib' }

local function Menu()
    for _, name in ipairs(Menus) do
        if GetResourceState(name) == 'started' then return name end
    end
end

local function Show(key, entry)
    local menu = Menu()
    entry.menu = menu
    if menu == 'qb-radialmenu' then
        return pcall(function()
            exports['qb-radialmenu']:AddOption({ id = key, title = entry.label, icon = entry.icon, type = 'client', event = 'fn_bridge:radialSelect', shouldClose = true }, key)
        end)
    end
    if not menu then return false end

    return pcall(function()
        exports[menu]:addRadialItem({ id = key, label = entry.label, icon = entry.icon, onSelect = function() FN_HELPER.SafeCall(entry.onSelect) end })
    end)
end

local function Hide(key, entry)
    if entry.menu == 'qb-radialmenu' then return pcall(function() exports['qb-radialmenu']:RemoveOption(key) end) end
    if entry.menu then return pcall(function() exports[entry.menu]:removeRadialItem(key) end) end
end

FN_RADIAL.Add = function(item)
    if type(item) ~= 'table' or type(item.id) ~= 'string' or not item.id:match('^[%w_%.%-]+$') or #item.id > 64 then return false end
    if type(item.label) ~= 'string' or item.label == '' or not FN_BRIDGE.Callable(item.onSelect) then return false end

    local resource = GetInvokingResource() or GetCurrentResourceName()
    local key = resource .. ':' .. item.id
    if Items[key] then Hide(key, Items[key]) end
    Items[key] = { resource = resource, label = item.label, icon = type(item.icon) == 'string' and item.icon or 'circle', onSelect = item.onSelect }

    return Show(key, Items[key])
end

FN_RADIAL.Remove = function(id)
    local key = (GetInvokingResource() or GetCurrentResourceName()) .. ':' .. tostring(id)
    local entry = Items[key]
    if not entry then return false end
    Items[key] = nil
    Hide(key, entry)

    return true
end

AddEventHandler('fn_bridge:radialSelect', function(data)
    local entry = type(data) == 'table' and Items[data.id]
    if entry then FN_HELPER.SafeCall(entry.onSelect) end
end)

AddEventHandler('onClientResourceStart', function(resource)
    for _, name in ipairs(Menus) do
        if name == resource then
            for key, entry in pairs(Items) do Hide(key, entry) Show(key, entry) end
            return
        end
    end
end)

AddEventHandler('onClientResourceStop', function(resource)
    for key, entry in pairs(Items) do
        if entry.resource == resource then
            Items[key] = nil
            Hide(key, entry)
        elseif entry.menu == resource then
            Show(key, entry)
        end
    end
end)
