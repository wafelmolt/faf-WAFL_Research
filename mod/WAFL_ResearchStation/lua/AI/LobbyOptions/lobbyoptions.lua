-- Station de recherche - options de lobby (section "AI Options").
-- "default" = index dans values (1 = premier). FAF enregistre le texte de
-- la valeur dans ScenarioInfo.Options ; le sim accepte aussi l'index.
AIOpts = {
    {
        default = 3,
        label = "Station de recherche : rendement",
        help = "RP/s d'une station = masse qu'un fabricateur ferait avec la même énergie × % « RM : PR tirés du revenu de masse » × ce multiplicateur. 1 = autant que la route énergie → fabricateur → RP, mais seulement en RP. Nécessite le ResearchMode Pacing Patch (correctif du revenu) pour un rythme cohérent.",
        key = 'RSTN_Mult',
        value_text = "x%s",
        value_help = "Rendement des stations : x%s",
        values = {
            '1', '1.25', '1.5', '2',
        },
    },
    {
        default = 2,
        label = "Station de recherche : seuil d'énergie",
        help = "Les stations ne tournent que si le stock d'énergie de l'armée est au moins à ce niveau ; en dessous elles s'arrêtent, puis repartent seules.",
        key = 'RSTN_Threshold',
        value_text = "%s %%",
        value_help = "Stations actives au-dessus de %s %% du stock d'énergie",
        values = {
            '25', '50', '75',
        },
    },
}
