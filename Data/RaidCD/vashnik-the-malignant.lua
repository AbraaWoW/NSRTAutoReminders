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
        method = "top1",
        selection = "median",
        damageStep = 5,
        damage = "9999999999999999999999999999999994",
        kills = { "qLn9Rm38dF2H4bNk#18" },
        lines = {
            { t = 0, spell = 10060, w = 1, n = 1 },
            { t = 0, spell = 10060, w = 1, n = 1 },
            { t = 6, spell = 391528, w = 1, n = 1 },
            { t = 14, spell = 200183, w = 2, n = 1 },
            { t = 34, spell = 114052, w = 3, n = 1 },
            { t = 46, spell = 64843, w = 4, n = 1 },
            { t = 108, spell = 98008, w = 5, n = 1 },
            { t = 116, spell = 391528, w = 5, n = 1 },
            { t = 123, spell = 10060, w = 6, n = 1 },
            { t = 123, spell = 10060, w = 6, n = 1 },
            { t = 126, spell = 6940, w = 6, n = 1 },
            { t = 138, spell = 200183, w = 7, n = 1 },
            { t = 159, spell = 97462, w = 8, n = 1 },
        },
    },
    ["Mythic"] = {
        duration = 185,
        method = "top1",
        selection = "fastest",
        damageStep = 5,
        damage = "8888889999999999999999999999999999999799994",
        kills = { "xLkbJCHgKWmQdZpX#46" },
        lines = {
            { t = 3, spell = 10060, w = 1, n = 1 },
            { t = 3, spell = 10060, w = 1, n = 1 },
            { t = 12, spell = 391528, w = 1, n = 1 },
            { t = 40, spell = 97462, w = 2, n = 1 },
            { t = 43, spell = 196718, w = 2, n = 1 },
            { t = 43, spell = 200183, w = 2, n = 1 },
            { t = 47, spell = 64843, w = 2, n = 1 },
            { t = 71, spell = 10060, w = 3, n = 1 },
            { t = 71, spell = 10060, w = 3, n = 1 },
            { t = 117, spell = 64843, w = 4, n = 1 },
            { t = 130, spell = 200183, w = 5, n = 1 },
            { t = 135, spell = 391528, w = 5, n = 1 },
            { t = 152, spell = 10060, w = 6, n = 1 },
            { t = 152, spell = 10060, w = 6, n = 1 },
            { t = 164, spell = 200183, w = 7, n = 1 },
            { t = 166, spell = 374227, w = 7, n = 1 },
            { t = 183, spell = 47788, w = 8, n = 1 },
        },
    },
}
