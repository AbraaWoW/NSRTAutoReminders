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
            { t = 4, spell = 10060, w = 1, n = 2 },
            { t = 52, spell = 31821, w = 2, n = 3 },
            { t = 55, spell = 116849, w = 2, n = 2 },
            { t = 131, spell = 10060, w = 3, n = 2 },
            { t = 131, spell = 10060, w = 3, n = 2 },
        },
    },
    ["Mythic"] = {
        duration = 257,
        method = "compare",
        selection = "fastest",
        damageStep = 5,
        damage = "8899999999999999999999999999999999999999999999999994",
        kills = { "M7L6bKhryxBc42Yw#59", "maX38LnWgwcDBRFh#8", "NgAkZ8zb1pn3vtXJ#52" },
        lines = {
            { t = 6, spell = 10060, w = 1, n = 3 },
            { t = 6, spell = 10060, w = 1, n = 3 },
            { t = 6, spell = 10060, w = 1, n = 3 },
            { t = 7, spell = 391528, w = 1, n = 2 },
            { t = 26, spell = 29166, w = 2, n = 2 },
            { t = 59, spell = 98008, w = 3, n = 2 },
            { t = 60, spell = 1022, w = 3, n = 2 },
            { t = 68, spell = 391528, w = 3, n = 2 },
            { t = 100, spell = 114052, w = 4, n = 2 },
            { t = 113, spell = 97462, w = 5, n = 2 },
            { t = 127, spell = 10060, w = 6, n = 3 },
            { t = 127, spell = 10060, w = 6, n = 3 },
            { t = 129, spell = 391528, w = 6, n = 2 },
            { t = 191, spell = 391528, w = 7, n = 2 },
            { t = 206, spell = 29166, w = 8, n = 2 },
            { t = 249, spell = 10060, w = 9, n = 2 },
            { t = 249, spell = 98008, w = 9, n = 2 },
            { t = 253, spell = 391528, w = 9, n = 2 },
        },
    },
}
