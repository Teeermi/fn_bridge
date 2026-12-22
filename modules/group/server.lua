FN_GROUP = {}

local G = FN_GROUP
local Script = 'fn_social'

FN_KNOWN[Script] = 'group'

local function Online(playerId)
    return math.type(playerId) == 'integer' and playerId > 0 and GetPlayerName(playerId) ~= nil
end

local function Account(who)
    if type(who) == 'string' then return who ~= '' and #who <= 64 and who or nil end

    return Online(who) and GetPlayerIdentifierByType(who, 'license') or nil
end

local function Ask(resource, name, export, ...)
    if GetResourceState(Script) == 'started' then
        local args = { ... }

        return pcall(function() return exports[Script][export](exports[Script], table.unpack(args)) end)
    end

    local hook = FN_BRIDGE.Setting('group', resource)
    hook = type(hook) == 'table' and hook[name] or nil
    if not FN_BRIDGE.Callable(hook) then return nil end

    return pcall(hook, ...)
end

local function Get(resource, playerId)
    if not Online(playerId) then return { id = false, leader = false, players = {}, size = 0 } end
    local ok, group = Ask(resource, 'Get', 'GetGroup', playerId)
    if not ok or type(group) ~= 'table' or not group.id or type(group.players) ~= 'table' then
        return { id = false, leader = playerId, players = { playerId }, size = 1 }
    end

    return { id = group.id, leader = group.leader or false, players = group.players, size = group.size or #group.players }
end

G.Name = function()
    if GetResourceState(Script) == 'started' then return Script end

    return FN_BRIDGE.Provider('group') or false
end

G.Get = function(playerId) return Get(GetInvokingResource(), playerId) end

G.Same = function(playerId, otherId)
    if not Online(playerId) or not Online(otherId) then return false end
    if playerId == otherId then return true end
    local resource = GetInvokingResource()
    local id = Get(resource, playerId).id

    return id ~= false and id == Get(resource, otherId).id
end

G.Befriend = function(who, other)
    local account, otherAccount = Account(who), Account(other)
    if not account or not otherAccount then return false, 'unknown' end
    local ok, done, code = Ask(GetInvokingResource(), 'Befriend', 'Befriend', account, otherAccount)
    if ok == nil then return false, 'none' end
    if not ok then return false, 'failed' end

    return done == true, code
end

AddEventHandler('fn_social:groupChanged', function(id, players, reason, who)
    TriggerEvent('fn_bridge/server/groupChanged', id, players, reason, who)
end)

FN_BRIDGE.GROUP = FN_BRIDGE.Overridable('GROUP', G)
