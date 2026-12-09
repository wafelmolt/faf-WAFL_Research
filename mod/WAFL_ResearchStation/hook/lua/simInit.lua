--------------------------------------------------------------------------------
-- Station de recherche - hook de /lua/simInit.lua
--------------------------------------------------------------------------------
do
    local RSTN_OldBeginSession = BeginSession
    function BeginSession()
        RSTN_OldBeginSession()
        ForkThread(function()
            WaitTicks(1)
            import('/mods/WAFL_ResearchStation/lua/StationManager.lua').Start()
        end)
    end
end
