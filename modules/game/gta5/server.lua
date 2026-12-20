local Warned = {}

local function Can(action, native)
    if _G[native] then return true end

    if not Warned[action] then
        Warned[action] = true
        print(('^3[fn_bridge] GAME.%s reads an undamaged vehicle in this game, %s is not available^0'):format(action, native))
    end

    return false
end

FN_BRIDGE.GameProviders.gta5 = {
    Map = function() return 'gta5' end,
    GetVehicleHealth = function(vehicle)
        if not vehicle or vehicle == 0 then return nil end
        if not Can('GetVehicleHealth', 'GetVehicleBodyHealth') or not Can('GetVehicleHealth', 'GetVehicleEngineHealth') then return 1000.0, 1000.0 end

        return GetVehicleBodyHealth(vehicle), GetVehicleEngineHealth(vehicle)
    end,
}
