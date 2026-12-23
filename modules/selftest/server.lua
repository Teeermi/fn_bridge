local Probe = {
    license = 'license:fnbprobe0000000000000000000000000000',
    plate = 'OPB0001',
    plate2 = 'OPB0002',
    phone = '5550199',
    firstName = 'Fnbprobe',
    lastName = 'Selftest',
}

local Tally

local function Report(status, name, detail)
    Tally[status] = Tally[status] + 1
    local colour = status == 'pass' and '^2' or status == 'fail' and '^1' or '^3'
    print(('%s%s^7 %s%s'):format(colour, status:upper(), name, detail and (': ' .. tostring(detail)) or ''))
end

local function Check(name, fn)
    local ok, result, detail = pcall(fn)
    if not ok then return Report('fail', name, result) end
    if result == 'skip' then return Report('skip', name, detail) end

    Report(result and 'pass' or 'fail', name, not result and detail or nil)
end

local Characters = {
    esx = function(index)
        local identifier = ('char%d:%s'):format(index, Probe.license:match(':(.+)$'))
        FN_DB.InsertRow('users', { identifier = identifier, firstname = Probe.firstName, lastname = Probe.lastName .. index, phone_number = index == 1 and Probe.phone or nil, job = 'unemployed', job_grade = 0 })

        return identifier, function() MySQL.query.await('DELETE FROM users WHERE identifier = ?', { identifier }) end
    end,
    qb = function(index)
        local citizenId = ('OPBPROBE%d'):format(index)
        FN_DB.InsertRow('players', {
            citizenid = citizenId,
            license = Probe.license,
            name = 'fnbprobe',
            money = '{}',
            job = json.encode({ name = 'unemployed', grade = { level = 0, name = 'Freelancer' } }),
            gang = '{}',
            position = '{}',
            metadata = '{}',
            charinfo = json.encode({ firstname = Probe.firstName, lastname = Probe.lastName .. index, phone = index == 1 and Probe.phone or nil, birthdate = '2000-01-01', gender = 0 }),
        })

        return citizenId, function() MySQL.query.await('DELETE FROM players WHERE citizenid = ?', { citizenId }) end
    end,
    ox = function(index)
        FN_DB.InsertRow('users', { username = 'fnbprobe', license2 = Probe.license:gsub('^license:', 'license2:') })
        local userId = MySQL.scalar.await('SELECT userId FROM users WHERE username = ? LIMIT 1', { 'fnbprobe' })
        FN_DB.InsertRow('characters', { userId = userId, stateId = ('OPB%04d'):format(index), firstName = Probe.firstName, lastName = Probe.lastName .. index, gender = 'male', dateOfBirth = '2000-01-01', phoneNumber = index == 1 and Probe.phone or nil })
        local charId = MySQL.scalar.await('SELECT charId FROM characters WHERE stateId = ?', { ('OPB%04d'):format(index) })

        return tostring(charId), function()
            MySQL.query.await('DELETE FROM characters WHERE charId = ?', { charId })
            MySQL.query.await('DELETE FROM users WHERE username = ? AND NOT EXISTS (SELECT 1 FROM characters c WHERE c.userId = users.userId)', { 'fnbprobe' })
        end
    end,
    vrp = function(index)
        local userId = 990000 + index
        FN_DB.InsertRow('vrp_users', { id = userId })
        FN_DB.InsertRow('vrp_user_identities', { user_id = userId, registration = index == 1 and Probe.plate or ('OPBV%04d'):format(index), phone = index == 1 and Probe.phone or ('5559%03d'):format(index), firstname = Probe.firstName, name = Probe.lastName .. index, age = 30 })

        return tostring(userId), function()
            MySQL.query.await('DELETE FROM vrp_user_identities WHERE user_id = ?', { userId })
            MySQL.query.await('DELETE FROM vrp_users WHERE id = ?', { userId })
        end
    end,
}

Characters.qbx = Characters.qb

-- The bank of a probe row that never joined, read back from the database.
local BankRow = {
    esx = { "UPDATE users SET accounts = '{\"bank\":1000,\"money\":5}' WHERE identifier = ?", "SELECT JSON_EXTRACT(accounts, '$.bank') FROM users WHERE identifier = ?" },
    qb = { "UPDATE players SET money = '{\"bank\":1000,\"cash\":5}' WHERE citizenid = ?", "SELECT JSON_EXTRACT(money, '$.bank') FROM players WHERE citizenid = ?" },
    ox = { "INSERT INTO accounts (id, label, owner, type, isDefault, balance) VALUES (99000001, 'fnbprobe', ?, 'personal', 1, 1000)", 'SELECT balance FROM accounts WHERE owner = ? AND isDefault = 1', 'DELETE FROM accounts WHERE owner = ?' },
    vrp = { 'INSERT INTO vrp_user_moneys (user_id, bank) VALUES (?, 1000)', 'SELECT bank FROM vrp_user_moneys WHERE user_id = ?', 'DELETE FROM vrp_user_moneys WHERE user_id = ?' },
}
BankRow.qbx = BankRow.qb

local function OfflineBank(framework, one)
    local sql, C = BankRow[framework], FN_COMPANION
    local function bank() return tonumber(MySQL.scalar.await(sql[2], { one })) end
    MySQL.query.await(sql[1], { one })
    local ok, result, detail = pcall(function()
        local x = exports[GetCurrentResourceName()]
        local start = bank()
        local add, addWhy = x:CharacterBank(one, 7, 'selftest')
        local after = bank()
        local take, takeWhy = x:CharacterBank(one, -7, 'selftest')
        local rest = bank()
        local lost, lostWhy = x:CharacterBank('fnbprobe:none', 7, 'selftest')
        local wait, held = 'busy', after
        if framework ~= 'qbx' and framework ~= 'ox' then
            C.Left(one)
            wait = select(2, x:CharacterBank(one, 7, 'selftest'))
            held = bank()
        end
        local good = start == 1000 and add == true and after == 1007 and not lost and lostWhy ~= nil and wait == 'busy'
        if framework == 'qbx' then good = good and take == true and rest == 1000 else good = good and take == false and takeWhy == 'offline' and rest == 1007 and held == after end
        return good, ('start %s add %s/%s bank %s take %s/%s bank %s unknown %s/%s leaving %s'):format(start, tostring(add), tostring(addWhy), after, tostring(take), tostring(takeWhy), rest, tostring(lost), tostring(lostWhy), tostring(wait))
    end)
    if sql[3] then MySQL.query.await(sql[3], { one }) end
    if not ok then error(result, 0) end
    return result, detail
end

