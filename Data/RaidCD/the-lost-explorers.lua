-- Généré par NSRTAutoReminders-build.py — ne pas éditer.
-- Plans Raid CD d'origine de ce boss : Heroique et Mythique, chacun en
-- deux versions : 3 kills Warcraft Logs les plus rapides (selection = "fastest"),
-- et 11 kills d'un raid moyen, classes aux rangs 400 a 410 ("standard",
-- blocs HeroicStandard et MythicStandard).
-- Un CD est garde s'il tombe au meme moment (±10 s) dans au moins 2 kills
-- (standard : 40 % des kills, 25 % si trop peu de CD passent).
-- t = secondes depuis le pull, spell = spellID, w = fenetre de degats,
-- n = nombre de kills ou ce CD tombe a ce moment.
local ADDON_NAME, EP = ...
EP.RaidCDPlans = EP.RaidCDPlans or {}
EP.RaidCDPlans[3497] = { -- The Lost Explorers
    ["Heroic"] = {
        duration = 136,
        method = "compare",
        selection = "fastest",
        kills = { "hpP3TjKdgyZQcFV6#5", "kLgMp9YZP7xfTDqy#12", "1bzg2pX9JrvVFMTH#18" },
        lines = {
            { t = 8, spell = 10060, w = 1, n = 3 },
            { t = 8, spell = 10060, w = 1, n = 3 },
            { t = 8, spell = 10060, w = 1, n = 3 },
            { t = 8, spell = 10060, w = 1, n = 3 },
            { t = 8, spell = 10060, w = 1, n = 3 },
            { t = 8, spell = 10060, w = 1, n = 3 },
            { t = 8, spell = 10060, w = 1, n = 3 },
            { t = 76, spell = 98008, w = 2, n = 2 },
        },
    },
    ["Mythic"] = {
        duration = 184,
        method = "compare",
        selection = "fastest",
        kills = { "8YcFRvqjgTnrAfz6#15", "1yRYVnr9g24tJWFp#27", "Z7vcBdFWL3RNb64K#4" },
        lines = {
            { t = 10, spell = 10060, w = 1, n = 3 },
            { t = 10, spell = 10060, w = 1, n = 3 },
            { t = 10, spell = 10060, w = 1, n = 3 },
            { t = 10, spell = 10060, w = 1, n = 3 },
            { t = 10, spell = 10060, w = 1, n = 3 },
            { t = 10, spell = 10060, w = 1, n = 3 },
            { t = 10, spell = 10060, w = 1, n = 3 },
            { t = 29, spell = 391528, w = 2, n = 2 },
            { t = 49, spell = 363534, w = 3, n = 2 },
            { t = 66, spell = 97462, w = 4, n = 2 },
            { t = 69, spell = 374227, w = 4, n = 3 },
        },
    },
    ["HeroicStandard"] = {
        duration = 156,
        method = "median",
        selection = "standard",
        damageStep = 5,
        damage = "9999995555555555555555555",
        kills = { "FzqM92GbXZtyWDQJ#19", "gJ4TDZbrdfcGj1Pt#8", "6L4Phv8fTwDFRNA2#6", "VpKCcjfdGPRHYQ7F#19", "n7DGYbRz3LtMN2jh#9", "3pWwrxDKakcFfJbP#8", "3f9FHDrgtmRkxbdp#11", "49amMAZvgK6HrbP7#40", "rAZ36cfXhv2nxTyD#18", "CZQcwqXptayk2689#19", "4d7t3HbW1rgPwj9f#11" },
        lines = {
            { t = 6, spell = 391528, w = 1, n = 4 },
            { t = 8, spell = 10060, w = 1, n = 10 },
            { t = 8, spell = 10060, w = 1, n = 10 },
            { t = 8, spell = 10060, w = 1, n = 10 },
            { t = 8, spell = 10060, w = 1, n = 10 },
            { t = 8, spell = 10060, w = 1, n = 10 },
            { t = 16, spell = 200183, w = 2, n = 4 },
            { t = 16, spell = 200183, w = 2, n = 4 },
            { t = 22, spell = 10060, w = 2, n = 3 },
            { t = 22, spell = 10060, w = 2, n = 3 },
            { t = 43, spell = 29166, w = 3, n = 4 },
            { t = 47, spell = 740, w = 3, n = 3 },
            { t = 91, spell = 64843, w = 4, n = 4 },
        },
    },
    ["MythicStandard"] = {
        duration = 241,
        method = "median",
        selection = "standard",
        kills = { "xf1PwcrV8Ct9djhp#21", "YzGtk1cdQjANLKZX#27", "17QzMtf6K4NnhCm8#17", "V7a83RrMY4XwZL1n#12", "vkqFa6mHYQJZthnd#11", "6L3A4WGtymVXbHqM#33", "tpKraP2yAf78WQ1F#29", "fAYR7Jt9a3FgMnT2#7", "rgnaWPVYb1K2TdHM#18", "KkfhaPQM91xr83VD#21", "JRgVXnkMLwc1qthY#14" },
        lines = {
            { t = 9, spell = 10060, w = 1, n = 11 },
            { t = 9, spell = 10060, w = 1, n = 11 },
            { t = 9, spell = 10060, w = 1, n = 11 },
            { t = 9, spell = 10060, w = 1, n = 11 },
            { t = 9, spell = 10060, w = 1, n = 11 },
            { t = 9, spell = 10060, w = 1, n = 11 },
            { t = 28, spell = 114052, w = 2, n = 7 },
            { t = 32, spell = 391528, w = 2, n = 8 },
            { t = 32, spell = 391528, w = 2, n = 8 },
            { t = 34, spell = 740, w = 2, n = 5 },
            { t = 35, spell = 200183, w = 2, n = 5 },
            { t = 35, spell = 200183, w = 2, n = 5 },
            { t = 41, spell = 29166, w = 3, n = 7 },
            { t = 100, spell = 391528, w = 4, n = 8 },
            { t = 165, spell = 391528, w = 5, n = 5 },
        },
    },
}
