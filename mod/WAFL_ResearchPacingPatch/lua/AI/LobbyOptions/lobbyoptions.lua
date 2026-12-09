-- ResearchMode Pacing Patch - options de lobby (section "AI Options").
-- "default" = index dans values (1 = premier). FAF enregistre le texte de
-- la valeur dans ScenarioInfo.Options ; le sim accepte aussi l'index.
AIOpts = {
    {
        default = 1,
        label = "RMPatch : correctif du revenu de RP",
        help = "on = le % « RM: очки из дохода массы » s'applique au vrai revenu de masse par seconde (celui de la barre). off = comportement d'origine de RM : le moteur donne un revenu par tick, le % vaut donc 10 fois moins (60 % = 6 %). Avec on, baisser le % de RM pour rester punitif (6 % avec on = 60 % sans).",
        key = 'RPP_IncomeFix',
        value_text = "%s",
        value_help = "Correctif du revenu de RP : %s",
        values = {
            'on', 'off',
        },
    },
    {
        default = 1,
        label = "RMPatch : priorité au palier T2/T3",
        help = "ai = comportement d'origine de RM (réserve pour les IA seulement, défaut). all = pour tous les joueurs, le palier en cours se sert en premier dans les RP, les bafs et unités prennent le reste (les bafs s'arrêtent si le revenu ne couvre pas le palier). Économie rp uniquement.",
        key = 'RPP_TierPriority',
        value_text = "%s",
        value_help = "Priorité au palier : %s",
        values = {
            'ai', 'all',
        },
    },
}
