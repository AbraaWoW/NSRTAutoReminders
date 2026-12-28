-- Généré par NSRTAutoReminders-build.py — ne pas éditer.
-- Plans Raid CD d'origine de ce boss : Heroique et Mythique, chacun en
-- deux versions : 3 kills Warcraft Logs les plus rapides (selection = "fastest"),
-- et 10 kills d'un raid moyen, classes a partir du 500e rang ("standard",
-- blocs HeroicStandard et MythicStandard).
-- Un CD est garde s'il tombe au meme moment (±10 s) dans au moins 2 kills
-- (standard : 40 % des kills, 25 % si trop peu de CD passent).
-- t = secondes depuis le pull, spell = spellID, w = fenetre de degats,
-- n = nombre de kills ou ce CD tombe a ce moment.
local ADDON_NAME, EP = ...
EP.RaidCDPlans = EP.RaidCDPlans or {}
EP.RaidCDPlans[3470] = { -- Nek'zali the Soulcoiler
    ["Heroic"] = {
        duration = 159,
        method = "compare",
        selection = "fastest",
        damageStep = 5,
        damage = "667777865555799999998888887777641",
        kills = { "tyaMqzvH4kh867Px#1", "cgnRy7dmkh1J3wtD#3", "aWKyw86Jt2gGPBVf#1" },
        lines = {
            { t = 7, spell = 10060, w = 1, n = 2 },
            { t = 7, spell = 10060, w = 1, n = 2 },
            { t = 7, spell = 10060, w = 1, n = 2 },
            { t = 127, spell = 10060, w = 2, n = 2 },
            { t = 127, spell = 10060, w = 2, n = 2 },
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
    ["HeroicStandard"] = {
        duration = 204,
        method = "median",
        selection = "standard",
        damageStep = 5,
        damage = "666666777777777698888888877877777777777653",
        kills = { "QNbCP6hmZdR4LMKW#6", "LzrHyDgdQb1CKFP2#1", "fzw3qXaBDTALWkrQ#4", "TPXd6vKcAJRNDfYq#6", "DnFHy4tzw1mRYKV9#4", "gpLrKZYRJTDV7d3x#11", "HQpnrJMzg1a2mZKd#14", "FTXhDBaLPdRG1gMj#10", "XpcNRqFbaD9HnG3C#4", "Q2xmbzLwWpqc83n4#33" },
        lines = {
            { t = 2, spell = 10060, w = 1, n = 8 },
            { t = 2, spell = 10060, w = 1, n = 8 },
            { t = 2, spell = 10060, w = 1, n = 8 },
            { t = 7, spell = 391528, w = 1, n = 8 },
            { t = 34, spell = 64843, w = 2, n = 4 },
            { t = 124, spell = 10060, w = 3, n = 4 },
            { t = 124, spell = 10060, w = 3, n = 4 },
            { t = 124, spell = 10060, w = 3, n = 4 },
            { t = 138, spell = 10060, w = 4, n = 5 },
            { t = 138, spell = 10060, w = 4, n = 5 },
            { t = 153, spell = 391528, w = 5, n = 8 },
            { t = 187, spell = 64843, w = 6, n = 6 },
        },
    },
    ["MythicStandard"] = {
        duration = 260,
        method = "median",
        selection = "standard",
        damageStep = 5,
        damage = "556666666677777777769988777887765998888888888887777765",
        kills = { "73gvnGVCcXNaTR9y#2", "4NKhawG6dLMFV3pk#1", "BfHjtNqkxd6XTvYV#2", "8LaDZzA3YrcnjFfg#2", "wxtDvXQWz7rTkmhq#4", "4FXBtgAfGwyR2jd9#1", "BmWZdVYhKQNLkxaj#2", "YfHkPrbR3yVxmMwg#2", "v6hAtQjapc1GTfLm#3", "W7cwz21J3BNpGbtd#2" },
        lines = {
            { t = 4, spell = 391528, w = 1, n = 4 },
            { t = 4, spell = 200183, w = 1, n = 5 },
            { t = 5, spell = 10060, w = 1, n = 10 },
            { t = 5, spell = 10060, w = 1, n = 10 },
            { t = 37, spell = 64843, w = 2, n = 5 },
            { t = 72, spell = 391528, w = 3, n = 4 },
            { t = 74, spell = 363534, w = 3, n = 5 },
            { t = 131, spell = 10060, w = 4, n = 6 },
            { t = 131, spell = 10060, w = 4, n = 6 },
            { t = 135, spell = 391528, w = 4, n = 5 },
            { t = 240, spell = 374227, w = 5, n = 4 },
            { t = 242, spell = 98008, w = 5, n = 4 },
        },
    },
}
