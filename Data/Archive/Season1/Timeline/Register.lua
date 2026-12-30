local ADDON_NAME, EP = ...
EP.RegisterSource({
    id = "timeline",
    label = "Timeline (Top Logs)",
    GeneratedAt = "2026-10-27",
    CurrentSeason = 2,
    Raid = EP.TimelineRaid,
    EncounterNames = EP.TimelineEncounterNames,
    Plans = EP.TimelinePlans,
})
