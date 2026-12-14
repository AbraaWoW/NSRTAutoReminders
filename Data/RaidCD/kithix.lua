-- Généré par NSRTAutoReminders-build.py — ne pas éditer.
-- Plan Raid CD d'origine de ce boss : Heroique et Mythique.
-- Les 3 kills les plus rapides sur Warcraft Logs, compares :
-- un CD est garde s'il tombe au meme moment (±10 s) dans au moins 2 kills.
-- t = secondes depuis le pull, spell = spellID, w = fenetre de degats,
-- n = nombre de kills ou ce CD tombe a ce moment.
local ADDON_NAME, EP = ...
EP.RaidCDPlans = EP.RaidCDPlans or {}
EP.RaidCDPlans[3513] = { -- Kith'ix
    ["Heroic"] = {
        duration = 106,
        method = "top1",
        kills = { "Hch9f8yDQbvM2kXp#1" },
        lines = {
            { t = 6, spell = 391528, w = 1, n = 1 },
            { t = 18, spell = 31821, w = 2, n = 1 },
            { t = 64, spell = 97462, w = 3, n = 1 },
            { t = 66, spell = 374227, w = 3, n = 1 },
            { t = 66, spell = 31884, w = 3, n = 1 },
            { t = 69, spell = 391528, w = 3, n = 1 },
            { t = 69, spell = 374968, w = 3, n = 1 },
            { t = 70, spell = 97462, w = 3, n = 1 },
            { t = 76, spell = 196718, w = 4, n = 1 },
            { t = 85, spell = 370553, w = 4, n = 1 },
            { t = 85, spell = 370553, w = 4, n = 1 },
        },
    },
    ["Mythic"] = {
        duration = 263,
        method = "compare",
        kills = { "maX38LnWgwcDBRFh#9", "yABcgtXjV48kFrW2#17", "ncKLAkryjxBVCMJQ#35" },
        lines = {
            { t = 1, spell = 31884, w = 1, n = 3 },
            { t = 2, spell = 370537, w = 1, n = 2 },
            { t = 5, spell = 370553, w = 1, n = 3 },
            { t = 5, spell = 370553, w = 1, n = 3 },
            { t = 5, spell = 200183, w = 1, n = 3 },
            { t = 6, spell = 64843, w = 1, n = 2 },
            { t = 7, spell = 374968, w = 1, n = 2 },
            { t = 15, spell = 391528, w = 2, n = 2 },
            { t = 24, spell = 374968, w = 2, n = 2 },
            { t = 52, spell = 370553, w = 3, n = 3 },
            { t = 64, spell = 31884, w = 4, n = 2 },
            { t = 88, spell = 51052, w = 5, n = 2 },
            { t = 92, spell = 370537, w = 5, n = 2 },
            { t = 115, spell = 374968, w = 6, n = 2 },
            { t = 122, spell = 374227, w = 6, n = 2 },
            { t = 124, spell = 97462, w = 6, n = 2 },
            { t = 126, spell = 200183, w = 7, n = 3 },
            { t = 126, spell = 31884, w = 7, n = 3 },
            { t = 137, spell = 370553, w = 8, n = 2 },
            { t = 151, spell = 370553, w = 9, n = 2 },
            { t = 185, spell = 370537, w = 10, n = 2 },
            { t = 187, spell = 31884, w = 10, n = 2 },
            { t = 194, spell = 64843, w = 10, n = 2 },
            { t = 198, spell = 196718, w = 11, n = 2 },
            { t = 199, spell = 51052, w = 11, n = 2 },
            { t = 201, spell = 47788, w = 11, n = 2 },
            { t = 236, spell = 370553, w = 12, n = 2 },
            { t = 239, spell = 374968, w = 12, n = 2 },
            { t = 239, spell = 374968, w = 12, n = 2 },
            { t = 250, spell = 31884, w = 13, n = 2 },
            { t = 259, spell = 200183, w = 13, n = 3 },
        },
    },
}
