local resourceName = GetCurrentResourceName()
FnBridgeAmericasM = GetGameName and GetGameName() == 'gta6' or type(Compat) == 'table' and type(Compat.InstallGlobals) == 'function' or false
local onAmericasM = FnBridgeAmericasM
if onAmericasM and not FnBridgePlatformShim then
    FnBridgePlatformShim = true
    -- AmericasM builds a new proxy on every exports[res] and drops a leading self only when it is that proxy, so exports[res][fn](exports[res], ...) passed the proxy on as the first argument; one proxy per resource keeps every call form working.
    local NativeExports, ExportProxies = exports, {}
    exports = setmetatable({}, {
        __call = function(_, ...) return NativeExports(...) end,
        __index = function(_, res)
            local proxy = NativeExports[res]
            ExportProxies[res] = proxy ~= nil and (ExportProxies[res] or proxy) or nil
            return ExportProxies[res]
        end,
    })
    local TrimIdiom, match, gsub = '^%s*(.-)%s*$', string.match, string.gsub
    local function Trimmed(s)
        local from = s:find('%S')
        if not from then return '' end
        local to = #s
        while s:sub(to, to):find('%s') do to = to - 1 end
        return s:sub(from, to)
    end
    rawset(string, 'match', function(s, pattern, ...)
        if pattern == TrimIdiom and type(s) == 'string' and select('#', ...) == 0 then return Trimmed(s) end
        return match(s, pattern, ...)
    end)
    rawset(string, 'gsub', function(s, pattern, repl, ...)
        if pattern == TrimIdiom and repl == '%1' and type(s) == 'string' and select('#', ...) == 0 then return Trimmed(s), 1 end
        return gsub(s, pattern, repl, ...)
    end)
    if (IsDuplicityVersion and IsDuplicityVersion()) or TriggerClientEvent ~= nil then SetRoutingBucketPopulationEnabled = function() end end
    if type(CreateThread) == 'function' and type(SetTimeout) == 'function' then
        local nativeCreate, nativeLater, corePcall, queue, pumping = CreateThread, SetTimeout, pcall, {}, false
        local function Now() return GetGameTimer and GetGameTimer() or os.time() * 1000 end
        local function Step(t)
            local res = table.pack(coroutine.resume(t.co))
            while res[1] and coroutine.status(t.co) == 'suspended' and res[2] ~= '__cta_wait__' do
                res = table.pack(coroutine.resume(t.co, coroutine.yield(table.unpack(res, 2, res.n))))
            end
            if not res[1] then print(('^1[%s] %s^0'):format(resourceName, tostring(res[2]))) end
            if coroutine.status(t.co) == 'dead' then return false end
            t.wake = Now() + (tonumber(res[3]) or 0)
            return true
        end
        local function Pump()
            while true do
                local i, nextAt = 1, nil
                while queue[i] do
                    local t = queue[i]
                    if t.wake > Now() or Step(t) then
                        nextAt = math.min(nextAt or t.wake, t.wake)
                        i = i + 1
                    else
                        table.remove(queue, i)
                    end
                end
                Wait(nextAt and math.max(0, math.min(nextAt - Now(), 500)) or 1000)
            end
        end
        local function Spill(native, ms, fn, ...)
            if not pumping then pumping = corePcall(nativeCreate, Pump) end
            local res = table.pack(corePcall(native, ...))
            if res[1] then return table.unpack(res, 2, res.n) end
            if not pumping or type(fn) ~= 'function' or not tostring(res[2]):find('maximum active threads', 1, true) then error(res[2], 0) end
            queue[#queue + 1] = { co = coroutine.create(fn), wake = Now() + ms }
        end
        CreateThread = function(fn) return Spill(nativeCreate, 0, fn, fn) end
        SetTimeout = function(ms, fn) return Spill(nativeLater, tonumber(ms) or 0, fn, ms, fn) end
        if type(Citizen) == 'table' then
            if Citizen.CreateThread == nativeCreate then Citizen.CreateThread = CreateThread end
            if Citizen.SetTimeout == nativeLater then Citizen.SetTimeout = SetTimeout end
        end
    end
    local probe = coroutine.create(function() return pcall(coroutine.yield, true) end)
    local _, yields = coroutine.resume(probe)
    if yields ~= true then
        local nativePcall, nativeXpcall = pcall, xpcall
        local function Protected(fn, ...)
            local co = coroutine.create(fn)
            local res = table.pack(coroutine.resume(co, ...))
            while res[1] and coroutine.status(co) ~= 'dead' do
                res = table.pack(coroutine.resume(co, coroutine.yield(table.unpack(res, 2, res.n))))
            end
            return co, res
        end
        pcall = function(fn, ...)
            if type(fn) ~= 'function' or not coroutine.isyieldable() then return nativePcall(fn, ...) end
            local _, res = Protected(fn, ...)
            return table.unpack(res, 1, res.n)
        end
        xpcall = function(fn, handler, ...)
            if type(fn) ~= 'function' or not coroutine.isyieldable() then return nativeXpcall(fn, handler, ...) end
            local co, res = Protected(fn, ...)
            if res[1] then return table.unpack(res, 1, res.n) end
            if debug and handler == debug.traceback then return false, debug.traceback(co, res[2]) end
            return false, select(2, nativePcall(handler, res[2]))
        end
    end
    if AddEventHandler then
        -- The platform counts every handler against 128 per resource and has no RemoveEventHandler:
        -- one platform handler per event name runs ours.
        local nativeAdd, nativeNet, lists = AddEventHandler, RegisterNetEvent, {}
        local function Dispatch(name)
            return function(...)
                local failed
                for _, entry in ipairs({ table.unpack(lists[name]) }) do
                    if not entry.removed then
                        local ok, err = pcall(entry.fn, ...)
                        if not ok then failed = failed or err end
                    end
                end
                if failed then error(failed, 0) end
            end
        end
        AddEventHandler = function(name, fn)
            if not lists[name] then
                -- The platform resolves exports itself and never raises __cfx_export_* events.
                if not tostring(name):find('__cfx_export_', 1, true) then nativeAdd(name, Dispatch(name)) end
                lists[name] = {}
            end
            local entry = { name = name, fn = fn }
            lists[name][#lists[name] + 1] = entry
            return entry
        end
        RemoveEventHandler = function(entry)
            local list = type(entry) == 'table' and lists[entry.name]
            if not list then return end
            for i = #list, 1, -1 do
                if list[i] == entry then entry.removed = true table.remove(list, i) end
            end
        end
        if nativeNet then
            RegisterNetEvent = function(name, fn)
                nativeNet(name)
                if fn then return AddEventHandler(name, fn) end
            end
        end
    end
    if type(GlobalState) == 'table' and GlobalState.set == nil then
        local native = GlobalState
        local methods = {
            set = function(_, key, value) native[key] = value end,
            get = function(_, key) return native[key] end,
        }
        GlobalState = setmetatable({}, {
            __index = function(_, key) return methods[key] or native[key] end,
            __newindex = function(_, key, value) native[key] = value end,
        })
    end
    if type(MySqlExecute) == 'function' then
        local Units = { SECOND = 'seconds', MINUTE = 'minutes', HOUR = 'hours', DAY = 'days', WEEK = 'days', MICROSECOND = 'seconds', MONTH = 'months', YEAR = 'years' }
        local Seconds = { SECOND = 1, MINUTE = 60, HOUR = 3600, DAY = 86400 }
        local Formats = { Y = '%Y', m = '%m', d = '%d', H = '%H', i = '%M', s = '%S', F = '%f', ['%'] = '%%' }
        local function Ci(word)
            return (word:gsub('%a', function(c) return '[' .. c:upper() .. c:lower() .. ']' end))
        end
        local function Trim(s)
            local from = s:find('%S')
            if not from then return '' end
            local to = #s
            while s:sub(to, to):find('%s') do to = to - 1 end
            return s:sub(from, to)
        end
        local function Word(upper, word, from)
            while true do
                local a, b = upper:find(word, from, true)
                if not a then return nil end
                if not upper:sub(a - 1, a - 1):find('[%w_]') and not upper:sub(b + 1, b + 1):find('[%w_]') then return a, b end
                from = b + 1
            end
        end
        local function Tokens(s, n)
            local out, pos = {}, 1
            for i = 1, n do
                local a, b = s:find('%S+', pos)
                if not a then return nil end
                out[i], pos = s:sub(a, b), b + 1
            end
            return out, pos
        end
        local function Quoted(s, a)
            local q, i = s:sub(a, a), a + 1
            while i <= #s do
                local c = s:sub(i, i)
                if c == '\\' and q ~= '`' then i = i + 2
                elseif c == q and s:sub(i + 1, i + 1) == q then i = i + 2
                elseif c == q then return i
                else i = i + 1 end
            end
            return #s
        end
        local function Close(s, at)
            local depth, i = 0, at
            while i <= #s do
                local c = s:sub(i, i)
                if c == "'" or c == '"' or c == '`' then i = Quoted(s, i)
                elseif c == '(' then depth = depth + 1 elseif c == ')' then
                    depth = depth - 1
                    if depth == 0 then return i end
                end
                i = i + 1
            end
        end
        local function Split(s)
            local out, depth, from, i = {}, 0, 1, 1
            while i <= #s do
                local c = s:sub(i, i)
                if c == "'" or c == '"' or c == '`' then i = Quoted(s, i)
                elseif c == '(' then depth = depth + 1 elseif c == ')' then depth = depth - 1
                elseif c == ',' and depth == 0 then
                    out[#out + 1] = Trim(s:sub(from, i - 1))
                    from = i + 1
                end
                i = i + 1
            end
            out[#out + 1] = Trim(s:sub(from))
            return out
        end
        local function Shift(base, sign, amount, unit)
            unit = unit:upper()
            if not Units[unit] then return nil end
            if unit == 'WEEK' then amount = '(' .. amount .. ') * 7' end
            if unit == 'MICROSECOND' then amount = '(' .. amount .. ') / 1000000.0' end
            local upper = base:upper()
            local fn = (upper:match('^CURDATE') or upper:match('^CURRENT_DATE') or upper:match('^UTC_DATE')) and 'date' or 'datetime'
            local value = sign == '-' and '(-(' .. amount .. '))' or '(' .. amount .. ')'
            return ("%s(%s, %s || ' %s')"):format(fn, base, value, Units[unit])
        end
        local function Calls(s, name, build)
            local from = 1
            while true do
                local a, b = s:find('%f[%w_]' .. Ci(name) .. '%s*%(', from)
                if not a then return s end
                local close = Close(s, b)
                local rep = close and build(Split(s:sub(b + 1, close - 1)))
                if rep then
                    s = s:sub(1, a - 1) .. rep .. s:sub(close + 1)
                    from = a
                else
                    from = b + 1
                end
            end
        end
        local function DateCall(sign)
            return function(args)
                local arg = args[2] or ''
                if #args ~= 2 or arg:sub(1, 8):upper() ~= 'INTERVAL' or not arg:sub(9, 9):find('%s') then return nil end
                local rest = Trim(arg:sub(9))
                local unit = rest:match('(%a+)$')
                if not unit or not rest:sub(#rest - #unit, #rest - #unit):find('%s') then return nil end
                local amount = Trim(rest:sub(1, #rest - #unit))
                return amount ~= '' and Shift(args[1], sign, amount, unit)
            end
        end
        local function Infix(s)
            local from = 1
            while true do
                local a, b = s:find('[%+%-]%s*' .. Ci('INTERVAL') .. '%f[^%w_]', from)
                if not a then return s end
                local at = s:find('%S', b + 1)
                local amount, stop
                local name = at and s:match('^[%a_][%w_]*', at)
                local call = name and s:find('%S', at + #name)
                if call and s:sub(call, call) ~= '(' then call = nil end
                if at and (call or s:sub(at, at) == '(') then
                    stop = Close(s, call or at)
                    amount = stop and s:sub(at, stop)
                elseif at then
                    amount, stop = s:match('^(%S+)()', at)
                    stop = stop - 1
                end
                local unit, after
                local word = amount and s:find('%S', stop + 1)
                if word and word > stop + 1 then unit, after = s:match('^(%a+)()', word) end
                local i = a - 1
                while i > 0 and s:sub(i, i):match('%s') do i = i - 1 end
                local last = i
                if s:sub(i, i) == ')' then
                    local depth = 0
                    while i > 0 do
                        local c = s:sub(i, i)
                        if c == ')' then depth = depth + 1 elseif c == '(' then
                            depth = depth - 1
                            if depth == 0 then break end
                        end
                        i = i - 1
                    end
                    i = i - 1
                end
                while i > 0 and s:sub(i, i):match('[%w_%.`]') do i = i - 1 end
                local shifted = unit and last > i and Shift(s:sub(i + 1, last), s:sub(a, a), amount, unit)
                if shifted then
                    s = s:sub(1, i) .. shifted .. s:sub(after)
                    from = i + #shifted + 1
                else
                    from = b + 1
                end
            end
        end
        local function Joined(s)
            local t, pos = Tokens(s, 5)
            if t and t[1]:upper() == 'DELETE' and t[3]:upper() == 'FROM' and t[2] == t[5] and t[2]:find('^[%w_]+$') and t[4]:find('^[%w_`]+$') then
                local rest = Trim(s:sub(pos))
                if rest ~= '' then
                    return ('DELETE FROM %s WHERE rowid IN (SELECT %s.rowid FROM %s %s %s)'):format(t[4], t[2], t[4], t[2], rest)
                end
            end
            t, pos = Tokens(s, 7)
            if not t or t[1]:upper() ~= 'UPDATE' or t[4]:upper() ~= 'JOIN' or t[7]:upper() ~= 'ON' then return s end
            local target, a, joined, b = t[2], t[3], t[5], t[6]
            if not (target:find('^[%w_`]+$') and a:find('^[%w_]+$') and joined:find('^[%w_`]+$') and b:find('^[%w_]+$')) then return s end
            local rest = s:sub(pos)
            local upper = rest:upper()
            local sa, sb = Word(upper, 'SET', 1)
            local wa, wb = Word(upper, 'WHERE', (sb or 0) + 1)
            if not sa or not wa then return s end
            local on, set, where = Trim(rest:sub(1, sa - 1)), Trim(rest:sub(sb + 1, wa - 1)), Trim(rest:sub(wb + 1))
            if on == '' or set == '' or where == '' or (on:find('?', 1, true) and set:find('?', 1, true)) then return s end
            local parts = Split(set)
            for i, part in ipairs(parts) do
                local eq = part:find('=', 1, true)
                local owner, column = Trim(part:sub(1, (eq or 1) - 1)):match('^([%w_]+)%.([%w_`]+)$')
                local value = eq and Trim(part:sub(eq + 1)) or ''
                if owner ~= a or value == '' then return s end
                parts[i] = column .. ' = ' .. value
            end
            return ('UPDATE %s AS %s SET %s FROM %s AS %s WHERE (%s) AND (%s)'):format(target, a, table.concat(parts, ', '), joined, b, on, where)
        end
        local function Unquoted(s, pattern, repl)
            local out, from = {}, 1
            while from <= #s do
                local a = s:find('[\'"]', from)
                out[#out + 1] = (s:sub(from, (a or 0) - 1):gsub(pattern, repl))
                if not a then break end
                local q, i = s:sub(a, a), a + 1
                while i <= #s do
                    local c = s:sub(i, i)
                    if c == '\\' then
                        i = i + 2
                    elseif c == q and s:sub(i + 1, i + 1) == q then
                        i = i + 2
                    elseif c == q then
                        break
                    else
                        i = i + 1
                    end
                end
                out[#out + 1] = s:sub(a, i)
                from = i + 1
            end
            return table.concat(out)
        end
        local Constraints = { PRIMARY = true, UNIQUE = true, CONSTRAINT = true, FOREIGN = true, CHECK = true }
        local function Columns(s)
            local open = s:sub(1, 40):upper():find('^%s*CREATE%s+TABLE%f[^%w_]') and s:find('(', 1, true)
            local close = open and Close(s, open)
            if not close then return s end
            local cols, keys, moved = {}, {}, false
            for _, part in ipairs(Split(s:sub(open + 1, close - 1))) do
                if Constraints[(part:match('^[%w_]+') or ''):upper()] then keys[#keys + 1] = part else
                    local at = part:upper():find(' AFTER ', 1, true)
                    local bare = at and Trim(part:sub(at + 7)):find('^[%w_`]+$') and Trim(part:sub(1, at)) or part
                    moved = moved or bare ~= part or #keys > 0
                    cols[#cols + 1] = bare
                end
            end
            if not moved then return s end
            for _, key in ipairs(keys) do cols[#cols + 1] = key end
            return s:sub(1, open) .. ' ' .. table.concat(cols, ' , ') .. ' ' .. s:sub(close)
        end
        local function Indexed(s)
            local upper = s:upper()
            local alter, alterEnd = Word(upper, 'ALTER', 1)
            if alter ~= upper:find('%S') then return s end
            local tbl, tblEnd = Word(upper, 'TABLE', alterEnd + 1)
            local add, addEnd = Word(upper, 'ADD', (tblEnd or #upper) + 1)
            if not tbl or not add or Trim(upper:sub(alterEnd + 1, tbl - 1)) ~= '' then return s end
            local kind, kindEnd = Word(upper, 'INDEX', addEnd + 1)
            if not kind then kind, kindEnd = Word(upper, 'KEY', addEnd + 1) end
            if not kind or Trim(upper:sub(addEnd + 1, kind - 1)) ~= '' or Word(upper, 'ADD', kindEnd + 1) then return s end
            local rest = Trim(s:sub(kindEnd + 1))
            local open = rest:find('(', 1, true)
            local name, target = Trim(rest:sub(1, (open or 1) - 1)), Trim(s:sub(tblEnd + 1, add - 1))
            if not open or not (name:gsub('`', '')):find('^[%w_]+$') or not (target:gsub('`', '')):find('^[%w_]+$') then return s end
            return ('CREATE INDEX IF NOT EXISTS %s ON %s %s'):format(name, target, rest:sub(open))
        end
        local function Limited(s)
            local upper = s:upper()
            local verb = upper:find('%S')
            local update = verb and Word(upper, 'UPDATE', 1) == verb
            if not verb or not update and Word(upper, 'DELETE', 1) ~= verb then return s end
            local where, whereEnd = Word(upper, 'WHERE', 1)
            if not where or not Word(upper, 'LIMIT', whereEnd + 1) or Word(upper, 'SELECT', 1) or Word(upper, 'JOIN', 1) then return s end
            local from, to = verb + 6, where - 1
            if update then
                to = (Word(upper, 'SET', from) or 0) - 1
            else
                from = select(2, Word(upper, 'FROM', from))
                from = from and from + 1
            end
            local name = from and to > from and Trim(s:sub(from, to))
            if not name or not (name:gsub('`', '')):find('^[%w_]+$') then return s end
            return ('%s WHERE rowid IN (SELECT rowid FROM %s WHERE %s)'):format(Trim(s:sub(1, where - 1)), name, Trim(s:sub(whereEnd + 1)))
        end
        local function Extracted(e)
            local open = select(2, e:find('^' .. Ci('JSON_EXTRACT') .. '%s*%('))
            return open ~= nil and Close(e, open) == #e
        end
        local Folds = {}
        for chars, base in ('ÀÁÂÃÄÅàáâãäåĂăĄą=a ÇçĆćČč=c ĎďĐđ=d ÈÉÊËèéêëĘęĚě=e Ğğ=g ÌÍÎÏìíîïİı=i ĹĺĽľŁł=l ÑñŃńŇň=n ÒÓÔÕÖØòóôõöøŐő=o ŔŕŘř=r ŚśŞşŠš=s ŢţŤť=t ÙÚÛÜùúûüŮůŰű=u Ýýÿ=y ŹźŻżŽž=z ß=ss Ææ=ae Œœ=oe'):gmatch('(%S+)=(%a+)') do
            for c in chars:gmatch('[\194-\244][\128-\191]+') do Folds[#Folds + 1] = ("'%s', '%s')"):format(c, base) end
        end
        local function Fold(x)
            return ('replace('):rep(#Folds) .. 'lower(' .. x .. '), ' .. table.concat(Folds, ', ')
        end
        local function Operand(s, mask, i, step)
            while mask:sub(i, i):find('%s') do i = i + step end
            local c = mask:sub(i, i)
            if c == '' then return nil end
            if step > 0 and c == '?' then return i, i end
            if step > 0 and c == '(' then return i, Close(s, i) or #s end
            if c == "'" or c == '"' or c == '`' then
                if step > 0 then return i, Quoted(s, i) end
                local j = i - 1
                while j > 0 and mask:sub(j, j) ~= c do j = j - 1 end
                if j < 1 then return nil end
                return j, i
            end
            local open, close
            if step < 0 and c == ')' then
                local depth, j = 0, i
                while j > 0 do
                    local d = mask:sub(j, j)
                    if d == ')' then depth = depth + 1 elseif d == '(' then depth = depth - 1 end
                    if depth == 0 then break end
                    j = j - 1
                end
                if j < 1 then return nil end
                open, close = j, i
            end
            local a, b = open or i, close or i
            if step < 0 then
                while mask:sub(a - 1, a - 1):find('[%w_.`]') do a = a - 1 end
            else
                while mask:sub(b + 1, b + 1):find('[%w_.`]') do b = b + 1 end
                if mask:sub(b + 1, b + 1) == '(' then b = Close(s, b + 1) or #s end
            end
            if a > b or not mask:sub(a, b):find('[%w_?)`\'"]') then return nil end
            return a, b
        end
        local function Collated(s)
            local from = 1
            while true do
                local i, parts = 1, {}
                while i <= #s do
                    local c = s:sub(i, i)
                    if c == "'" or c == '"' or c == '`' then
                        local e = Quoted(s, i)
                        parts[#parts + 1] = c .. ('_'):rep(math.max(0, e - i - 1)) .. (e > i and s:sub(e, e) or '')
                        i = e + 1
                    else
                        parts[#parts + 1] = c
                        i = i + 1
                    end
                end
                local mask = table.concat(parts)
                local a, b = mask:find('%f[%w_]' .. Ci('COLLATE') .. '%f[^%w_]', from)
                if not a then return s end
                local at = mask:find('%S', b + 1)
                local name = at and at > b + 1 and mask:match('^[%w_]+', at) or ''
                b = at and at + #name - 1 or b
                if not name:lower():find('^utf8mb4_') then
                    from = b + 1
                elseif not name:lower():find('_ci$') then
                    s = s:sub(1, a - 1) .. 'COLLATE BINARY' .. s:sub(b + 1)
                    from = a + 14
                else
                    local la, lb = Operand(s, mask, a - 1, -1)
                    local folded, after
                    if la then
                        local nx = mask:find('%S', b + 1)
                        local op = nx and mask:match('^[=<>!]+', nx)
                        local ra, rb
                        if op == '=' or op == '<>' or op == '!=' then ra, rb = Operand(s, mask, nx + #op, 1) end
                        local left = Fold(s:sub(la, lb))
                        if ra then
                            local mid = ' ' .. op .. ' '
                            folded = s:sub(1, la - 1) .. left .. mid .. Fold(s:sub(ra, rb)) .. s:sub(rb + 1)
                            after = la + #left + #mid
                        else
                            folded = s:sub(1, la - 1) .. left .. s:sub(b + 1)
                            after = la + #left
                        end
                    end
                    if folded and #folded <= 16384 - 1024 then
                        s, from = folded, after
                    else
                        s = s:sub(1, a - 1) .. 'COLLATE NOCASE' .. s:sub(b + 1)
                        from = a + 14
                    end
                end
            end
        end
        local function Dialect(sql)
            if type(sql) ~= 'string' then return sql end
            local s = Calls(Columns(Limited(Indexed(sql))), 'CURRENT_TIMESTAMP', function(args)
                return #args == 1 and args[1]:find('^%d+$') and 'CURRENT_TIMESTAMP'
            end)
            s = Calls(s, 'NOW', function(args)
                return #args == 1 and args[1]:find('^%d+$') and 'NOW()'
            end)
            s = s:gsub('%f[%w_]' .. Ci('GREATEST') .. '%s*%(', 'MAX('):gsub('%f[%w_]' .. Ci('LEAST') .. '%s*%(', 'MIN(')
            s = Calls(s, 'FROM_UNIXTIME', function(args)
                return #args == 1 and ("datetime(%s, 'unixepoch')"):format(args[1])
            end)
            s = Calls(s, 'TIMESTAMPDIFF', function(args)
                local per = #args == 3 and Seconds[args[1]:upper()]
                return per and ("((CAST(strftime('%%s', %s) AS INTEGER) - CAST(strftime('%%s', %s) AS INTEGER)) / %d)"):format(args[3], args[2], per)
            end)
            s = Calls(s, 'FLOOR', function(args)
                return #args == 1 and ('(CAST(%s AS INTEGER) - ((%s) < CAST(%s AS INTEGER)))'):format(args[1], args[1], args[1])
            end)
            s = Calls(s, 'DATE_FORMAT', function(args)
                if #args ~= 2 or not args[2]:find("^'[^']*'$") then return nil end
                local known = true
                local fmt = args[2]:gsub('%%s%.%%f', '%%F'):gsub('%%(.)', function(c)
                    known = known and Formats[c] ~= nil
                    return Formats[c]
                end)
                return known and ('strftime(%s, %s)'):format(fmt, args[1])
            end)
            s = Calls(s, 'JSON_UNQUOTE', function(args)
                if #args ~= 1 or Extracted(args[1]) then return #args == 1 and args[1] end
                local open = select(2, args[1]:find('^' .. Ci('COALESCE') .. '%s*%('))
                if not open or Close(args[1], open) ~= #args[1] then return nil end
                for _, part in ipairs(Split(args[1]:sub(open + 1, -2))) do
                    if not Extracted(part) then return nil end
                end
                return args[1]
            end)
            s = Calls(s, 'CONVERT', function(args)
                local a, b = Word(#args == 1 and args[1]:upper() or '', 'USING', 1)
                return a and Trim(args[1]:sub(b + 1)):find('^[%w_]+$') and ('(%s)'):format(Trim(args[1]:sub(1, a - 1)))
            end)
            if not s:find('^%s*' .. Ci('CREATE')) and not s:find('^%s*' .. Ci('ALTER')) then
                s = Collated(s)
            end
            s = Calls(s, 'DATE_ADD', DateCall('+'))
            s = Calls(s, 'DATE_SUB', DateCall('-'))
            s = Unquoted(s, '%f[%w_]' .. Ci('players') .. '%f[^%w_]', 'players_n')
            s = Unquoted(s, '<=>', ' IS ')
            return Joined(Infix(s))
        end
        local function Restore(rows, cols)
            if type(rows) ~= 'table' or type(cols) ~= 'table' then return rows, cols end
            for i, name in ipairs(cols) do
                if name == 'players_n' then cols[i] = 'players' end
            end
            for _, row in ipairs(rows) do
                if type(row) == 'table' and row.players_n ~= nil then row.players, row.players_n = row.players_n, nil end
            end
            return rows, cols
        end
        local execute = MySqlExecute
        local Fields = { ['1'] = 'one', TABLE_NAME = 'table', COLUMN_NAME = 'column', IS_NULLABLE = 'nullable', COLUMN_DEFAULT = 'none', EXTRA = 'none', DATA_TYPE = 'none' }
        local function Missing(err)
            local low = tostring(err):lower()
            if low:find('no such table', 1, true) or low:find('no such column', 1, true) then return true end
            error(err, 0)
        end
        local function Try(sql)
            local ok, res, list = pcall(execute, Dialect(sql))
            for _ = 1, 600 do
                if ok or not (Wait and coroutine.isyieldable() and tostring(res):find('maximum DB calls per tick', 1, true)) then break end
                Wait(0)
                ok, res, list = pcall(execute, Dialect(sql))
            end
            return ok, res, list
        end
        local function Exists(sql)
            local ok, err = Try(sql)
            return ok or not Missing(err)
        end
        local function Conditions(s)
            local out, from, at = {}, 1, 1
            local upper = s:upper()
            while true do
                local a, b = Word(upper, 'AND', at)
                if not a then break end
                local before = s:sub(from, a - 1)
                if select(2, before:gsub('%(', '')) == select(2, before:gsub('%)', '')) then
                    out[#out + 1] = Trim(before)
                    from = b + 1
                end
                at = b + 1
            end
            out[#out + 1] = Trim(s:sub(from))
            return out
        end
        local function Probe(sql, params)
            local s = sql:gsub('`', '')
            local upper = s:upper()
            local a, b = upper:find('INFORMATION_SCHEMA.', 1, true)
            if not a or upper:find('INFORMATION_SCHEMA.', b, true) then return end
            local pick, from = Word(upper, 'SELECT', 1), Word(upper, 'FROM', 1)
            if pick ~= upper:find('%S') or not from or Trim(upper:sub(from + 4, a - 1)) ~= '' then return end
            if Word(upper, 'STATISTICS', b + 1) == b + 1 then return {} end
            local columns = Word(upper, 'COLUMNS', b + 1) == b + 1
            if not columns and Word(upper, 'TABLES', b + 1) ~= b + 1 then return end
            local where, whereEnd = Word(upper, 'WHERE', b + 1)
            if not where or Trim(upper:sub(b + (columns and 8 or 7), where - 1)) ~= '' then return end
            if Word(upper, 'GROUP', whereEnd) then return end
            local tail = #s + 1
            for _, word in ipairs({ 'ORDER', 'LIMIT' }) do
                local at = Word(upper, word, whereEnd)
                if at and at < tail then tail = at end
            end
            local limit = Word(upper, 'LIMIT', whereEnd)
            limit = limit and tonumber((Tokens(upper:sub(limit + 5), 1) or {})[1])
            local items, keys, counts = {}, {}, 0
            for i, item in ipairs(Split(s:sub(pick + 6, from - 1))) do
                local as, asEnd = Word(item:upper(), 'AS', 1)
                local expr = Trim(as and item:sub(1, as - 1) or item):upper()
                local kind = expr:sub(1, 6) == 'COUNT(' and 'count' or Fields[expr]
                if not kind or kind == 'column' and not columns or (kind == 'nullable' or kind == 'none') and not columns then return end
                items[i], keys[i] = kind, as and Trim(item:sub(asEnd + 1)) or item
                if kind == 'count' then counts = counts + 1 end
            end
            if counts > 0 and counts < #items then return end
            local names, cols, used = nil, nil, 0
            for _, cond in ipairs(Conditions(s:sub(whereEnd + 1, tail - 1))) do
                local cu = cond:upper()
                local eq = cond:find('=', 1, true)
                local into, intoEnd = Word(cu, 'IN', 1)
                local field, values
                if eq and (not into or eq < into) then
                    field, values = Trim(cu:sub(1, eq - 1)), { Trim(cond:sub(eq + 1)) }
                elseif into then
                    local list = Trim(cond:sub(intoEnd + 1))
                    if list:sub(1, 1) ~= '(' or Close(list, 1) ~= #list then return end
                    field, values = Trim(cu:sub(1, into - 1)), Split(list:sub(2, -2))
                else
                    return
                end
                local found = {}
                for _, value in ipairs(values) do
                    local quote = value:sub(1, 1)
                    if value == '?' then
                        used = used + 1
                        found[#found + 1] = type(params) == 'table' and params[used] or nil
                    elseif #value > 1 and (quote == "'" or quote == '"') and value:sub(-1) == quote then
                        found[#found + 1] = value:sub(2, -2)
                    elseif field == 'TABLE_SCHEMA' then
                        used = used + select(2, value:gsub('%?', ''))
                    else
                        return
                    end
                end
                if field == 'TABLE_NAME' and not names then names = found
                elseif field == 'COLUMN_NAME' and columns and not cols then cols = found
                elseif field ~= 'TABLE_SCHEMA' then return end
            end
            if not names then return end
            local hits = {}
            for _, name in ipairs(names) do
                local tbl = type(name) == 'string' and name:find('^[%w_]+$') and name
                if tbl and not columns and Exists(('SELECT 1 FROM %s LIMIT 0'):format(tbl)) then
                    hits[#hits + 1] = { tbl }
                elseif tbl and cols then
                    for _, col in ipairs(cols) do
                        if type(col) == 'string' and col:find('^[%w_]+$') and Exists(('SELECT %s FROM %s LIMIT 0'):format(col, tbl)) then hits[#hits + 1] = { tbl, col } end
                    end
                elseif tbl and columns then
                    local ok, res, list = Try(('SELECT *, COUNT(*) FROM %s'):format(tbl))
                    if not ok then Missing(res) end
                    if ok and type(list) == 'table' then
                        for i = 1, #list - 1 do hits[#hits + 1] = { tbl, list[i] == 'players_n' and 'players' or list[i] } end
                    end
                end
            end
            if counts > 0 then
                local row = {}
                for _, key in ipairs(keys) do row[key] = #hits end
                return { row }, keys
            end
            local rows = {}
            for _, hit in ipairs(hits) do
                if limit and #rows >= limit then break end
                local row = {}
                for i, kind in ipairs(items) do
                    row[keys[i]] = kind == 'one' and 1 or kind == 'table' and hit[1] or kind == 'column' and hit[2] or kind == 'nullable' and 'YES' or nil
                end
                rows[#rows + 1] = row
            end
            return rows, keys
        end
        local function Adds(sql)
            if type(sql) ~= 'string' then return nil end
            local upper = sql:upper()
            local alter, alterEnd = Word(upper, 'ALTER', 1)
            if not alter or alter ~= upper:find('%S') then return nil end
            local tbl, tblEnd = Word(upper, 'TABLE', alterEnd + 1)
            local add = Word(upper, 'ADD', (tblEnd or #upper) + 1)
            if not tbl or not add or Trim(upper:sub(alterEnd + 1, tbl - 1)) ~= '' then return nil end
            local parts, head = Split(sql:sub(add)), sql:sub(1, add - 1)
            if #parts < 2 then return nil end
            for i, part in ipairs(parts) do
                local u = part:upper()
                local a, b = Word(u, 'ADD', 1)
                local c = a == 1 and Word(u, 'COLUMN', b + 1)
                if not c or Trim(u:sub(b + 1, c - 1)) ~= '' then return nil end
                parts[i] = head .. part
            end
            return parts
        end
        local dual
        local function Literal(v)
            if v == nil or v ~= v or v == math.huge or v == -math.huge then return 'NULL' end
            if type(v) == 'string' then return "'" .. v:gsub("'", "''") .. "'" end
            if type(v) == 'boolean' then return v and '1' or '0' end
            return math.type(v) == 'integer' and tostring(v) or ('%.17g'):format(v)
        end
        local function Inlinable(params, top)
            for i = 1, top do
                local v, t = params[i], type(params[i])
                if t == 'string' and v:find('%z') or v ~= nil and t ~= 'string' and t ~= 'number' and t ~= 'boolean' then return false end
            end
            return true
        end
        local function Bound(sql, params)
            if type(sql) ~= 'string' or type(params) ~= 'table' or type(next(params)) == 'string' or not sql:find('?', 1, true) then
                return Dialect(sql)
            end
            local top, n, list = #params, 0, {}
            for i in pairs(params) do
                if type(i) == 'number' and i > top then top = i end
            end
            if not sql:upper():find('FLOOR', 1, true) then
                local inline = top > 32 and Inlinable(params, top)
                local out = Unquoted(Dialect(sql), '%?', function()
                    n = n + 1
                    if n > top then return 'NULL' end
                    return inline and Literal(params[n]) or '?'
                end)
                return out, inline and {} or nil
            end
            local out = Dialect(Unquoted(sql, '%?', function() n = n + 1 return '?' .. n end))
            n = 0
            local bound = Unquoted(out, '%?(%d+)', function(i)
                if tonumber(i) > top then return 'NULL' end
                n = n + 1
                list[n] = params[tonumber(i)]
                return '?'
            end)
            if n <= 32 or not Inlinable(params, top) then return bound, list end
            return Unquoted(out, '%?(%d+)', function(i) return Literal(params[tonumber(i)]) end), {}
        end
        local function Run(...)
            local res = table.pack(pcall(execute, ...))
            if res[1] then return table.unpack(res, 2, res.n) end
            error(type(res[2]) == 'string' and res[2]:gsub('(duplicate (%a+) name: ([%w_]+))', "Duplicate %2 name '%3' (%1)") or res[2], 0)
        end
        MySqlExecute = function(sql, ...)
            local adds = Adds(sql)
            if adds then
                local res, dup
                for _, part in ipairs(adds) do
                    local got = table.pack(pcall(MySqlExecute, part, ...))
                    if got[1] then res = got
                    elseif tostring(got[2]):find('Duplicate column name', 1, true) then dup = dup or got[2]
                    else error(got[2], 0) end
                end
                if dup then error(dup, 0) end
                return table.unpack(res, 2, res.n)
            end
            if type(sql) == 'string' then
                local rows, cols = Probe(sql, ...)
                if rows then return rows, cols end
            end
            local out, list = Bound(sql, ...)
            local args = { n = select('#', ...), ... }
            if list then args[1] = list end
            if type(out) == 'string' and out:find('^%s*' .. Ci('SELECT') .. '%f[^%w_]') and not (out:gsub("'[^']*'", '')):find('%f[%w_]' .. Ci('FROM') .. '%f[^%w_]') then
                dual = dual or (pcall(execute, 'CREATE TABLE IF NOT EXISTS fn_bridge_dual (id INTEGER PRIMARY KEY)') and pcall(execute, 'INSERT OR IGNORE INTO fn_bridge_dual (id) VALUES (1)'))
                local bare = (Trim(out):gsub(';[%s;]*$', ''))
                local mask, at = (bare:gsub("'[^']*'", function(m) return ('_'):rep(#m) end)):upper(), nil
                for _, w in ipairs({ 'WHERE', 'GROUP', 'HAVING', 'ORDER', 'LIMIT' }) do
                    local i = mask:find('%f[%w_]' .. w .. '%f[^%w_]')
                    if i and (not at or i < at) then at = i end
                end
                out = at and Trim(bare:sub(1, at - 1)) .. ' FROM fn_bridge_dual ' .. bare:sub(at) or bare .. ' FROM fn_bridge_dual'
            end
            if out == sql or not out:find('players_n', 1, true) then return Run(out, table.unpack(args, 1, args.n)) end
            return Restore(Run(out, table.unpack(args, 1, args.n)))
        end
        if type(MySqlTransaction) == 'function' then
            local transaction = MySqlTransaction
            MySqlTransaction = function(steps, ...)
                if type(steps) == 'table' then
                    for _, step in ipairs(steps) do
                        if type(step) == 'table' then
                            local out, list = Bound(step[1], step[2])
                            step[1], step[2] = out, list or step[2]
                        end
                    end
                end
                return transaction(steps, ...)
            end
        end
    end
    if (IsDuplicityVersion and IsDuplicityVersion()) or TriggerClientEvent ~= nil then
        local nativeLoad = LoadResourceFile
        LoadResourceFile = function(res, file)
            local ok, data = pcall(function() return exports.fn_bridge:ReadFile(res, file) end)
            if ok and type(data) == 'table' then
                local parts = {}
                for i = 1, #data, 4096 do parts[#parts + 1] = string.char(table.unpack(data, i, math.min(i + 4095, #data))) end
                return table.concat(parts)
            end
            if ok then return type(data) == 'string' and data or nil end
            return nativeLoad and nativeLoad(res, file) or nil
        end
    end
    if resourceName == 'fn_bridge' then
        FnBridgeShape = function(value, keys)
            if type(value) == 'function' then return { fn_bridge_call = keys } end
            if type(value) ~= 'table' then return value end
            local out = {}
            for k, v in pairs(value) do
                local path = { table.unpack(keys or {}) }
                path[#path + 1] = k
                out[k] = FnBridgeShape(v, path)
            end
            return out
        end
        exports('BridgeCall', function(keys, ...)
            local fn = FN_BRIDGE
            for _, key in ipairs(keys) do fn = type(fn) == 'table' and fn[key] or nil end
            return fn(...)
        end)
    end
end
if resourceName == 'fn_bridge' then return end
local Download = 'https://github.com/Teeermi/fn_bridge/releases/latest'
local InitAttempts = 40
local InitDelayMs = 500

local function Calls(value)
    if type(value) ~= 'table' then return value end
    local keys = value.fn_bridge_call
    if keys then return function(...) return exports['fn_bridge']:BridgeCall(keys, ...) end end
    for k, v in pairs(value) do value[k] = Calls(v) end
    return value
end

local function SafeExport()
    local status, result = pcall(function()
        if onAmericasM then return Calls(exports['fn_bridge']:GetBridge(true)) end
        return exports['fn_bridge']:GetBridge()
    end)

    if not status then return nil, result end
    if not result then return nil, 'fn_bridge is not ready yet' end

    return result
end

local function InitBridge()
    local bridge, lastError = SafeExport()
    if bridge then return bridge end

    for _ = 1, InitAttempts do
        Citizen.Wait(InitDelayMs)
        bridge, lastError = SafeExport()
        if bridge then return bridge end
    end

    print('[fn_bridge] '..resourceName..' gave up waiting for the bridge after '..math.floor((InitAttempts * InitDelayMs) / 1000)..'s: '..tostring(lastError))
    print('[fn_bridge] '..resourceName..' will not work. Check the fn_bridge console output, it prints why it never became ready. Download: '..Download)

    return nil
end

local function OwnSettings()
    return type(Config) == 'table' and type(Config.Bridge) == 'table' and Config.Bridge or nil
end

-- Grouped locales ({"ui": {"app": "..."}}) get dotted keys, so T('ui.app') finds them. LOCALES keeps its groups for NUI.
local function Flatten(tbl, prefix, out)
    for k, v in pairs(tbl) do
        if type(v) == 'table' then Flatten(v, prefix .. k .. '.', out) else out[prefix .. k] = v end
    end

    return out
end

local function LoadLocales(bridge)
    local own = OwnSettings()
    local language = tostring(own and own.language or (bridge.HELPER and bridge.HELPER.GetLanguage()) or 'en'):lower()
    bridge.LOCALES, bridge.LOCALE_KEYS = {}, {}

    local codes = { language }
    if language:find('-', 1, true) then codes[2] = language:gsub('%-%l+$', string.upper) end
    if language ~= 'en' then codes[#codes + 1] = 'en' end

    for _, code in ipairs(codes) do
        local raw = LoadResourceFile(resourceName, 'locales/'..code..'.json')
        if raw then
            local ok, value = pcall(json.decode, raw)
            if ok and type(value) == 'table' then
                bridge.LOCALES = value
                bridge.LOCALE_KEYS = Flatten(value, '', {})
                return
            end

            print('['..resourceName..'] locales/'..code..'.json is not valid JSON: '..tostring(value))
        end
    end
end

local function Older(have, want)
    local a, b = {}, {}
    for n in tostring(have):gmatch('%d+') do a[#a + 1] = tonumber(n) end
    for n in tostring(want):gmatch('%d+') do b[#b + 1] = tonumber(n) end

    for i = 1, math.max(#a, #b) do
        if (a[i] or 0) ~= (b[i] or 0) then return (a[i] or 0) < (b[i] or 0) end
    end

    return false
end

local bridge = FN_BRIDGE or InitBridge()
if not bridge then return end

local wanted = GetResourceMetadata(resourceName, 'fn_bridge_version', 0)
if wanted and Older(bridge.version, wanted) then
    print(('^1[fn_bridge] %s needs fn_bridge %s or newer, this server runs %s. Download the newest fn_bridge: %s^7'):format(resourceName, wanted, tostring(bridge.version), Download))
end

bridge.T = function(key, vars)
    if not bridge.LOCALES then LoadLocales(bridge) end

    local locales = bridge.LOCALES
    local str = locales[key] or bridge.LOCALE_KEYS[key] or key
    if vars then
        for k, v in pairs(vars) do
            str = str:gsub('{' .. k .. '}', tostring(v))
        end
    end

    return str
end

FN_BRIDGE = bridge

-- The game never gives a key description back, so the bridge keeps it for HELPER.KeyNames. lib.addKeybind ends up here too.
if RegisterKeyMapping and bridge.HELPER.NameKey then
    local register = RegisterKeyMapping
    RegisterKeyMapping = function(command, description, ...)
        bridge.HELPER.NameKey(command, description)
        return register(command, description, ...)
    end
end

-- GetBridge does not wait for the fn_society table check, so this copy learns the society name when it ends.
if bridge.societyPending then
    AddEventHandler('fn_bridge/server/onSocietyReady', function(name)
        bridge.societyName = name
        bridge.societyPending = nil
    end)
end

-- On AmericasM fn_inventory can start after this copy was made (shared/init.lua in fn_bridge).
if bridge.inventoryLate then
    AddEventHandler('fn_bridge/onInventoryReady', function(name)
        bridge.inventoryName = name
        bridge.inventoryLate = nil
    end)
end

CreateThread(function()
    local own = OwnSettings()
    if own then bridge.Configure(own) end
end)

FN_BRIDGE.HELPER.print('Loaded successfully in ' .. resourceName)
