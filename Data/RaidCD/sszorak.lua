-- Généré par NSRTAutoReminders-build.py — ne pas éditer.
-- Plan Raid CD d'origine de ce boss : Heroique et Mythique.
-- 3 kills Warcraft Logs compares (selection = "fastest" :
-- les plus rapides ; "median" : duree proche de la mediane de tous les kills).
-- Un CD est garde s'il tombe au meme moment (±10 s) dans au moins 2 kills.
-- t = secondes depuis le pull, spell = spellID, w = fenetre de degats,
-- n = nombre de kills ou ce CD tombe a ce moment.
local ADDON_NAME, EP = ...
EP.RaidCDPlans = EP.RaidCDPlans or {}
EP.RaidCDPlans[3420] = { -- Sszorak
    ["Heroic"] = {
        duration = 177,
        method = "compare",
        selection = "median",
        damageStep = 5,
        damage = "9999999955555555555555555552",
        kills = { "DXNCtT8PLmjBJV7h#33", "wK1Wqfy6MFpnAgZ4#28", "Yg4xKhHW98dAD63q#25" },
        lines = {
            { t = 4, spell = 10060, w = 1, n = 3 },
            { t = 4, spell = 10060, w = 1, n = 3 },
            { t = 131, spell = 10060, w = 2, n = 3 },
            { t = 131, spell = 10060, w = 2, n = 3 },
        },
    },
    ["Mythic"] = {
        duration = 228,
        method = "compare",
        selection = "fastest",
        damageStep = 5,
        damage = "99999999999999999997755551",
        kills = { "M7L6bKhryxBc42Yw#27", "maX38LnWgwcDBRFh#5", "4VrHBpqNmjJ7dGwv#30" },
        lines = {
            { t = 3, spell = 10060, w = 1, n = 3 },
            { t = 3, spell = 10060, w = 1, n = 3 },
            { t = 3, spell = 10060, w = 1, n = 3 },
            { t = 3, spell = 10060, w = 1, n = 3 },
            { t = 3, spell = 10060, w = 1, n = 3 },
            { t = 3, spell = 10060, w = 1, n = 3 },
            { t = 17, spell = 391528, w = 2, n = 2 },
            { t = 20, spell = 200183, w = 2, n = 2 },
            { t = 20, spell = 200183, w = 2, n = 2 },
            { t = 66, spell = 64843, w = 3, n = 2 },
            { t = 71, spell = 97462, w = 3, n = 2 },
            { t = 76, spell = 363534, w = 3, n = 2 },
            { t = 85, spell = 114052, w = 4, n = 2 },
            { t = 122, spell = 10060, w = 5, n = 2 },
        },
    },
}
