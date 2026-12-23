FN_COMPANION = { actions = {}, on = false, kill = false, limits = { ip = 120, key = 600, char = 30, action = 10 } }

local C = FN_COMPANION
local self = GetCurrentResourceName()
local MAX_BODY, WINDOW = 8192, 60
local hits, busy = {}, {}

local function convar(name, def)
    return GetConvar('fn_bridge:' .. name, def)
end

local function started(res)
    return GetResourceState(res) == 'started'
end

local function call(res, name, ...)
    if not started(res) then return nil end
    local args = table.pack(...)
    local ok, v = pcall(function() return exports[res][name](exports[res], table.unpack(args, 1, args.n)) end)
    return ok and v or nil
end

function C.Int(x, lo, hi)
    if type(x) ~= 'number' or x ~= x or x % 1 ~= 0 then return nil end
    x = math.tointeger(x)
    if not x or x < lo or x > hi then return nil end
    return x
end

function C.Configure(on, secret)
    C.on, C.secret = false, nil
    if not on then return false end
    if type(secret) ~= 'string' or #secret < 32 then
        print('^3[fn_bridge] companion stays off: fn_bridge:companion_secret must have at least 32 characters^0')
        return false
    end
    C.on, C.secret = true, secret
    return true
end

function C.Load()
    C.kill = convar('companion_kill', 'false') == 'true'
    return C.Configure(convar('companion', 'false') == 'true', convar('companion_secret', ''))
end

function C.Hit(key, limit, now)
    now = now or os.time()
    local h = hits[key]
    if not h or h.reset <= now then
        h = { n = 0, reset = now + 60 }
        hits[key] = h
    end
    h.n = h.n + 1
    return h.n <= limit, h.n == limit + 1
end

local function suspicious(event, ip, data)
    if not C.Hit('log:' .. event .. ':' .. ip, 1) then return end
    data = data or {}
    data.ip = ip
    FN_LOG.Write(self, 'anticheat', 'companion.' .. event, nil, data)
end

local function discordId(v)
    if type(v) ~= 'string' or #v > 40 then return nil end
    local id = v:match('^discord:(%d+)$') or v:match('^(%d+)$')
    if id and #id >= 15 and #id <= 22 then return 'discord:' .. id end
end

local function online(cid)
    local ok, p = pcall(FN_FRAMEWORK.GetPlayerFromIdentifier, cid)
    local src = ok and p and tonumber(p.source)
    return src and GetPlayerName(src) and src or nil
end

function C.Owns(ch, discord)
    local src = online(ch.key)
    if src then return GetPlayerIdentifierByType(src, 'discord') == discord, src end
    if started('qbx_core') then
        local ok, hit = pcall(MySQL.scalar.await, 'SELECT 1 FROM `players` p JOIN `users` u ON u.`userId` = p.`userId` WHERE p.`citizenid` = ? AND u.`discord` = ? LIMIT 1', { ch.key, discord })
        if ok and hit then return true end
    end
    if started('fn_admin') and ch.owner then
        local ok, hit = pcall(MySQL.scalar.await, 'SELECT 1 FROM `fn_admin_ids` WHERE `kind` = ? AND `value` = ? AND `license` = ? LIMIT 1', { 'discord', discord, ch.owner })
        if ok and hit then return true end
    end
    return false
end

local function jobOf(ch, src)
    if started('qbx_core') then
        local p = src and call('qbx_core', 'GetPlayerByCitizenId', ch.key) or call('qbx_core', 'GetOfflinePlayer', ch.key)
        local j = p and p.PlayerData and p.PlayerData.job
        return j and { name = j.name, label = j.label, grade = j.grade and j.grade.name, boss = j.isboss == true }
    end
    local ok, p = pcall(FN_FRAMEWORK.GetPlayerFromIdentifier, ch.key)
    local j = ok and p and p.job
    return type(j) == 'table' and { name = j.name, label = j.label, grade = type(j.grade) == 'table' and j.grade.name or j.grade, boss = j.isboss == true or j.isBoss == true } or nil
end

