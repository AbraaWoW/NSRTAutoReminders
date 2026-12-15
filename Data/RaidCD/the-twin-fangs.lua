-- Généré par NSRTAutoReminders-build.py — ne pas éditer.
-- Plan Raid CD d'origine de ce boss : Heroique et Mythique.
-- 3 kills Warcraft Logs compares (selection = "fastest" :
-- les plus rapides ; "median" : duree proche de la mediane de tous les kills).
-- Un CD est garde s'il tombe au meme moment (±10 s) dans au moins 2 kills.
-- t = secondes depuis le pull, spell = spellID, w = fenetre de degats,
-- n = nombre de kills ou ce CD tombe a ce moment.
local ADDON_NAME, EP = ...
EP.RaidCDPlans = EP.RaidCDPlans or {}
EP.RaidCDPlans[3421] = { -- The Twin Fangs
    ["Heroic"] = {
        duration = 226,
        method = "compare",
        selection = "median",
        damageStep = 5,
        damage = "7788888888888888999999999999999999999999998882",
        kills = { "JwhKz6jyATZrf14V#27", "Rvbxj4wn1WKcm82p#51", "A8prtkPC7LTQB49b#36" },
        lines = {
            { t = 2, spell = 31884, w = 1, n = 3 },
            { t = 4, spell = 370553, w = 1, n = 2 },
            { t = 4, spell = 370553, w = 1, n = 2 },
            { t = 40, spell = 31884, w = 2, n = 2 },
            { t = 52, spell = 31821, w = 3, n = 3 },
            { t = 52, spell = 370553, w = 3, n = 2 },
            { t = 64, spell = 31884, w = 4, n = 2 },
            { t = 125, spell = 31884, w = 5, n = 2 },
            { t = 137, spell = 370553, w = 6, n = 2 },
            { t = 151, spell = 374968, w = 7, n = 2 },
            { t = 152, spell = 106898, w = 7, n = 2 },
            { t = 163, spell = 31884, w = 8, n = 3 },
            { t = 186, spell = 370553, w = 9, n = 2 },
            { t = 191, spell = 31884, w = 9, n = 2 },
        },
    },
    ["Mythic"] = {
        duration = 257,
        method = "compare",
        selection = "fastest",
        damageStep = 5,
        damage = "888888889999999999999999999999999999999999999999999582",
        kills = { "M7L6bKhryxBc42Yw#59", "maX38LnWgwcDBRFh#8", "AxzB8kYyN2mXhG6Q#31" },
        lines = {
            { t = 2, spell = 31884, w = 1, n = 3 },
            { t = 4, spell = 370553, w = 1, n = 3 },
            { t = 4, spell = 370553, w = 1, n = 3 },
            { t = 5, spell = 370537, w = 1, n = 2 },
            { t = 52, spell = 363534, w = 2, n = 2 },
            { t = 59, spell = 98008, w = 2, n = 2 },
            { t = 64, spell = 31884, w = 3, n = 3 },
            { t = 66, spell = 370553, w = 3, n = 2 },
            { t = 96, spell = 370537, w = 4, n = 2 },
            { t = 99, spell = 114052, w = 4, n = 3 },
            { t = 126, spell = 31884, w = 5, n = 3 },
            { t = 135, spell = 192077, w = 5, n = 2 },
            { t = 135, spell = 374968, w = 5, n = 2 },
            { t = 135, spell = 374968, w = 5, n = 2 },
            { t = 138, spell = 370553, w = 6, n = 2 },
            { t = 188, spell = 31884, w = 7, n = 3 },
            { t = 249, spell = 98008, w = 8, n = 2 },
            { t = 249, spell = 31884, w = 8, n = 3 },
        },
    },
}
