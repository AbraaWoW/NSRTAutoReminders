local ADDON_NAME, EP = ...
EP.RegisterSource({
    id = "timeline",
    label = "Personal CD",
    GeneratedAt = "2027-01-02",
    CurrentSeason = 2,
    Raid = EP.TimelineRaid,
    EncounterNames = EP.TimelineEncounterNames,
    Plans = EP.TimelinePlans,
})
