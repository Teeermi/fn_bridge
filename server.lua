local ReadyTimeoutMs = 30000
local isReady = false
local Finish

exports('GetBridge', function(shape)
    if not isReady and FN_FRAMEWORK and FN_HELPER then Finish() end
    if not isReady then return nil end

    return shape and FnBridgeShape and FnBridgeShape(FN_BRIDGE) or FN_BRIDGE
end)

exports('Provide', FN_BRIDGE.Provide)

local InventoryCalls = { AddItem = true, RemoveItem = true, GetItemCount = true, GetPlayerItems = true }

exports('InventoryCall', function(name, ...)
    if not isReady or not InventoryCalls[name] or not FN_BRIDGE.inventoryName or not FN_BRIDGE.INVENTORY then return false end

    return true, FN_BRIDGE.INVENTORY[name](...)
end)

FN_BRIDGE.IsReady = function()
    return isReady
end

local function ReportMissingFramework()
    if not FN_BRIDGE.frameworkName then
        print('^1no supported framework detected^7 - checked '..table.concat(FN_BRIDGE.FrameworkResources(), ', ')..'. Start fn_bridge after your framework, or force one with setr fn_bridge:framework in server.cfg.')
        return
    end

    print('^1the '..FN_BRIDGE.frameworkName..' adapter never finished loading^7 - fn_bridge is running without a framework and every fivenuts script will fail to start.')
end

local function ReportForcedResources()
    for convar, value in pairs({ dispatch = Config.Dispatch, phone = Config.Phone, voice = Config.Voice, weather = Config.Weather }) do
        if value ~= 'auto' and value ~= 'none' and GetResourceState(value) == 'missing' then
            print(('^3setr fn_bridge:%s is "%s" but no resource has that name, so this part stays off. Use auto, none or the name of a resource.^7'):format(convar, value))
        end
    end
end

local function ItemCount(count)
    if count == nil then return 1 end

    count = tonumber(count)
    count = count and math.floor(count)

    return count and count >= 1 and count <= 1000000000 and count or nil
end

local function GuardInventory(inventory)
    FN_BRIDGE.Guarded(inventory, 'INVENTORY.AddItem', 'AddItem', function(adapter, playerId, itemName, count, ...)
        count = ItemCount(count)
        if not count then return false end

        return adapter(playerId, itemName, count, ...)
    end)

    FN_BRIDGE.Guarded(inventory, 'INVENTORY.RemoveItem', 'RemoveItem', function(adapter, playerId, itemName, count, metadata, ...)
        count = ItemCount(count)
        if not count then return false end

        local ok, have = pcall(inventory.GetItemCount, playerId, itemName, metadata)
        if ok and tonumber(have) and tonumber(have) < count then return false end

        return adapter(playerId, itemName, count, metadata, ...)
    end)
end

local function Resolve(namespace, target, contract, adapterName)
    if not target then return FN_BRIDGE.UnavailableNamespace(namespace, 'no '..namespace:lower()..' adapter loaded', contract) end

    local missing = FN_BRIDGE.FillContract(namespace, target, contract, adapterName)
    if #missing > 0 then
        Config.DebugPrint(('the %s %s adapter does not implement %s - calling one logs and returns false.'):format(adapterName, namespace:lower(), table.concat(missing, ', ')))
    end

    return target
end

local function FrameworkItemExists(itemName)
    local core = FN_FRAMEWORK and FN_FRAMEWORK.obj
    local shared = type(core) == 'table' and rawget(core, 'Shared')
    local items = type(core) == 'table' and (rawget(core, 'Items') or type(shared) == 'table' and shared.Items)

    if type(items) == 'table' and next(items) then return items[itemName] ~= nil end
    if FN_BRIDGE.IsFramework('esx') and FN_DB.HasTable('items') then return MySQL.scalar.await('SELECT 1 FROM items WHERE name = ? LIMIT 1', { itemName }) ~= nil end

    return true
end

local function InventoryDefaults(inventory)
    if not inventory then return nil end

    inventory.CanCarry = inventory.CanCarry or function() return true end
    inventory.ItemExists = inventory.ItemExists or FrameworkItemExists
    inventory.GetLoadout = inventory.GetLoadout or function() return {} end
    inventory.RemoveLoadout = inventory.RemoveLoadout or function() return false end

    return inventory
end

