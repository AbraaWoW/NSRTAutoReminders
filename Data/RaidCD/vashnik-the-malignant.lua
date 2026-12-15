-- Généré par NSRTAutoReminders-build.py — ne pas éditer.
-- Plan Raid CD d'origine de ce boss : Heroique et Mythique.
-- 3 kills Warcraft Logs compares (selection = "fastest" :
-- les plus rapides ; "median" : duree proche de la mediane de tous les kills).
-- Un CD est garde s'il tombe au meme moment (±10 s) dans au moins 2 kills.
-- t = secondes depuis le pull, spell = spellID, w = fenetre de degats,
-- n = nombre de kills ou ce CD tombe a ce moment.
local ADDON_NAME, EP = ...
EP.RaidCDPlans = EP.RaidCDPlans or {}
EP.RaidCDPlans[3455] = { -- Vashnik the Malignant
    ["Heroic"] = {
        duration = 167,
        method = "compare",
        selection = "median",
        damageStep = 5,
        damage = "9999999999999999999999999999999994",
        kills = { "qLn9Rm38dF2H4bNk#18", "TNCnQXaRWHVb3P2m#11", "8XYtKwPkcHq3afmJ#5" },
        lines = {
            { t = 2, spell = 31884, w = 1, n = 2 },
            { t = 7, spell = 370553, w = 1, n = 3 },
            { t = 7, spell = 370553, w = 1, n = 3 },
            { t = 68, spell = 370553, w = 2, n = 2 },
            { t = 108, spell = 98008, w = 3, n = 2 },
            { t = 125, spell = 370553, w = 4, n = 2 },
            { t = 133, spell = 31884, w = 4, n = 3 },
            { t = 155, spell = 370553, w = 5, n = 2 },
            { t = 155, spell = 370553, w = 5, n = 2 },
        },
    },
    ["Mythic"] = {
        duration = 210,
        method = "compare",
        selection = "fastest",
        damageStep = 5,
        damage = "8888889999999999999999999999999999999799994",
        kills = { "xLkbJCHgKWmQdZpX#46", "rQm8bdJyhFXfBMpD#15", "maX38LnWgwcDBRFh#7" },
        lines = {
            { t = 1, spell = 31884, w = 1, n = 2 },
            { t = 5, spell = 370553, w = 1, n = 3 },
            { t = 5, spell = 370553, w = 1, n = 3 },
            { t = 9, spell = 391528, w = 1, n = 2 },
            { t = 43, spell = 200183, w = 2, n = 2 },
            { t = 53, spell = 370553, w = 2, n = 2 },
            { t = 62, spell = 31884, w = 3, n = 2 },
            { t = 66, spell = 370553, w = 3, n = 2 },
            { t = 115, spell = 64843, w = 4, n = 2 },
            { t = 123, spell = 31884, w = 4, n = 2 },
            { t = 131, spell = 391528, w = 5, n = 2 },
            { t = 137, spell = 370553, w = 5, n = 3 },
            { t = 188, spell = 370553, w = 6, n = 2 },
            { t = 192, spell = 31884, w = 6, n = 2 },
            { t = 205, spell = 370553, w = 7, n = 2 },
        },
    },
}
