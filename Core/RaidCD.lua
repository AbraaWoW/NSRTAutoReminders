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

  Les boss sont ceux de Timeline (EP.TimelineRaid) : un boss ajoute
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
-- Deux plans par difficulte : celui des kills les plus rapides, et celui
-- d'un raid moyen (« Standard » : kills classes a partir du 500e rang en
-- vitesse). `key` : bloc du fichier Data/RaidCD/<boss>.lua ; `name` entre
-- dans la cle des modifications sauvegardees, il ne doit pas changer.
local PLANS = {
    { difficulty = "Mythic", key = "Mythic",         name = PLAN_NAME,               labelKey = "Raid CD plan" },
    { difficulty = "Mythic", key = "MythicStandard", name = PLAN_NAME .. " Standard", labelKey = "Raid CD plan (standard raid)" },
    { difficulty = "Heroic", key = "Heroic",         name = PLAN_NAME,               labelKey = "Raid CD plan" },
    { difficulty = "Heroic", key = "HeroicStandard", name = PLAN_NAME .. " Standard", labelKey = "Raid CD plan (standard raid)" },
}

-- Plan d'origine d'un boss pour un bloc (Data/RaidCD/<boss>.lua) : "Mythic",
-- "Heroic", "MythicStandard" ou "HeroicStandard".
local function OriginPlan(encID, key)
    local byDiff = EP.RaidCDPlans and EP.RaidCDPlans[encID]
    return byDiff and byDiff[key] or nil
end

-- Duree de la piste : celle du plan s'il la donne, sinon jusqu'a la
-- derniere capacite connue du boss (ou au dernier CD du plan), plus une
-- marge pour pouvoir poser un CD apres.
local function PlanDuration(encID, difficulty, key)
    local plan = OriginPlan(encID, key or difficulty)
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

-- Copie de la liste des raids de Timeline : meme decoupage, mais deux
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

-- Saison courante d'apres les raids generes (marques `current`) : suit une
-- nouvelle saison sans modifier ce fichier. 2 si aucun raid n'est marque.
local function CurrentSeasonOf(raids)
    local s = 0
    for _, raid in ipairs(raids or {}) do
        if raid.current and (raid.season or 0) > s then s = raid.season end
    end
    return s > 0 and s or nil
end

local def = {
    id = SOURCE_ID,
    GeneratedAt = "2026-12-14",
    CurrentSeason = CurrentSeasonOf(EP.TimelineRaid) or 2,
    Raid = CopyRaids(EP.TimelineRaid),
    EncounterNames = EP.TimelineEncounterNames or {},
    Plans = {},
    FullNotes = {},
    fullRaid = true,
}
setmetatable(def, { __index = function(_, k)
    if k == "label" then return L["Raid CD"] end
end })

