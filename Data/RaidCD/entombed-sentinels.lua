-- Plan Raid CD d'origine de ce boss : Heroique et Mythique.
-- lines = { { t = <secondes depuis le pull>, spell = <spellID> }, ... }
-- Vide pour l'instant : les fenetres de degats des top logs viendront le remplir.
local ADDON_NAME, EP = ...
EP.RaidCDPlans = EP.RaidCDPlans or {}
EP.RaidCDPlans[3445] = { -- Entombed Sentinels
    ["Heroic"] = {
        lines = {},
    },
    ["Mythic"] = {
        lines = {},
    },
}
