-- Généré par NSRTAutoReminders-build.py — ne pas éditer.
-- Plan Raid CD d'origine de ce boss : Heroique et Mythique.
-- 3 kills Warcraft Logs compares (selection = "fastest" :
-- les plus rapides ; "median" : duree proche de la mediane de tous les kills).
-- Un CD est garde s'il tombe au meme moment (±10 s) dans au moins 2 kills.
-- t = secondes depuis le pull, spell = spellID, w = fenetre de degats,
-- n = nombre de kills ou ce CD tombe a ce moment.
local ADDON_NAME, EP = ...
EP.RaidCDPlans = EP.RaidCDPlans or {}
EP.RaidCDPlans[3470] = { -- Nek'zali the Soulcoiler
    ["Heroic"] = {
        duration = 175,
        method = "top1",
        selection = "median",
        damageStep = 5,
        damage = "888888888888898888888878888888888862",
        kills = { "WAyTwFz2VZrCcMJK#13" },
        lines = {
            { t = 2, spell = 10060, w = 1, n = 1 },
            { t = 3, spell = 10060, w = 1, n = 1 },
            { t = 35, spell = 114052, w = 2, n = 1 },
            { t = 39, spell = 64843, w = 2, n = 1 },
            { t = 72, spell = 97462, w = 3, n = 1 },
            { t = 82, spell = 51052, w = 3, n = 1 },
            { t = 83, spell = 98008, w = 4, n = 1 },
            { t = 104, spell = 51052, w = 5, n = 1 },
            { t = 159, spell = 10060, w = 6, n = 1 },
            { t = 159, spell = 10060, w = 6, n = 1 },
            { t = 171, spell = 196718, w = 7, n = 1 },
            { t = 174, spell = 64843, w = 7, n = 1 },
        },
    },
    ["Mythic"] = {
        duration = 201,
        method = "compare",
        selection = "fastest",
        damageStep = 5,
        damage = "77777777888888898888888887488888888888872",
        kills = { "M7L6bKhryxBc42Yw#3", "maX38LnWgwcDBRFh#1", "RAtQf1rGYmpzCT82#5" },
        lines = {
            { t = 5, spell = 10060, w = 1, n = 3 },
            { t = 5, spell = 10060, w = 1, n = 3 },
            { t = 5, spell = 10060, w = 1, n = 3 },
            { t = 5, spell = 10060, w = 1, n = 3 },
            { t = 10, spell = 391528, w = 1, n = 2 },
            { t = 36, spell = 64843, w = 2, n = 2 },
            { t = 127, spell = 200183, w = 3, n = 2 },
            { t = 143, spell = 10060, w = 4, n = 3 },
            { t = 143, spell = 10060, w = 4, n = 3 },
            { t = 170, spell = 391528, w = 5, n = 2 },
            { t = 182, spell = 51052, w = 6, n = 2 },
            { t = 188, spell = 47788, w = 6, n = 2 },
        },
    },
}
