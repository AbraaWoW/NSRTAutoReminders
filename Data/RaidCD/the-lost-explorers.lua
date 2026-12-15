-- Généré par NSRTAutoReminders-build.py — ne pas éditer.
-- Plan Raid CD d'origine de ce boss : Heroique et Mythique.
-- 3 kills Warcraft Logs compares (selection = "fastest" :
-- les plus rapides ; "median" : duree proche de la mediane de tous les kills).
-- Un CD est garde s'il tombe au meme moment (±10 s) dans au moins 2 kills.
-- t = secondes depuis le pull, spell = spellID, w = fenetre de degats,
-- n = nombre de kills ou ce CD tombe a ce moment.
local ADDON_NAME, EP = ...
EP.RaidCDPlans = EP.RaidCDPlans or {}
EP.RaidCDPlans[3497] = { -- The Lost Explorers
    ["Heroic"] = {
        duration = 144,
        method = "compare",
        selection = "median",
        damageStep = 5,
        damage = "9999744555546555555555551",
        kills = { "R1CFBmyhnjk2LP79#5", "gzaXA9V2xwbR3Wc7#21", "9vQbJ7R1wY2tNVqK#12" },
        lines = {
            { t = 5, spell = 31884, w = 1, n = 2 },
            { t = 5, spell = 31884, w = 1, n = 2 },
            { t = 5, spell = 31884, w = 1, n = 2 },
            { t = 5, spell = 31884, w = 1, n = 2 },
            { t = 7, spell = 370553, w = 1, n = 2 },
            { t = 7, spell = 370553, w = 1, n = 2 },
            { t = 17, spell = 391528, w = 2, n = 2 },
            { t = 17, spell = 391528, w = 2, n = 2 },
            { t = 49, spell = 740, w = 3, n = 2 },
            { t = 67, spell = 31884, w = 4, n = 2 },
            { t = 67, spell = 31884, w = 4, n = 2 },
            { t = 78, spell = 391528, w = 5, n = 2 },
        },
    },
    ["Mythic"] = {
        duration = 184,
        method = "compare",
        selection = "fastest",
        damageStep = 5,
        damage = "999999999999654444444443",
        kills = { "M7L6bKhryxBc42Yw#16", "1yRYVnr9g24tJWFp#27", "maX38LnWgwcDBRFh#4" },
        lines = {
            { t = 6, spell = 31884, w = 1, n = 2 },
            { t = 6, spell = 31884, w = 1, n = 2 },
            { t = 6, spell = 370553, w = 1, n = 3 },
            { t = 6, spell = 370553, w = 1, n = 3 },
            { t = 30, spell = 391528, w = 2, n = 2 },
            { t = 31, spell = 370553, w = 2, n = 2 },
            { t = 63, spell = 370553, w = 3, n = 2 },
            { t = 64, spell = 31884, w = 3, n = 2 },
            { t = 68, spell = 97462, w = 3, n = 2 },
            { t = 71, spell = 374227, w = 3, n = 2 },
            { t = 100, spell = 97462, w = 4, n = 2 },
        },
    },
}