Finish = function()
    if isReady then return true end

    FN_BRIDGE.FRAMEWORK = Resolve('FRAMEWORK', FN_FRAMEWORK, FN_BRIDGE.FrameworkContract, FN_BRIDGE.frameworkName)
    FN_BRIDGE.FillContract('FRAMEWORK', FN_BRIDGE.FRAMEWORK, FN_BRIDGE.FrameworkOptional, FN_BRIDGE.frameworkName or 'standalone')
    FN_BRIDGE.INVENTORY = Resolve('INVENTORY', InventoryDefaults(FN_INVENTORY), FN_BRIDGE.InventoryContract.server, FN_BRIDGE.inventoryName or '_default')
    FN_BRIDGE.VEHICLES = Resolve('VEHICLES', FN_VEHICLES, FN_BRIDGE.VehiclesContract, FN_BRIDGE.frameworkName)
    FN_BRIDGE.NOTIFY = FN_NOTIFY
    FN_BRIDGE.TARGET = FN_BRIDGE.UnavailableNamespace('TARGET', 'client side only', FN_BRIDGE.TargetContract)
    FN_BRIDGE.HELPER = FN_HELPER
    FN_BRIDGE.LOG = FN_LOG
    FN_BRIDGE.PICKER = FN_BRIDGE.UnavailableNamespace('PICKER', 'client side only', FN_BRIDGE.PickerContract)
    FN_BRIDGE.PROGRESS = FN_BRIDGE.UnavailableNamespace('PROGRESS', 'client side only', { 'Name', 'Bar', 'Cancel', 'IsActive' })
    FN_BRIDGE.KEYS = FN_KEYS
    FN_BRIDGE.CHARACTERS = Resolve('CHARACTERS', FN_CHARACTERS, FN_BRIDGE.CharactersContract.server, FN_BRIDGE.frameworkName)
    FN_BRIDGE.DISPATCH = FN_DISPATCH
    FN_BRIDGE.PHONE = FN_PHONE
    FN_BRIDGE.MEDIA = FN_MEDIA
    FN_BRIDGE.HTTP = FN_HTTP
    FN_BRIDGE.DEATH = FN_DEATH
    FN_BRIDGE.HOUSING = FN_HOUSING
    FN_BRIDGE.VOICE = FN_VOICE
    for _, key in ipairs({ 'Get', 'SetRange', 'SetVolume', 'RadioEnabled', 'RadioTalk' }) do FN_VOICE[key] = FN_BRIDGE.UnsupportedFunction('VOICE', key, 'client side only') end
    FN_BRIDGE.WEATHER = FN_WEATHER
    FN_BRIDGE.JAIL = FN_JAIL
    FN_BRIDGE.BILLING = FN_BILLING
    FN_BRIDGE.COINS = FN_COINS
    FN_BRIDGE.CRIME = FN_CRIME
    FN_BRIDGE.GOV = FN_GOV
    FN_BRIDGE.COMPANION = FN_COMPANION
    FN_BRIDGE.DISCORD = FN_DISCORD
    FN_BRIDGE.STAFF = FN_STAFF
    FN_BRIDGE.DOORS = FN_DOORS
    FN_BRIDGE.APPEARANCE = FN_APPEARANCE
    FN_BRIDGE.PHOTOS = FN_PHOTOS
    FN_BRIDGE.INTERACT = FN_INTERACT
    FN_BRIDGE.PREFS = FN_BRIDGE.UnavailableNamespace('PREFS', 'client side only', { 'Keys', 'Get', 'All', 'Set', 'GetChar', 'SetChar' })
    FN_BRIDGE.RADIAL = FN_BRIDGE.UnavailableNamespace('RADIAL', 'client side only', { 'Add', 'Remove' })
    FN_BRIDGE.HUD = FN_BRIDGE.UnavailableNamespace('HUD', 'client side only', { 'SetStatus', 'ClearStatus' })
    FN_BRIDGE.EMOTE = FN_BRIDGE.UnavailableNamespace('EMOTE', 'client side only', { 'IsPlaying', 'Cancel' })
    FN_BRIDGE.GAME = FN_BRIDGE.UnavailableNamespace('GAME', 'client side only', FN_BRIDGE.GameContract.client)
    local serverGame = FN_BRIDGE.ResolveGame('server')
    for _, key in ipairs(FN_BRIDGE.GameContract.server) do FN_BRIDGE.GAME[key] = serverGame[key] end
    FN_BRIDGE.SOCIETY = Resolve('SOCIETY', FN_SOCIETY, FN_BRIDGE.SocietyContract, FN_BRIDGE.societyName or '_default')

    FN_FRAMEWORK.GetItemList = FN_FRAMEWORK.GetItemList or function() return {} end
    for _, namespace in ipairs({ 'FRAMEWORK', 'INVENTORY', 'VEHICLES', 'NOTIFY', 'HELPER', 'KEYS', 'CHARACTERS', 'DISPATCH', 'PHONE', 'MEDIA', 'HTTP', 'DEATH', 'HOUSING', 'SOCIETY', 'VOICE', 'WEATHER', 'JAIL', 'BILLING', 'COINS', 'CRIME', 'STAFF', 'DOORS', 'APPEARANCE', 'INTERACT', 'GAME', 'PHOTOS' }) do
        FN_BRIDGE.Overridable(namespace, FN_BRIDGE[namespace])
    end
    GuardInventory(FN_BRIDGE.INVENTORY)
    ReportForcedResources()
    FN_BRIDGE.Hookable(FN_BRIDGE.FRAMEWORK, 'GetName', 'name')
    FN_BRIDGE.Hookable(FN_BRIDGE.FRAMEWORK, 'GetJob', 'job')
    FN_BRIDGE.Guarded(FN_BRIDGE.FRAMEWORK, 'job', 'GetJob', function(adapter, ...)
        local job = adapter(...)
        if type(job) == 'table' then job.type = FN_BRIDGE.JobType(job.name, job.type) end
        return job
    end)
    FN_BRIDGE.Hookable(FN_BRIDGE.FRAMEWORK, 'GetPhoneNumber', 'phone')
    FN_BRIDGE.Hookable(FN_BRIDGE.FRAMEWORK, 'GetGang', 'gang')
    FN_BRIDGE.Hookable(FN_BRIDGE.FRAMEWORK, 'CheckJobDuty', 'duty')
    FN_BRIDGE.Hookable(FN_BRIDGE.FRAMEWORK, 'SetJobDuty', 'setDuty')

    isReady = true
    CreateThread(function()
        while FN_BRIDGE.societyPending do Wait(100) end
        FN_BRIDGE.PrintBanner({
            { 'framework', FN_BRIDGE.frameworkName, FN_BRIDGE.IsFramework('standalone') and 'fallback' or 'ok' },
            { 'inventory', FN_BRIDGE.inventoryName or 'framework inventory', FN_BRIDGE.inventoryName and 'ok' or 'fallback' },
            { 'notify', FN_BRIDGE.notifyName, 'ok' },
            { 'help text', FN_BRIDGE.helpTextName, 'ok' },
            { 'society', FN_BRIDGE.societyName or 'none detected', FN_BRIDGE.societyName and 'ok' or 'fallback' },
            { 'dispatch', FN_DISPATCH.Name() or 'none detected', FN_DISPATCH.Name() and 'ok' or 'fallback' },
            { 'phone', FN_PHONE.Name() or 'none detected', FN_PHONE.Name() and 'ok' or 'fallback' },
            { 'housing', #FN_HOUSING.Running() > 0 and table.concat(FN_HOUSING.Running(), ', ') or 'none detected', #FN_HOUSING.Running() > 0 and 'ok' or 'fallback' },
            { 'screenshots', FN_MEDIA.Capturer() or 'none detected', FN_MEDIA.Capturer() and 'ok' or 'fallback' },
            { 'vehicles', FN_VEHICLES.Available() and 'ok' or 'no garage table', FN_VEHICLES.Available() and 'ok' or 'fallback' },
            { 'jail', FN_JAIL.Name() or 'none detected', FN_JAIL.Name() and 'ok' or 'fallback' },
            { 'billing', FN_BILLING.Name() or 'none detected', FN_BILLING.Name() and 'ok' or 'fallback' },
            { 'coins', FN_COINS.Name() or 'none detected', FN_COINS.Name() and 'ok' or 'fallback' },
            { 'crime', FN_CRIME.Name() or 'none detected', FN_CRIME.Name() and 'ok' or 'fallback' },
            { 'group', FN_GROUP.Name() or 'none detected', FN_GROUP.Name() and 'ok' or 'fallback' },
            { 'gov', FN_GOV.Name() or 'none detected', FN_GOV.Name() and 'ok' or 'fallback' },
            { 'doors', FN_DOORS.Name() or 'none detected', FN_DOORS.Name() and 'ok' or 'fallback' },
            { 'clothing', FN_APPEARANCE.Name() or 'none detected', FN_APPEARANCE.Name() and 'ok' or 'fallback' },
            { 'radio', FN_VOICE.Name() or 'none detected', FN_VOICE.Name() and 'ok' or 'fallback' },
            { 'weather', FN_WEATHER.Name() or 'none detected', FN_WEATHER.Name() and 'ok' or 'fallback' },
            { 'game', FN_BRIDGE.gameName, 'ok' },
            { 'web', FN_HTTP.Tunnel() and 'tunnel only' or 'direct', 'ok' },
        })
    end)

    return true
end

local defineItems = FN_INVENTORY and FN_INVENTORY.DefineItems
FN_BRIDGE.OnLateInventory('onResourceStart', function(name)
    FN_INVENTORY.DefineItems = FN_INVENTORY.DefineItems or defineItems
    if FN_STASH then FN_STASH.Augment(FN_INVENTORY) end
    if isReady then FN_BRIDGE.INVENTORY = Resolve('INVENTORY', InventoryDefaults(FN_INVENTORY), FN_BRIDGE.InventoryContract.server, name) end
end)

local function FrameworkLoadedModule()
    local deadline = GetGameTimer() + ReadyTimeoutMs
    while (not FN_FRAMEWORK or not FN_HELPER) and GetGameTimer() < deadline do
        Wait(100)
    end

    if not FN_FRAMEWORK or not FN_HELPER then return ReportMissingFramework() end

    return Finish()
end

CreateThread(FrameworkLoadedModule)

local restarting = {}

exports('RestartSelf', function()
    local res = GetInvokingResource()
    if not res or res == GetCurrentResourceName() or restarting[res] or GetResourceState(res) ~= 'started' then return false end
    restarting[res] = true
    SetTimeout(500, function()
        StopResource(res)
        SetTimeout(500, function()
            restarting[res] = nil
            StartResource(res)
        end)
    end)
    return true
end)
