--------------------------------------------------------------------------------
-- Station de recherche - hook de /lua/system/Blueprints.lua
-- Nos blueprints ne decrivent que le gameplay. Tout le reste (modele, physique,
-- empreinte, sons, epave, arme de mort...) vient du fabricateur de masse de la
-- faction (T2 pour les stations T1/T2, T3 pour la T3).
-- L'energie consommee = celle du fabricateur x EnergyShare, et l'equivalent-
-- masse (ce qu'un fabricateur ferait avec cette energie) est calcule ici, a
-- partir des vraies valeurs FAF, et range dans bp.ResearchStation.MassEq.
--------------------------------------------------------------------------------
do
    -- tables gardees telles quelles (pas de fusion avec le fabricateur)
    local KEEP = { Categories = true, Defense = true, RebuildBonusIds = true, ResearchStation = true }
    -- cles jamais copiees depuis le fabricateur
    local SKIP = { BlueprintId = true, Source = true, ScriptModule = true, ScriptClass = true,
                   CategoriesHash = true, Adjacency = true, Merge = true }

    local function Fill(dst, src, top)
        for k, v in src do
            if not (top and SKIP[k]) then
                if dst[k] == nil then
                    dst[k] = type(v) == 'table' and table.deepcopy(v) or v
                elseif type(dst[k]) == 'table' and type(v) == 'table' and not KEEP[k] then
                    Fill(dst[k], v, false)
                end
            end
        end
    end

    -- v3 : champs ECRASES par ceux du fabricateur. Le chargeur FAF remplit deja
    -- des valeurs par defaut avant ModBlueprints (ex. Display.MeshBlueprint =
    -- /mods/wafl_researchstation/units/<id>/<id>_mesh, qui n'existe pas) : Fill ne
    -- les remplacait pas -> modele introuvable -> plantage du moteur (v1/v2).
    local FORCE = { 'Display', 'Footprint', 'Physics', 'Wreckage', 'Audio', 'Weapon', 'Intel',
                    'SizeX', 'SizeY', 'SizeZ', 'SelectionSizeX', 'SelectionSizeZ', 'SelectionThickness',
                    'SelectionCenterOffsetX', 'SelectionCenterOffsetY', 'SelectionCenterOffsetZ',
                    'SelectionMeshScaleX', 'SelectionMeshScaleY', 'SelectionMeshScaleZ', 'SelectionMeshUseTopAmount',
                    'CollisionOffsetX', 'CollisionOffsetY', 'CollisionOffsetZ',
                    'LifeBarSize', 'LifeBarOffset', 'LifeBarHeight', 'LifeBarRender',
                    'StrategicIconName', 'StrategicIconSortPriority' }

    -- valeurs de secours si le fabricateur est introuvable ou modifie
    local FALLBACK = { [2] = { e = 150, m = 1 }, [3] = { e = 3500, m = 12 } }

    ----------------------------------------------------------------------
    -- v7 : modele 3D d'une structure CIVILE (retour de Wafèlmolt : le modele
    -- du fabricateur ne distingue pas la station). Choix par faction :
    --   1) FIXED[faction] si renseigne (a modifier ici pour choisir a la main)
    --   2) sinon le 1er batiment civil dont le nom contient un mot de WORDS
    --   3) sinon le modele du fabricateur (comme avant)
    -- Tous les candidats sont listes dans le log : « [ResearchStation] candidat ».
    -- Le modele est mis a l'echelle de l'empreinte de la station ; les champs
    -- de pose manquants (fantome de placement...) viennent du fabricateur.
    ----------------------------------------------------------------------
    -- v8 : choix fixes d'apres les fiches civiles envoyees par Wafèlmolt (units.scd)
    local FIXED = { UEF = 'uec1201', AEON = 'uac1201', CYBRAN = 'urc1201',   -- « Science Lab » 3x3
                    SERAPHIM = 'xsc2201' }  -- v17 : « Rift Support Structures », civil, textures + shader Seraphim complets, libre (planche du 01/12 ; xsc1301 pris par DL, xsc1501 par les relais, xsc1201/1401 non textures)
    local MODEL_BOOST = 1.15   -- v9 : le modele deborde un peu de sa case, comme les batiments FAF
    local WORDS = { 'research', 'science', 'laborator', 'lab ', 'observator', 'academ' }
    -- modeles deja pris par d'autres mods du projet (Centre logistique EvolvingUnitCap)
    local TAKEN = { urc1401 = true, xac2101 = true, ope6006 = true, xrc1101 = true }
    local NOT_FROM_FAB = { Mesh = true, MeshBlueprint = true, MeshBlueprintWrecked = true,
                           UniformScale = true, LoopingAnimation = true, IdleEffects = true }

    local function Has(bp, cat)
        for _, c in bp.Categories or {} do if c == cat then return true end end
        return false
    end

    local function NameOf(bp)
        local n = (bp.General and bp.General.UnitName) or ''
        n = string.gsub(tostring(n), '<LOC [^>]*>', '')
        local d = string.gsub(tostring(bp.Description or ''), '<LOC [^>]*>', '')
        return string.lower(n .. ' / ' .. d)
    end

    local function PickCivilian(all_bps, faction)
        local fixed = FIXED[faction]
        if fixed and all_bps.Unit[fixed] and all_bps.Unit[fixed].Display then return fixed end
        local ids = {}
        for id, bp in all_bps.Unit do
            if type(id) == 'string' and not bp.ResearchStation and bp.Display and bp.Display.MeshBlueprint
               and Has(bp, 'CIVILIAN') and Has(bp, 'STRUCTURE') and Has(bp, faction)
               and not Has(bp, 'WALL') and not Has(bp, 'DEFENSE') then
                table.insert(ids, id)
            end
        end
        table.sort(ids)
        for _, id in ids do
            local f = all_bps.Unit[id].Footprint or {}
            LOG('[ResearchStation] candidat ' .. faction .. ' : ' .. id .. ' = ' .. NameOf(all_bps.Unit[id])
                .. ' (' .. tostring(f.SizeX) .. 'x' .. tostring(f.SizeZ) .. ')')
        end
        for _, w in WORDS do
            for _, id in ids do
                if not TAKEN[id] and string.find(NameOf(all_bps.Unit[id]), w, 1, true) then return id end
            end
        end
        return nil
    end

    -- v11 : chemins ABSOLUS pour le modele et les textures de chaque LOD.
    -- FAF reextrait les mesh blueprints APRES ModBlueprints a partir de notre
    -- Display : un nom relatif ou absent (ex. Seraphim xsc1201 : LOD0 sans
    -- AlbedoName, LOD1 'xsc1201_lod1_albedo.dds') etait alors cherche dans le
    -- dossier de NOTRE mod -> textures introuvables -> modele tout blanc.
    local SHADER = {}   -- v14 : plus de shader impose (sans effet visible en v13) ; modele au shader natif
    local function ResolveLODs(display, model, modelId, modelFaction)
        local mesh = display.Mesh
        if not mesh or not mesh.LODs then return end
        local dir = '/units/' .. modelId .. '/'
        if type(model.Source) == 'string' then
            local d = string.gsub(model.Source, '[^/]*$', '')
            if d ~= '' then dir = d end
        end
        local function abs(name)
            if type(name) ~= 'string' or name == '' then return nil end
            if string.sub(name, 1, 1) == '/' then return name end
            return dir .. name
        end
        for i, lod in mesh.LODs do
            local n = i - 1
            local pre = (n == 0) and (modelId .. '_') or (modelId .. '_lod' .. n .. '_')
            lod.MeshName = abs(lod.MeshName) or (dir .. modelId .. '_lod' .. n .. '.scm')
            lod.AlbedoName = abs(lod.AlbedoName) or (dir .. pre .. 'albedo.dds')
            lod.NormalsName = abs(lod.NormalsName) or (dir .. pre .. 'normalsTS.dds')
            lod.SpecularName = abs(lod.SpecularName) or (dir .. pre .. 'specteam.dds')
            if lod.LookupName then lod.LookupName = abs(lod.LookupName) end
            -- v13 : xsc1201 (et xsc1401) declarent le shader 'Unit' (celui des UEF)
            -- avec des textures Seraphim : rendu blanc delave (1201) ou brun
            -- « Aeon » (1401). On impose le shader de la faction du modele.
            if SHADER[modelFaction] then
                lod.ShaderName = SHADER[modelFaction]
                if modelFaction == 'SERAPHIM' and not lod.LookupName then
                    lod.LookupName = '/textures/environment/Falloff_seraphim_lookup.dds'
                end
            end
            if lod.SecondaryName then lod.SecondaryName = abs(lod.SecondaryName) end
        end
    end

    local function ApplyModel(bp, model, fabDisplay, size, modelId, modelFaction)
        bp.Display = table.deepcopy(model.Display)
        ResolveLODs(bp.Display, model, modelId, modelFaction)
        local f = model.Footprint or {}
        local ms = math.max(f.SizeX or model.SizeX or 1, f.SizeZ or model.SizeZ or 1)
        if ms <= 0 then ms = 1 end
        bp.Display.UniformScale = (bp.Display.UniformScale or 1) * size / ms
        -- v9 : pas de decalque au sol du batiment civil (grand symbole
        -- Seraphim) ; on garde celui du fabricateur, a la taille de la station
        bp.Display.Tarmacs = nil
        if fabDisplay and fabDisplay.Tarmacs then bp.Display.Tarmacs = table.deepcopy(fabDisplay.Tarmacs) end
        for k, v in fabDisplay or {} do
            if bp.Display[k] == nil and not NOT_FROM_FAB[k] and string.sub(k, 1, 9) ~= 'Animation' then
                bp.Display[k] = type(v) == 'table' and table.deepcopy(v) or v
            end
        end
    end

    local RSTN_OldModBlueprints = ModBlueprints
    function ModBlueprints(all_bps)
        RSTN_OldModBlueprints(all_bps)
        local ids = {}
        for id, bp in all_bps.Unit do
            if type(id) == 'string' and bp.ResearchStation then table.insert(ids, id) end
        end
        table.sort(ids)
        local civ = {}
        for _, id in ids do
            local bp = all_bps.Unit[id]
            local rs = bp.ResearchStation
            if civ[rs.Faction] == nil then
                civ[rs.Faction] = PickCivilian(all_bps, rs.Faction) or false
                LOG('[ResearchStation] modele ' .. rs.Faction .. ' : '
                    .. tostring(civ[rs.Faction] or ('fabricateur (aucun batiment civil trouve)')))
            end
            local src = all_bps.Unit[rs.Source]
            local srcTier = (rs.Tier == 3) and 3 or 2
            local fe, fm = FALLBACK[srcTier].e, FALLBACK[srcTier].m
            if src then
                for _, k in FORCE do
                    local v = src[k]
                    if type(v) == 'table' then bp[k] = table.deepcopy(v) else bp[k] = v end
                end
                Fill(bp, src, true)
                local se = src.Economy or {}
                if (se.MaintenanceConsumptionPerSecondEnergy or 0) > 0 and (se.ProductionPerSecondMass or 0) > 0 then
                    fe, fm = se.MaintenanceConsumptionPerSecondEnergy, se.ProductionPerSecondMass
                end
                bp.Display = bp.Display or {}
                local model = civ[rs.Faction] and all_bps.Unit[civ[rs.Faction]]
                if model then
                    -- taille cible = empreinte de la station (celle du fabricateur)
                    -- v9 : taille cible = emprise reelle sur la grille (zone au sol
                    -- / Skirt), et non l'empreinte, plus un leger grossissement :
                    -- le modele paraissait trop petit pour sa case (retour Wafèlmolt)
                    local fp, ph = bp.Footprint or {}, bp.Physics or {}
                    local size = math.max(fp.SizeX or bp.SizeX or 2, fp.SizeZ or bp.SizeZ or 2,
                                          ph.SkirtSizeX or 0, ph.SkirtSizeZ or 0)
                    ApplyModel(bp, model, src.Display, size * MODEL_BOOST, civ[rs.Faction], rs.Faction)
                    LOG('[ResearchStation] taille ' .. id .. ' : emprise ' .. tostring(size)
                        .. ', echelle ' .. tostring(bp.Display.UniformScale))
                else
                    bp.Display.UniformScale = (bp.Display.UniformScale or 1) * (rs.Scale or 1)
                end
            else
                WARN('[ResearchStation] fabricateur ' .. tostring(rs.Source) .. ' introuvable pour ' .. id)
            end
            -- gameplay : uniquement de l'energie consommee, aucune production
            bp.Economy.MaintenanceConsumptionPerSecondEnergy = fe * (rs.EnergyShare or 1) * (rs.EnergyMult or 1)
            bp.Economy.ProductionPerSecondMass = 0
            bp.Economy.ProductionPerSecondEnergy = 0
            bp.Economy.StorageMass = nil
            bp.Economy.StorageEnergy = nil
            bp.Adjacency = nil
            -- v2 : jamais '' ici. L'UI FAF (construction.lua) compare UpgradesFrom
            -- au UpgradesTo des unites selectionnees ; un ingenieur a UpgradesTo = ''
            -- -> le clic devenait une « amelioration » de l'ingenieur : pas
            -- d'apercu de pose (meme bug que l'EvolvingUnitCap v8).
            bp.General = bp.General or {}
            -- v18 : bouton de bascule propre (fiole) au lieu du bouton production
            -- du fabricateur, que LegacyACU reutilise pour son « ACU recovery » ;
            -- et bouton pause, pour suspendre une amelioration sans l'annuler.
            bp.General.ToggleCaps = { RULEUTC_ProductionToggle = true }
            bp.General.OrderOverrides = { RULEUTC_ProductionToggle = { bitmapId = 'wafl-research', helpText = 'wafl_research_toggle' } }
            bp.General.CommandCaps = bp.General.CommandCaps or {}
            bp.General.CommandCaps.RULEUCC_Pause = true
            -- v6 : la T1 s'ameliore en T2 (valeurs du blueprint gardees)
            if bp.General.UpgradesFrom == nil or bp.General.UpgradesFrom == '' then bp.General.UpgradesFrom = 'none' end
            if bp.General.UpgradesFromBase == nil or bp.General.UpgradesFromBase == '' then bp.General.UpgradesFromBase = 'none' end
            if bp.General.UpgradesTo == '' then bp.General.UpgradesTo = nil end
            rs.EnergyPerSecond = bp.Economy.MaintenanceConsumptionPerSecondEnergy
            rs.MassEq = fm * (rs.EnergyShare or 1) * (rs.RpMult or 1)
            bp.CategoriesHash = {}
            for _, c in bp.Categories do bp.CategoriesHash[c] = true end
            local d, ph = bp.Display or {}, bp.Physics or {}
            LOG('[ResearchStation] diag ' .. id .. ' : mesh=' .. tostring(d.MeshBlueprint)
                .. ' placeholder=' .. tostring(d.PlaceholderMeshName)
                .. ' footprint=' .. tostring(bp.Footprint and bp.Footprint.SizeX)
                .. ' motion=' .. tostring(ph.MotionType)
                .. ' script=' .. tostring(bp.ScriptModule) .. '/' .. tostring(bp.ScriptClass))
            LOG('[ResearchStation] ' .. id .. ' : modele ' .. tostring(rs.Source)
                .. ', ' .. tostring(rs.EnergyPerSecond) .. ' E/s, equivalent masse ' .. tostring(rs.MassEq) .. '/s')
        end
    end
end
