--------------------------------------------------------------------------------
-- Station de recherche - gestionnaire (sim)
-- Toutes les secondes, armee par armee (ordre des index) et station par station
-- (ordre des EntityId) : deterministe pour le multijoueur.
--   * stock d'energie >= seuil : la station consomme ; sinon elle s'eteint
--   * une station allumee dont l'entretien est paye rapporte
--       MassEq x (% de revenu RM du lobby) x multiplicateur  RP/s
--   * les RP sont verses toutes les 10 s via RSR_Control.GrantCurrency
-- Economie RM "resources" : aucun versement (sinon ce serait un fabricateur
-- de masse 1,5x plus rentable).
--------------------------------------------------------------------------------
local Stations = {}      -- EntityId -> unite
local Started = false
local Cfg = nil

local GRANT_EVERY = 10

local function NormChoice(raw, values, default)
    if raw == nil then return default end
    local s = tostring(raw)
    for i = 1, table.getn(values) do
        if values[i] == s then return s end
    end
    local n = tonumber(raw)
    if n ~= nil then
        n = math.floor(n + 0.5)
        if n >= 1 and n <= table.getn(values) then return values[n] end
    end
    return default
end

local function ReadConfig()
    local o = {}
    pcall(function() if type(ScenarioInfo.Options) == 'table' then o = ScenarioInfo.Options end end)
    local c = {}
    c.Mult = tonumber(NormChoice(o.RSTN_Mult, {'1', '1.25', '1.5', '2'}, '1.5')) or 1.5
    c.Threshold = (tonumber(NormChoice(o.RSTN_Threshold, {'25', '50', '75'}, '50')) or 50) / 100
    -- meme grille que ResearchMode (control.lua LoadOptions) ; defaut RM = 40 %
    local ip = tonumber(NormChoice(o.RSR_RpIncomePct,
        {'5', '10', '15', '20', '30', '40', '60', '80', '100', '150',
         '200', '250', '300', '400', '500'}, '40')) or 40
    c.IncomePct = ip / 100
    c.Resources = (NormChoice(o.RSR_Economy, {'rp', 'resources'}, 'rp') == 'resources')
    return c
end

local function SortedIds()
    local ids = {}
    for id, u in Stations do table.insert(ids, id) end
    table.sort(ids, function(a, b) return tonumber(a) < tonumber(b) end)
    return ids
end

local function Tick(pending)
    -- v4 : RP/s de la seconde ecoulee par armee, publie pour le ResearchMode
    -- Pacing Patch v3+ (qui l'ajoute au RP/s du panneau et le verse lui-meme)
    local rates = {}
    local ids = SortedIds()
    for _, id in ids do
        local u = Stations[id]
        if u == nil or u.Dead then
            Stations[id] = nil
        else
            local brain = u:GetAIBrain()
            local army = u:GetArmy()
            local ratio = 0
            pcall(function() ratio = brain:GetEconomyStoredRatio('ENERGY') or 0 end)
            -- RP de la seconde ecoulee : station allumee ET entretien paye
            if u.RSTNOn then
                local paid = 1
                pcall(function() paid = u:GetResourceConsumed() or 1 end)
                if paid > 1 then paid = 1 end
                if paid < 0 then paid = 0 end
                local rs = u:GetBlueprint().ResearchStation
                local gain = (rs.MassEq or 0) * Cfg.IncomePct * Cfg.Mult * paid
                pending[army] = (pending[army] or 0) + gain
                rates[army] = (rates[army] or 0) + gain
            end
            -- allumage / extinction pour la seconde suivante
            local want = (not u.RSTNUserPaused) and ratio >= Cfg.Threshold
            if want and not u.RSTNOn then
                u.RSTNOn = true
                u:SetMaintenanceConsumptionActive()
            elseif (not want) and u.RSTNOn then
                u.RSTNOn = false
                u:SetMaintenanceConsumptionInactive()
            end
        end
    end
    rawset(_G, 'RSTN_Rates', rates)
end

local function Grant(pending)
    -- v4 : le Pacing Patch v3+ verse deja ces RP chaque seconde (et les
    -- affiche) : on ne les verse pas une seconde fois
    if rawget(_G, 'RPP_PaysStations') == true then
        for a, v in pending do pending[a] = nil end
        return
    end
    local RM = rawget(_G, 'RSR_Control')
    local armies = {}
    for a, v in pending do table.insert(armies, a) end
    table.sort(armies)
    for _, a in armies do
        local amount = pending[a]
        pending[a] = nil
        if amount > 0 and RM ~= nil and type(RM.GrantCurrency) == 'function' then
            pcall(RM.GrantCurrency, a, amount, 'Station de recherche')
        end
    end
end

function Register(u)
    Stations[u:GetEntityId()] = u
end

function Unregister(u)
    Stations[u:GetEntityId()] = nil
end

function Start()
    if Started then return end
    Started = true
    Cfg = ReadConfig()
    LOG('[ResearchStation] actif : multiplicateur x' .. tostring(Cfg.Mult)
        .. ', seuil d\'energie ' .. tostring(Cfg.Threshold * 100) .. ' %, revenu RM '
        .. tostring(Cfg.IncomePct * 100) .. ' %'
        .. ((Cfg.Resources and ' - economie RM resources : AUCUN versement') or ''))
    ForkThread(function()
        local pending = {}
        local n = 0
        while true do
            WaitSeconds(1)
            local ok, err = pcall(Tick, pending)
            if not ok then WARN('[ResearchStation] erreur : ' .. tostring(err)) end
            n = n + 1
            if n >= GRANT_EVERY then
                n = 0
                if Cfg.Resources then
                    pending = {}
                else
                    local ok2, err2 = pcall(Grant, pending)
                    if not ok2 then WARN('[ResearchStation] erreur versement : ' .. tostring(err2)) end
                end
            end
        end
    end)
end