local function balance(cid, kind)
    if started('qbx_core') then return tonumber(call('qbx_core', 'GetMoney', cid, kind)) or 0 end
    local ok, v = pcall(FN_BRIDGE.CHARACTERS.Balance, cid, kind)
    return ok and tonumber(v) or 0
end

local SECTIONS = {}

SECTIONS.accounts = function(ch)
    return { cash = balance(ch.key, 'cash'), bank = balance(ch.key, 'bank') }
end

SECTIONS.business = function(ch, src)
    if not started('fn_business') then return {} end
    local job = jobOf(ch, src)
    local firm = job and type(job.name) == 'string' and call('fn_business', 'GetFirm', job.name)
    if type(firm) ~= 'table' then return {} end
    return { { job = job.name, label = firm.label or job.label, grade = job.grade, boss = job.boss, balance = job.boss and tonumber(firm.balance) or nil } }
end

SECTIONS.market = function(_, _, data)
    if not started('fn_market') or type(data.items) ~= 'table' then return {} end
    local out = {}
    for i = 1, math.min(#data.items, 50) do
        local name = data.items[i]
        local price = type(name) == 'string' and #name <= 64 and tonumber(call('fn_market', 'GetPrice', name))
        if price then out[#out + 1] = { item = name, price = price, index = tonumber(call('fn_market', 'GetIndex', name)) } end
    end
    return out
end

SECTIONS.auctions = function(_, _, data)
    return call('fn_gov', 'GetAuctions', C.Int(data.page, 1, 1000) or 1) or {}
end

SECTIONS.org = function(ch)
    return call('fn_crime', 'GetCharOrg', ch.key) or {}
end

SECTIONS.loans = function(ch)
    return call('fn_repo', 'CompanionLoans', ch.key) or {}
end

function C.Catalog()
    local out = {}
    for id in pairs(C.actions) do out[#out + 1] = id end
    table.sort(out)
    return out
end

function C.Register(def, resource)
    local fn = FN_BRIDGE.Callable
    if type(def) ~= 'table' or type(def.id) ~= 'string' or #def.id > 64 or not def.id:match('^[%w_]+%.[%w_]+$')
        or not fn(def.args) or not fn(def.run) or (def.perm ~= nil and not fn(def.perm)) then
        return false
    end
    C.actions[def.id] = { id = def.id, args = def.args, run = def.run, perm = def.perm, resource = resource or self }
    return true
end

local function run(def, ch, src, data, rid)
    local okDb, n = pcall(MySQL.update.await, 'INSERT IGNORE INTO `fn_companion_actions` (`request_id`, `char_id`, `action`, `status`) VALUES (?, ?, ?, ?)', { rid, ch.key, def.id, 'pending' })
    if not okDb or n == nil then return 500, { code = 'db' } end
    if n < 1 then
        local row = MySQL.single.await('SELECT `char_id`, `status`, `result` FROM `fn_companion_actions` WHERE `request_id` = ?', { rid })
        if row and row.char_id == ch.key then return 409, { code = 'duplicate', status = row.status, result = row.result } end
        return 409, { code = 'duplicate' }
    end

    local ctx = { char = ch.key, charId = ch.charId, src = src, request = rid }
    local status, result, amount, code = 'failed', 'bad', nil, 400
    local okArgs, args = pcall(def.args, type(data.args) == 'table' and data.args or {}, ctx)
    if okArgs and args ~= nil then
        local okPerm, allowed = true, true
        if def.perm then okPerm, allowed = pcall(def.perm, ctx, args) end
        if not okPerm or not allowed then
            result, code = 'perm', 403
        else
            local okRun, done, res, amt = pcall(def.run, ctx, args)
            if not okRun then
                print(('^1[fn_bridge] companion action %s failed: %s^0'):format(def.id, tostring(done)))
                result, code = 'error', 500
            elseif done then
                status, result, amount, code = 'done', res or 'done', amt, 200
            else
                result, code = res or 'failed', res == 'busy' and 423 or 422
            end
        end
    end

    result = type(result) == 'string' and result:sub(1, 64) or nil
    amount = math.type(amount) == 'integer' and amount or nil
    pcall(MySQL.update.await, 'UPDATE `fn_companion_actions` SET `status` = ?, `result` = ?, `amount` = ? WHERE `request_id` = ?', { status, result, amount, rid })
    return code, { ok = status == 'done', code = result }
end

local function action(ch, src, data, ip)
    local rid = data.id
    if type(rid) ~= 'string' or #rid < 8 or #rid > 64 or not rid:match('^[%w%-_]+$') then return 400, { code = 'bad' } end
    local def = type(data.action) == 'string' and C.actions[data.action]
    if not def then return 404, { code = 'action' } end
    local ok, first = C.Hit('act:' .. ch.key, C.limits.action)
    if not ok then
        if first then suspicious('flood', ip, { scope = 'action', char = ch.key }) end
        return 429, { code = 'rate' }
    end
    if busy[ch.key] then return 429, { code = 'busy' } end
    busy[ch.key] = true
    local okRun, code, body = pcall(run, def, ch, src, data, rid)
    busy[ch.key] = nil
    if not okRun then return 500, { code = 'error' } end
    return code, body
end

local ROUTES = {
    ['/v1/state'] = true, ['/v1/accounts'] = 'accounts', ['/v1/business'] = 'business', ['/v1/market'] = 'market',
    ['/v1/auctions'] = 'auctions', ['/v1/org'] = 'org', ['/v1/loans'] = 'loans', ['/v1/actions'] = true, ['/v1/action'] = true,
}

function C.Handle(req)
    if not C.on then return 404, { code = 'off' } end
    if C.kill then return 503, { code = 'kill' } end

    local ip = type(req.ip) == 'string' and req.ip or '?'
    local okIp, first = C.Hit('ip:' .. ip, C.limits.ip)
    if not okIp then
        if first then suspicious('flood', ip, { scope = 'ip' }) end
        return 429, { code = 'rate' }
    end

    local path, body, method = req.path, req.body or '', req.method
    if method ~= 'POST' or not ROUTES[path] then return 404, { code = 'path' } end
    if type(body) ~= 'string' or #body > MAX_BODY then return 400, { code = 'bad' } end

    local h = req.headers or {}
    local ts = tonumber(FN_HTTP.Header(h, 'X-Fn-Timestamp'))
    local nonce = FN_HTTP.Header(h, 'X-Fn-Nonce')
    local sig = FN_HTTP.Header(h, 'X-Fn-Signature')
    if math.type(ts) ~= 'integer' or type(nonce) ~= 'string' or #nonce < 16 or #nonce > 64 or not nonce:match('^[%w%-_]+$') or type(sig) ~= 'string' then
        return 401, { code = 'sig' }
    end
    local text = ('%d\n%s\n%s\n%s\n%s'):format(ts, method, path, nonce, body)
    if not exports[self]:companionVerify(C.secret, text, sig) then
        suspicious('bad_signature', ip, { path = path })
        return 401, { code = 'sig' }
    end
    if math.abs(os.time() - ts) > WINDOW then return 401, { code = 'time' } end

    local okKey, firstKey = C.Hit('key', C.limits.key)
    if not okKey then
        if firstKey then suspicious('flood', ip, { scope = 'key' }) end
        return 429, { code = 'rate' }
    end

    local okDb, n = pcall(MySQL.update.await, 'INSERT IGNORE INTO `fn_bridge_nonces` (`nonce`) VALUES (?)', { nonce })
    if not okDb or n == nil then return 500, { code = 'db' } end
    if n < 1 then
        suspicious('replay', ip, { path = path })
        return 409, { code = 'replay' }
    end

    local okJson, data = pcall(json.decode, body)
    if not okJson or type(data) ~= 'table' then return 400, { code = 'bad' } end
    if path == '/v1/actions' then return 200, { actions = C.Catalog() } end

    local discord = discordId(data.discord)
    local ch = discord and type(data.char) == 'string' and #data.char <= 64 and FN_BRIDGE.CHARACTERS.Find(data.char)
    if not ch then return 403, { code = 'owner' } end
    local okChar, firstChar = C.Hit('char:' .. ch.key, C.limits.char)
    if not okChar then
        if firstChar then suspicious('flood', ip, { scope = 'char', char = ch.key }) end
        return 429, { code = 'rate' }
    end
    local owns, src = C.Owns(ch, discord)
    if not owns then return 403, { code = 'owner' } end
    src = src or online(ch.key)

    if path == '/v1/action' then return action(ch, src, data, ip) end
    local section = ROUTES[path]
    if section ~= true then
        local ok, v = pcall(SECTIONS[section], ch, src, data)
        return 200, { [section] = ok and v or {} }
    end
    local out = { online = src ~= nil }
    for name, fn in pairs(SECTIONS) do
        if (name ~= 'market' or data.items) and (name ~= 'auctions' or data.page) then
            local ok, v = pcall(fn, ch, src, data)
            out[name] = ok and v or {}
        end
    end
    return 200, out
end

local BANK = "COALESCE(CAST(JSON_EXTRACT(`money`, '$.bank') AS DECIMAL(20,0)), 0)"
local ADD_SQL = 'UPDATE `players` SET `money` = JSON_SET(`money`, \'$.bank\', ' .. BANK .. ' + ?) WHERE `citizenid` = ?'
local TAKE_SQL = 'UPDATE `players` SET `money` = JSON_SET(`money`, \'$.bank\', ' .. BANK .. ' - ?) WHERE `citizenid` = ? AND ' .. BANK .. ' >= ?'

-- qbx loads a character with a plain SELECT and writes a leaving one from a thread (`Save` in logout and playerDropped),
-- so an offline UPDATE next to either gets overwritten by the cached copy. citizenid -> last_logged_out being written.
C.saving = {}

local function unloading(p)
    local d = type(p) == 'table' and type(p.PlayerData) == 'table' and p.PlayerData
    if d and type(d.citizenid) == 'string' then C.saving[d.citizenid] = os.date('%Y-%m-%d %H:%M:%S', d.lastLoggedOut) end
end
C.Unloading = unloading

AddEventHandler('QBCore:Server:PlayerDropped', function(p)
    if GetInvokingResource() == 'qbx_core' then unloading(p) end
end)
AddEventHandler('QBCore:Server:OnPlayerUnload', function(src)
    if GetInvokingResource() == 'qbx_core' then unloading(call('qbx_core', 'GetPlayer', src)) end
end)
AddEventHandler('QBCore:Server:PlayerLoaded', function(p)
    if GetInvokingResource() == 'qbx_core' and type(p) == 'table' and p.PlayerData then C.saving[p.PlayerData.citizenid] = nil end
end)

-- A connected account with no loaded character is in multichar or mid-Login, about to read the row.
-- A fresh connection or a switch from another character needs the client and multichar first, seconds against one UPDATE.
function C.Joining(license)
    for _, s in ipairs(GetPlayers()) do
        if (GetPlayerIdentifierByType(s, 'license2') == license or GetPlayerIdentifierByType(s, 'license') == license)
            and not call('qbx_core', 'GetPlayer', tonumber(s)) then
            return true
        end
    end
    return false
end

-- 'online' (qbx cache), 'offline' (row is the truth) or 'busy' (a load or save is in flight: refuse).
function C.State(cid)
    if not started('qbx_core') then return 'online' end
    if call('qbx_core', 'GetPlayerByCitizenId', cid) then return C.saving[cid] and 'busy' or 'online' end
    local mark = C.saving[cid]
    local ok, row = pcall(MySQL.single.await, 'SELECT `license`, `last_logged_out` = ? AS `landed` FROM `players` WHERE `citizenid` = ?', { mark or '2000-01-01 00:00:00', cid })
    if not ok or not row then return 'busy' end
    if mark then
        if row.landed ~= 1 and row.landed ~= true then return 'busy' end
        C.saving[cid] = nil
    end
    return C.Joining(row.license) and 'busy' or 'offline'
end

-- ESX, QBCore and vRP: the leaving character is written right after these events, with no signal when the write lands.
-- shortcut: a fixed 3 s instead of that signal, a slower database needs a longer hold.
local SAVE_MS = 3000
local leaving = {}

local function left(cid)
    if type(cid) ~= 'string' then return end
    leaving[cid] = GetGameTimer() + SAVE_MS
    SetTimeout(SAVE_MS + 1000, function()
        if leaving[cid] and leaving[cid] <= GetGameTimer() then leaving[cid] = nil end
    end)
end
C.Left = left

if FN_BRIDGE.IsFramework('esx') then
    AddEventHandler('esx:playerDropped', function(src) left(FN_FRAMEWORK.GetIdentifier(src)) end)
elseif FN_BRIDGE.IsFramework('vrp') then
    AddEventHandler('vRP:playerLeave', function(userId) left(tostring(userId)) end)
elseif FN_BRIDGE.IsFramework('qb') then
    for _, event in ipairs({ 'QBCore:Server:PlayerDropped', 'QBCore:Server:OnPlayerUnload' }) do
        AddEventHandler(event, function(p)
            if type(p) == 'table' then left(p.PlayerData and p.PlayerData.citizenid) else left(FN_FRAMEWORK.GetIdentifier(p)) end
        end)
    end
end

local function tail(id)
    return type(id) == 'string' and id:match('[^:]+$') or nil
end

-- Same rule as C.Joining: a connected account without a character is about to read the row.
function C.Choosing(account)
    account = tail(account)
    for _, s in ipairs(account and GetPlayers() or {}) do
        if not FN_FRAMEWORK.GetIdentifier(tonumber(s)) then
            for _, id in ipairs(GetPlayerIdentifiers(s)) do
                if tail(id) == account then return true end
            end
        end
    end
    return false
end

-- Adding to the bank of a character who is not on the server, one UPDATE each. ox_core keeps the balance in the database only.
local CREDIT = {
    esx = function(cid, amount)
        if C.Choosing(cid) then return false, 'busy' end
        return MySQL.update.await("UPDATE `users` SET `accounts` = JSON_SET(`accounts`, '$.bank', CAST(JSON_EXTRACT(`accounts`, '$.bank') AS DECIMAL(20,0)) + ?) WHERE `identifier` = ? AND JSON_EXTRACT(`accounts`, '$.bank') IS NOT NULL", { amount, cid }) == 1
    end,
    qb = function(cid, amount)
        if C.Choosing(MySQL.scalar.await('SELECT `license` FROM `players` WHERE `citizenid` = ?', { cid })) then return false, 'busy' end
        return MySQL.update.await(ADD_SQL, { amount, cid }) == 1
    end,
    ox = function(cid, amount, reason)
        local account = exports.ox_core:GetCharacterAccount(tonumber(cid))
        local result = account and exports.ox_core:CallAccount(account.accountId, 'addBalance', { amount = amount, message = reason })
        return type(result) == 'table' and result.success == true
    end,
    vrp = function(cid, amount)
        return MySQL.update.await('UPDATE `vrp_user_moneys` SET `bank` = COALESCE(`bank`, 0) + ? WHERE `user_id` = ?', { amount, tonumber(cid) }) == 1
    end,
}

local function money(cid, amount, add, reason)
    reason = reason or 'companion'
    if started('qbx_core') then
        local state = C.State(cid)
        if state == 'busy' then return false, 'busy' end
        if state == 'offline' then
            local ok, n = pcall(MySQL.update.await, add and ADD_SQL or TAKE_SQL, add and { amount, cid } or { amount, cid, amount })
            if ok and n == 1 then return true end
            return false, (add or not ok) and 'failed' or 'funds'
        end
        local ok, r = pcall(function()
            if add then return exports.qbx_core:AddMoney(cid, 'bank', amount, reason) end
            if (tonumber(exports.qbx_core:GetMoney(cid, 'bank')) or 0) < amount then return 'funds' end
            return exports.qbx_core:RemoveMoney(cid, 'bank', amount, reason)
        end)
        if ok and r == true then return true end
        return false, ok and r == 'funds' and 'funds' or 'failed'
    end
    local ok, p = pcall(FN_FRAMEWORK.GetPlayerFromIdentifier, cid)
    local src = ok and type(p) == 'table' and tonumber(p.source)
    if leaving[cid] and leaving[cid] > GetGameTimer() or src and not GetPlayerName(src) then return false, 'busy' end
    if not src then
        local credit = add and CREDIT[FN_BRIDGE.frameworkName]
        if not credit then return false, 'offline' end
        local okC, done, why = pcall(credit, cid, amount, reason)
        return okC and done == true, (not okC or done ~= true) and (okC and why or 'failed') or nil
    end
    local F = FN_BRIDGE.FRAMEWORK
    if add then
        local okA, r = pcall(F.AddMoney, src, 'bank', amount, reason)
        if okA and r ~= false then return true end
        return false, 'failed'
    end
    local okM, have = pcall(F.GetMoney, src, 'bank')
    if not okM or (tonumber(have) or 0) < amount then return false, 'funds' end
    local okR, r = pcall(F.RemoveMoney, src, 'bank', amount, reason)
    if okR and r == true then return true end
    return false, 'failed'
end

C.Register({
    id = 'bank.transfer',
    args = function(a, ctx)
        local amount = C.Int(a.amount, 1, 1000000000)
        if not amount or type(a.to) ~= 'string' or #a.to > 64 then return nil end
        local to = FN_BRIDGE.CHARACTERS.Find(a.to)
        if not to or to.key == ctx.char then return nil end
        return { to = to, amount = amount }
    end,
    run = function(ctx, a)
        local limit = tonumber(convar('companion_transfer_daily', '50000')) or 50000
        local used = tonumber(MySQL.scalar.await("SELECT COALESCE(SUM(`amount`), 0) FROM `fn_companion_actions` WHERE `char_id` = ? AND `action` = 'bank.transfer' AND `status` = 'done' AND `created_at` > NOW() - INTERVAL 1 DAY", { ctx.char })) or 0
        if used + a.amount > limit then return false, 'limit' end
        if C.State(a.to.key) == 'busy' then return false, 'busy' end
        local took, why = money(ctx.char, a.amount, false)
        if not took then return false, why or 'funds' end
        local gave, whyTo = money(a.to.key, a.amount, true)
        if not gave then
            if not money(ctx.char, a.amount, true) then
                local okOwe, owed = pcall(C.Owe, ctx.char, a.amount, ctx.request)
                FN_LOG.Write(self, 'economy', 'companion.refund_failed', ctx.src, { char = ctx.char, to = a.to.key, amount = a.amount, request = ctx.request, owed = okOwe and owed == true })
            end
            return false, whyTo or 'failed'
        end
        FN_LOG.Write(self, 'economy', 'companion.transfer', ctx.src, { char = ctx.char, to = a.to.key, amount = a.amount, request = ctx.request, daily = used + a.amount })
        return true, 'done', a.amount
    end,
}, self)

C.Money = money

function C.Owe(cid, amount, rid)
    local id = MySQL.scalar.await('SELECT `id` FROM `fn_companion_actions` WHERE `request_id` = ?', { rid })
    if not id then return false end
    return MySQL.update.await("INSERT IGNORE INTO `fn_companion_actions` (`request_id`, `char_id`, `action`, `amount`, `status`) VALUES (?, ?, 'bank.refund', ?, 'pending')", { '~' .. id, cid, amount }) == 1
end

-- settle[id]: this runtime claimed the row; true = paid, false = not paid. The row leaves 'paying' only through it,
-- so a failed status write is finished next round and a refund is never paid twice.
local settle, unknown, cursor = {}, {}, 0

local function refund(r)
    if settle[r.id] == nil then
        if MySQL.update.await("UPDATE `fn_companion_actions` SET `status` = 'paying' WHERE `id` = ? AND `status` = 'pending'", { r.id }) ~= 1 then return end
        settle[r.id] = false
        local ok, paid = pcall(C.Money, r.char_id, math.tointeger(tonumber(r.amount)), true, 'companion refund')
        settle[r.id] = ok and paid == true
    end
    local paid = settle[r.id]
    MySQL.update.await("UPDATE `fn_companion_actions` SET `status` = ? WHERE `id` = ? AND `status` = 'paying'", { paid and 'done' or 'pending', r.id })
    settle[r.id] = nil
    if paid then FN_LOG.Write(self, 'economy', 'companion.refund', nil, { char = r.char_id, amount = tonumber(r.amount) }) end
end

-- Walks the ledger by id in pages of 50, so rows that keep failing cannot starve newer ones.
function C.Refunds()
    local rows = MySQL.query.await("SELECT `id`, `char_id`, `amount`, `status` FROM `fn_companion_actions` WHERE `request_id` LIKE '~%' AND `status` IN ('pending', 'paying') AND `id` > ? ORDER BY `id` LIMIT 50", { cursor }) or {}
    cursor = #rows == 50 and rows[#rows].id or 0
    for _, r in ipairs(rows) do
        if r.status == 'pending' or settle[r.id] ~= nil then
            local ok, err = pcall(refund, r)
            if not ok then print(('^3[fn_bridge] companion refund %s: %s^0'):format(r.id, tostring(err))) end
        elseif not unknown[r.id] then
            -- 'paying' from before a restart: the money may have landed, so a person checks it instead of a second payout.
            unknown[r.id] = true
            FN_LOG.Write(self, 'economy', 'companion.refund_unknown', nil, { id = tonumber(r.id), char = r.char_id, amount = tonumber(r.amount) })
        end
    end
end

-- FN_BRIDGE.CHARACTERS.Bank and the CharacterBank export: one money path for online and offline characters.
function FN_CHARACTERS.Bank(cid, delta, reason)
    if type(cid) ~= 'string' or #cid == 0 or #cid > 64 then return false, 'input' end
    local amount = C.Int(delta, -1000000000, 1000000000)
    if not amount or amount == 0 then return false, 'input' end
    reason = type(reason) == 'string' and reason:sub(1, 64) or GetInvokingResource() or self
    return money(cid, math.abs(amount), amount > 0, reason)
end
exports('CharacterBank', FN_CHARACTERS.Bank)

exports('CompanionAction', function(def)
    return C.Register(def, GetInvokingResource())
end)

AddEventHandler('onResourceStop', function(res)
    if res == self then return end
    for id, a in pairs(C.actions) do
        if a.resource == res then C.actions[id] = nil end
    end
end)

RegisterCommand('fnb_companion', function(source, args)
    local v = args[1]
    if v == 'off' then C.kill = true elseif v == 'on' then C.kill = false elseif v == 'reload' then C.Load() end
    local state = not C.on and 'disabled' or C.kill and 'killed (503)' or 'live'
    if source == 0 then print('fn_bridge companion: ' .. state) end
end, true)

local function reply(res, code, body)
    res.writeHead(code, { ['Content-Type'] = 'application/json' })
    res.send(json.encode(body))
end

SetHttpHandler(function(req, res)
    if FN_PHOTOS.Serve(req, res) then return end
    if not C.on then return reply(res, 404, { code = 'off' }) end
    local function go(body)
        CreateThread(function()
            local path = type(req.path) == 'string' and req.path:match('^[^?]*') or ''
            local okIp, ip = pcall(FN_HTTP.Origin, req.address, req.headers)
            local ok, code, out = pcall(C.Handle, { method = req.method, path = path, headers = req.headers, body = body, ip = okIp and ip or nil })
            if not ok then code, out = 500, { code = 'error' } end
            reply(res, code, out)
        end)
    end
    if req.method == 'POST' then req.setDataHandler(go) else go('') end
end)

CreateThread(function()
    while not FN_BRIDGE.IsReady() do Wait(250) end
    if C.Load() then print('^2[fn_bridge] companion bridge is on^0') end
    while true do
        Wait(300000)
        if C.on then
            local now = os.time()
            for k, h in pairs(hits) do
                if h.reset <= now then hits[k] = nil end
            end
            pcall(MySQL.update.await, 'DELETE FROM `fn_bridge_nonces` WHERE `created_at` < NOW() - INTERVAL 5 MINUTE LIMIT 5000')
            pcall(C.Refunds)
        end
    end
end)
