-- Généré par NSRTAutoReminders-build.py — ne pas éditer.
-- Plan Raid CD d'origine de ce boss : Heroique et Mythique.
-- Les 3 kills les plus rapides sur Warcraft Logs, compares :
-- un CD est garde s'il tombe au meme moment (±10 s) dans au moins 2 kills.
-- t = secondes depuis le pull, spell = spellID, w = fenetre de degats,
-- n = nombre de kills ou ce CD tombe a ce moment.
local ADDON_NAME, EP = ...
EP.RaidCDPlans = EP.RaidCDPlans or {}
EP.RaidCDPlans[3421] = { -- The Twin Fangs
    ["Heroic"] = {
        duration = 207,
        method = "top1",
        kills = { "7fVA63DjYrPn9xaW#23" },
        lines = {
            { t = 2, spell = 31884, w = 1, n = 1 },
            { t = 6, spell = 370553, w = 1, n = 1 },
            { t = 9, spell = 370553, w = 1, n = 1 },
            { t = 24, spell = 200183, w = 2, n = 1 },
            { t = 56, spell = 64843, w = 3, n = 1 },
            { t = 62, spell = 31884, w = 3, n = 1 },
            { t = 93, spell = 370553, w = 4, n = 1 },
            { t = 128, spell = 31884, w = 5, n = 1 },
            { t = 146, spell = 200183, w = 6, n = 1 },
            { t = 149, spell = 374227, w = 6, n = 1 },
            { t = 150, spell = 106898, w = 6, n = 1 },
            { t = 150, spell = 374968, w = 6, n = 1 },
            { t = 189, spell = 31884, w = 7, n = 1 },
            { t = 192, spell = 370553, w = 7, n = 1 },
            { t = 195, spell = 64843, w = 7, n = 1 },
            { t = 199, spell = 370553, w = 8, n = 1 },
        },
    },
    ["Mythic"] = {
        duration = 257,
        method = "compare",
        kills = { "M7L6bKhryxBc42Yw#59", "maX38LnWgwcDBRFh#8", "AxzB8kYyN2mXhG6Q#31" },
        lines = {
            { t = 2, spell = 31884, w = 1, n = 3 },
            { t = 4, spell = 370553, w = 1, n = 3 },
            { t = 4, spell = 370553, w = 1, n = 3 },
            { t = 5, spell = 370537, w = 1, n = 2 },
            { t = 52, spell = 363534, w = 2, n = 2 },
            { t = 59, spell = 98008, w = 2, n = 2 },
            { t = 64, spell = 31884, w = 3, n = 3 },
            { t = 66, spell = 370553, w = 3, n = 2 },
            { t = 96, spell = 370537, w = 4, n = 2 },
            { t = 99, spell = 114052, w = 4, n = 3 },
            { t = 126, spell = 31884, w = 5, n = 3 },
            { t = 135, spell = 192077, w = 5, n = 2 },
            { t = 135, spell = 374968, w = 5, n = 2 },
            { t = 135, spell = 374968, w = 5, n = 2 },
            { t = 138, spell = 370553, w = 6, n = 2 },
            { t = 188, spell = 31884, w = 7, n = 3 },
            { t = 249, spell = 98008, w = 8, n = 2 },
            { t = 249, spell = 31884, w = 8, n = 3 },
        },
    },
}
