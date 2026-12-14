-- Généré par NSRTAutoReminders-build.py — ne pas éditer.
-- Plan Raid CD d'origine de ce boss : Heroique et Mythique.
-- Les 3 kills les plus rapides sur Warcraft Logs, compares :
-- un CD est garde s'il tombe au meme moment (±10 s) dans au moins 2 kills.
-- t = secondes depuis le pull, spell = spellID, w = fenetre de degats,
-- n = nombre de kills ou ce CD tombe a ce moment.
local ADDON_NAME, EP = ...
EP.RaidCDPlans = EP.RaidCDPlans or {}
EP.RaidCDPlans[3420] = { -- Sszorak
    ["Heroic"] = {
        duration = 166,
        method = "compare",
        kills = { "3Dr18ykJh6wgpGtA#3", "Ch4wGmK9YzXcAB6v#38", "cRpzgJTk3AFf98qB#31" },
        lines = {
            { t = 6, spell = 31884, w = 1, n = 2 },
            { t = 6, spell = 31884, w = 1, n = 2 },
            { t = 6, spell = 31884, w = 1, n = 2 },
            { t = 7, spell = 370553, w = 1, n = 2 },
            { t = 7, spell = 370553, w = 1, n = 2 },
            { t = 61, spell = 31884, w = 2, n = 2 },
            { t = 121, spell = 374968, w = 3, n = 2 },
            { t = 122, spell = 31884, w = 3, n = 2 },
            { t = 125, spell = 97462, w = 3, n = 2 },
        },
    },
    ["Mythic"] = {
        duration = 228,
        method = "compare",
        kills = { "M7L6bKhryxBc42Yw#27", "maX38LnWgwcDBRFh#5", "JtNBbZr7a6j9nfQv#26" },
        lines = {
            { t = 1, spell = 31884, w = 1, n = 3 },
            { t = 4, spell = 370537, w = 1, n = 2 },
            { t = 5, spell = 370553, w = 1, n = 3 },
            { t = 5, spell = 370553, w = 1, n = 3 },
            { t = 23, spell = 200183, w = 2, n = 2 },
            { t = 23, spell = 200183, w = 2, n = 2 },
            { t = 25, spell = 370553, w = 2, n = 3 },
            { t = 25, spell = 370553, w = 2, n = 3 },
            { t = 62, spell = 31884, w = 3, n = 2 },
            { t = 62, spell = 31884, w = 3, n = 2 },
            { t = 64, spell = 370553, w = 3, n = 3 },
            { t = 64, spell = 370553, w = 3, n = 3 },
            { t = 66, spell = 64843, w = 3, n = 2 },
            { t = 71, spell = 97462, w = 3, n = 2 },
            { t = 72, spell = 47788, w = 4, n = 2 },
            { t = 77, spell = 370537, w = 4, n = 2 },
            { t = 78, spell = 363534, w = 4, n = 2 },
            { t = 78, spell = 374968, w = 4, n = 2 },
            { t = 79, spell = 114052, w = 4, n = 2 },
            { t = 89, spell = 370553, w = 5, n = 3 },
            { t = 104, spell = 374968, w = 6, n = 3 },
            { t = 104, spell = 374968, w = 6, n = 3 },
        },
    },
}
