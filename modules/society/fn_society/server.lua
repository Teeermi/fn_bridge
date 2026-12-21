-- Built-in accounts in the fn_society table, for servers without a society resource.
-- Used when nothing was detected (or Config.Society = 'fn_society') and the table exists.
local configured = FN_BRIDGE.societyName
if configured and configured ~= 'fn_society' then return end

local Fallback = FN_SOCIETY or {}
local ready = false
local GangPrefix = 'gang:'
local CheckTimeoutMs = 15000

local function Amount(value)
    return math.type(value) == 'integer' and value > 0 and value < 2 ^ 53 and value or nil
end

local function Account(name)
    return type(name) == 'string' and name ~= '' and #name <= 80 and name or nil
end

local function Get(name)
    if not Account(name) then return 0 end

    local ok, money = pcall(MySQL.scalar.await, 'SELECT `money` FROM `fn_society` WHERE `name` = ?', { name })

    return ok and tonumber(money) or 0
end

local function Add(name, amount)
    amount = Amount(amount)
    if not Account(name) or not amount then return false end

    local ok, affected = pcall(MySQL.update.await, 'INSERT INTO `fn_society` (`name`, `money`) VALUES (?, ?) ON DUPLICATE KEY UPDATE `money` = `money` + VALUES(`money`)', { name, amount })

    return ok and (tonumber(affected) or 0) > 0
end

-- One conditional UPDATE, so two withdrawals at once can never take the account below zero.
local function Remove(name, amount)
    amount = Amount(amount)
    if not Account(name) or not amount then return false end

    local ok, affected = pcall(MySQL.update.await, 'UPDATE `fn_society` SET `money` = `money` - ? WHERE `name` = ? AND `money` >= ?', { amount, name, amount })

    return ok and tonumber(affected) == 1
end

-- One UPDATE for both accounts, and for the caller's marker when it passes one, so a crash leaves all of it or none.
local function Move(from, to, amount, marker)
    if not Account(from) or not Account(to) or not Amount(amount) then return false end

    local join, set, where, args = '', '', '', { to }
    if marker then
        join = (' JOIN `%s` m ON m.`%s` = ?'):format(marker.table, marker.key)
        set = (', m.`%s` = ?'):format(marker.column)
        where = (' AND m.`%s` = ?'):format(marker.column)
        args[2] = marker.id
    end
    args[#args + 1] = amount
    args[#args + 1] = amount
    if marker then args[#args + 1] = marker.to end
    args[#args + 1] = from
    args[#args + 1] = amount
    if marker then args[#args + 1] = marker.from end

    local ok, affected = pcall(function()
        MySQL.update.await('INSERT IGNORE INTO `fn_society` (`name`, `money`) VALUES (?, 0)', { to })

        return MySQL.update.await('UPDATE `fn_society` a JOIN `fn_society` b ON b.`name` = ?' .. join
            .. ' SET a.`money` = a.`money` - ?, b.`money` = b.`money` + ?' .. set
            .. ' WHERE a.`name` = ? AND a.`name` <> b.`name` AND a.`money` >= ?' .. where, args)
    end)

    return ok and (tonumber(affected) or 0) > 0
end

-- GetBridge no longer waits for the table check, so a call that comes during it waits here instead.
local function Settle()
    while FN_BRIDGE.societyPending do Wait(50) end

    return ready
end

local function Pick(own, fallback)
    return function(...)
        if Settle() then return own(...) end
        if fallback then return fallback(...) end

        return own == Get and 0 or false
    end
end

FN_SOCIETY = {
    GetMoney = Pick(Get, Fallback.GetMoney),
    AddMoney = Pick(Add, Fallback.AddMoney),
    RemoveMoney = Pick(Remove, Fallback.RemoveMoney),
    Move = function(...)
        if Settle() then return Move(...) end
    end,
    Gang = {
        GetMoney = function(gang) return Settle() and Get(GangPrefix .. tostring(gang)) or 0 end,
        AddMoney = function(gang, amount) return Settle() and Add(GangPrefix .. tostring(gang), amount) end,
        RemoveMoney = function(gang, amount) return Settle() and Remove(GangPrefix .. tostring(gang), amount) end,
    },
}

FN_BRIDGE.societyPending = true

CreateThread(function()
    local found
    MySQL.ready(function()
        local ok, row = pcall(MySQL.scalar.await, "SELECT 1 FROM information_schema.TABLES WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'fn_society'")
        found = ok and row ~= nil
    end)

    local deadline = GetGameTimer() + CheckTimeoutMs
    while found == nil and GetGameTimer() < deadline do Wait(50) end

    ready = found == true
    FN_BRIDGE.societyName = ready and 'fn_society' or nil
    FN_BRIDGE.societyPending = nil
    -- Scripts hold a copy of FN_BRIDGE from GetBridge, so import.lua updates theirs from this event.
    TriggerEvent('fn_bridge/server/onSocietyReady', FN_BRIDGE.societyName)

    if ready then
        Config.DebugPrint('society adapter loaded: fn_society (server)')
    else
        print('^3Import sql/install.sql from fn_bridge and restart fn_bridge to turn on job and gang accounts, since this server has no society resource and no fn_society table.^7')
    end
end)
