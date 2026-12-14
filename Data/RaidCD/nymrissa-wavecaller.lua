-- Généré par NSRTAutoReminders-build.py — ne pas éditer.
-- Plan Raid CD d'origine de ce boss : Heroique et Mythique.
-- Les 3 kills les plus rapides sur Warcraft Logs, compares :
-- un CD est garde s'il tombe au meme moment (±10 s) dans au moins 2 kills.
-- t = secondes depuis le pull, spell = spellID, w = fenetre de degats,
-- n = nombre de kills ou ce CD tombe a ce moment.
local ADDON_NAME, EP = ...
EP.RaidCDPlans = EP.RaidCDPlans or {}
EP.RaidCDPlans[3379] = { -- Nymrissa Wavecaller
    ["Heroic"] = {
        duration = 142,
        method = "compare",
        kills = { "aWKyw86Jt2gGPBVf#31", "FzdmAZnjXBMbwH6N#30", "cRpzgJTk3AFf98qB#4" },
        lines = {
            { t = 1, spell = 31884, w = 1, n = 3 },
            { t = 8, spell = 391528, w = 1, n = 2 },
            { t = 45, spell = 64843, w = 2, n = 2 },
            { t = 63, spell = 31884, w = 3, n = 3 },
            { t = 90, spell = 200183, w = 4, n = 2 },
            { t = 126, spell = 31884, w = 5, n = 3 },
        },
    },
    ["Mythic"] = {
        duration = 206,
        method = "compare",
        kills = { "zQn3ApKcMGVYT72X#7", "ZFcfXnBRAMCyDvwg#1", "AxzB8kYyN2mXhG6Q#36" },
        lines = {
            { t = 2, spell = 31884, w = 1, n = 3 },
            { t = 2, spell = 31884, w = 1, n = 3 },
            { t = 3, spell = 370537, w = 1, n = 2 },
            { t = 5, spell = 370553, w = 1, n = 3 },
            { t = 5, spell = 370553, w = 1, n = 3 },
            { t = 63, spell = 31884, w = 2, n = 3 },
            { t = 63, spell = 370553, w = 2, n = 2 },
            { t = 91, spell = 374227, w = 3, n = 2 },
            { t = 92, spell = 114052, w = 3, n = 3 },
            { t = 94, spell = 97462, w = 3, n = 2 },
            { t = 109, spell = 374968, w = 4, n = 2 },
            { t = 119, spell = 51052, w = 4, n = 2 },
            { t = 127, spell = 31884, w = 5, n = 3 },
            { t = 151, spell = 370553, w = 6, n = 3 },
            { t = 189, spell = 370537, w = 7, n = 2 },
            { t = 189, spell = 31884, w = 7, n = 2 },
            { t = 201, spell = 98008, w = 8, n = 2 },
        },
    },
}