for encID in pairs(def.EncounterNames) do
    local notes = {}
    for _, p in ipairs(PLANS) do
        local plan = OriginPlan(encID, p.key)
        notes[#notes + 1] = {
            -- `name` reste en anglais : il entre dans la cle des
            -- modifications sauvegardees, qui ne doit pas changer avec la
            -- langue. L'affichage passe par `labelKey`, traduit.
            name = p.name,
            labelKey = p.labelKey,
            author = PLAN_AUTHOR,
            difficulty = p.difficulty,
            -- Bloc du fichier de donnees : courbe de degats et moments
            -- dangereux propres a ce plan (EP.GetDangerMoments).
            planKey = p.key,
            -- Plan tire des kills standard : montre seulement en mode
            -- « Standard logs » (EP.GetLogMode).
            standard = p.key ~= p.difficulty,
            duration = PlanDuration(encID, p.difficulty, p.key),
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

-- `difficulty` : "Mythic", "Heroic", ou un bloc standard ("MythicStandard").
-- Un plan standard sans courbe reprend celle du plan des meilleurs.
function EP.GetDamageProfile(encID, difficulty)
    local plan = encID and difficulty and OriginPlan(encID, difficulty)
    local packed = plan and plan.damage
    if type(packed) ~= "string" or packed == "" then
        local base = type(difficulty) == "string" and difficulty:match("^(%a-)Standard$")
        if base and base ~= "" then return EP.GetDamageProfile(encID, base) end
        return nil
    end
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
    -- `spec` : la spe qui a ce sort (SpecID). Sert au remplissage selon la
    -- compo (EP.FillRaidCDFromRoster) ; sans `spec`, toute la classe l'a.
    { id = 98008,  class = "SHAMAN",      group = "heal", spec = 264 },  -- Spirit Link Totem
    { id = 108280, class = "SHAMAN",      group = "heal", spec = 264 },  -- Healing Tide Totem
    { id = 114052, class = "SHAMAN",      group = "heal", spec = 264 },  -- Ascendance (Restauration)
    { id = 31821,  class = "PALADIN",     group = "heal", spec = 65 },   -- Aura Mastery
    { id = 62618,  class = "PRIEST",      group = "heal", spec = 256 },  -- Power Word: Barrier
    { id = 421453, class = "PRIEST",      group = "heal", spec = 256 },  -- Ultimate Penitence
    { id = 472433, class = "PRIEST",      group = "heal", spec = 256 },  -- Evangelism
    { id = 64843,  class = "PRIEST",      group = "heal", spec = 257 },  -- Divine Hymn
    { id = 200183, class = "PRIEST",      group = "heal", spec = 257 },  -- Apotheosis
    { id = 740,    class = "DRUID",       group = "heal", spec = 105 },  -- Tranquility
    { id = 33891,  class = "DRUID",       group = "heal", spec = 105 },  -- Incarnation: Tree of Life
    { id = 391528, class = "DRUID",       group = "heal", spec = 105 },  -- Convoke the Spirits
    { id = 115310, class = "MONK",        group = "heal", spec = 270 },  -- Revival
    { id = 322118, class = "MONK",        group = "heal", spec = 270 },  -- Invoke Yu'lon, the Jade Serpent
    { id = 325197, class = "MONK",        group = "heal", spec = 270 },  -- Invoke Chi-Ji, the Red Crane
    { id = 374227, class = "EVOKER",      group = "heal", spec = 1468 }, -- Zephyr
    { id = 363534, class = "EVOKER",      group = "heal", spec = 1468 }, -- Rewind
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
  (EP.GetDamageProfile) : des tranches au-dessus du seuil (voir plus bas),
  deux tranches proches (au plus DANGER_GAP tranches calmes entre elles)
  formant un seul moment.
  Chaque moment porte :
    from, to : debut et fin (secondes depuis le pull) ;
    peak     : niveau le plus haut (0 a 9) ;
    level    : 1 moyen, 2 fort, 3 tres fort ;
    need     : CD de raid conseilles (2 pour un moment tres fort, sinon 1) ;
    bossSpell: capacite du boss qui le lance, si la timeline du boss en a
               une juste avant ou pendant (nil sinon).
  L'intensite est RELATIVE au pic du combat : la courbe n'est pas mesuree
  en PV du raid.

  Le seuil est RELATIF A LA COURBE (au-dessus de sa mediane), pas un
  niveau fixe : une courbe presque partout a 8-9 (Nymrissa) passait tout
  entiere au-dessus d'un seuil fixe et donnait UN seul moment, du pull a
  la fin. Un moment trop long est coupe en morceaux d'au plus
  DANGER_MAX_LEN secondes (un CD par morceau, comme une rotation).
  Courbe plate (aucun pic au-dessus de la mediane) : degats constants, la
  partie haute est decoupee de la meme facon et chaque moment porte
  `steady = true`.
------------------------------------------------------------------------]]

local DANGER_FLOOR = 5      -- jamais de moment sous ce niveau (0-9)
local DANGER_GAP = 1        -- tranches calmes tolerees dans un moment
local DANGER_MAX_LEN = 25   -- secondes : au-dela, le moment est decoupe
local BOSS_LEAD = 8         -- secondes : capacite lancee juste avant le pic

-- Groupes places sur les moments dangereux (les externes suivent un joueur).
local COVER_GROUPS = { heal = true, raid = true }
function EP.IsRaidCDCoverSpell(spellID)
    return COVER_GROUPS[spellGroup[spellID]] == true
end

