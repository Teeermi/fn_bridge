-- One way for fn_* scripts to DM a player on Discord. Today it goes through FiveBot (fivebot_bridge); without it, nothing happens.
FN_DISCORD = {}

local D = FN_DISCORD
local BOT = 'fivebot_bridge'
-- Kind and the shortest gap between two DMs of that kind to one character. FiveBot keeps its own limits on top.
-- 0 means every one is sent: a purchase, a sentence and a ban each matter on their own.
local KINDS = { loan_due = 86400, loan_overdue = 86400, business_idle = 259200, base_raid = 1800, base_upkeep = 86400, coins_added = 0, jail_sentence = 0, community_service = 0, community_service_end = 0, comeback = 86400, ban_temp = 0, ban_perm = 0 }
local last = {}

local function started(res)
    return GetResourceState(res) == 'started'
end

local function digits(v)
    local id = type(v) == 'string' and (v:match('^discord:(%d+)$') or v:match('^(%d+)$'))
    return id and #id >= 17 and #id <= 20 and id or nil
end

local function query(sql, args)
    local ok, v = pcall(MySQL.scalar.await, sql, args)
    return ok and v or nil
end

-- Returns the character key and the Discord user id, online or offline.
local function resolve(target)
    -- A player who was just dropped (a ban) has no server id left, so the caller passes 'discord:<id>'.
    local raw = type(target) == 'string' and target:match('^discord:%d+$') and digits(target)
    if raw then return 'discord:' .. raw, raw end
    if type(target) == 'number' then
        if math.type(target) ~= 'integer' or not GetPlayerName(target) then return nil end
        local ok, key = pcall(FN_FRAMEWORK.GetIdentifier, target)
        return ok and key or ('src:' .. target), digits(GetPlayerIdentifierByType(target, 'discord'))
    end
    local ch = type(target) == 'string' and FN_CHARACTERS.Find(target)
    if not ch then return nil end
    local ok, p = pcall(FN_FRAMEWORK.GetPlayerFromIdentifier, ch.key)
    local src = ok and p and tonumber(p.source)
    if src and GetPlayerName(src) then return ch.key, digits(GetPlayerIdentifierByType(src, 'discord')) end
    local id
    if started('qbx_core') then
        id = digits(query('SELECT u.`discord` FROM `players` p JOIN `users` u ON u.`userId` = p.`userId` WHERE p.`citizenid` = ? LIMIT 1', { ch.key }))
    end
    if not id and started('fn_admin') and ch.owner then
        id = digits(query('SELECT `value` FROM `fn_admin_ids` WHERE `kind` = ? AND `license` = ? LIMIT 1', { 'discord', ch.owner }))
    end
    return ch.key, id
end

-- target: server id, character id or 'discord:<id>'. Returns true, or false with input, nobot, nodiscord, limit or failed.
function D.Notify(target, kind, data)
    local window = type(kind) == 'string' and KINDS[kind]
    if not window or (data ~= nil and type(data) ~= 'table') then return false, 'input' end
    if not started(BOT) then return false, 'nobot' end
    local key, id = resolve(target)
    if not key then return false, 'input' end
    if not id then return false, 'nodiscord' end
    local slot, now = key .. ':' .. kind, os.time()
    if last[slot] and now - last[slot] < window then return false, 'limit' end
    data = data or {}
    local ok, sent = pcall(function()
        return exports[BOT]:sendDM(id, kind, { amount = data.amount, at = data.at, name = data.name })
    end)
    if not ok or sent ~= true then return false, 'failed' end
    last[slot] = now
    return true
end

exports('DiscordNotify', function(target, kind, data) return D.Notify(target, kind, data) end)
