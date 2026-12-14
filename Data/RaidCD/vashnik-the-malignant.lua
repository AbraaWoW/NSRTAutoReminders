-- Généré par NSRTAutoReminders-build.py — ne pas éditer.
-- Plan Raid CD d'origine de ce boss : Heroique et Mythique.
-- Les 3 kills les plus rapides sur Warcraft Logs, compares :
-- un CD est garde s'il tombe au meme moment (±10 s) dans au moins 2 kills.
-- t = secondes depuis le pull, spell = spellID, w = fenetre de degats,
-- n = nombre de kills ou ce CD tombe a ce moment.
local ADDON_NAME, EP = ...
EP.RaidCDPlans = EP.RaidCDPlans or {}
EP.RaidCDPlans[3455] = { -- Vashnik the Malignant
    ["Heroic"] = {
        duration = 156,
        method = "compare",
        kills = { "aWKyw86Jt2gGPBVf#18", "cRpzgJTk3AFf98qB#20", "YdZw9MngFmLVaCHN#23" },
        lines = {
            { t = 2, spell = 31884, w = 1, n = 2 },
            { t = 2, spell = 31884, w = 1, n = 2 },
            { t = 4, spell = 370553, w = 1, n = 2 },
            { t = 66, spell = 31884, w = 2, n = 2 },
            { t = 98, spell = 64843, w = 3, n = 2 },
            { t = 127, spell = 31884, w = 4, n = 2 },
        },
    },
    ["Mythic"] = {
        duration = 210,
        method = "compare",
        kills = { "xLkbJCHgKWmQdZpX#46", "rQm8bdJyhFXfBMpD#15", "maX38LnWgwcDBRFh#7" },
        lines = {
            { t = 1, spell = 31884, w = 1, n = 2 },
            { t = 5, spell = 370553, w = 1, n = 3 },
            { t = 5, spell = 370553, w = 1, n = 3 },
            { t = 9, spell = 391528, w = 1, n = 2 },
            { t = 43, spell = 200183, w = 2, n = 2 },
            { t = 53, spell = 370553, w = 2, n = 2 },
            { t = 62, spell = 31884, w = 3, n = 2 },
            { t = 66, spell = 370553, w = 3, n = 2 },
            { t = 115, spell = 64843, w = 4, n = 2 },
            { t = 123, spell = 31884, w = 4, n = 2 },
            { t = 131, spell = 391528, w = 5, n = 2 },
            { t = 137, spell = 370553, w = 5, n = 3 },
            { t = 188, spell = 370553, w = 6, n = 2 },
            { t = 192, spell = 31884, w = 6, n = 2 },
            { t = 205, spell = 370553, w = 7, n = 2 },
        },
    },
}