-- Plages de tranches (indices) d'au moins `minLevel`, deux plages separees
-- d'au plus DANGER_GAP tranches calmes n'en faisant qu'une.
local function FindRanges(values, minLevel)
    local ranges, cur, calm = {}, nil, 0
    for i, v in ipairs(values) do
        if v >= minLevel then
            if not cur then cur = { first = i, last = i } else cur.last = i end
            calm = 0
        elseif cur then
            calm = calm + 1
            if calm > DANGER_GAP then
                ranges[#ranges + 1] = cur
                cur, calm = nil, 0
            end
        end
    end
    if cur then ranges[#ranges + 1] = cur end
    return ranges
end

-- Decoupe les plages trop longues en morceaux egaux, puis en fait des
-- moments (secondes, pic, debut du pic).
local function RangesToMoments(ranges, values, step)
    local maxSlices = math.max(math.floor(DANGER_MAX_LEN / step), 1)
    local moments = {}
    for _, r in ipairs(ranges) do
        local n = r.last - r.first + 1
        local parts = math.ceil(n / maxSlices)
        local size = n / parts
        for p = 1, parts do
            local first = r.first + math.floor((p - 1) * size + 0.5)
            local last = r.first + math.floor(p * size + 0.5) - 1
            local peak, peakAt = -1, first
            for i = first, last do
                if values[i] > peak then peak, peakAt = values[i], i end
            end
            moments[#moments + 1] = {
                from = (first - 1) * step, to = last * step,
                peak = peak, peakFrom = (peakAt - 1) * step,
            }
        end
    end
    return moments
end

local function Median(values)
    local sorted = {}
    for i, v in ipairs(values) do sorted[i] = v end
    table.sort(sorted)
    local n = #sorted
    if n == 0 then return 0 end
    if n % 2 == 1 then return sorted[(n + 1) / 2] end
    return (sorted[n / 2] + sorted[n / 2 + 1]) / 2
end

-- `allowSteady` : sur une courbe plate, decouper quand meme la partie haute
-- (degats du raid constants : il faut des CD quand meme). Faux pour les
-- courbes Personal CD : un DPS ou un tank sans pic n'a pas de fenetre a
-- montrer, on n'en invente pas.
local function FindMoments(values, step, allowSteady)
    local top = 0
    for _, v in ipairs(values) do if v > top then top = v end end
    local median = Median(values)
    -- Seuil : nettement au-dessus du niveau habituel du combat (milieu
    -- entre la mediane et le pic, au moins mediane + 1).
    local threshold = math.max(math.floor(median) + 1,
        math.ceil((median + top) / 2), DANGER_FLOOR)
    if top >= threshold then
        local relief = top - median
        local moments = RangesToMoments(FindRanges(values, threshold), values, step)
        for _, m in ipairs(moments) do
            -- Tres fort : le pic du combat, et un vrai pic (2 crans au-dessus
            -- de l'habituel). Fort : au-dessus du seuil. Moyen : le reste.
            m.level = (m.peak >= top and relief >= 2 and 3)
                or (m.peak >= threshold and 2) or 1
        end
        return moments
    end
    -- Courbe plate : degats constants. On decoupe la partie haute.
    if not allowSteady or top < DANGER_FLOOR then return {} end
    local moments = RangesToMoments(
        FindRanges(values, math.max(math.floor(median), DANGER_FLOOR)), values, step)
    for _, m in ipairs(moments) do
        m.level = 2
        m.steady = true
    end
    return moments
end

local momentCache = {}

-- Moments d'une courbe quelconque (degats du raid, ou courbe Personal CD
-- d'une spe : Core/PersonalCD.lua), avec la capacite du boss la plus proche.
-- `key` : cle de cache, unique par courbe.
function EP.GetCurveMoments(key, profile, encID, difficulty, allowSteady)
    if not profile then return nil end
    if momentCache[key] then return momentCache[key] end

    local moments = FindMoments(profile.values, profile.step, allowSteady)

    local byDiff = EP.BossTimeline and EP.BossTimeline[encID]
    local casts = (byDiff and byDiff[difficulty]) or {}
    for i, m in ipairs(moments) do
        m.index = i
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

-- Moments dangereux du raid (Raid CD, et healers en Personal CD).
-- `planKey` (optionnel) : bloc standard ("MythicStandard"), dont la courbe
-- remplace celle du plan des meilleurs ; `difficulty` sert toujours au
-- deroulement du boss.
function EP.GetDangerMoments(encID, difficulty, planKey)
    local key = planKey or difficulty
    return EP.GetCurveMoments("raid|" .. encID .. "|" .. key,
        EP.GetDamageProfile(encID, key), encID, difficulty, true)
end

-- Couverture d'un moment par les CD du plan : nombre de CD qui comptent
-- (`isCover(spellID)`, par defaut les CD heal ou raid de Raid CD) lances
-- entre COVER_LEAD secondes avant son debut et sa fin. `casts` : liste de
-- { time = s, spellid = id } (les rappels du plan, modifs comprises).
local COVER_LEAD = 10
function EP.CountMomentCover(moment, casts, isCover)
    isCover = isCover or EP.IsRaidCDCoverSpell
    local count = 0
    for _, c in ipairs(casts or {}) do
        local t = tonumber(c.time)
        if t and c.spellid and isCover(c.spellid)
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

--[[ Temps de recharge -----------------------------------------------------
  Une ligne est IMPOSSIBLE quand le meme joueur a deja lance le meme sort
  moins de `cd` secondes plus tot (EP.SpellTable, Data/Spells.lua). On ne
  juge que les lignes qui ont un joueur ET un sort : sans joueur, on ne sait
  pas qui le lance. Un sort sans recharge connue n'est jamais signale.
------------------------------------------------------------------------]]

-- Pseudo sans royaume, en minuscules : "Abra-Hyjal" et "abra" = meme joueur.
local function ShortName(name)
    if type(name) ~= "string" or name == "" then return nil end
    return (name:match("^[^-]+") or name):lower()
end

local function SpellCD(spellID)
    local info = EP.SpellTable and EP.SpellTable[spellID]
    return info and tonumber(info.cd) or nil
end

--[[ Recharge d'un sort POUR UN JOUEUR ---------------------------------------
  Les talents changent la recharge (Tranquility a 150 s par defaut, moins
  avec certains talents). Ordre de priorite :
    1. "manual"   : valeur saisie a la main par le raid lead, par joueur et
                    par sort, pour toute la saison (NSRTAutoRemindersDB.
                    raidCDCooldowns[pseudo][spellID]) ;
    2. "openraid" : la vraie recharge, talents compris, que le joueur envoie
                    au groupe via LibOpenRaid (incluse dans Details!). Seuls
                    les joueurs qui ont Details! (ou un addon qui embarque la
                    bibliotheque) l'envoient. Format lu : cooldownInfo[4] =
                    duree de la recharge, a verifier en jeu ;
    3. "default"  : Data/Spells.lua, la meme pour tout le monde.
  Les reductions DYNAMIQUES (ex. « chaque Rising Sun Kick reduit Revival »)
  ne se prevoient pas : la valeur a la main est faite pour elles.
------------------------------------------------------------------------]]

local MAX_CD = 900   -- au-dela, une valeur recue ou saisie est jugee fausse

local function CDStore(create)
    if create then
        NSRTAutoRemindersDB = NSRTAutoRemindersDB or {}
        NSRTAutoRemindersDB.raidCDCooldowns = NSRTAutoRemindersDB.raidCDCooldowns or {}
    end
    return NSRTAutoRemindersDB and NSRTAutoRemindersDB.raidCDCooldowns
end

function EP.GetRaidCDCooldownOverride(name, spellID)
    local who = ShortName(name)
    local store = who and CDStore(false)
    return store and store[who] and tonumber(store[who][spellID]) or nil
end

-- `seconds` nil (ou invalide) : retire la valeur a la main.
function EP.SetRaidCDCooldownOverride(name, spellID, seconds)
    local who = ShortName(name)
    if not (who and spellID) then return end
    seconds = tonumber(seconds)
    if seconds then seconds = math.floor(seconds + 0.5) end
    local store = CDStore(true)
    if seconds and seconds > 0 and seconds <= MAX_CD then
        store[who] = store[who] or {}
        store[who][spellID] = seconds
    elseif store[who] then
        store[who][spellID] = nil
        if not next(store[who]) then store[who] = nil end
    end
end

-- Unite du groupe portant ce pseudo (memorise 2 s : la verification des
-- recharges interroge chaque ligne du plan a chaque rafraichissement).
local unitByName, unitByNameAt = {}, -10
local function UnitForName(name)
    local who = ShortName(name)
    if not who then return nil end
    local now = GetTime and GetTime() or 0
    if now - unitByNameAt > 2 then
        unitByName, unitByNameAt = {}, now
        local units = { "player" }
        local prefix = (IsInRaid and IsInRaid()) and "raid" or "party"
        for i = 1, (GetNumGroupMembers and GetNumGroupMembers() or 0) do
            units[#units + 1] = prefix .. i
        end
        for _, unit in ipairs(units) do
            local unitName = UnitExists(unit) and UnitName(unit)
            if unitName then unitByName[unitName:lower()] = unit end
        end
    end
    return unitByName[who]
end

local function OpenRaidCD(name, spellID)
    local lib = LibStub and LibStub.GetLibrary and LibStub:GetLibrary("LibOpenRaid-1.0", true)
    if not (lib and lib.GetUnitCooldowns) then return nil end
    local unit = UnitForName(name)
    if not unit then return nil end
    local ok, cds = pcall(lib.GetUnitCooldowns, unit)
    local info = ok and type(cds) == "table" and cds[spellID]
    local d = type(info) == "table" and tonumber(info[4]) or nil
    if d and d > 0 and d <= MAX_CD then return math.floor(d + 0.5) end
    return nil
end

-- Recharge (secondes) et sa provenance ("manual", "openraid", "default"),
-- ou nil si aucune n'est connue.
function EP.GetRaidCDCooldown(name, spellID)
    local v = EP.GetRaidCDCooldownOverride(name, spellID)
    if v then return v, "manual" end
    v = name and OpenRaidCD(name, spellID)
    if v then return v, "openraid" end
    v = SpellCD(spellID)
    if v then return v, "default" end
    return nil
end

local function LiveLines(modKey)
    local deleted = EP.GetDeletedLines(modKey) or {}
    local out = {}
    for _, line in ipairs(EP.GetCustomLines(modKey)) do
        if not deleted[line.lineKey] and tonumber(line.time) then
            out[#out + 1] = line
        end
    end
    return out
end

-- { [lineKey] = { readyAt = secondes, spellid = id } } : lignes lancees
-- alors que le sort est encore en recharge. Une ligne impossible ne compte
-- pas comme lancer : la suivante se juge par rapport au dernier lancer
-- possible.
function EP.GetRaidCDConflicts(modKey)
    local byCaster = {}
    for _, line in ipairs(LiveLines(modKey)) do
        local who = ShortName(line.target)
        if who and line.spellid then
            local k = who .. "|" .. line.spellid
            byCaster[k] = byCaster[k] or {}
            table.insert(byCaster[k], line)
        end
    end
    local out = {}
    for _, lines in pairs(byCaster) do
        table.sort(lines, function(a, b) return a.time < b.time end)
        -- Recharge de CE joueur (talents compris si on la connait).
        local cd, source = EP.GetRaidCDCooldown(lines[1].target, lines[1].spellid)
        if cd then
            local lastOk
            for _, line in ipairs(lines) do
                if lastOk and line.time - lastOk.time < cd then
                    out[line.lineKey] = { readyAt = lastOk.time + cd, spellid = line.spellid,
                                          cd = cd, source = source }
                else
                    lastOk = line
                end
            end
        end
    end
    return out
end

--[[ Remplissage selon la compo du raid --------------------------------------
  Lit le raid (ou le groupe), deduit les CD heal et raid de chacun et les
  repartit sur les moments dangereux, les plus forts d'abord, en respectant
  les recharges. Spe : la sienne pour le joueur, celle de l'inspection pour
  les autres (GetInspectSpecialization, 0 si personne ne l'a inspecte) ; a
  defaut, un healer d'une classe a UNE seule spe heal la prend d'office. Un
  pretre healer non inspecte reste inconnu (Discipline ou Sacre) : il est
  signale, et le raid lead le place a la main.
------------------------------------------------------------------------]]

local HEALER_SPEC = { SHAMAN = 264, PALADIN = 65, DRUID = 105, MONK = 270, EVOKER = 1468 }
local CAST_LEAD = 2   -- secondes : le CD part juste avant le debut du moment

local function RosterMembers()
    local units = {}
    if IsInRaid and IsInRaid() then
        for i = 1, GetNumGroupMembers() do units[#units + 1] = "raid" .. i end
    else
        units[1] = "player"
        for i = 1, (GetNumSubgroupMembers and GetNumSubgroupMembers() or 0) do
            units[#units + 1] = "party" .. i
        end
    end
    local members, unknown = {}, {}
    for _, unit in ipairs(units) do
        if UnitExists(unit) then
            local name = GetUnitName(unit, true)
            local _, class = UnitClass(unit)
            if name and class then
                local spec
                if UnitIsUnit(unit, "player") then
                    local idx = GetSpecialization and GetSpecialization()
                    spec = idx and GetSpecializationInfo(idx) or nil
                elseif GetInspectSpecialization then
                    spec = GetInspectSpecialization(unit)
                end
                if not spec or spec == 0 then
                    spec = nil
                    if UnitGroupRolesAssigned(unit) == "HEALER" then
                        spec = HEALER_SPEC[class]
                        if not spec then unknown[#unknown + 1] = name end
                    end
                end
                members[#members + 1] = { name = name, class = class, spec = spec }
            end
        end
    end
    return members, unknown
end

-- Couples (joueur, sort heal/raid) disponibles dans la compo.
local function BuildPool(members)
    local pool = {}
    for _, m in ipairs(members) do
        for _, s in ipairs(EP.RaidCDSpells) do
            if COVER_GROUPS[s.group] and s.class == m.class
                and (not s.spec or s.spec == m.spec) then
                pool[#pool + 1] = {
                    name = m.name, who = ShortName(m.name), spell = s.id,
                    cd = EP.GetRaidCDCooldown(m.name, s.id) or 180,
                    key = ShortName(m.name) .. "|" .. s.id,
                }
            end
        end
    end
    return pool
end

-- Lancers deja prevus par les lignes du plan qui ont un joueur et un sort.
local function CurrentUses(modKey)
    local uses, load = {}, {}
    for _, line in ipairs(LiveLines(modKey)) do
        local who = ShortName(line.target)
        if who and line.spellid then
            local k = who .. "|" .. line.spellid
            uses[k] = uses[k] or {}
            table.insert(uses[k], line.time)
            load[who] = (load[who] or 0) + 1
        end
    end
    return uses, load
end

local function IsFree(uses, c, t)
    for _, u in ipairs(uses[c.key] or {}) do
        if math.abs(u - t) < c.cd then return false end
    end
    return true
end

-- Meilleur candidat libre a l'instant `t`. Moment tres fort : le plus gros
-- CD (longue recharge) ; sinon le plus petit, pour garder les gros. A
-- egalite, le joueur le moins charge, pour repartir le travail.
local function PickCandidate(pool, uses, load, t, level, taken)
    local best
    for _, c in ipairs(pool) do
        if not taken[c.who] and IsFree(uses, c, t) then
            if not best then
                best = c
            elseif c.cd ~= best.cd then
                if (level == 3) == (c.cd > best.cd) then best = c end
            else
                local lc, lb = load[c.who] or 0, load[best.who] or 0
                if lc < lb or (lc == lb and c.key < best.key) then best = c end
            end
        end
    end
    return best
end

local function Assign(modKey, c, t, uses, load, taken)
    uses[c.key] = uses[c.key] or {}
    table.insert(uses[c.key], t)
    load[c.who] = (load[c.who] or 0) + 1
    taken[c.who] = true
    local line = EP.AddCustomLine(modKey, c.name, t)
    line.spellid = c.spell
    return line
end

-- Remplace les CD heal/raid du plan par une repartition selon la compo.
-- Les externes et les autres CD ne bougent pas. Renvoie un resume, ou nil
-- et une raison ("nomoments" : pas de courbe ; "nopool" : aucun CD heal ou
-- raid dans le groupe).
function EP.FillRaidCDFromRoster(modKey, encID, difficulty, planKey)
    local moments = EP.GetDangerMoments(encID, difficulty, planKey)
    if not (moments and moments[1]) then return nil, "nomoments" end
    local members, unknown = RosterMembers()
    local pool = BuildPool(members)
    if not pool[1] then return nil, "nopool", unknown end

    local remove = {}
    for _, line in ipairs(EP.GetCustomLines(modKey)) do
        if line.spellid and EP.IsRaidCDCoverSpell(line.spellid) then
            remove[#remove + 1] = line.lineKey
        end
    end
    for _, k in ipairs(remove) do EP.RemoveCustomLine(modKey, k) end

    local uses, load = CurrentUses(modKey)
    local ordered = {}
    for _, m in ipairs(moments) do ordered[#ordered + 1] = m end
    table.sort(ordered, function(a, b)
        if a.level ~= b.level then return a.level > b.level end
        if a.peak ~= b.peak then return a.peak > b.peak end
        return a.from < b.from
    end)
    local placed, short = 0, 0
    for _, m in ipairs(ordered) do
        local t = math.max(0, m.from - CAST_LEAD)
        local taken = {}
        for _ = 1, m.need do
            local c = PickCandidate(pool, uses, load, t, m.level, taken)
            if not c then short = short + 1; break end
            Assign(modKey, c, t, uses, load, taken)
            placed = placed + 1
        end
    end
    return { placed = placed, short = short, moments = #moments,
             members = #members, unknown = unknown }
end

-- Ajoute UN CD sur un moment (bouton de la liste des moments). Prend le
-- meilleur CD libre de la compo ; s'il n'y en a aucun, ajoute une ligne
-- vide a ce moment, que le raid lead complete. Renvoie la ligne et true si
-- un joueur a pu etre choisi.
function EP.AddRaidCDToMoment(modKey, encID, difficulty, index, planKey)
    local moments = EP.GetDangerMoments(encID, difficulty, planKey)
    local m = moments and moments[index]
    if not m then return nil end
    local t = math.max(0, m.from - CAST_LEAD)
    local uses, load = CurrentUses(modKey)
    -- Un joueur qui couvre deja ce moment n'est pas repris.
    local taken = {}
    for _, line in ipairs(EP.GetMomentLines(modKey, m)) do
        local who = ShortName(line.target)
        if who then taken[who] = true end
    end
    local c = PickCandidate(BuildPool((RosterMembers())), uses, load, t, m.level, taken)
    if c then return Assign(modKey, c, t, uses, load, taken), true end
    return EP.AddCustomLine(modKey, nil, t), false
end

-- Lignes heal/raid du plan qui couvrent un moment (meme fenetre que
-- EP.CountMomentCover).
function EP.GetMomentLines(modKey, moment)
    local out = {}
    for _, line in ipairs(LiveLines(modKey)) do
        if line.spellid and EP.IsRaidCDCoverSpell(line.spellid)
            and line.time >= moment.from - COVER_LEAD and line.time <= moment.to then
            out[#out + 1] = line
        end
    end
    table.sort(out, function(a, b) return a.time < b.time end)
    return out
end

-- Lignes de la fenetre des recharges : chaque couple (joueur, sort) a
-- regler. Ceux de la compo actuelle (sorts heal, raid et externes de sa
-- classe et de sa spe), plus ceux du plan (un joueur tape a la main, absent
-- du groupe, reste reglable). Tri par joueur puis par nom de sort.
-- Chaque entree : { name, spellID, cd, source, default }.
function EP.GetRaidCDCooldownEntries(modKey)
    local seen, out = {}, {}
    local function Add(name, spellID)
        local who = ShortName(name)
        if not (who and spellID) or seen[who .. "|" .. spellID] then return end
        seen[who .. "|" .. spellID] = true
        local cd, source = EP.GetRaidCDCooldown(name, spellID)
        out[#out + 1] = { name = name, spellID = spellID, cd = cd, source = source,
                          default = SpellCD(spellID) }
    end
    for _, m in ipairs((RosterMembers())) do
        for _, s in ipairs(EP.RaidCDSpells) do
            if s.group ~= "other" and s.class == m.class
                and (not s.spec or s.spec == m.spec) then
                Add(m.name, s.id)
            end
        end
    end
    for _, line in ipairs(modKey and LiveLines(modKey) or {}) do
        if type(line.target) == "string" and line.target ~= "" then
            Add(line.target, line.spellid)
        end
    end
    table.sort(out, function(a, b)
        local na, nb = ShortName(a.name), ShortName(b.name)
        if na ~= nb then return na < nb end
        return (C_Spell.GetSpellName(a.spellID) or "") < (C_Spell.GetSpellName(b.spellID) or "")
    end)
    return out
end
