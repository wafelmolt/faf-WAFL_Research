--------------------------------------------------------------------------------
-- ResearchMode Pacing Patch - hook de /lua/simInit.lua
-- Avertit (log + ecran) quand Research Mode est absent. Aucun effet sinon.
--------------------------------------------------------------------------------
do
    local RPP_OldBeginSession = BeginSession
    function BeginSession()
        RPP_OldBeginSession()
        ForkThread(function()
            WaitTicks(1)
            pcall(function() import('/mods/WAFL_ResearchPacingPatch/lua/RMCheck.lua').Warn() end)
        end)
    end
end
