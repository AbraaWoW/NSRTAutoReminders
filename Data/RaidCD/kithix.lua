-- Généré par NSRTAutoReminders-build.py — ne pas éditer.
-- Plan Raid CD d'origine de ce boss : Heroique et Mythique.
-- 3 kills Warcraft Logs compares (selection = "fastest" :
-- les plus rapides ; "median" : duree proche de la mediane de tous les kills).
-- Un CD est garde s'il tombe au meme moment (±10 s) dans au moins 2 kills.
-- t = secondes depuis le pull, spell = spellID, w = fenetre de degats,
-- n = nombre de kills ou ce CD tombe a ce moment.
local ADDON_NAME, EP = ...
EP.RaidCDPlans = EP.RaidCDPlans or {}
EP.RaidCDPlans[3513] = { -- Kith'ix
    ["Heroic"] = {
        duration = 146,
        method = "compare",
        selection = "median",
        damageStep = 5,
        damage = "888888888899999999999998998882",
        kills = { "H3ZkGC1qhfTxrDa4#20", "36c8f1pHZmBwCbDY#15", "tNj6PCQRxrDwWVB2#51" },
        lines = {
            { t = 5, spell = 10060, w = 1, n = 3 },
            { t = 5, spell = 10060, w = 1, n = 3 },
            { t = 5, spell = 10060, w = 1, n = 3 },
            { t = 5, spell = 10060, w = 1, n = 3 },
            { t = 15, spell = 200183, w = 1, n = 2 },
            { t = 19, spell = 114052, w = 2, n = 3 },
            { t = 132, spell = 10060, w = 3, n = 3 },
            { t = 132, spell = 10060, w = 3, n = 3 },
            { t = 132, spell = 10060, w = 3, n = 3 },
            { t = 132, spell = 10060, w = 3, n = 3 },
        },
    },
    ["Mythic"] = {
        duration = 261,
        method = "compare",
        selection = "fastest",
        damageStep = 5,
        damage = "66667777777777777778888888888888888888888886698777671",
        kills = { "maX38LnWgwcDBRFh#9", "v7xrLbYwyZ9FqC3p#7", "yABcgtXjV48kFrW2#17" },
        lines = {
            { t = 2, spell = 200183, w = 1, n = 3 },
            { t = 3, spell = 10060, w = 1, n = 3 },
            { t = 3, spell = 10060, w = 1, n = 3 },
            { t = 6, spell = 64843, w = 1, n = 2 },
            { t = 15, spell = 391528, w = 2, n = 2 },
            { t = 15, spell = 114052, w = 2, n = 2 },
            { t = 27, spell = 29166, w = 3, n = 3 },
            { t = 89, spell = 98008, w = 4, n = 2 },
            { t = 122, spell = 374227, w = 5, n = 2 },
            { t = 122, spell = 97462, w = 5, n = 2 },
            { t = 123, spell = 200183, w = 5, n = 3 },
            { t = 125, spell = 10060, w = 5, n = 2 },
            { t = 125, spell = 10060, w = 5, n = 2 },
            { t = 194, spell = 64843, w = 6, n = 2 },
            { t = 196, spell = 114052, w = 6, n = 2 },
            { t = 198, spell = 196718, w = 6, n = 2 },
            { t = 201, spell = 47788, w = 6, n = 2 },
            { t = 246, spell = 200183, w = 7, n = 3 },
            { t = 250, spell = 10060, w = 7, n = 2 },
            { t = 250, spell = 10060, w = 7, n = 2 },
        },
    },
}
