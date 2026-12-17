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
  Notre propre liste, hors objets et trinkets, en quatre groupes (`group`) :
    heal     : CD de raid des healers (liste donnee par spe) ;
    raid     : reduction de degats de raid hors healers ;
    external : CD poses sur UN joueur (souvent un tank) ;
    other    : le reste (soin/DPS personnel, mobilite) — jamais place
               automatiquement, seulement ajoutable a la main.
  heal et raid vont sur les moments de gros degats du raid ; external suit
  les top logs (la courbe de degats du raid ne montre pas ceux d'un tank).
  Le build (NSRTAutoReminders-build.py, raidcd_spell_ids) lit cette table
  telle quelle : garder la forme `id = N, class = "X", group = "y"`.

  Uniquement des identifiants : le NOM affiche vient du client
  (C_Spell.GetSpellName), donc toujours dans la langue du joueur.
  Identifiants verifies dans Data/Spells.lua, sauf Blessing of Freedom et
  Wind Rush Totem, absents de cette table. Un sort que le client ne connait
  plus (retire ou renumerote par un patch) est ignore a l'affichage.
------------------------------------------------------------------------]]

EP.RaidCDSpells = {
    -- heal : CD de raid des healers, par spe
    { id = 98008,  class = "SHAMAN",      group = "heal" },     -- Spirit Link Totem
    { id = 108280, class = "SHAMAN",      group = "heal" },     -- Healing Tide Totem
    { id = 114052, class = "SHAMAN",      group = "heal" },     -- Ascendance (Restauration)
    { id = 31821,  class = "PALADIN",     group = "heal" },     -- Aura Mastery
    { id = 62618,  class = "PRIEST",      group = "heal" },     -- Power Word: Barrier
    { id = 421453, class = "PRIEST",      group = "heal" },     -- Ultimate Penitence
    { id = 472433, class = "PRIEST",      group = "heal" },     -- Evangelism
    { id = 64843,  class = "PRIEST",      group = "heal" },     -- Divine Hymn
    { id = 200183, class = "PRIEST",      group = "heal" },     -- Apotheosis
    { id = 740,    class = "DRUID",       group = "heal" },     -- Tranquility
    { id = 33891,  class = "DRUID",       group = "heal" },     -- Incarnation: Tree of Life
    { id = 391528, class = "DRUID",       group = "heal" },     -- Convoke the Spirits
    { id = 115310, class = "MONK",        group = "heal" },     -- Revival
    { id = 322118, class = "MONK",        group = "heal" },     -- Invoke Yu'lon, the Jade Serpent
    { id = 325197, class = "MONK",        group = "heal" },     -- Invoke Chi-Ji, the Red Crane
    { id = 374227, class = "EVOKER",      group = "heal" },     -- Zephyr
    { id = 363534, class = "EVOKER",      group = "heal" },     -- Rewind
    -- raid : reduction de degats de raid, hors healers
    { id = 97462,  class = "WARRIOR",     group = "raid" },     -- Rallying Cry
    { id = 51052,  class = "DEATHKNIGHT", group = "raid" },     -- Anti-Magic Zone
    { id = 196718, class = "DEMONHUNTER", group = "raid" },     -- Darkness
    -- external : CD externes, sur un joueur
    { id = 33206,  class = "PRIEST",      group = "external" }, -- Pain Suppression
    { id = 47788,  class = "PRIEST",      group = "external" }, -- Guardian Spirit
    { id = 102342, class = "DRUID",       group = "external" }, -- Ironbark
    { id = 116849, class = "MONK",        group = "external" }, -- Life Cocoon
    { id = 6940,   class = "PALADIN",     group = "external" }, -- Blessing of Sacrifice
    { id = 1022,   class = "PALADIN",     group = "external" }, -- Blessing of Protection
    { id = 204018, class = "PALADIN",     group = "external" }, -- Blessing of Spellwarding
    { id = 357170, class = "EVOKER",      group = "external" }, -- Time Dilation
    { id = 406789, class = "EVOKER",      group = "external" }, -- Spatial Paradox
    { id = 29166,  class = "DRUID",       group = "external" }, -- Innervate
    { id = 10060,  class = "PRIEST",      group = "external" }, -- Power Infusion
    -- other : ajout manuel seulement
    { id = 31884,  class = "PALADIN",     group = "other" },    -- Avenging Wrath
    { id = 370553, class = "EVOKER",      group = "other" },    -- Tip the Scales
    { id = 370537, class = "EVOKER",      group = "other" },    -- Stasis
    { id = 374968, class = "EVOKER",      group = "other" },    -- Time Spiral
    { id = 1044,   class = "PALADIN",     group = "other" },    -- Blessing of Freedom
    { id = 106898, class = "DRUID",       group = "other" },    -- Stampeding Roar
    { id = 192077, class = "SHAMAN",      group = "other" },    -- Wind Rush Totem
}

-- Groupe d'un sort de la liste (nil s'il n'y est pas).
local spellGroup = {}
for _, s in ipairs(EP.RaidCDSpells) do spellGroup[s.id] = s.group end
function EP.GetRaidCDSpellGroup(spellID) return spellGroup[spellID] end

