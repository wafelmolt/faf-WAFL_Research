--------------------------------------------------------------------------------
-- Station de recherche - classe commune
-- Consomme son energie (entretien du blueprint) et s'enregistre aupres du
-- gestionnaire, qui l'allume/l'eteint selon le stock et verse les RP.
-- Le bouton de pause de production (herite du fabricateur) l'arrete aussi.
--------------------------------------------------------------------------------
local StructureUnit = import('/lua/defaultunits.lua').StructureUnit
local Manager = import('/mods/WAFL_ResearchStation/lua/StationManager.lua')

ResearchStationUnit = ClassUnit(StructureUnit) {
    OnStopBeingBuilt = function(self, builder, layer)
        StructureUnit.OnStopBeingBuilt(self, builder, layer)
        self.RSTNUserPaused = false
        self.RSTNOn = false
        self:SetMaintenanceConsumptionInactive()
        Manager.Register(self)
    end,

    OnProductionPaused = function(self)
        StructureUnit.OnProductionPaused(self)
        self.RSTNUserPaused = true
        self.RSTNOn = false
        self:SetMaintenanceConsumptionInactive()
    end,

    OnProductionUnpaused = function(self)
        StructureUnit.OnProductionUnpaused(self)
        self.RSTNUserPaused = false
        -- le gestionnaire la rallume au prochain passage si le stock le permet
        self:SetMaintenanceConsumptionInactive()
    end,

    OnDestroy = function(self)
        Manager.Unregister(self)
        StructureUnit.OnDestroy(self)
    end,
}
