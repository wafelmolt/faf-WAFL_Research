--------------------------------------------------------------------------------
-- ResearchMode Pacing Patch - Research Mode presence check (Lua 5.0 safe).
-- ResearchMode Pacing Patch needs Research Mode, but mod_info 'requires' cannot name it (RM's uid
-- changes with every version). So we look for it among the active mods at
-- session start and warn: in the log (WARN) and on screen (Sync.PrintText).
-- Deterministic: __active_mods is identical on every client.
--------------------------------------------------------------------------------

function HasResearchMode()
    local mods = rawget(_G, '__active_mods')
    if type(mods) ~= 'table' then return true end -- unknown: stay silent
    for _, m in mods do
        local loc = type(m) == 'table' and m.location
        if type(loc) == 'string' and string.find(string.lower(loc), 'researchmode', 1, true) then
            return true
        end
    end
    return false
end

function Warn()
    if HasResearchMode() then return end
    local text = 'ResearchMode Pacing Patch : Research Mode (DarkSide) absent, ce mod ne fera rien. / Research Mode missing, this mod will do nothing.'
    WARN(text)
    pcall(function()
        Sync.PrintText = Sync.PrintText or {}
        table.insert(Sync.PrintText, { text = text, size = 16, color = 'ffff8000', duration = 15, location = 'center' })
    end)
end
