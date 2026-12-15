local ADDON_NAME, EP = ...
local L = setmetatable({}, { __index = function(_, k) return (EP.L or {})[k] or k end })

--[[----------------------------------------------------------------------
  NSRT AutoReminders — Raid CD

  Un plan de cooldowns de raid par boss et par difficulte (Heroique et
  Mythique), commun a tout le raid : chaque ligne est un CD donne a UN
  joueur (choisi dans le raid ou tape a la main), a un temps precis.

  Modele "note complete" (fullRaid), envoye dans les Shared Notes de NSRT.
  Deux particularites :
    - les modifications sont SAUVEGARDEES (NSRTAutoRemindersDB.raidCDMods,
      voir ModStore dans Core.lua), avec un bouton pour revenir a l'origine ;
    - le menu de sort liste les CD raid de TOUTES les classes
      (EP.GetRaidCDSpellItems), pas seulement ceux du joueur : la compo d'une
      guilde n'est pas celle des top logs.

  Les boss sont ceux de WoW Timeline (EP.WowTimelineRaid) : un boss ajoute
  la-bas apparait ici sans rien dupliquer. Le plan d'origine de chaque boss
  vit dans SON fichier, Data/RaidCD/<boss>.lua (Heroic et Mythic dedans),
  pour ne pas avoir un seul gros fichier. Ces plans sont vides pour
  l'instant ; les fenetres de degats tirees des top logs viendront les
  remplir. Un boss sans fichier a quand meme ses deux plans, vides.
------------------------------------------------------------------------]]

local SOURCE_ID = "raidcd"
local PLAN_NAME = "Raid CD"
local PLAN_AUTHOR = "AutoReminders"
-- Ordre d'affichage : Mythique d'abord, comme Personal CD (DIFF_ORDER).
local DIFFICULTIES = { "Mythic", "Heroic" }

-- Plan d'origine d'un boss pour une difficulte (Data/RaidCD/<boss>.lua).
local function OriginPlan(encID, difficulty)
    local byDiff = EP.RaidCDPlans and EP.RaidCDPlans[encID]
    return byDiff and byDiff[difficulty] or nil
end

-- Duree de la piste : celle du plan s'il la donne, sinon jusqu'a la
-- derniere capacite connue du boss (ou au dernier CD du plan), plus une
-- marge pour pouvoir poser un CD apres.
local function PlanDuration(encID, difficulty)
    local plan = OriginPlan(encID, difficulty)
    if plan and tonumber(plan.duration) then return plan.duration end
    local byDiff = EP.BossTimeline and EP.BossTimeline[encID]
    local last = 0
    for _, c in ipairs((byDiff and byDiff[difficulty]) or {}) do
        if (c.t or 0) > last then last = c.t end
    end
    for _, line in ipairs((plan and plan.lines) or {}) do
        if (line.t or 0) > last then last = line.t end
    end
    return last > 0 and math.ceil(last + 15) or 300
end

-- Copie de la liste des raids de WoW Timeline : meme decoupage, mais deux
-- sources ne doivent jamais partager (et donc modifier) la meme table.
local function CopyRaids(src)
    local out = {}
    for i, raid in ipairs(src or {}) do
        local encounters = {}
        for j, enc in ipairs(raid.encounters or {}) do encounters[j] = enc end
        out[i] = { name = raid.name, season = raid.season, current = raid.current,
                   encounters = encounters }
    end
    return out
end

local def = {
    id = SOURCE_ID,
    GeneratedAt = "2026-12-14",
    CurrentSeason = 2,
    Raid = CopyRaids(EP.WowTimelineRaid),
    EncounterNames = EP.WowTimelineEncounterNames or {},
    Plans = {},
    FullNotes = {},
    fullRaid = true,
}
setmetatable(def, { __index = function(_, k)
    if k == "label" then return L["Raid CD"] end
end })

for encID in pairs(def.EncounterNames) do
    local notes = {}
    for _, difficulty in ipairs(DIFFICULTIES) do
        local plan = OriginPlan(encID, difficulty)
        notes[#notes + 1] = {
            -- `name` reste en anglais : il entre dans la cle des
            -- modifications sauvegardees, qui ne doit pas changer avec la
            -- langue. L'affichage passe par `labelKey`, traduit.
            name = PLAN_NAME,
            labelKey = "Raid CD plan",
            author = PLAN_AUTHOR,
            difficulty = difficulty,
            duration = PlanDuration(encID, difficulty),
            -- Aucun bloc par spe : toutes les lignes d'un plan Raid CD sont
            -- des lignes ajoutees, une par CD (voir EP.SeedCustomLines).
            specs = {},
            originLines = (plan and plan.lines) or {},
        }
    end
    def.FullNotes[encID] = notes
end

EP.RegisterSource(def)

--[[ Degats subis par le raid ----------------------------------------------
  Profil ecrit par le build dans Data/RaidCD/<boss>.lua :
      damageStep = 5,                -- secondes par case
      damage = "0013579863...",      -- un chiffre par case, 0 a 9 (9 = pic)
  Lu une fois puis garde en memoire. Sert a la bande sous la regle de temps,
  quelle que soit la source affichee.
------------------------------------------------------------------------]]

