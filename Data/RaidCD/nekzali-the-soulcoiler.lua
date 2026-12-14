-- Généré par NSRTAutoReminders-build.py — ne pas éditer.
-- Plan Raid CD d'origine de ce boss : Heroique et Mythique.
-- Les 3 kills les plus rapides sur Warcraft Logs, compares :
-- un CD est garde s'il tombe au meme moment (±10 s) dans au moins 2 kills.
-- t = secondes depuis le pull, spell = spellID, w = fenetre de degats,
-- n = nombre de kills ou ce CD tombe a ce moment.
local ADDON_NAME, EP = ...
EP.RaidCDPlans = EP.RaidCDPlans or {}
EP.RaidCDPlans[3470] = { -- Nek'zali the Soulcoiler
    ["Heroic"] = {
        duration = 129,
        method = "top1",
        kills = { "tyaMqzvH4kh867Px#1" },
        lines = {
            { t = 21, spell = 6940, w = 1, n = 1 },
            { t = 24, spell = 31884, w = 1, n = 1 },
            { t = 29, spell = 391528, w = 1, n = 1 },
            { t = 67, spell = 192077, w = 2, n = 1 },
            { t = 89, spell = 31821, w = 3, n = 1 },
            { t = 90, spell = 200183, w = 3, n = 1 },
            { t = 92, spell = 391528, w = 3, n = 1 },
            { t = 120, spell = 64843, w = 4, n = 1 },
        },
    },
    ["Mythic"] = {
        duration = 201,
        method = "compare",
        kills = { "M7L6bKhryxBc42Yw#3", "maX38LnWgwcDBRFh#1", "RAtQf1rGYmpzCT82#5" },
        lines = {
            { t = 1, spell = 31884, w = 1, n = 3 },
            { t = 5, spell = 370553, w = 1, n = 3 },
            { t = 5, spell = 370553, w = 1, n = 3 },
            { t = 10, spell = 391528, w = 1, n = 2 },
            { t = 36, spell = 64843, w = 2, n = 2 },
            { t = 62, spell = 31884, w = 3, n = 3 },
            { t = 65, spell = 370553, w = 3, n = 2 },
            { t = 65, spell = 370553, w = 3, n = 2 },
            { t = 127, spell = 200183, w = 4, n = 2 },
            { t = 136, spell = 31884, w = 4, n = 2 },
            { t = 154, spell = 370553, w = 5, n = 2 },
            { t = 154, spell = 370553, w = 5, n = 2 },
            { t = 170, spell = 391528, w = 6, n = 2 },
            { t = 182, spell = 51052, w = 7, n = 2 },
            { t = 188, spell = 47788, w = 7, n = 2 },
        },
    },
}
