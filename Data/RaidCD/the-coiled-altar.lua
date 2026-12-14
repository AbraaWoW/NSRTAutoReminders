-- Généré par NSRTAutoReminders-build.py — ne pas éditer.
-- Plan Raid CD d'origine de ce boss : Heroique et Mythique.
-- Les 3 kills les plus rapides sur Warcraft Logs, compares :
-- un CD est garde s'il tombe au meme moment (±10 s) dans au moins 2 kills.
-- t = secondes depuis le pull, spell = spellID, w = fenetre de degats,
-- n = nombre de kills ou ce CD tombe a ce moment.
local ADDON_NAME, EP = ...
EP.RaidCDPlans = EP.RaidCDPlans or {}
EP.RaidCDPlans[3429] = { -- The Coiled Altar
    ["Heroic"] = {
        duration = 147,
        method = "compare",
        kills = { "q8tdDW76YPQ2zykC#1", "MLyJ3z8WQjpVwHvP#1", "FQHBqjP4TnmC37VN#7" },
        lines = {
            { t = 11, spell = 31884, w = 1, n = 2 },
        },
    },
    ["Mythic"] = {
        duration = 376,
        method = "compare",
        kills = { "LPW3jycxvfVAprTD#30", "maX38LnWgwcDBRFh#2", "6aWKG3TMm4f1gD9X#23" },
        lines = {
            { t = 1, spell = 374968, w = 1, n = 2 },
            { t = 2, spell = 31884, w = 1, n = 3 },
            { t = 3, spell = 370537, w = 1, n = 2 },
            { t = 8, spell = 370553, w = 1, n = 3 },
            { t = 8, spell = 370553, w = 1, n = 3 },
            { t = 20, spell = 391528, w = 2, n = 2 },
            { t = 29, spell = 740, w = 2, n = 2 },
            { t = 50, spell = 51052, w = 3, n = 2 },
            { t = 51, spell = 374227, w = 3, n = 2 },
            { t = 64, spell = 31884, w = 4, n = 3 },
            { t = 65, spell = 370553, w = 4, n = 3 },
            { t = 65, spell = 370553, w = 4, n = 3 },
            { t = 81, spell = 391528, w = 5, n = 2 },
            { t = 116, spell = 374227, w = 6, n = 2 },
            { t = 117, spell = 196718, w = 6, n = 3 },
            { t = 118, spell = 51052, w = 6, n = 2 },
            { t = 118, spell = 98008, w = 6, n = 2 },
            { t = 122, spell = 363534, w = 6, n = 2 },
            { t = 125, spell = 31884, w = 6, n = 3 },
            { t = 142, spell = 374968, w = 7, n = 2 },
            { t = 158, spell = 370553, w = 8, n = 2 },
            { t = 158, spell = 370553, w = 8, n = 2 },
            { t = 192, spell = 31884, w = 9, n = 3 },
            { t = 194, spell = 374968, w = 9, n = 2 },
            { t = 246, spell = 370553, w = 10, n = 3 },
            { t = 246, spell = 370553, w = 10, n = 3 },
            { t = 255, spell = 31884, w = 10, n = 3 },
            { t = 267, spell = 374227, w = 11, n = 2 },
            { t = 289, spell = 374968, w = 12, n = 2 },
            { t = 299, spell = 370553, w = 13, n = 3 },
            { t = 316, spell = 31884, w = 14, n = 3 },
            { t = 323, spell = 391528, w = 14, n = 2 },
        },
    },
}