local damageCache = {}

function EP.GetDamageProfile(encID, difficulty)
    local plan = encID and difficulty and OriginPlan(encID, difficulty)
    local packed = plan and plan.damage
    if type(packed) ~= "string" or packed == "" then return nil end
    local key = encID .. "|" .. difficulty
    local profile = damageCache[key]
    if not profile then
        profile = { step = tonumber(plan.damageStep) or 5, values = {} }
        for digit in packed:gmatch("%d") do
            profile.values[#profile.values + 1] = tonumber(digit)
        end
        damageCache[key] = profile
    end
    return profile
end

function EP.IsRaidCDActive()
    return EP.IsSourceEnabled(SOURCE_ID)
end

function EP.IsRaidCDModKey(key)
    return type(key) == "string" and key:find("^full|" .. SOURCE_ID .. "|") ~= nil
end

--[[ CD raid ---------------------------------------------------------------
  Notre propre liste, 24 sorts, hors objets et trinkets. Uniquement des
  identifiants : le NOM affiche vient du client (C_Spell.GetSpellName),
  donc toujours dans la langue du joueur, sans rien a traduire ici.
  Identifiants pris dans Data/Spells.lua (donnees WoW Timeline a jour),
  sauf Blessing of Freedom et Wind Rush Totem, absents de cette table.
  Un sort que le client ne connait plus (retire ou renumerote par un
  patch) est ignore a l'affichage plutot que de montrer une ligne vide.
------------------------------------------------------------------------]]

EP.RaidCDSpells = {
    { id = 51052,  class = "DEATHKNIGHT" }, -- Anti-Magic Zone
    { id = 106898, class = "DRUID" },       -- Stampeding Roar
    { id = 391528, class = "DRUID" },       -- Convoke the Spirits
    { id = 740,    class = "DRUID" },       -- Tranquility
    { id = 370537, class = "EVOKER" },      -- Stasis
    { id = 374968, class = "EVOKER" },      -- Time Spiral
    { id = 357170, class = "EVOKER" },      -- Time Dilation
    { id = 363534, class = "EVOKER" },      -- Rewind
    { id = 370553, class = "EVOKER" },      -- Tip the Scales
    { id = 374227, class = "EVOKER" },      -- Zephyr
    { id = 196718, class = "DEMONHUNTER" }, -- Darkness
    { id = 472433, class = "PRIEST" },      -- Evangelism
    { id = 421453, class = "PRIEST" },      -- Ultimate Penitence
    { id = 200183, class = "PRIEST" },      -- Apotheosis
    { id = 64843,  class = "PRIEST" },      -- Divine Hymn
    { id = 47788,  class = "PRIEST" },      -- Guardian Spirit
    { id = 31884,  class = "PALADIN" },     -- Avenging Wrath
    { id = 31821,  class = "PALADIN" },     -- Aura Mastery
    { id = 6940,   class = "PALADIN" },     -- Blessing of Sacrifice
    { id = 1044,   class = "PALADIN" },     -- Blessing of Freedom
    { id = 114052, class = "SHAMAN" },      -- Ascendance (Restauration)
    { id = 98008,  class = "SHAMAN" },      -- Spirit Link Totem
    { id = 192077, class = "SHAMAN" },      -- Wind Rush Totem
    { id = 97462,  class = "WARRIOR" },     -- Rallying Cry
}

-- `preferClass` : classe du joueur deja choisi sur la ligne. Ses CD passent
-- en tete, les autres suivent : on peut toujours en prendre un autre.
function EP.GetRaidCDSpellItems(preferClass)
    local first, rest = {}, {}
    for _, s in ipairs(EP.RaidCDSpells) do
        local name = C_Spell.GetSpellName(s.id)
        if name then
            local item = {
                text = name,
                icon = C_Spell.GetSpellTexture(s.id) or 134400,
                spellID = s.id,
                class = s.class,
            }
            table.insert((preferClass and s.class == preferClass) and first or rest, item)
        end
    end
    local function ByName(a, b) return a.text < b.text end
    table.sort(first, ByName)
    table.sort(rest, ByName)
    for _, item in ipairs(rest) do first[#first + 1] = item end
    return first
end

-- Classe d'un joueur du raid ou du groupe, par son pseudo (sans royaume ou
-- avec). nil s'il n'est pas la : pas de tri, tous les CD a egalite.
function EP.GetRaidMemberClass(name)
    if type(name) ~= "string" or name == "" then return nil end
    local short = name:match("^[^-]+") or name
    local n = GetNumGroupMembers and GetNumGroupMembers() or 0
    local prefix = IsInRaid and IsInRaid() and "raid" or "party"
    local units = { "player" }
    for i = 1, n do units[#units + 1] = prefix .. i end
    for _, unit in ipairs(units) do
        local unitName = UnitName(unit)
        if unitName and (unitName == short or unitName == name) then
            local _, classFile = UnitClass(unit)
            return classFile
        end
    end
    return nil
end
