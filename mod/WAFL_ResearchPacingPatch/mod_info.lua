name = "[WAFL] ResearchMode Pacing Patch"
uid = "3116d451-dba1-wafl-4a5e-9d7c2b41rppv6"
version = 6
copyright = ""
description = "Patch de Research Mode v100 (hooks, le mod d'origine n'est pas modifie) : revenu de RP corrige (le coefficient du lobby s'applique au revenu de masse par seconde, et non plus par tick) et, en option (desactivee par defaut), priorite au palier T2/T3 en cours pour tous les joueurs. Deux options dans AI Options du lobby."
author = "Wafèlmolt"
url = ""
icon = ""
selectable = true
enabled = true
exclusive = false
ui_only = false

-- L'uid change a chaque version (suffixe vN) : un joueur qui n'a pas la
-- meme version est signale manquant dans le lobby au lieu de provoquer
-- une desynchro en cours de partie.
-- Research Mode n'est pas mis en requires (son uid change avec sa
-- version) ; sans lui, le hook ne s'applique a rien.
requires = {}
requiresNames = {}
conflicts = {}

-- ORDRE DE CHARGEMENT WAFL (genere par WAFL_Pack/tools/wafl_order.py, ne pas editer a la main).
-- FAF 3841 ordonne les mods sans contrainte selon ce qui est installe sur chaque PC
-- (desync au beat 0). Chaque mod WAFL se place apres tous les precedents de la
-- chaine, toutes versions confondues : uid = prefixe fixe .. 'v' .. version.
-- Publier une nouvelle version d'un mod n'oblige donc pas a republier les autres.
-- Seules des boucles et des concatenations sont possibles ici (pas de bibliotheque).
before = {}
after = { "75F56086-6E69-4F21-9E66-1F17E0AAE001" } -- Infinite Mass Extractors
do
    local nb, na = 0, 1
    local function After(prefix, maxv) for v = 1, maxv do na = na + 1; after[na] = prefix .. "v" .. v end end
    local function Before(prefix, maxv) for v = 1, maxv do nb = nb + 1; before[nb] = prefix .. "v" .. v end end
    After("6f2b7c31-9d4e-5a8f-b3c2-7e1d0f9a4", 300) -- DarkLegacyAI
    After("a5fc2685-f77a-wafl-47ef-a3540d9c", 300) -- Lobby Limits Patch
    After("5b7d42a6-5719-wafl-40f7-9ec1e5de", 300) -- Supply Network (+ Evolving Unit Cap)
    After("df5e623b-21be-wafl-4795-8a343f79", 300) -- SupplyNetwork DLAI Compat (+ EvolvingCap)
    After("ea3632b8-ebab-wafl-42a1-a288ac51", 300) -- Station de recherche
    Before("L4c1AcU-fG8T6jW-m8DBe9b-LegacyACU0", 300) -- LegacyACU
    Before("v54uFUp-fG8T6jW-m8DBe9b-TH1boFU11", 600) -- DarkLegacy
end
