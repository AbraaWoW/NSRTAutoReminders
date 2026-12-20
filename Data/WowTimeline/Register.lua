local ADDON_NAME, EP = ...
EP.RegisterSource({
    id = "wowtimeline",
    label = "Personal CD",
    GeneratedAt = "2026-12-19",
    CurrentSeason = 2,
    Raid = EP.WowTimelineRaid,
    EncounterNames = EP.WowTimelineEncounterNames,
    Plans = EP.WowTimelinePlans,
})
