
-- =====================================================================
-- ResearchPacingPatch v3 (Wafelmolt) - ajoute a la fin de
-- /mods/researchmode/modules/sim/control.lua (Research Mode v100).
-- Le fichier d'origine n'est pas modifie : ce code est concatene par le
-- systeme de hooks de FA, il voit donc les locales du module (OPT, S,
-- Guard, IsRes, NormChoice, TierRpReserve, DrainRp, IncomeThread) et les
-- remplace AVANT que Start() ne lance les threads.
--
-- 1) Correctif du revenu RP (option RPP_IncomeFix, defaut 'on') :
--    brain:GetEconomyIncome('MASS') rend le revenu PAR TICK (1/10 s).
--    RM le traitait comme un revenu par seconde, donc le coefficient du
--    lobby valait 10 fois moins que annonce (60 % = 6 %). 'on' multiplie
--    la lecture par 10 (revenu par seconde, celui de la barre).
-- 2) Priorite au palier (option RPP_TierPriority, defaut 'ai' depuis la v2) :
--    la reserve de la v100 (le palier en cours garde sa part de la
--    seconde suivante, bafs et unites prennent le reste) s'applique
--    aussi aux humains. 'ai' = comportement d'origine (IA seulement).
--    Economie 'rp' uniquement (l'economie 'resources' n'est pas touchee).
--
-- Deterministe : options lues dans ScenarioInfo.Options (identiques sur
-- tous les clients), aucune horloge, aucun pairs() sur l'ordre de calcul.
-- =====================================================================

local RPP_IncomeMult = 10
local RPP_TierAll = false

local function RPP_ReadOptions()
    local o = nil
    pcall(function() o = ScenarioInfo.Options end)
    if type(o) ~= 'table' then return end
    local f = NormChoice(o.RPP_IncomeFix, {'on', 'off'}, 'on')
    if f == 'off' then RPP_IncomeMult = 1 else RPP_IncomeMult = 10 end
    local t = NormChoice(o.RPP_TierPriority, {'ai', 'all'}, 'ai')
    RPP_TierAll = (t == 'all')
end

pcall(RPP_ReadOptions)

-- Reserve du palier : comme la v100, mais nulle quand la file des
-- paliers est en pause (sinon un palier en pause bloquerait les bafs).
local function RPP_TierReserve(st)
    if st.paused ~= nil and st.paused.tier == true then return 0 end
    return TierRpReserve(st)
end

DrainRp = function(st, q, step)
    if q.duration == nil or q.duration <= 0 then return 1 end
    if q.rp == nil or q.rp <= 0 then return 1 end
    local need = q.rp / q.duration * step
    if need <= 0 then return 1 end
    local take = st.rp
    if q.kind ~= 'tier' and (st.plan ~= nil or RPP_TierAll) then
        take = take - RPP_TierReserve(st)
    end
    if take > need then take = need end
    if take < 0 then take = 0 end
    st.rp = st.rp - take
    q.paidRp = (q.paidRp or 0) + take
    q.stalled = (take < need * 0.99)
    return take / need
end

IncomeThread = function()
    pcall(RPP_ReadOptions)
    -- v3 : les RP des Stations de recherche (mod ResearchStation v4+) passent
    -- par ici : verses chaque seconde et comptes dans le RP/s du panneau
    -- (avant : paquets toutes les 10 s, invisibles dans le RP/s)
    rawset(_G, 'RPP_PaysStations', true)
    LOG('[RPPatch] v3 actif : revenu RP x' .. tostring(RPP_IncomeMult)
        .. ' (lecture par tick -> par seconde), priorite palier = '
        .. ((RPP_TierAll and 'tous') or 'IA seulement'))
    while true do
        WaitSeconds(1)
        Guard('IncomeThread', function()
            if OPT == nil then return end
            for k, army in S.players do
                local _k, _army = k, army
                local st = S.army[_army]
                if st ~= nil and not IsRes() then
                    local inc = 0
                    local brain = ArmyBrains[_army]
                    if brain ~= nil and not brain:IsDefeated() then
                        pcall(function()
                            inc = brain:GetEconomyIncome('MASS') or 0
                        end)
                    end
                    inc = inc * RPP_IncomeMult
                    local gain = inc * OPT.incomePct
                    local rpLvl = st.levels['spec_rpinc'] or 0
                    if rpLvl > 0 then
                        gain = gain * (1 + 0.2 * rpLvl)
                    end
                    local stn = 0
                    local rates = rawget(_G, 'RSTN_Rates')
                    if type(rates) == 'table' then stn = tonumber(rates[_army]) or 0 end
                    if stn > 0 then gain = gain + stn end
                    local rpPrev = st.rp or 0
                    if gain > 0 then
                        st.rp = st.rp + gain
                        st.rpIncome = st.rpIncome + gain
                    end
                    st.rpRate = gain
                    local net = (st.rp or 0) - (st.rpPrevTick or rpPrev)
                    st.rpPrevTick = st.rp or 0
                    if net > gain then net = gain end
                    st.netRate = net
                    st.drainRate = gain - net
                    st.diagAt = st.diagAt or 0
                    if GetGameTimeSeconds() - st.diagAt >= 60 then
                        st.diagAt = GetGameTimeSeconds()
                        LOG('RM rp diag: army ' .. tostring(_army)
                            .. ' inc=' .. string.format('%.1f', inc)
                            .. ' coef=' .. string.format('%.2f', OPT.incomePct or 0)
                            .. ' gain=' .. string.format('%.1f', gain)
                            .. ' net=' .. string.format('%.1f', net)
                            .. ' drain=' .. string.format('%.1f', gain - net)
                            .. ' stations=' .. string.format('%.1f', stn)
                            .. ' [RPPatch x' .. tostring(RPP_IncomeMult) .. ']')
                    end
                end
            end
        end)
    end
end
