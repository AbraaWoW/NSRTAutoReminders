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
        method = "compare",
        selection = "median",
        damageStep = 5,
        damage = "89999999999999999999999999999995",
        kills = { "WAyTwFz2VZrCcMJK#2", "K4MFAjtxgDRzXHpf#6", "nmQPLw3kVqWvfc6H#20" },
        lines = {
            { t = 2, spell = 10060, w = 1, n = 3 },
            { t = 2, spell = 10060, w = 1, n = 3 },
            { t = 2, spell = 10060, w = 1, n = 3 },
            { t = 46, spell = 64843, w = 2, n = 2 },
            { t = 91, spell = 64843, w = 3, n = 2 },
            { t = 92, spell = 200183, w = 3, n = 2 },
            { t = 126, spell = 10060, w = 4, n = 3 },
            { t = 126, spell = 10060, w = 4, n = 3 },
            { t = 126, spell = 10060, w = 4, n = 3 },
        },
    },
    ["Mythic"] = {
        duration = 206,
        method = "compare",
        selection = "fastest",
        damageStep = 5,
        damage = "677788888899999999999888899999889888888774",
        kills = { "zQn3ApKcMGVYT72X#7", "ZFcfXnBRAMCyDvwg#1", "AxzB8kYyN2mXhG6Q#36" },
        lines = {
            { t = 32, spell = 10060, w = 1, n = 3 },
            { t = 32, spell = 10060, w = 1, n = 3 },
            { t = 32, spell = 10060, w = 1, n = 3 },
            { t = 32, spell = 10060, w = 1, n = 3 },
            { t = 91, spell = 374227, w = 2, n = 2 },
            { t = 92, spell = 114052, w = 2, n = 3 },
            { t = 94, spell = 97462, w = 2, n = 2 },
            { t = 119, spell = 51052, w = 3, n = 2 },
            { t = 155, spell = 10060, w = 4, n = 2 },
            { t = 155, spell = 10060, w = 4, n = 2 },
            { t = 155, spell = 10060, w = 4, n = 2 },
            { t = 155, spell = 10060, w = 4, n = 2 },
            { t = 201, spell = 98008, w = 5, n = 2 },
        },
    },
}
