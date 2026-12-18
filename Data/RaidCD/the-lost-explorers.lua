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
        duration = 143,
        method = "top1",
        selection = "median",
        damageStep = 5,
        damage = "9999644555544555555555553",
        kills = { "9vQbJ7R1wY2tNVqK#12" },
        lines = {
            { t = 2, spell = 10060, w = 1, n = 1 },
            { t = 10, spell = 10060, w = 1, n = 1 },
            { t = 10, spell = 10060, w = 1, n = 1 },
            { t = 11, spell = 10060, w = 1, n = 1 },
            { t = 11, spell = 10060, w = 1, n = 1 },
            { t = 18, spell = 391528, w = 2, n = 1 },
            { t = 19, spell = 200183, w = 2, n = 1 },
            { t = 49, spell = 29166, w = 3, n = 1 },
            { t = 49, spell = 740, w = 3, n = 1 },
            { t = 78, spell = 391528, w = 4, n = 1 },
            { t = 90, spell = 64843, w = 5, n = 1 },
            { t = 112, spell = 47788, w = 6, n = 1 },
            { t = 122, spell = 10060, w = 7, n = 1 },
            { t = 128, spell = 102342, w = 7, n = 1 },
            { t = 132, spell = 10060, w = 7, n = 1 },
            { t = 132, spell = 10060, w = 7, n = 1 },
            { t = 134, spell = 10060, w = 8, n = 1 },
            { t = 134, spell = 10060, w = 8, n = 1 },
            { t = 139, spell = 391528, w = 8, n = 1 },
            { t = 140, spell = 200183, w = 8, n = 1 },
        },
    },
    ["Mythic"] = {
        duration = 184,
        method = "compare",
        selection = "fastest",
        damageStep = 5,
        damage = "999999999988655555555553",
        kills = { "8YcFRvqjgTnrAfz6#15", "1yRYVnr9g24tJWFp#27", "maX38LnWgwcDBRFh#4" },
        lines = {
            { t = 10, spell = 10060, w = 1, n = 3 },
            { t = 10, spell = 10060, w = 1, n = 3 },
            { t = 10, spell = 10060, w = 1, n = 3 },
            { t = 10, spell = 10060, w = 1, n = 3 },
            { t = 10, spell = 10060, w = 1, n = 3 },
            { t = 10, spell = 10060, w = 1, n = 3 },
            { t = 10, spell = 10060, w = 1, n = 3 },
            { t = 24, spell = 29166, w = 2, n = 2 },
            { t = 30, spell = 391528, w = 2, n = 2 },
            { t = 67, spell = 97462, w = 3, n = 2 },
            { t = 72, spell = 374227, w = 3, n = 2 },
            { t = 98, spell = 97462, w = 4, n = 2 },
        },
    },
}