local function Tier19(framework, one)
    local FRAMEWORK, B = FN_BRIDGE.FRAMEWORK, FN_BRIDGE
    local managed = B.IsSupported('FRAMEWORK', 'CreateJob')

    Check('GetJobGrades sorted with salary', function()
        if framework == 'standalone' then return 'skip', 'standalone has no jobs' end

        for name in pairs(FRAMEWORK.GetJobs()) do
            local grades = FRAMEWORK.GetJobGrades(name)
            if #grades > 1 then
                for i = 2, #grades do
                    if grades[i].grade <= grades[i - 1].grade or type(grades[i].salary) ~= 'number' then return false, name end
                end
                return true
            end
        end

        return 'skip', 'no job with two grades'
    end)

    Check('GetJobOffline reads the probe', function()
        if not one or not B.IsSupported('FRAMEWORK', 'GetJobOffline') then return 'skip', 'not supported here' end
        if framework == 'vrp' then return 'skip', 'vRP keeps groups in user data' end

        local job = FRAMEWORK.GetJobOffline(one)

        return type(job) == 'table' and type(job.name) == 'string' and FRAMEWORK.GetJobOffline('fnb_nobody') == false, json.encode(job)
    end)

    Check('SetCharacter round trip', function()
        if not one or not B.IsSupported('FRAMEWORK', 'SetCharacter') then return 'skip', 'not supported here' end

        local before = FRAMEWORK.GetCharacter(one)
        if not before then return 'skip', 'no probe character' end

        local set = FRAMEWORK.SetCharacter(one, { dateOfBirth = '1999-09-09', sex = 'f', nationality = 'Probe' })
        local after = FRAMEWORK.GetCharacter(one) or {}
        local restored = FRAMEWORK.SetCharacter(one, { dateOfBirth = before.dateOfBirth or '2000-01-01', sex = before.sex or 'm', nationality = before.nationality or '' })
        local rejected = FRAMEWORK.SetCharacter(one, { sex = 'x' }) == false and FRAMEWORK.SetCharacter('fnb_nobody', { sex = 'm' }) == false

        return set and restored and rejected and after.dateOfBirth == '1999-09-09' and after.sex == 'f', ('set %s restored %s rejected %s dob %s sex %s'):format(tostring(set), tostring(restored), tostring(rejected), tostring(after.dateOfBirth), tostring(after.sex))
    end)

    Check('CreateJob, SetJobGrades, DeleteJob', function()
        if not managed then return 'skip', 'jobs cannot be created on ' .. framework end

        local name = 'fnbprobejob'
        FRAMEWORK.DeleteJob(name, { persist = false })
        local grades = { { grade = 0, name = 'rookie', label = 'Rookie', salary = 10 }, { grade = 1, name = 'chief', label = 'Chief', salary = 30, isBoss = true } }
        local created, how = FRAMEWORK.CreateJob(name, 'Fnb Probe', grades, { persist = false })
        if not created then return false, 'create ' .. tostring(how) end
        if how ~= 'live' then
            FRAMEWORK.DeleteJob(name, { persist = false })
            return 'skip', 'saved, the framework sees it after a restart'
        end

        local again = FRAMEWORK.CreateJob(name, 'Fnb Probe', grades, { persist = false })
        grades[3] = { grade = 2, name = 'boss2', label = 'Boss', salary = 50 }
        local set = FRAMEWORK.SetJobGrades(name, grades, { persist = false })
        local count = #FRAMEWORK.GetJobGrades(name)
        local deleted = FRAMEWORK.DeleteJob(name, { persist = false })

        return again == false and set and count == 3 and deleted and not FRAMEWORK.GetJobs()[name], ('again %s set %s count %d deleted %s'):format(tostring(again), tostring(set), count, tostring(deleted))
    end)

    Check('JobType reads framework type and the job lists', function()
        local a, b, c, d, e, f = B.JobType('USMS'), B.JobType('ambulance'), B.JobType('mystery', 'leo'), B.JobType('mystery', 'job'), B.JobType('Bennys'), B.JobType('mystery', 'mechanic')

        return a == 'leo' and b == 'ems' and c == 'leo' and d == nil and e == 'mechanic' and f == 'mechanic', ('%s %s %s %s %s %s'):format(tostring(a), tostring(b), tostring(c), tostring(d), tostring(e), tostring(f))
    end)

    Check('IsSupported follows the picked adapter', function()
        local jail = B.JAIL.Name()
        local release = jail == 'hook' or B.IsSupported('JAIL', 'Release') == (jail ~= false and jail ~= 'pickle_prisons')
        local noGangs = FRAMEWORK.Supports('gangs') or not B.IsSupported('FRAMEWORK', 'SetGang')

        return release and noGangs, ('jail %s release %s gangs %s'):format(tostring(jail), tostring(B.IsSupported('JAIL', 'Release')), tostring(B.IsSupported('FRAMEWORK', 'SetGang')))
    end)

    Check('gangs round trip', function()
        if not FRAMEWORK.Supports('gangs') or not B.IsSupported('FRAMEWORK', 'CreateGang') then return 'skip', 'no gangs on this setup' end
        if not one then return 'skip', 'no probe character' end

        local name = 'fnbprobegang'
        FRAMEWORK.DeleteGang(name, { persist = false })
        local created, how = FRAMEWORK.CreateGang(name, 'Fnb Gang', { { grade = 0, name = 'kid', label = 'Kid' }, { grade = 1, name = 'boss', label = 'Boss', isBoss = true } }, { persist = false })
        if not created then return false, 'create ' .. tostring(how) end
        if how ~= 'live' then
            FRAMEWORK.DeleteGang(name, { persist = false })
            return 'skip', 'saved, the framework sees it after a restart'
        end

        local set = FRAMEWORK.SetGang(one, name, 1)
        local listed = false
        for _, member in ipairs(FRAMEWORK.GetGangMembers(name)) do
            if member.identifier == one and member.grade == 1 then listed = true end
        end
        local removed = FRAMEWORK.RemoveGang(one, name)
        local deleted = FRAMEWORK.DeleteGang(name, { persist = false })

        return set and listed and removed and deleted, ('set %s listed %s removed %s deleted %s'):format(tostring(set), tostring(listed), tostring(removed), tostring(deleted))
    end)

    Check('multijob and insurance without a player', function()
        local multijob = FRAMEWORK.Supports('multijob')

        return #FRAMEWORK.GetPlayerJobs(65000) == 0 and FRAMEWORK.SetActiveJob(65000, 'police') == false and FRAMEWORK.GetInsurance('fnb_nobody') == false
            and multijob == (framework == 'qbx' or GetResourceState('ps-multijob') == 'started'), 'multijob ' .. tostring(multijob)
    end)

    Check('characterDeleted event', function()
        local got
        local handler = AddEventHandler('fn_bridge:characterDeleted', function(identifier) got = identifier end)
        FN_CHARACTERS.Deleted('fnbprobe_ck', nil)
        RemoveEventHandler(handler)

        return got == 'fnbprobe_ck'
    end)

    Check('SOCIETY 1.9 guards', function()
        local S = B.SOCIETY
        local account = S.GangAccount('fnbgang')

        return S.Transfer('fnbnone_a', 'fnbnone_a', 5) == false and S.Transfer('fnbnone_a', 'fnbnone_b', -1) == false
            and type(account) == 'string' and type(S.GetGangMoney('fnbgang')) == 'number' and S.AddGangMoney('fnbgang', 0) == false
            and S.Watch('fnbnone_a', false) == (B.societyName ~= nil), tostring(account)
    end)

    Check('SOCIETY money round trip with event', function()
        local S = B.SOCIETY
        if not B.societyName then return 'skip', 'no society resource' end

        local job
        for _, name in ipairs({ 'police', 'ambulance', 'mechanic' }) do
            if FRAMEWORK.GetJobs()[name] then job = name break end
        end
        if not job then return 'skip', 'no police, ambulance or mechanic job' end

        local before, seen = S.GetMoney(job), nil
        local handler = AddEventHandler('fn_bridge/server/onSocietyChange', function(name, delta) if name == job then seen = delta end end)
        local added = S.AddMoney(job, 1, 'fnb probe')
        local after = S.GetMoney(job)
        local removed = added and S.RemoveMoney(job, 1, 'fnb probe')
        RemoveEventHandler(handler)
        if not added then return 'skip', 'no account for ' .. job end

        return after == before + 1 and removed and seen == -1 and S.GetMoney(job) == before, ('%s before %d after %d removed %s seen %s'):format(job, before, after, tostring(removed), tostring(seen))
    end)

    Check('SOCIETY fn_society accounts', function()
        local S = B.SOCIETY
        if not B.societyName then return S.AddMoney('fnbsoc_a', 5) == false and S.GetMoney('fnbsoc_a') == 0, '_default, no fn_society table' end
        if B.societyName ~= 'fn_society' then return 'skip', 'society resource ' .. B.societyName end

        local job, gang = 'fnbsoc_' .. math.random(100000, 999999), 'fnbsocg_' .. math.random(100000, 999999)
        local results = {}
        local deposit = S.AddMoney(job, 100, 'fnb probe') and S.GetMoney(job) == 100
        local withdraw = S.RemoveMoney(job, 40, 'fnb probe') and S.GetMoney(job) == 60
        local over = S.RemoveMoney(job, 61, 'fnb probe') == false and S.GetMoney(job) == 60
        for i = 1, 2 do CreateThread(function() results[i] = S.RemoveMoney(job, 50, 'fnb probe') end) end
        local deadline = GetGameTimer() + 5000
        while (results[1] == nil or results[2] == nil) and GetGameTimer() < deadline do Wait(10) end
        local parallel = (results[1] == true) ~= (results[2] == true) and S.GetMoney(job) == 10
        local gangOk = S.AddGangMoney(gang, 30) and S.GetGangMoney(gang) == 30 and S.GetMoney(gang) == 0
            and S.RemoveGangMoney(gang, 31) == false and S.RemoveGangMoney(gang, 30) and S.GetGangMoney(gang) == 0
        MySQL.update.await('DELETE FROM `fn_society` WHERE `name` IN (?, ?)', { job, 'gang:' .. gang })

        return deposit and withdraw and over and parallel and gangOk, ('deposit %s withdraw %s over %s parallel %s/%s gang %s'):format(tostring(deposit), tostring(withdraw), tostring(over), tostring(results[1]), tostring(results[2]), tostring(gangOk))
    end)

    Check('COINS guards', function()
        local CO = B.COINS
        if CO.Remove(nil, 5) ~= false or CO.Remove(1, 0) ~= false or CO.Add(-1, 5) ~= false or CO.Get(nil) ~= nil then return false, 'guards' end
        if CO.HasSubscription(65000, 'fnb_none') ~= false or CO.HasSubscription(1, nil) ~= false or CO.HasSubscription('license:fnb_nobody', ('x'):rep(65)) ~= false then return false, 'subscription' end
        if CO.Rank(nil) ~= nil or CO.Rank(65000) ~= nil or CO.Rank('license:fnb_nobody') ~= nil then return false, 'rank' end
        return true, tostring(CO.Name() or 'none')
    end)

    Check('GOV guards', function()
        local G = B.GOV
        if G.RecordIncome(nil, 5) ~= false or G.RecordIncome('fine', -5) ~= false or G.RecordExpense('fine_refund', 0 / 0) ~= false then return false, 'guards' end
        if G.Name() == false then return select(2, G.RecordIncome('fine', 5)) == 'none', 'none' end
        return G.RecordIncome('fnb_nokind', 5) == false, tostring(G.Name())
    end)

    Check('GROUP guards', function()
        local G = B.GROUP
        for _, bad in ipairs({ 0, -1, 1.5, 0 / 0, math.huge, 'x', {}, true, 65003 }) do
            local g = G.Get(bad)
            if g.id ~= false or g.leader ~= false or #g.players ~= 0 or g.size ~= 0 or G.Same(bad, bad) ~= false or G.Befriend(bad, 65003) ~= false then return false, tostring(bad) end
        end
        if type(B.LEVELING.AwardShared({}, 'small', 'fnb:test')) ~= 'table' and B.LEVELING.Name() == false then return false, 'shared' end
        return B.LEVELING.AwardShared(5, 'small', 'fnb:test') == false, tostring(G.Name())
    end)

    Check('CRIME guards', function()
        local CR = B.CRIME
        if CR.Heat(nil, 'bribe') ~= false or CR.Heat('fnb_none', nil) ~= false or CR.Heat(-3, 'bribe') ~= false or CR.Heat(('x'):rep(65), 'bribe') ~= false then return false, 'guards' end
        local orgs = CR.Orgs()
        if CR.RealPlate(nil) ~= nil or CR.OrgOfPlate(('x'):rep(17)) ~= nil or CR.RealDocument('x') ~= nil or CR.IsFakeDoc(5) ~= false
            or CR.Seize(nil, 'all') ~= false or CR.Seize('fnb_none', nil) ~= false or CR.UnlockTablet(nil) ~= nil then return false, 'mdt guards' end
        if CR.Name() == false then
            return orgs == nil and CR.Heat('fnb_none', 'bribe') == false and CR.RealPlate('FNB1') == nil and CR.Seize('fnb_none', 'all') == false, 'none'
        end
        if type(orgs) ~= 'table' then return false, 'orgs' end
        for _, org in ipairs(orgs) do
            if type(org.name) ~= 'string' or type(org.label) ~= 'string' then return false, 'org shape' end
        end
        return CR.Heat('fnb_none', 'fnb_nokind') == false, ('%s orgs %d'):format(tostring(CR.Name()), #orgs)
    end)

    Check('BILLING without a player', function()
        local BL = B.BILLING
        local name = BL.Name()
        local bad = BL.Send(nil, { to = 'x', amount = 0 }) == false and BL.Pay(1, 'nope') == false and #BL.List('fnb_nobody') == 0
        if not bad then return false, 'guards' end
        if name ~= 'esx_billing' or not one then return true end

        local id = BL.Send(nil, { to = one, from = 'police', amount = 15, label = 'Fnb probe' })
        local listed = false
        for _, bill in ipairs(BL.List(one)) do
            if bill.id == id and bill.amount == 15 and bill.from == 'police' then listed = true end
        end
        MySQL.query.await('DELETE FROM billing WHERE identifier = ?', { one })

        return listed, tostring(id)
    end)

    Check('JAIL, VOICE, STAFF, MEDIA.Ticket without a player', function()
        local J, V, M = B.JAIL, B.VOICE, B.MEDIA
        local jail = J.Name()
        local sent, why = J.Send(65000, 5)
        local ticket, reason = M.Ticket({ token = '' })
        local tokenless = GetConvar('fn_bridge:upload_token', '') ~= '' or (ticket == false and reason == 'token')

        return (jail == false or type(jail) == 'string') and sent == false and why == 'offline' and J.Get(65000) == false
            and J.CommunityService(65000, 3) == false and V.GetRadio(65000) == false and V.SetRadio(65000, 1) == false
            and B.STAFF.Host('fnb_nojob') == nil and B.STAFF.Call('fnb_nojob', 'GetStaffView', 1) == nil and tokenless, tostring(jail)
    end)

    Check('stash round trip', function()
        local I = B.INVENTORY
        if not B.IsSupported('INVENTORY', 'RegisterStash') then return 'skip', 'no server stashes on this inventory' end

        local item
        for _, name in ipairs({ 'water', 'bread', 'phone', 'sandwich', 'burger', 'lockpick' }) do
            if I.ItemExists(name) then item = name break end
        end
        if not item then return 'skip', 'no common test item exists' end

        local id = 'fnbprobe_stash'
        local registered = I.RegisterStash(id, { label = 'Fnb', slots = 5, weight = 50000 })
        local added = I.AddStashItem(id, item, 2)
        local count = 0
        for _, entry in ipairs(I.GetStashItems(id)) do
            if entry.name == item then count = count + entry.count end
        end
        local removed = I.RemoveStashItem(id, item, 1)
        local cleared = I.ClearStash(id)
        local left = #I.GetStashItems(id)
        if FN_DB.HasTable('ox_inventory') then MySQL.query.await('DELETE FROM ox_inventory WHERE name = ?', { id }) end
        if FN_DB.HasTable('inventories') then MySQL.query.await('DELETE FROM inventories WHERE identifier = ?', { id }) end

        return registered and added and count == 2 and removed and cleared and left == 0, ('reg %s add %s count %d rem %s clear %s left %d'):format(tostring(registered), tostring(added), count, tostring(removed), tostring(cleared), left)
    end)

    Check('GetTrunkItems input', function()
        local I = B.INVENTORY
        if not B.IsSupported('INVENTORY', 'GetTrunkItems') then return 'skip', 'no trunk read on this inventory' end

        local bad = 0
        for _, plate in ipairs({ 12, {}, '', '   ', 'TOOLONG123', 'AB\0C', 'A%B' }) do
            local items = I.GetTrunkItems(plate)
            if type(items) ~= 'table' or #items > 0 then bad = bad + 1 end
        end

        return bad == 0, ('bad %d'):format(bad)
    end)

    Check('RegisterUsable, OnStash, OnShopBuy, OnGive', function()
        Wait(0)
        local I = B.INVENTORY
        local usable = I.RegisterUsable('fnbprobe_item', function() return false end, function() end)
        local hooked = not B.IsInventory('ox_inventory') or (I.OnStash('fnbprobe_', function() end) and I.OnShopBuy(function() end))
        hooked = hooked and (not B.IsInventory('fn_inventory') or I.OnGive(function() return false end) == true)
        if FN_STASH then FN_STASH.Release(B.resourceName) end

        local handler = I.RegisterUsable('fnbprobe_item', 'fnbprobe', function() return false end)

        handler = handler and I.RegisterUsable('fnbprobe_item', function() return false end)

        return usable == true and handler == true and I.RegisterUsable('fnbprobe_item', 1, 2) == false and hooked, ('usable %s hooked %s'):format(tostring(usable), tostring(hooked))
    end)

    Check('DOORS, APPEARANCE, INTERACT without a player', function()
        local D, A, X = B.DOORS, B.APPEARANCE, B.INTERACT
        local doors = D.Name()

        return (doors == false or type(doors) == 'string') and type(D.List()) == 'table' and D.IsLocked('fnb_none') == false and D.SetLocked('fnb_none', 'x') == false
            and A.Get(65000) == false and A.Set(65000, {}) == false and A.FromCode('fnb_none') == false
            and X.Do(65000, 65001, 'cuff') == false and X.Is(65000, 'cuff') == false and X.Has('dance') == false, ('doors %s clothing %s cuff %s'):format(tostring(doors), tostring(A.Name()), tostring(X.Has('cuff')))
    end)
end

local Named = { dispatch = 'FN_DISPATCH', phone = 'FN_PHONE', keys = 'FN_KEYS', jail = 'FN_JAIL', billing = 'FN_BILLING', coins = 'FN_COINS', crime = 'FN_CRIME', group = 'FN_GROUP', gov = 'FN_GOV', doors = 'FN_DOORS', voice = 'FN_VOICE', weather = 'FN_WEATHER', appearance = 'FN_APPEARANCE' }
local Ordered = { framework = true, inventory = true, notify = true, helpText = true, target = true, society = true }

local function Active(area)
    if Ordered[area] then return FN_BRIDGE.Picked(area) end
    if Named[area] then return _G[Named[area]].Name() end
    if area == 'death' then return FN_DEATH.Reviver() end
    if area == 'housing' then
        local list = FN_HOUSING.Running()
        local giver = FN_HOUSING.Giver()
        if giver then list[#list + 1] = giver.name end
        return list
    end

    return nil
end

local function Adapters()
    local rows = {}
    for resource, area in pairs(FN_KNOWN) do
        if type(area) == 'string' and GetResourceState(resource) == 'started' then rows[#rows + 1] = { area = area, resource = resource } end
    end
    table.sort(rows, function(a, b) return a.area .. a.resource < b.area .. b.resource end)

    for _, row in ipairs(rows) do
        local ok, used = pcall(Active, row.area)
        local list = type(used) == 'table' and used or { ok and used or nil }
        local hit = false
        for _, name in ipairs(list) do hit = hit or name == row.resource end
        local known = Ordered[row.area] or Named[row.area] or row.area == 'death' or row.area == 'housing'
        local state = not known and 'called directly when a script needs it' or hit and 'active' or ('found, the bridge uses ' .. (list[1] and table.concat(list, ', ') or 'nothing'))
        print(('^5ADAPTER^7 %s %s: %s'):format(row.area, row.resource, state))
    end

    local failed = FN_BRIDGE.AdapterErrors()
    if #failed > 0 then print(('^3ADAPTER errors since start, a safe value was returned: %s^7'):format(table.concat(failed, ', '))) end
end

local function Game()
    Check('GAME.Map names the map', function()
        local map = FN_BRIDGE.GAME.Map()
        return map == 'gta5', tostring(map)
    end)
    Check('GAME keeps the client contract on the server', function()
        for _, key in ipairs(FN_BRIDGE.GameContract.client) do
            if type(FN_BRIDGE.GAME[key]) ~= 'function' then return false, key end
        end
        return FN_BRIDGE.GAME.SpawnPed('a_m_y_hipster_01', vec3(0.0, 0.0, 0.0)) == false, 'SpawnPed should be a stub on the server'
    end)
    Check('GAME provider is known', function()
        return FN_BRIDGE.GameProviders[FN_BRIDGE.gameName] ~= nil, tostring(FN_BRIDGE.gameName)
    end)
end

local function Logging()
    local hook = FN_BRIDGE.Callable(FN_BRIDGE.Setting('ban', GetCurrentResourceName()))
    local route = FN_HELPER.BanRoute()
    local fallback = route == 'drop' and 'kick only, no ban resource found' or route
    print(('^5BAN^7 route: %s'):format(hook and ('ban hook, falls back to ' .. fallback) or fallback))

    local channels = {}
    for _, channel in ipairs(FN_LOG.ChannelOrder) do
        local state = FN_LOG.Webhook(channel) and 'on' or GetConvar('fn_bridge:webhook_' .. channel, '') ~= '' and 'not an http(s) URL' or 'off'
        channels[#channels + 1] = ('%s %s'):format(channel, state)
    end
    print(('^5LOG^7 webhooks: %s'):format(table.concat(channels, ', ')))

    Check('log rejects bad input', function()
        local saved = _G.print
        _G.print = function() end
        local ok, result = pcall(FN_LOG.Send, 'fnb_nope', 'bad event', nil, nil)
        _G.print = saved

        return ok and result == false, tostring(result)
    end)
    Check('fn_logs table', function()
        if not FN_LOG.DbEnabled() then return 'skip', 'fn_bridge:logs_db is off' end
        if not FN_LOG.TableExists() then return false, 'missing, import sql/install.sql from fn_bridge into your database' end
        if not FN_DB.HasColumn('fn_logs', 'server_id') then return false, 'old layout, drop fn_logs and import sql/install.sql again' end

        return true
    end)
end

-- Runs import.lua against a fake bridge, so T is checked the way every fn_* script gets it.
local function Locales()
    Check('T reads grouped locale keys', function()
        local fake = { version = '9.9.9', HELPER = { GetLanguage = function() return 'pl' end, print = function() end } }
        local dict = { flat = 'Flat', ['ui.app'] = 'Dotted', ui = { app = 'Grouped', title = 'Hi {name}' }, key = { meter = 'Meter' } }
        local files = { ['locales/pl.json'] = json.encode(dict) }
        local env = setmetatable({
            FN_BRIDGE = false,
            Config = false,
            GetCurrentResourceName = function() return 'fnb_probe' end,
            LoadResourceFile = function(_, path) return files[path] end,
            GetResourceMetadata = function() return nil end,
            IsDuplicityVersion = function() return false end,
            CreateThread = function() end,
            exports = { fn_bridge = { GetBridge = function() return fake end } },
        }, { __index = _G })
        local chunk = assert(load(LoadResourceFile(GetCurrentResourceName(), 'import.lua'), '@import.lua', 't', env))
        chunk()

        local T = env.FN_BRIDGE.T
        local got = { T('flat'), T('ui.app'), T('ui.title', { name = 'Ana' }), T('key.meter'), T('key.none') }
        local want = { 'Flat', 'Dotted', 'Hi Ana', 'Meter', 'key.none' }
        for i = 1, #want do
            if got[i] ~= want[i] then return false, json.encode(got) end
        end

        return type(fake.LOCALES.ui) == 'table' and fake.LOCALES['key.meter'] == nil, 'LOCALES lost its groups'
    end)
end

local function TierA()
    local framework = FN_BRIDGE.frameworkName
    local FRAMEWORK, VEHICLES = FN_BRIDGE.FRAMEWORK, FN_BRIDGE.VEHICLES
    local cleanups = {}
    local one, two

    Check('framework detected', function() return framework ~= nil, 'none' end)
    Check('vehicle reads never throw', function()
        return FRAMEWORK.GetVehicleByPlate('FNBNOPE') == false and type(FRAMEWORK.GetPlayerVehicles('fnb_nobody')) == 'table'
    end)
    Check('money refuses unknown accounts', function()
        return FRAMEWORK.AddMoney(0, 'fnb_nope', 1) == false and FRAMEWORK.RemoveMoney(0, 'fnb_nope', 1) == false and FRAMEWORK.GetMoney(0, 'fnb_nope') == 0
    end)
    Check('INVENTORY refuses bad counts', function()
        local I = FN_BRIDGE.INVENTORY
        for _, count in ipairs({ -5, 0, 0.5, 'x', math.huge, -math.huge, 0 / 0 }) do
            if I.AddItem(0, 'fnb_probe', count) ~= false or I.RemoveItem(0, 'fnb_probe', count) ~= false then return false, tostring(count) end
        end

        return not FN_STASH or FN_STASH.CanOpen(0, 'player', 1) == false, 'net event opens a player'
    end)
    Check('HTTP.Origin', function()
        local HTTP = FN_BRIDGE.HTTP
        local cf = { ['Cf-Connecting-Ip'] = '203.0.113.7' }
        local stranger = HTTP.Origin('198.51.100.4:5000', cf)
        local tunneled = HTTP.Origin('127.0.0.1:5000', cf)
        local v6 = HTTP.Origin('[::1]:5000', {})
        local ok = HTTP.Header({ ['X-Test'] = 'a' }, 'x-test') == 'a' and v6 == '::1'
        if HTTP.Tunnel() then
            ok = ok and stranger == nil and tunneled == '203.0.113.7'
        else
            ok = ok and stranger == '198.51.100.4' and tunneled == '127.0.0.1'
        end

        return ok, ('tunnel %s stranger %s tunneled %s v6 %s'):format(HTTP.Tunnel(), tostring(stranger), tostring(tunneled), tostring(v6))
    end)

    Check('update checksums', function()
        local list = FN_UPDATE.Edited()
        return FN_UPDATE.Hash('a') == 'e40c292c' and FN_UPDATE.Hash('a\r\nb') == FN_UPDATE.Hash('a\nb'), list and table.concat(list, ', ') or 'from source'
    end)

    Check('IsAdmin', function()
        return #Config.AdminGroups > 0 and FN_HELPER.IsAdmin(0) and not FN_HELPER.IsAdmin(-1) and not FN_HELPER.IsAdmin(65535), table.concat(Config.AdminGroups, ',')
    end)

    Check('framework contract', function()
        local missing = {}
        for _, key in ipairs(FN_BRIDGE.FrameworkContract) do
            if not FN_BRIDGE.IsSupported('FRAMEWORK', key) then missing[#missing + 1] = key end
        end

        return #missing == 0 or framework == 'standalone', table.concat(missing, ', ')
    end)

    Check('GetJobs lists jobs with grades', function()
        if framework == 'standalone' then return 'skip', 'standalone has no jobs' end

        local count, graded = 0, 0
        for _, job in pairs(FRAMEWORK.GetJobs()) do
            count = count + 1
            if next(job.grades) ~= nil then graded = graded + 1 end
        end

        return count > 0 and graded == count, ('%d jobs, %d with grades'):format(count, graded)
    end)

    local create = Characters[framework]
    if create then
        local cleanupOne, cleanupTwo
        one, cleanupOne = create(1)
        two, cleanupTwo = create(2)
        cleanups[#cleanups + 1] = cleanupOne
        cleanups[#cleanups + 1] = cleanupTwo
        FN_DB.ClearCache()
    else
        one, two = Probe.license, Probe.license:gsub('0000$', '0001')
    end

    if create then
        Check('GetCharacter reads the probe', function()
            local character = FRAMEWORK.GetCharacter(one)

            return type(character) == 'table' and character.firstName == Probe.firstName and character.lastName == Probe.lastName .. '1', json.encode(character)
        end)

        Check('CharacterBank for a character who is not on the server', function() return OfflineBank(framework, one) end)

        Check('GetOfflineCharName', function()
            local name = FRAMEWORK.GetOfflineCharName(one)

            return name == Probe.firstName .. ' ' .. Probe.lastName .. '1', name
        end)

        Check('GetCharacters by license', function()
            if framework == 'vrp' then return 'skip', 'vRP keeps licenses in vrp_user_ids, the probe has none' end

            for _, character in ipairs(FRAMEWORK.GetCharacters(Probe.license)) do
                if character.identifier == one then return true end
            end

            return false, json.encode(FRAMEWORK.GetCharacters(Probe.license))
        end)

        Check('SearchCharacters by name', function()
            for _, character in ipairs(FRAMEWORK.SearchCharacters(Probe.firstName, 10)) do
                if character.identifier == one then return true end
            end

            return false, 'probe not found'
        end)

        Check('IsNameTaken', function()
            if framework == 'standalone' then return 'skip' end

            return FRAMEWORK.IsNameTaken(Probe.firstName, Probe.lastName .. '1') and not FRAMEWORK.IsNameTaken(Probe.firstName, 'Nobody'), 'wrong answer'
        end)

        Check('IsPhoneNumberTaken', function()
            if not FRAMEWORK.Supports('phoneNumber') then return 'skip', 'no phone numbers on this setup' end

            return FRAMEWORK.IsPhoneNumberTaken(Probe.phone) and not FRAMEWORK.IsPhoneNumberTaken('5550000'), 'wrong answer'
        end)

        Check('SetJobOffline and GetJobMembers', function()
            if framework == 'vrp' then return 'skip', 'vRP jobs are groups set through the proxy for online users' end

            local jobName, grade
            for name, job in pairs(FRAMEWORK.GetJobs()) do
                if name ~= 'unemployed' and job.grades[1] then jobName, grade = name, 1 break end
            end
            if not jobName then return 'skip', 'no job with grade 1' end
            if not FRAMEWORK.SetJobOffline(one, jobName, grade) then return false, 'SetJobOffline returned false' end

            if framework == 'qbx' then
                local row = MySQL.single.await('SELECT job FROM players WHERE citizenid = ?', { one })
                local saved = row and row.job and json.decode(row.job)
                if type(saved) ~= 'table' or saved.name ~= jobName then return false, 'job not saved when SetJobOffline returned' end
            end

            for _, member in ipairs(FRAMEWORK.GetJobMembers(jobName, { identifiers = { one } })) do
                if member.identifier == one then return member.grade == grade, ('grade %s'):format(member.grade) end
            end

            return false, 'probe not listed'
        end)

        if framework == 'ox' then cleanups[#cleanups + 1] = function() MySQL.query.await('DELETE FROM character_groups WHERE charId IN (?, ?)', { tonumber(one), tonumber(two) }) end end

        Check('licenses round trip', function()
            if framework == 'esx' and not FN_DB.HasTable('user_licenses') then return 'skip', 'no user_licenses table' end

            local license = framework == 'vrp' and 'driver' or 'fnbprobe'
            FRAMEWORK.AddLicense(one, license)
            local granted = FRAMEWORK.CheckLicense(one, license)
            FRAMEWORK.RemoveLicense(one, license)

            return granted and not FRAMEWORK.CheckLicense(one, license), ('granted=%s'):format(tostring(granted))
        end)
    end

    Check('vehicles available', function()
        local available, reason = VEHICLES.Available()

        return available, reason
    end)

    Check('VEHICLES.Lend follows the entity', function()
        local V = FN_BRIDGE.VEHICLES
        if V.Lend(nil) or V.Lend('1') or V.Lend(0 / 0) or V.Lend(-1) or V.IsLent(nil) then return false, 'bad value accepted' end

        local car = CreateVehicleServerSetter(joaat('blista'), 'automobile', 0.0, 0.0, 1000.0, 0.0)
        local till = GetGameTimer() + 3000
        while not DoesEntityExist(car) and GetGameTimer() < till do Wait(50) end
        if not DoesEntityExist(car) then return false, 'no test car' end

        local before, lent, after = V.IsLent(car), V.Lend(car), V.IsLent(car)
        DeleteEntity(car)
        Wait(500)

        return not before and lent and after and not V.IsLent(car), ('before=%s lent=%s after=%s'):format(before, lent, after)
    end)

    Check('VEHICLES.Hold is saved and IsHeld reads it', function()
        if not FN_DB.HasTable('fn_vehicle_holds') then return false, 'fn_vehicle_holds is missing, import sql/install.sql from fn_bridge into your database' end
        local V = FN_BRIDGE.VEHICLES
        local bad = V.Hold('FNBHOLD', 0, 'license:fnb') or V.Hold('', 5, 'license:fnb') or V.Hold('FNBHOLD', 5, 'x') or V.Hold('FNBHOLD', 0 / 0, 'license:fnb')
        local held = V.Hold('FNBHOLD', 5, 'license:fnb')
        local left, why = V.IsHeld('fnbhold ')
        local saved = MySQL.scalar.await('SELECT left_min FROM fn_vehicle_holds WHERE plate = ?', { 'FNBHOLD' })
        MySQL.update.await('DELETE FROM fn_vehicle_holds WHERE license = ?', { 'license:fnb' })

        return not bad and held and left == 5 and why == 'new' and saved == 5 and V.IsHeld('FNBNONE') == false, ('bad=%s held=%s left=%s why=%s saved=%s'):format(tostring(bad), tostring(held), tostring(left), tostring(why), tostring(saved))
    end)

    if VEHICLES.Available() and framework == 'vrp' then
        MySQL.query.await('DELETE FROM vrp_user_vehicles WHERE user_id = ?', { tonumber(one) })

        Check('VEHICLES.Add on vRP, once per model', function()
            local added = VEHICLES.Add(one, 'adder', Probe.plate)
            local again, why = VEHICLES.Add(one, 'adder', Probe.plate)

            return added and not again and why == 'owned', tostring(why)
        end)
        Check('VEHICLES.Remove on vRP by model', function()
            local listed = #VEHICLES.List(one)
            local done, why = VEHICLES.Remove(one, Probe.plate, { model = 'adder' })

            return listed == 1 and done and #VEHICLES.List(one) == 0, ('listed=%d %s'):format(listed, tostring(why))
        end)
    end

    if VEHICLES.Available() and framework ~= 'vrp' then
        for _, plate in ipairs({ Probe.plate, Probe.plate2 }) do
            local schema = { esx = 'owned_vehicles', qb = 'player_vehicles', qbx = 'player_vehicles', ox = 'vehicles', standalone = 'fn_vehicles' }
            MySQL.query.await(('DELETE FROM %s WHERE plate = ?'):format(schema[framework]), { plate })
        end

        Check('VEHICLES.Add', function() return VEHICLES.Add(one, 'adder', Probe.plate, { fuelLevel = 80.0 }, { license = Probe.license }) end)
        Check('VEHICLES.Get', function()
            local vehicle = VEHICLES.Get(Probe.plate)

            return vehicle and vehicle.owner == one and vehicle.model == joaat('adder') and vehicle.stored, json.encode(vehicle)
        end)
        Check('VEHICLES.IsPlateTaken', function() return VEHICLES.IsPlateTaken(Probe.plate) and not VEHICLES.IsPlateTaken('OPBNONE') end)
        Check('VEHICLES.List', function()
            for _, vehicle in ipairs(VEHICLES.List(one)) do
                if vehicle.plate == Probe.plate then return true end
            end

            return false
        end)
        Check('VEHICLES.SetProps + GetProps', function()
            if framework == 'ox' then return 'skip', 'ox_core keeps properties in its own vehicle object' end
            if not VEHICLES.SetProps(one, Probe.plate, { fuelLevel = 42 }) then return false, 'SetProps returned false' end

            return tonumber(VEHICLES.GetProps(one, Probe.plate).fuelLevel) == 42, json.encode(VEHICLES.GetProps(one, Probe.plate))
        end)
        Check('VEHICLES.SetState out and back', function()
            if framework == 'standalone' then return 'skip', 'standalone vehicles have no garage state' end
            if not VEHICLES.SetState(one, Probe.plate, 'out') then return false, 'out failed' end

            local out = VEHICLES.Get(Probe.plate).state
            VEHICLES.SetState(one, Probe.plate, 'garage')

            return out == 'out' and VEHICLES.Get(Probe.plate).state == 'garage', out
        end)
        Check('VEHICLES.Impound and back', function()
            if framework == 'standalone' then return 'skip', 'standalone vehicles have no garage state' end
            local done, why = VEHICLES.Impound(Probe.plate, { fee = 250, reason = 'fnb' })
            if not done then return false, why end

            local vehicle = VEHICLES.Get(Probe.plate)
            local impounded = vehicle.state == 'impound' or (framework == 'ox' and vehicle.garage == 'impound')
            VEHICLES.SetState(one, Probe.plate, 'garage')

            return impounded and VEHICLES.Get(Probe.plate).state == 'garage', json.encode(vehicle)
        end)
        Check('VEHICLES.SetPlate', function()
            if not VEHICLES.SetPlate(one, Probe.plate, Probe.plate2, { onlyStored = true }) then return false, 'SetPlate returned false' end

            return VEHICLES.Get(Probe.plate2) and not VEHICLES.Get(Probe.plate)
        end)
        Check('VEHICLES.SetOwner', function()
            local co = framework == 'esx' and FN_DB.Columns('owned_vehicles').co_owner
            if co then MySQL.update.await('UPDATE owned_vehicles SET co_owner = ? WHERE plate = ?', { one, Probe.plate2 }) end
            if not VEHICLES.SetOwner(one, Probe.plate2, two) then return false, 'SetOwner returned false' end
            local kept = co and MySQL.scalar.await('SELECT co_owner FROM owned_vehicles WHERE plate = ?', { Probe.plate2 })

            return VEHICLES.Get(Probe.plate2).owner == two and not kept, ('%s co_owner=%s'):format(VEHICLES.Get(Probe.plate2).owner, tostring(kept))
        end)
        Check('VEHICLES.SetOwner to a holder that is not a character', function()
            local bank = 'fn_repo:bank'
            local taken, why = VEHICLES.SetOwner(two, Probe.plate2, bank)
            if not taken then return false, 'to the bank: ' .. tostring(why) end

            local held = VEHICLES.Get(Probe.plate2)
            local owned, listed = #VEHICLES.List(two), false
            for _, vehicle in ipairs(VEHICLES.List(bank)) do listed = listed or vehicle.plate == Probe.plate2 end
            local parked = framework == 'standalone' or VEHICLES.SetState(bank, Probe.plate2, 'garage')
            local back = VEHICLES.SetOwner(bank, Probe.plate2, two)
            local after = VEHICLES.Get(Probe.plate2)

            return held and held.owner == bank and owned == 0 and listed and parked and back and after.owner == two,
                ('held=%s owned=%d listed=%s parked=%s back=%s'):format(held and tostring(held.owner), owned, tostring(listed), tostring(parked), tostring(back))
        end)
        Check('VEHICLES.Remove', function()
            local removed, why = VEHICLES.Remove(two, Probe.plate2)

            return removed and not VEHICLES.Get(Probe.plate2), why
        end)
    end

    Check('SOCIETY.GetMoney', function()
        if not FN_BRIDGE.societyName then return 'skip', 'no society resource' end

        return type(FN_BRIDGE.SOCIETY.GetMoney('police')) == 'number'
    end)

    Check('DISPATCH.Name and Send without a player', function()
        local name = FN_BRIDGE.DISPATCH.Name()

        return (name == false or type(name) == 'string') and FN_BRIDGE.DISPATCH.Send(65000, {}) == false, tostring(name)
    end)

    Check('PHONE without a player', function()
        local P = FN_BRIDGE.PHONE
        local name = P.Name()

        return (name == false or type(name) == 'string') and P.Notify(65000, { title = 'x' }) == false and P.Mail(65000, { subject = 'x', message = 'x' }) == false
            and P.Message('5550100', 65000, 'x') == false and P.Number(65000) == false and P.Notify(1, {}) == false and P.Mail('fnb_nobody', {}) == false, tostring(name)
    end)

    Check('PHONE.Mail to an offline character', function()
        local P = FN_BRIDGE.PHONE
        if P.Name() ~= 'qb-phone' then return 'skip', 'only checked live with qb-phone' end
        local cid = 'FNBPHONE1'
        local sent = P.Mail(cid, { sender = 'fn_bridge', subject = 'fnb selftest', message = 'probe' })
        Wait(300)
        local n = MySQL.scalar.await('SELECT COUNT(*) FROM player_mails WHERE citizenid = ? AND subject = ?', { cid, 'fnb selftest' }) or 0
        MySQL.query.await('DELETE FROM player_mails WHERE citizenid = ?', { cid })

        return sent == 'qb-phone' and n == 1, ('%s, %d row'):format(tostring(sent), n)
    end)

    Check('DEATH without a player', function()
        local D = FN_BRIDGE.DEATH
        local reviver = D.Reviver()

        return D.GetState(65000) == 'alive' and not D.IsDown(65000) and D.Revive(65000) == false and D.SetFlag(65000, true) == false
            and D.SetArena(65000, 'selftest') == false and D.InArena(65000) == false
            and (reviver == false or type(reviver) == 'string'), tostring(reviver)
    end)

    Check('HOUSING lists without a player', function()
        local H = FN_BRIDGE.HOUSING
        local running, none = H.Running(), H.List(nil, 'fnb_nobody')
        return type(running) == 'table' and type(none) == 'table' and #none == 0 and #H.List(nil, nil) == 0, table.concat(running, ', ')
    end)

    Check('HOUSING give guards', function()
        local H = FN_BRIDGE.HOUSING
        local g = H.Giver()
        local _, bad = H.Give(65000, 'nope')
        local _, away = H.Give(65000, { house = 'fnb_nohouse' })
        local ok = (g == false and bad == 'none') or (type(g) == 'table' and bad == 'invalid' and away == (g.offline and 'identifier' or 'offline'))

        return ok, g and ('%s house %s starter %s offline %s'):format(g.name, g.house, g.starter, g.offline) or 'none'
    end)

    Check('HOUSING locks, sale list, starters and resume without a player', function()
        local H = FN_BRIDGE.HOUSING
        local sale, starters = H.ForSale(), H.Starters()
        local hooked = FN_BRIDGE.Provider('housing') ~= nil
        local guards = H.IsLocked('fnbnone:x') == nil and H.SetLocked('fnbnone:x', true) == nil and H.IsLocked(nil) == nil
            and (hooked or H.Resume({}) == nil) and H.Resume(nil) == nil and H.Prepare('fnbnone:x', nil) == false and H.Prepare('fnbnone:x', 'fnb_nobody') == true

        return guards and type(sale) == 'table' and type(starters) == 'table', ('%d for sale, %d starters'):format(#sale, #starters)
    end)

    Check('VOICE call groups, mute and radio guards', function()
        local V = FN_BRIDGE.VOICE
        local ok, err = FN_VOICE_PROBE()
        local guards = V.SetRadio(65000, 1) == false and V.GetRadio(65000) == false and V.RadioCount(0) == 0
            and V.GetCall(65000) == nil and V.CallMuted(65000) == false and V.MuteCall(65000, true) == false

        return ok and guards, ok and ('%s, mumble %s'):format(tostring(V.Name()), tostring(V.Mumble())) or err
    end)

    Check('WEATHER kinds, time and broken adapters', function()
        local ok, err = FN_WEATHER_PROBE()
        local W = FN_BRIDGE.WEATHER

        return ok, ok and ('%s, %s, hour %s'):format(tostring(W.Name()), tostring(W.Weather()), tostring(W.Time())) or err
    end)

    Check('PHONE number changes', function()
        local P = FN_BRIDGE.PHONE
        local numbers, why, by = P.Numbers()
        local guards = P.NumberTaken('') == true and select(2, P.SetNumber(65000, '5550000')) == 'offline' and select(2, P.CanSetNumber(65000)) == 'offline'

        return guards and (type(numbers) == 'table' or why == 'none' or why == 'unsupported'), numbers and ('%s relog %s'):format(numbers.name, numbers.relog) or ('%s %s'):format(why, tostring(by))
    end)

    Check('JAIL offline, DOORS lookup and ambulance list', function()
        local jail = FN_BRIDGE.JAIL.GetOffline('fnb_nobody') == false and FN_BRIDGE.JAIL.GetOffline(nil) == false
        local doors = FN_BRIDGE.DOORS.Get('fnb_nodoor') == nil and FN_BRIDGE.DOORS.Get(nil) == nil
        local amb = FN_BRIDGE.DEATH.Ambulances()

        return jail and doors and type(amb) == 'table', #amb > 0 and table.concat(amb, ', ') or 'no ambulance script'
    end)

    Check('DISPATCH skips the sender', function()
        local D = FN_BRIDGE.DISPATCH
        local first = D.Name()

        return first == false or first == 'hook' or D.Name(first) ~= first, ('%s, then %s'):format(tostring(first), tostring(first and D.Name(first)))
    end)

    Check('DISPATCH sends nothing from a lawless zone (fn_warzone)', function()
        if GetResourceState('fn_warzone') ~= 'started' then return 'skip', 'fn_warzone is not running' end
        local L = FN_DISPATCH.Lawless
        return L(vector3(500.0, 3200.0, 40.0)) and not L(vector3(0.0, 0.0, 70.0)), 'desert in, city out'
    end)

    Check('MEDIA guards and spool', function()
        local M = FN_BRIDGE.MEDIA
        local urls = M.IsUrl('https://cdn.fivedock.dev/a/b.webp') and not M.IsUrl('http://x.y/a.webp') and not M.IsUrl('https://x.y/a b')
            and not M.IsUrl('https://x.y/a")') and not M.IsUrl('data:image/webp;base64,AA') and not M.IsUrl('javascript:alert(1)')
        local missing = M.Missing({ token = '' })
        local guards = M.Upload('not an image', {}) == false and M.Capture(65000, {}) == false and M.Delete({ '../x' }, { token = 'x' }) == 0
        local resource = FN_BRIDGE.resourceName
        local path = exports[resource]:spool('fnbprobe.txt', 'Zm5fYnJpZGdl')
        local spooled = path == 'cache/fnbprobe.txt' and LoadResourceFile(resource, path) == 'fn_bridge' and exports[resource]:spool('../x.txt', 'eA==') == nil
        exports[resource]:unspool('fnbprobe.txt')

        return urls and guards and spooled and (GetConvar('fn_bridge:upload_token', '') ~= '' or missing[#missing] == 'token'), ('urls %s guards %s spool %s capture %s provider %s'):format(urls, guards, spooled, tostring(M.Capturer()), tostring(M.Provider()))
    end)

    Check('Provide hooks (tools/fnb_hooktest)', function()
        if GetResourceState('fnb_hooktest') ~= 'started' then return 'skip', 'fnb_hooktest is not running' end

        local hooked = FRAMEWORK.GetName(-7) == 'Hook Probe' and FN_BRIDGE.IsSupported('FRAMEWORK', 'GetName')
            and (FRAMEWORK.GetGang(-7) or {}).name == 'fnbprobe' and FN_BRIDGE.IsSupported('FRAMEWORK', 'GetGang')
            and FN_BRIDGE.DISPATCH.Name() == 'hook' and FN_BRIDGE.DISPATCH.Send(1, { coords = vector3(0.0, 0.0, 0.0) }) == 'fnb_hooktest'
            and FN_BRIDGE.Provider('garage') == 'fnb_hooktest' and ((FN_BRIDGE.Setting('garage', 'fnb_hooktest') or {}).esx or {}).parkedOut ~= 0
        local B = FN_BRIDGE
        local account, dirty = B.SOCIETY.GangAccount('fnbgang')
        local bills = B.BILLING.List('fnb_billed')
        local checks = {
            { 'staff', function() return B.STAFF.Host('fnbprobejob') == 'fnb_hooktest' and B.STAFF.Host('police') == nil end },
            { 'insurance', function() return (FRAMEWORK.GetInsurance('fnb_insured') or {}).plan == 'gold' end },
            { 'billing', function()
                return B.BILLING.Name() == 'fnb_hooktest' and B.BILLING.Send(nil, { to = 'x', amount = 5 }) == 'fnb_hooktest:7'
                    and (bills[1] or {}).id == 'fnb_hooktest:7' and B.BILLING.Pay(1, 'fnb_hooktest:7') == true
            end },
            { 'jail', function() return B.JAIL.Name() == 'hook' and (B.JAIL.GetOffline('fnb_jailed') or {}).minutes == 9 and B.JAIL.GetOffline('fnb_nobody') == false end },
            { 'gangAccount', function() return account == 'fnb_gang_account' and dirty == true end },
            { 'doors', function()
                return B.DOORS.Name() == 'hook' and B.DOORS.IsLocked('fnbdoor') and #B.DOORS.List() == 1
                    and (B.DOORS.Get('fnbdoor') or {}).locked == true and B.DOORS.Get('fnb_nodoor') == nil
            end },
            { 'interact', function() return B.INTERACT.Has('cuff') == 'hook' end },
            { 'group', function()
                local name = B.GROUP.Name()
                return (name == 'fnb_hooktest' or name == 'fn_social') and B.GROUP.Get(65003).size == 0
            end },
            { 'crime', function()
                local orgs = B.CRIME.Orgs() or {}
                return B.CRIME.Name() == 'fnb_hooktest' and B.CRIME.Heat('fnbgang', 'bribe') == 12 and B.CRIME.Heat('fnbother', 'bribe') == false
                    and #orgs == 1 and orgs[1].name == 'fnbgang' and orgs[1].label == 'Probe Gang'
            end },
            { 'voice', function() return B.VOICE.Name() == 'hook' and B.VOICE.Mumble() == true and B.VOICE.RadioCount(7) == 3 end },
            { 'housing', function()
                return B.HOUSING.IsLocked('fnbhome:1') == true and B.HOUSING.SetLocked('fnbhome:1', false) == false and B.HOUSING.IsLocked('fnbhome:1') == false
                    and (B.HOUSING.ForSale()[1] or {}).id == 'hook:fnbsale' and (B.HOUSING.Starters()[1] or {}).id == 'fnbapt'
                    and (B.HOUSING.Resume({ key = 'x' }) or {}).event == 'fnb:enter'
            end },
            { 'phoneNumber', function() return (B.PHONE.Numbers() or {}).name == 'hook' and B.PHONE.NumberTaken('5550111') == true and B.PHONE.NumberTaken('5550112') == false end },
            { 'spawns', function()
                if not B.CHARACTERS.Supported() then return true end
                local list, exclusive = B.CHARACTERS.Spawns(0, 'fnb_spawn', false)
                return #list == 1 and list[1].id == 'motel' and exclusive == true and #B.CHARACTERS.Spawns(0, 'fnb_other', false) == 0
            end },
        }
        local missed = {}
        for _, c in ipairs(checks) do
            local ok, yes = pcall(c[2])
            if not ok or not yes then missed[#missed + 1] = c[1] end
        end
        local hooked19 = #missed == 0
        StopResource('fnb_hooktest')
        Wait(500)

        local released = FRAMEWORK.GetName(-7) ~= 'Hook Probe' and (FRAMEWORK.GetGang(-7) or {}).name ~= 'fnbprobe'
            and FN_BRIDGE.STAFF.Host('fnbprobejob') == nil and FN_BRIDGE.BILLING.Name() ~= 'fnb_hooktest'
        for _, key in ipairs({ 'name', 'dispatch', 'garage', 'FRAMEWORK.GetGang', 'staff', 'billing', 'jail', 'doors', 'interact', 'crime', 'voice', 'housing', 'phoneNumber', 'spawns' }) do
            released = released and FN_BRIDGE.Provider(key) ~= 'fnb_hooktest'
        end

        return hooked and hooked19 and released, ('hooked %s, missed %s, released %s'):format(hooked, #missed > 0 and table.concat(missed, ' ') or 'none', released)
    end)

    Tier19(framework, create and one or nil)

    for _, cleanup in ipairs(cleanups) do pcall(cleanup) end
end

local function TierB(playerId)
    local FRAMEWORK, INVENTORY = FN_BRIDGE.FRAMEWORK, FN_BRIDGE.INVENTORY

    Check('GetIdentifier matches the player object', function()
        local player = FRAMEWORK.GetPlayerFromId(playerId)

        return player and FRAMEWORK.GetIdentifier(playerId) == player.identifier, tostring(FRAMEWORK.GetIdentifier(playerId))
    end)

    Check('GetJob', function()
        local job = FRAMEWORK.GetJob(playerId)

        return type(job) == 'table' and (job.type == nil or job.type == 'leo' or job.type == 'ems' or job.type == 'mechanic') or FN_BRIDGE.IsFramework('standalone'), type(job) == 'table' and tostring(job.type) or tostring(job)
    end)

    for _, account in ipairs({ 'bank', 'cash' }) do
        Check('money round trip: ' .. account, function()
            if FN_BRIDGE.IsFramework('standalone') then return 'skip' end

            local before = FRAMEWORK.GetMoney(playerId, account)
            if not FRAMEWORK.AddMoney(playerId, account, 7, 'fnb_selftest') then return false, 'AddMoney' end

            local added = FRAMEWORK.GetMoney(playerId, account)
            if not FRAMEWORK.RemoveMoney(playerId, account, 7, 'fnb_selftest') then return false, 'RemoveMoney' end

            return added == before + 7 and FRAMEWORK.GetMoney(playerId, account) == before and not FRAMEWORK.RemoveMoney(playerId, account, before + 1000000), ('%d -> %d'):format(before, added)
        end)
    end

    Check('GetNeeds', function() return type(FRAMEWORK.GetNeeds(playerId)) == 'table' end)

    local item
    for _, name in ipairs({ 'water', 'water_bottle', 'bread', 'sandwich', 'phone' }) do
        if INVENTORY.ItemExists(name) then item = name break end
    end

    Check('item round trip', function()
        if not item then return 'skip', 'no common test item exists' end

        local before = INVENTORY.GetItemCount(playerId, item)
        if not INVENTORY.CanCarry(playerId, item, 1) then return 'skip', 'inventory full' end
        INVENTORY.AddItem(playerId, item, 1)
        local added = INVENTORY.GetItemCount(playerId, item)
        INVENTORY.RemoveItem(playerId, item, 1)

        return added == before + 1 and INVENTORY.GetItemCount(playerId, item) == before, ('%d -> %d'):format(before, added)
    end)

    Check('SetMetadata round trip', function()
        if not item or not FN_BRIDGE.IsSupported('INVENTORY', 'SetMetadata') then return 'skip', 'not supported here' end

        INVENTORY.AddItem(playerId, item, 1, { fnb = 'a' })
        local slot
        for _, entry in ipairs(INVENTORY.GetPlayerItems(playerId)) do
            if entry.name == item and entry.metadata.fnb == 'a' then slot = entry.slot end
        end
        if not slot then return false, 'probe item not found' end

        INVENTORY.SetMetadata(playerId, slot, { fnb = 'b' })
        local tagged = INVENTORY.GetItemSlot(playerId, slot)
        INVENTORY.RemoveItem(playerId, item, 1, nil, slot)

        return tagged and tagged.metadata.fnb == 'b', json.encode(tagged)
    end)
end

local function Companion()
    local C = FN_COMPANION
    local saved = { on = C.on, secret = C.secret, kill = C.kill, limits = C.limits, owns = C.Owns, daily = GetConvar('fn_bridge:companion_transfer_daily', '50000') }
    local key = string.rep('selftest', 5)
    local ip = 'selftest-' .. math.random(100000000)
    local self = GetCurrentResourceName()
    local function sign(path, body, ts)
        ts = ts or os.time()
        local nonce = ('selftest%d%08d'):format(os.time(), math.random(0, 99999999))
        local sig = exports[self]:companionSign(key, ('%d\n%s\n%s\n%s\n%s'):format(ts, 'POST', path, nonce, body))
        return { method = 'POST', path = path, body = body, ip = ip, headers = { ['X-Fn-Timestamp'] = tostring(ts), ['X-Fn-Nonce'] = nonce, ['X-Fn-Signature'] = sig } }
    end

    Check('companion: a missing or short secret keeps it off', function()
        local short = C.Configure(true, 'short')
        local code = C.Handle(sign('/v1/actions', '{}'))
        return short == false and C.on == false and code == 404, ('%s %s'):format(tostring(short), tostring(code))
    end)
    C.Configure(true, key)
    C.kill = false

    Check('companion: a bad signature gets 401', function()
        local req = sign('/v1/actions', '{}')
        req.headers['X-Fn-Signature'] = string.rep('0', 64)
        local code = C.Handle(req)
        return code == 401, code
    end)
    Check('companion: an old timestamp gets 401', function()
        local code, body = C.Handle(sign('/v1/actions', '{}', os.time() - 120))
        return code == 401 and body.code == 'time', code
    end)
    Check('companion: a signed request passes and a replayed nonce gets 409', function()
        local req = sign('/v1/actions', '{}')
        local code, body = C.Handle(req)
        local again = C.Handle(req)
        local listed = false
        for _, id in ipairs(body.actions or {}) do listed = listed or id == 'bank.transfer' end
        return code == 200 and listed and again == 409, ('%s %s'):format(tostring(code), tostring(again))
    end)
    Check('companion: the kill-switch command gives 503', function()
        ExecuteCommand('fnb_companion off')
        local code = C.Handle(sign('/v1/actions', '{}'))
        ExecuteCommand('fnb_companion on')
        local after = C.Handle(sign('/v1/actions', '{}'))
        return code == 503 and after == 200, ('%s %s'):format(tostring(code), tostring(after))
    end)
    Check('companion: the rate limit gives 429', function()
        C.limits = { ip = 2, key = 600, char = 30, action = 10 }
        ip = 'selftest-rate-' .. math.random(100000000)
        local a, b, c = C.Handle(sign('/v1/actions', '{}')), C.Handle(sign('/v1/actions', '{}')), C.Handle(sign('/v1/actions', '{}'))
        C.limits = saved.limits
        ip = 'selftest-' .. math.random(100000000)
        return a == 200 and b == 200 and c == 429, ('%s %s %s'):format(a, b, c)
    end)

    local A, B
    if GetResourceState('qbx_core') == 'started' then
        local a, b = 'FNPROBE' .. os.time() .. 'A', 'FNPROBE' .. os.time() .. 'B'
        local made = pcall(function()
            for _, cid in ipairs({ a, b }) do
                MySQL.insert.await("INSERT INTO `players` (`citizenid`, `license`, `name`, `money`, `charinfo`, `job`, `position`, `metadata`) VALUES (?, 'license:fn_bridge_selftest', 'fn_bridge selftest', '{\"bank\":1000,\"cash\":0}', '{}', '{}', '{}', '{}')", { cid })
            end
        end)
        if made then A, B = a, b else pcall(MySQL.update.await, 'DELETE FROM `players` WHERE `citizenid` IN (?, ?)', { a, b }) end
    end
    local function body(t) return json.encode(t) end
    local function bank(cid) return tonumber(exports.qbx_core:GetMoney(cid, 'bank')) or 0 end

    Check('companion: a character from another Discord gets 403', function()
        if not A then return 'skip', 'needs qbx_core and a character' end
        local code = C.Handle(sign('/v1/accounts', body({ char = A, discord = 'discord:100000000000000001' })))
        return code == 403, code
    end)

    Check('companion: bank.transfer is atomic, idempotent and capped per day', function()
        if not B then return 'skip', 'needs qbx_core and two characters' end
        C.Owns = function() return true end
        local a0, b0 = bank(A), bank(B)
        local rid = 'selftest-' .. math.random(100000000)
        local function transfer(id, amount)
            return C.Handle(sign('/v1/action', body({ char = A, discord = '100000000000000001', id = id, action = 'bank.transfer', args = { to = B, amount = amount } })))
        end
        SetConvar('fn_bridge:companion_transfer_daily', '2000000000')
        local poor, poorBody = transfer(rid .. 'x', a0 + 1)
        local noChange = bank(A) == a0 and bank(B) == b0
        local ok = transfer(rid, 1)
        local dup = transfer(rid, 1)
        local moved = bank(A) == a0 - 1 and bank(B) == b0 + 1
        SetConvar('fn_bridge:companion_transfer_daily', '1')
        local capped, cappedBody = transfer(rid .. 'y', 1)
        SetConvar('fn_bridge:companion_transfer_daily', saved.daily)
        local still = bank(A) == a0 - 1 and bank(B) == b0 + 1
        if moved then
            C.Money(B, 1, false)
            C.Money(A, 1, true)
        end
        C.Owns = saved.owns
        return poor == 422 and poorBody.code == 'funds' and noChange and ok == 200 and dup == 409 and moved and capped == 422 and cappedBody.code == 'limit' and still,
            ('poor %s/%s same %s ok %s dup %s moved %s cap %s/%s'):format(poor, tostring(poorBody.code), tostring(noChange), ok, dup, tostring(moved), capped, tostring(cappedBody.code))
    end)

    Check('companion: money waits while qbx loads or saves either side (423, nothing moves)', function()
        if not B then return 'skip', 'needs qbx_core and two characters' end
        C.Owns = function() return true end
        SetConvar('fn_bridge:companion_transfer_daily', '2000000000')
        local joining = C.Joining
        local was = MySQL.scalar.await("SELECT COALESCE(DATE_FORMAT(`last_logged_out`, '%Y-%m-%d %H:%i:%s'), '') FROM `players` WHERE `citizenid` = ?", { B })
        local a0, b0 = bank(A), bank(B)
        local rid = 'selftest-' .. math.random(100000000)
        local function transfer(n)
            return C.Handle(sign('/v1/action', body({ char = A, discord = '100000000000000001', id = rid .. n, action = 'bank.transfer', args = { to = B, amount = 1 } })))
        end
        local function same(a, b) return bank(A) == a and bank(B) == b end
        local later = os.time() + 86400

        C.Unloading({ PlayerData = { citizenid = A, lastLoggedOut = later } })
        local sender, s1 = transfer('s'), same(a0, b0)
        C.saving[A] = nil
        C.Unloading({ PlayerData = { citizenid = B, lastLoggedOut = later } })
        local receiver, s2 = transfer('r'), same(a0, b0)
        MySQL.update.await('UPDATE `players` SET `last_logged_out` = ? WHERE `citizenid` = ?', { C.saving[B], B })
        local landed, s3, cleared = transfer('l'), same(a0 - 1, b0 + 1), C.saving[B] == nil
        C.Joining = function() return true end
        local lobby, s4 = transfer('j'), same(a0 - 1, b0 + 1)
        C.Joining = joining
        local nobody = C.Joining('license:selftest') == false

        if landed == 200 then
            C.Money(B, 1, false)
            C.Money(A, 1, true)
        end
        MySQL.update.await("UPDATE `players` SET `last_logged_out` = NULLIF(?, '') WHERE `citizenid` = ?", { was or '', B })
        C.saving[A], C.saving[B], C.Owns = nil, nil, saved.owns
        return sender == 423 and receiver == 423 and landed == 200 and lobby == 423 and s1 and s2 and s3 and s4 and cleared and nobody,
            ('sender %s/%s receiver %s/%s landed %s/%s/%s lobby %s/%s nobody %s'):format(sender, tostring(s1), receiver, tostring(s2), landed, tostring(s3), tostring(cleared), lobby, tostring(s4), tostring(nobody))
    end)

    Check('companion: a refund that could not land waits in the ledger and lands once the account is free', function()
        if not A then return 'skip', 'needs qbx_core and a character' end
        local rid = 'selftest-' .. math.random(100000000)
        local id = MySQL.insert.await("INSERT INTO `fn_companion_actions` (`request_id`, `char_id`, `action`, `status`) VALUES (?, ?, 'bank.transfer', 'failed')", { rid, A })
        local a0 = bank(A)
        local owed = C.Owe(A, 3, rid) and not C.Owe(A, 3, rid)
        C.Unloading({ PlayerData = { citizenid = A, lastLoggedOut = os.time() + 86400 } })
        C.Refunds()
        local waited = bank(A) == a0
        C.saving[A] = nil
        C.Refunds()
        C.Refunds()
        local landed = bank(A) == a0 + 3
        local status = MySQL.scalar.await('SELECT `status` FROM `fn_companion_actions` WHERE `request_id` = ?', { '~' .. id })
        if bank(A) > a0 then C.Money(A, bank(A) - a0, false) end
        MySQL.update.await('DELETE FROM `fn_companion_actions` WHERE `request_id` IN (?, ?)', { rid, '~' .. id })
        return owed and waited and landed and status == 'done', ('owed %s waited %s landed %s status %s'):format(tostring(owed), tostring(waited), tostring(landed), tostring(status))
    end)

    Check('companion: a refund that throws goes back to pending and 50 failing refunds do not block a newer one', function()
        if not A then return 'skip', 'needs qbx_core and a character' end
        local tag, a0, state, q, vals = 'selftest-r' .. math.random(100000000), bank(A), C.State, {}, {}
        for i = 1, 50 do q[i], vals[i] = "(?, 'selftest-nobody', 'bank.refund', 1, 'pending')", '~' .. tag .. '-' .. i end
        MySQL.insert.await('INSERT INTO `fn_companion_actions` (`request_id`, `char_id`, `action`, `amount`, `status`) VALUES ' .. table.concat(q, ', '), vals)
        MySQL.insert.await("INSERT INTO `fn_companion_actions` (`request_id`, `char_id`, `action`, `amount`, `status`) VALUES (?, ?, 'bank.refund', 3, 'pending')", { '~' .. tag .. '-A', A })
        local function status() return MySQL.scalar.await('SELECT `status` FROM `fn_companion_actions` WHERE `request_id` = ?', { '~' .. tag .. '-A' }) end
        C.State = function(cid) if cid == A then error('selftest') end return state(cid) end
        local ok1 = pcall(function() for _ = 1, 3 do C.Refunds() end end)
        local after = status()
        C.State = state
        local ok2 = pcall(function() for _ = 1, 3 do C.Refunds() end end)
        local landed, done = bank(A) == a0 + 3, status()
        if bank(A) > a0 then C.Money(A, bank(A) - a0, false) end
        MySQL.update.await('DELETE FROM `fn_companion_actions` WHERE `request_id` LIKE ?', { '~' .. tag .. '-%' })
        return ok1 and ok2 and after == 'pending' and landed and done == 'done', ('rounds %s/%s after throw %s landed %s status %s'):format(tostring(ok1), tostring(ok2), tostring(after), tostring(landed), tostring(done))
    end)

    Check('companion: CharacterBank adds, takes only what is there and waits on a save', function()
        if not A then return 'skip', 'needs qbx_core and a character' end
        local x = exports[self]
        local a0 = bank(A)
        local junk = select(2, x:CharacterBank(A, 0 / 0)) == 'input' and select(2, x:CharacterBank(A, 0)) == 'input' and select(2, x:CharacterBank(A, 1.5)) == 'input'
            and select(2, x:CharacterBank(A, math.huge)) == 'input' and select(2, x:CharacterBank(1, 5)) == 'input' and select(2, x:CharacterBank(A, '5')) == 'input'
        local add = x:CharacterBank(A, 7, 'selftest') == true and bank(A) == a0 + 7
        local poor = select(2, x:CharacterBank(A, -(a0 + 8))) == 'funds' and bank(A) == a0 + 7
        C.Unloading({ PlayerData = { citizenid = A, lastLoggedOut = os.time() + 86400 } })
        local wait = select(2, x:CharacterBank(A, -7)) == 'busy' and bank(A) == a0 + 7
        C.saving[A] = nil
        local take = x:CharacterBank(A, -7, 'selftest') == true and bank(A) == a0
        return junk and add and poor and wait and take, ('junk %s add %s poor %s busy %s take %s'):format(tostring(junk), tostring(add), tostring(poor), tostring(wait), tostring(take))
    end)

    C.Owns, C.limits, C.kill = saved.owns, saved.limits, saved.kill
    C.on, C.secret = saved.on, saved.secret
    SetConvar('fn_bridge:companion_transfer_daily', saved.daily)
    pcall(MySQL.update.await, "DELETE FROM `fn_companion_actions` WHERE `request_id` LIKE 'selftest-%'")
    pcall(MySQL.update.await, "DELETE FROM `fn_bridge_nonces` WHERE `nonce` LIKE 'selftest%'")
    if A then pcall(MySQL.update.await, 'DELETE FROM `players` WHERE `citizenid` IN (?, ?)', { A, B }) end
end

RegisterCommand('fnb_selftest', function(source, args)
    if source ~= 0 then return end
    if not FN_BRIDGE.IsReady() then return print('fn_bridge is not ready yet') end

    Tally = { pass = 0, fail = 0, skip = 0 }
    local playerId = tonumber(args[1])

    CreateThread(function()
        if args[1] == 'companion' then
            Companion()
            return print(('fnb_selftest companion: %d passed, %d failed, %d skipped'):format(Tally.pass, Tally.fail, Tally.skip))
        end
        Adapters()
        Logging()
        Locales()
        Game()
        if playerId then TierB(playerId) else TierA() end
        print(('fnb_selftest %s: %d passed, %d failed, %d skipped'):format(FN_BRIDGE.frameworkName, Tally.pass, Tally.fail, Tally.skip))
    end)
end, true)
