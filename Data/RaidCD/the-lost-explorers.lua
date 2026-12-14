-- Généré par NSRTAutoReminders-build.py — ne pas éditer.
-- Plan Raid CD d'origine de ce boss : Heroique et Mythique.
-- Les 3 kills les plus rapides sur Warcraft Logs, compares :
-- un CD est garde s'il tombe au meme moment (±10 s) dans au moins 2 kills.
-- t = secondes depuis le pull, spell = spellID, w = fenetre de degats,
-- n = nombre de kills ou ce CD tombe a ce moment.
local ADDON_NAME, EP = ...
EP.RaidCDPlans = EP.RaidCDPlans or {}
EP.RaidCDPlans[3497] = { -- The Lost Explorers
    ["Heroic"] = {
        duration = 134,
        method = "top1",
        kills = { "hpP3TjKdgyZQcFV6#5" },
        lines = {
            { t = 4, spell = 31884, w = 1, n = 1 },
            { t = 5, spell = 31884, w = 1, n = 1 },
            { t = 7, spell = 391528, w = 1, n = 1 },
            { t = 8, spell = 370553, w = 1, n = 1 },
            { t = 13, spell = 31884, w = 1, n = 1 },
            { t = 16, spell = 64843, w = 2, n = 1 },
            { t = 49, spell = 31821, w = 3, n = 1 },
            { t = 59, spell = 200183, w = 4, n = 1 },
            { t = 66, spell = 31884, w = 4, n = 1 },
            { t = 67, spell = 31884, w = 4, n = 1 },
            { t = 68, spell = 370553, w = 4, n = 1 },
            { t = 77, spell = 98008, w = 5, n = 1 },
            { t = 127, spell = 31884, w = 6, n = 1 },
            { t = 127, spell = 374968, w = 6, n = 1 },
            { t = 129, spell = 391528, w = 6, n = 1 },
            { t = 130, spell = 31884, w = 6, n = 1 },
            { t = 134, spell = 31884, w = 6, n = 1 },
        },
    },
    ["Mythic"] = {
        duration = 184,
        method = "compare",
        kills = { "M7L6bKhryxBc42Yw#16", "1yRYVnr9g24tJWFp#27", "maX38LnWgwcDBRFh#4" },
        lines = {
            { t = 6, spell = 31884, w = 1, n = 2 },
            { t = 6, spell = 31884, w = 1, n = 2 },
            { t = 6, spell = 370553, w = 1, n = 3 },
            { t = 6, spell = 370553, w = 1, n = 3 },
            { t = 30, spell = 391528, w = 2, n = 2 },
            { t = 31, spell = 370553, w = 2, n = 2 },
            { t = 63, spell = 370553, w = 3, n = 2 },
            { t = 64, spell = 31884, w = 3, n = 2 },
            { t = 68, spell = 97462, w = 3, n = 2 },
            { t = 71, spell = 374227, w = 3, n = 2 },
            { t = 100, spell = 97462, w = 4, n = 2 },
        },
    },
}
