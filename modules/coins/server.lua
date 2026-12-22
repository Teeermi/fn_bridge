FN_COINS = {}

local C = FN_COINS
local Shop = 'fn_itemshop'

FN_KNOWN[Shop] = 'coins'

local function Amount(value)
    local n = math.tointeger(tonumber(value))
    return n and n > 0 and n <= 1e9 and n or nil
end

local function Online(playerId)
    playerId = tonumber(playerId)
    return playerId and playerId > 0 and GetPlayerName(playerId) and playerId or nil
end

local function Top()
    local list = FN_BRIDGE.ProvidersOf('coins')
    for i = #list, 1, -1 do
        if type(list[i].value) == 'table' then return list[i] end
    end
end

local function Builtin()
    return GetResourceState(Shop) == 'started'
end

local function Wallet(playerId)
    local ok, wallet = pcall(function() return exports[Shop]:phoneWallet(playerId) end)
    return ok and type(wallet) == 'string' and wallet ~= '' and wallet or nil
end

local function Call(fn, ...)
    if not FN_BRIDGE.Callable(fn) then return nil end
    local ok, a, b = pcall(fn, ...)
    if ok then return a, b end
end

C.Name = function()
    local top = Top()
    if top then return top.resource end

    return Builtin() and Shop or false
end

C.Provide = function(impl)
    return FN_BRIDGE.Provide('coins', impl)
end

C.Get = function(playerId)
    playerId = Online(playerId)
    if not playerId then return nil end

    local top = Top()
    if top then return tonumber((Call(top.value.Get, playerId))) end
    if not Builtin() then return nil end

    local wallet = Wallet(playerId)
    if not wallet then return nil end
    local ok, balance = pcall(function() return exports[Shop]:getBalance(wallet) end)

    return ok and tonumber(balance) or nil
end

C.Remove = function(playerId, amount, reason)
    playerId, amount = Online(playerId), Amount(amount)
    if not playerId or not amount then return false, 'invalid' end
    reason = type(reason) == 'string' and reason:sub(1, 120) or GetInvokingResource() or 'fn_bridge'

    local top = Top()
    if top then
        if not FN_BRIDGE.Callable(top.value.Remove) then return false, 'none' end
        if Call(top.value.Remove, playerId, amount, reason) == true then return true end
        return false, 'funds'
    end
    if not Builtin() then return false, 'none' end

    local wallet = Wallet(playerId)
    if not wallet then return false, 'funds' end
    local ok, done = pcall(function() return exports[Shop]:removeCoins(wallet, amount, reason) end)
    if ok and done == true then return true end

    return false, 'funds'
end

C.Add = function(playerId, amount, reason)
    playerId, amount = Online(playerId), Amount(amount)
    if not playerId or not amount then return false end
    reason = type(reason) == 'string' and reason:sub(1, 120) or GetInvokingResource() or 'fn_bridge'

    local top = Top()
    if top then return Call(top.value.Add, playerId, amount, reason) == true end
    if not Builtin() then return false end

    local wallet = Wallet(playerId)
    if not wallet then return false end
    local ok, done = pcall(function() return exports[Shop]:addCoins(wallet, amount, reason) end)

    return ok and done == true
end

local function Owner(player)
    if type(player) == 'string' then return #player <= 128 and player or nil end
    player = Online(player)
    return player and Wallet(player) or nil
end

C.RankPerk = function(player, perk)
    if type(perk) ~= 'string' then return nil end

    local top = Top()
    if top then return Call(top.value.RankPerk, player, perk) end
    if not Builtin() then return nil end

    local owner = Owner(player)
    if not owner then return nil end
    local ok, value = pcall(function() return exports[Shop]:getRankPerk(owner, perk) end)
    if ok then return value end
end

C.JobPay = function(playerId, amount)
    playerId, amount = Online(playerId), Amount(amount)
    if not playerId or not amount then return 0 end
    local pct = tonumber(C.RankPerk(playerId, 'jobPay'))
    if not pct or pct ~= pct or pct <= 0 then return 0 end
    return math.floor(amount * math.min(pct, 100) / 100)
end

C.Rank = function(player)
    local rank
    local top = Top()
    if top then
        rank = Call(top.value.Rank, player)
    elseif Builtin() then
        local owner = Owner(player)
        if not owner then return nil end
        local ok, value = pcall(function() return exports[Shop]:getRank(owner) end)
        rank = ok and value or nil
    end
    if type(rank) ~= 'table' or type(rank.key) ~= 'string' or rank.key == '' then return nil end

    return { key = rank.key, label = type(rank.label) == 'string' and rank.label ~= '' and rank.label or rank.key }
end

C.HasSubscription = function(player, sku)
    if type(sku) ~= 'string' or sku == '' or #sku > 64 then return false end

    local top = Top()
    if top then return Call(top.value.HasSubscription, player, sku) == true end
    if not Builtin() then return false end

    local owner = Owner(player)
    if not owner then return false end
    local ok, has = pcall(function() return exports[Shop]:hasSubscription(owner, sku) end)

    return ok and has == true
end

local function IsSku(item)
    return type(item) == 'string' and #item <= 40 and item:match('^[%w_%-%.]+$') ~= nil
end

C.Price = function(item, step)
    if Amount(item) then return Amount(item) end
    if not IsSku(item) then return nil end

    local top = Top()
    if top then return Amount((Call(top.value.Price, item, step))) end
    if not Builtin() then return nil end
    local ok, price = pcall(function() return exports[Shop]:getSkuPrice(item, step) end)

    return ok and Amount(price) or nil
end

C.Charge = function(playerId, item, ref, step)
    playerId = Online(playerId)
    if not playerId or type(ref) ~= 'string' or #ref > 64 or not ref:match('^[%w_%-%.:]+$') then return false, 'invalid' end
    local price = C.Price(item, step)
    if not price then return false, 'none' end

    if IsSku(item) and not Amount(item) and not Top() then
        local ok, done, result = pcall(function() return exports[Shop]:chargeSku(playerId, item, { step = step, ref = ref }) end)
        if not ok then return false, 'error' end
        if done == true then return true, tonumber(result and result.price) or price end
        return false, result == 'insufficient' and 'funds' or tostring(result or 'error')
    end

    local done, why = C.Remove(playerId, price, ref)
    if done then return true, price end
    return false, why
end

C.Refund = function(playerId, item, ref, paid)
    if IsSku(item) and not Amount(item) and not Top() then
        if not Builtin() then return false end
        local ok, done = pcall(function() return exports[Shop]:refundSku(item, ref) end)
        return ok and done == true
    end

    return C.Add(playerId, paid, 'refund ' .. tostring(ref))
end

local function RankEvent(wallet, sku)
    if type(wallet) ~= 'string' or type(sku) ~= 'string' or sku:sub(1, 5) ~= 'rank_' then return end
    SetTimeout(500, function()
        for _, id in ipairs(GetPlayers()) do
            local playerId = tonumber(id)
            if Wallet(playerId) == wallet then
                TriggerEvent('fn_bridge:rankChanged', playerId)
            end
        end
    end)
end

AddEventHandler('cs:sub:started', RankEvent)
AddEventHandler('cs:sub:expired', RankEvent)
