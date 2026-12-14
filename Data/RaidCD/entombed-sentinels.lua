-- Généré par NSRTAutoReminders-build.py — ne pas éditer.
-- Plan Raid CD d'origine de ce boss : Heroique et Mythique.
-- Les 3 kills les plus rapides sur Warcraft Logs, compares :
-- un CD est garde s'il tombe au meme moment (±10 s) dans au moins 2 kills.
-- t = secondes depuis le pull, spell = spellID, w = fenetre de degats,
-- n = nombre de kills ou ce CD tombe a ce moment.
local ADDON_NAME, EP = ...
EP.RaidCDPlans = EP.RaidCDPlans or {}
EP.RaidCDPlans[3445] = { -- Entombed Sentinels
    ["Heroic"] = {
        duration = 162,
        method = "compare",
        kills = { "jJVFLzXC3amGH6rk#16", "aWKyw86Jt2gGPBVf#13", "94ZRmnXbQpdNYCzj#16" },
        lines = {
            { t = 5, spell = 31884, w = 1, n = 2 },
            { t = 5, spell = 31884, w = 1, n = 2 },
            { t = 26, spell = 31884, w = 2, n = 2 },
            { t = 74, spell = 31884, w = 3, n = 2 },
        },
    },
    ["Mythic"] = {
        duration = 197,
        method = "compare",
        kills = { "M7L6bKhryxBc42Yw#38", "maX38LnWgwcDBRFh#6", "rQm8bdJyhFXfBMpD#8" },
        lines = {
            { t = 4, spell = 31884, w = 1, n = 2 },
            { t = 4, spell = 31884, w = 1, n = 2 },
            { t = 5, spell = 370553, w = 1, n = 3 },
            { t = 5, spell = 370553, w = 1, n = 3 },
            { t = 5, spell = 370553, w = 1, n = 3 },
            { t = 5, spell = 370553, w = 1, n = 3 },
            { t = 24, spell = 51052, w = 2, n = 2 },
            { t = 24, spell = 97462, w = 2, n = 2 },
            { t = 29, spell = 200183, w = 2, n = 2 },
            { t = 30, spell = 374968, w = 2, n = 2 },
            { t = 32, spell = 31884, w = 2, n = 2 },
            { t = 70, spell = 31884, w = 3, n = 2 },
            { t = 82, spell = 374227, w = 4, n = 2 },
        },
    },
}
