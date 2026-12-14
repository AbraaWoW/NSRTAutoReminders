-- Généré par NSRTAutoReminders-build.py — ne pas éditer.
-- Plan Raid CD d'origine de ce boss : Heroique et Mythique.
-- 3 kills Warcraft Logs compares (selection = "fastest" :
-- les plus rapides ; "median" : duree proche de la mediane de tous les kills).
-- Un CD est garde s'il tombe au meme moment (±10 s) dans au moins 2 kills.
-- t = secondes depuis le pull, spell = spellID, w = fenetre de degats,
-- n = nombre de kills ou ce CD tombe a ce moment.
local ADDON_NAME, EP = ...
EP.RaidCDPlans = EP.RaidCDPlans or {}
EP.RaidCDPlans[3379] = { -- Nymrissa Wavecaller
    ["Heroic"] = {
        duration = 157,
        method = "top1",
        selection = "median",
        damageStep = 5,
        damage = "30044400004400070000700004405009",
        kills = { "WAyTwFz2VZrCcMJK#2" },
        lines = {
            { t = 1, spell = 31884, w = 1, n = 1 },
            { t = 14, spell = 114052, w = 2, n = 1 },
            { t = 46, spell = 64843, w = 3, n = 1 },
            { t = 56, spell = 1044, w = 3, n = 1 },
            { t = 64, spell = 31884, w = 4, n = 1 },
            { t = 91, spell = 200183, w = 5, n = 1 },
            { t = 110, spell = 106898, w = 6, n = 1 },
            { t = 115, spell = 192077, w = 6, n = 1 },
            { t = 116, spell = 192077, w = 6, n = 1 },
            { t = 118, spell = 98008, w = 6, n = 1 },
            { t = 125, spell = 31884, w = 7, n = 1 },
        },
    },
    ["Mythic"] = {
        duration = 206,
        method = "compare",
        selection = "fastest",
        damageStep = 5,
        damage = "070353030804090509040804090404540805057908",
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
