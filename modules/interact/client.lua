FN_INTERACT = {}

local CuffBags = { 'isHandcuffed', 'IsHandcuffed', 'handcuffed', 'cuffed', 'isCuffed', 'IsCuffed' }

FN_INTERACT.IsCuffed = function()
    local hook = FN_BRIDGE.Setting('interact')
    if type(hook) == 'table' and FN_BRIDGE.Callable(hook.isCuffed) then
        local ok, value = pcall(hook.isCuffed)
        if ok and value ~= nil then return value == true end
    end

    local data = FN_FRAMEWORK and FN_FRAMEWORK.GetPlayerData and FN_FRAMEWORK.GetPlayerData()
    if type(data) == 'table' and type(data.metadata) == 'table' and data.metadata.ishandcuffed == true then return true end

    local state = LocalPlayer.state
    for _, key in ipairs(CuffBags) do
        if state[key] == true then return true end
    end

    return IsPedCuffed(PlayerPedId())
end

local last, pending = false, false

local function CuffCheck()
    pending = false
    local cuffed = FN_INTERACT.IsCuffed() == true
    if cuffed == last then return end
    last = cuffed
    TriggerEvent('fn_bridge:cuffChanged', cuffed)
    TriggerServerEvent('fn_bridge:cuffCheck')
end

local function Later()
    if pending then return end
    pending = true
    SetTimeout(250, CuffCheck)
end

for _, name in ipairs({ 'QBCore:Player:SetPlayerData', 'qbx_core:client:onSetMetaData', 'esx_policejob:handcuff', 'esx_policejob:unrestrain' }) do
    RegisterNetEvent(name, Later)
end

local bag = ('player:%s'):format(GetPlayerServerId(PlayerId()))
for _, key in ipairs(CuffBags) do AddStateBagChangeHandler(key, bag, Later) end
Later()