-- Ordre du menu : ce qui sert le plus souvent d'abord (le menu n'affiche
-- que 10 lignes avant la recherche).
local GROUP_ORDER = { heal = 1, raid = 2, external = 3, other = 4 }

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
                group = s.group,
            }
            table.insert((preferClass and s.class == preferClass) and first or rest, item)
        end
    end
    local function ByGroupThenName(a, b)
        local ga, gb = GROUP_ORDER[a.group] or 9, GROUP_ORDER[b.group] or 9
        if ga ~= gb then return ga < gb end
        return a.text < b.text
    end
    table.sort(first, ByGroupThenName)
    table.sort(rest, ByGroupThenName)
    for _, item in ipairs(rest) do first[#first + 1] = item end
    return first
end

-- Plans d'origine : seuls heal, raid et external sont places
-- automatiquement. Les CD du groupe "other" (et ceux qui ne sont plus dans
-- la liste) restent ajoutables a la main, mais ne sont jamais semes. Le
-- plan des fichiers Data/RaidCD n'est pas modifie : on filtre une copie.
for _, notes in pairs(def.FullNotes) do
    for _, note in ipairs(notes) do
        local kept = {}
        for _, line in ipairs(note.originLines or {}) do
            local group = spellGroup[tonumber(line.spell)]
            if group and group ~= "other" then kept[#kept + 1] = line end
        end
        note.originLines = kept
    end
end

--[[ Moments dangereux -----------------------------------------------------
  Les moments ou le raid prend beaucoup de degats, tires de la courbe
  (EP.GetDamageProfile) : des tranches d'au moins DANGER_MIN sur 9, deux
  tranches proches (au plus DANGER_GAP tranches calmes entre elles) formant
  un seul moment. Si la courbe en donne trop peu, le seuil descend d'un cran.
  Chaque moment porte :
    from, to : debut et fin (secondes depuis le pull) ;
    peak     : niveau le plus haut (0 a 9) ;
    level    : 1 moyen, 2 fort, 3 tres fort ;
    need     : CD de raid conseilles (2 pour un moment tres fort, sinon 1) ;
    bossSpell: capacite du boss qui le lance, si la timeline du boss en a
               une juste avant ou pendant (nil sinon).
  L'intensite est RELATIVE au pic du combat : la courbe n'est pas mesuree
  en PV du raid.
------------------------------------------------------------------------]]

local DANGER_MIN = 6        -- niveau minimal d'une tranche dangereuse (0-9)
local DANGER_MIN_FLOOR = 5  -- seuil de repli si la courbe donne trop peu
local DANGER_MIN_COUNT = 3  -- en dessous de ce nombre de moments : repli
local DANGER_GAP = 1        -- tranches calmes tolerees dans un moment
local BOSS_LEAD = 8         -- secondes : capacite lancee juste avant le pic

-- Groupes places sur les moments dangereux (les externes suivent un joueur).
local COVER_GROUPS = { heal = true, raid = true }
function EP.IsRaidCDCoverSpell(spellID)
    return COVER_GROUPS[spellGroup[spellID]] == true
end

local function FindMoments(values, step, minLevel)
    local moments, cur, calm = {}, nil, 0
    for i, v in ipairs(values) do
        if v >= minLevel then
            if not cur then
                cur = { first = i, last = i, peak = v, peakAt = i }
            else
                cur.last = i
                if v > cur.peak then cur.peak, cur.peakAt = v, i end
            end
            calm = 0
        elseif cur then
            calm = calm + 1
            if calm > DANGER_GAP then
                moments[#moments + 1] = cur
                cur, calm = nil, 0
            end
        end
    end
    if cur then moments[#moments + 1] = cur end
    for _, m in ipairs(moments) do
        m.from = (m.first - 1) * step
        m.to = m.last * step
        m.peakFrom = (m.peakAt - 1) * step
        m.first, m.last, m.peakAt = nil, nil, nil
    end
    return moments
end

local momentCache = {}

function EP.GetDangerMoments(encID, difficulty)
    local profile = EP.GetDamageProfile(encID, difficulty)
    if not profile then return nil end
    local key = encID .. "|" .. difficulty
    if momentCache[key] then return momentCache[key] end

    local moments = FindMoments(profile.values, profile.step, DANGER_MIN)
    if #moments < DANGER_MIN_COUNT then
        moments = FindMoments(profile.values, profile.step, DANGER_MIN_FLOOR)
    end

    local byDiff = EP.BossTimeline and EP.BossTimeline[encID]
    local casts = (byDiff and byDiff[difficulty]) or {}
    for i, m in ipairs(moments) do
        m.index = i
        m.level = (m.peak >= 8 and 3) or (m.peak >= 6 and 2) or 1
        m.need = m.level == 3 and 2 or 1
        -- Capacite du boss : la plus proche AVANT le pic, dans le moment ou
        -- juste avant son debut. Un degat suit le cast, jamais l'inverse.
        local best
        for _, c in ipairs(casts) do
            local t = tonumber(c.t)
            if t and t >= m.from - BOSS_LEAD and t <= m.peakFrom + profile.step then
                if not best or math.abs(t - m.peakFrom) < math.abs(best.t - m.peakFrom) then
                    best = c
                end
            end
        end
        m.bossSpell = best and best.id or nil
    end
    momentCache[key] = moments
    return moments
end

-- Couverture d'un moment par les CD du plan : nombre de CD heal ou raid
-- lances entre COVER_LEAD secondes avant son debut et sa fin. `casts` :
-- liste de { time = s, spellid = id } (les rappels du plan, modifs comprises).
local COVER_LEAD = 10
function EP.CountMomentCover(moment, casts)
    local count = 0
    for _, c in ipairs(casts or {}) do
        local t = tonumber(c.time)
        if t and c.spellid and EP.IsRaidCDCoverSpell(c.spellid)
            and t >= moment.from - COVER_LEAD and t <= moment.to then
            count = count + 1
        end
    end
    return count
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
