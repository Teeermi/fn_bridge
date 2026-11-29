FN_EMOTE = {}

local function Rp(name)
    return {
        resource = name,
        playing = function() local v = exports[name]:IsPlayerInAnim() return v ~= nil and v ~= false and v ~= '' end,
        cancel = function() exports[name]:EmoteCancel() end,
    }
end

-- dpemotes without exports is skipped by the pcall, forks that keep the rpemotes exports work.
local Emotes = {
    { resource = 'fn_emotes', playing = function() return exports.fn_emotes:IsPlaying() == true end, cancel = function() exports.fn_emotes:Cancel() end },
    Rp('rpemotes-reborn'),
    Rp('rpemotes'),
    { resource = 'scully_emotemenu', playing = function() return exports.scully_emotemenu:isInEmote() == true end, cancel = function() exports.scully_emotemenu:cancelEmote() end },
    Rp('dpemotes'),
}

FN_EMOTE.IsPlaying = function()
    for _, e in ipairs(Emotes) do
        if GetResourceState(e.resource) == 'started' then
            local ok, playing = pcall(e.playing)
            if ok and playing then return true end
        end
    end

    return false
end

FN_EMOTE.Cancel = function()
    for _, e in ipairs(Emotes) do
        if GetResourceState(e.resource) == 'started' then
            local ok, playing = pcall(e.playing)
            if ok and playing then
                pcall(e.cancel)
                return true
            end
        end
    end

    return false
end
