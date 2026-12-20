local ADDON_NAME, EP = ...
local L = setmetatable({}, { __index = function(_, k) return (EP.L or {})[k] or k end })

--[[----------------------------------------------------------------------
  NSRT AutoReminders — Bilan apres le pull

  Apres chaque pull d'un boss de la saison (Normal, Heroique, Mythique),
  un bilan en quatre parties :
    1. les MORTS, avec l'heure et le moment dangereux du plan sur lequel
       elles tombent (et ses CD prevus) ;
    2. MES CD : chaque CD que les notes NSRT me demandent (note partagee et
       note perso), prevu a quelle heure, lance a quelle heure ;
    3. les CD DE RAID prevus pour les autres joueurs : utilises ou non,
       d'apres le compteur de degats de Blizzard ;
    4. les DEGATS EVITABLES pris par chaque joueur, et par quelle capacite.

  Ce que Midnight (12.0) laisse lire, MESURE EN JEU le 2026-12-19 :
    - le journal de combat ne declenche plus rien pour les addons ;
    - UNIT_SPELLCAST_SUCCEEDED donne le sort du JOUEUR lui-meme, mais celui
      des autres est une valeur secrete pendant le boss ;
    - UnitIsDeadOrGhost n'est pas secret : les morts se lisent en direct ;
    - C_DamageMeter se lit en entier APRES le combat (par joueur, et par
      sort pour chaque joueur, autres joueurs compris), sauf la spe. Il ne
      donne que des totaux, jamais l'heure d'un sort.
  D'ou ce decoupage : mes CD et les morts en direct, le reste a la fin.

  Heures prevues : NSRT range ses rappels par phase (time: relatif au debut
  de la phase ph:). On note l'heure REELLE de chaque phase pendant le pull
  (evenement NSRT_PHASE de NSRT) pour retrouver l'heure prevue dans CE
  pull, meme quand le raid est plus lent que les top logs. Sans cet
  evenement, repli sur la table de reference (Data/Phases.lua).

  Tout ce qui vient du jeu passe par Readable : une valeur secrete ne se
  compare pas et ne sert pas de cle, sous peine d'erreur Lua.
------------------------------------------------------------------------]]

local MAX_REVIEWS = 10
local DIFF_BY_ID = { [14] = "Normal", [15] = "Heroic", [16] = "Mythic" }
local MATCH_BEFORE = 15   -- s : un lancer jusqu'a 15 s avant l'heure prevue compte
local MATCH_AFTER = 30    -- s : et jusqu'a 30 s apres
local ON_TIME = 3         -- s : ecart tolere pour « a l'heure »
local DEATH_BEFORE = 5    -- s : une mort juste avant un moment dangereux compte
local DEATH_AFTER = 10    -- s : et juste apres sa fin
local COVER_LEAD = 10     -- s : meme fenetre que EP.CountMomentCover
local AVOIDABLE_TOP = 5   -- joueurs montres pour les degats evitables
local MAX_CASTS = 800

-- CD de raid qui laissent une trace dans le compteur (soin ou absorption)
-- sous un nom proche du leur. Les autres (Aura Mastery, Rallying Cry,
-- Barrier, la plupart des externes...) ne soignent pas : impossible de
-- savoir s'ils ont ete lances sans l'addon chez ce joueur.
local MEASURABLE = {
    [98008] = true,   -- Spirit Link Totem
    [108280] = true,  -- Healing Tide Totem
    [64843] = true,   -- Divine Hymn
    [740] = true,     -- Tranquility
    [115310] = true,  -- Revival
    [363534] = true,  -- Rewind
    [421453] = true,  -- Ultimate Penitence
    [116849] = true,  -- Life Cocoon (absorption)
}

local isSecret = issecretvalue or function() return false end
-- isSecret d'abord : meme comparer une valeur secrete a nil est interdit.
local function Readable(v) return not isSecret(v) and v ~= nil end

local function DB()
    NSRTAutoRemindersDB = NSRTAutoRemindersDB or {}
    return NSRTAutoRemindersDB
end

function EP.IsReviewAutoOpen()
    local db = NSRTAutoRemindersDB
    return not (db and db.reviewAutoOpen == false)
end

function EP.SetReviewAutoOpen(on)
    DB().reviewAutoOpen = on and true or false
end

-- Bilans gardes, le plus recent en premier.
function EP.GetReviews()
    return DB().reviews or {}
end

-- Pseudo sans royaume, en minuscules (le lower() de Lua laisse les
-- lettres accentuees telles quelles, des deux cotes : la comparaison tient).
local function Short(name)
    if not Readable(name) or type(name) ~= "string" or name == "" then return nil end
    return (name:match("^[^-]+") or name):lower()
end

local function SpellName(id)
    return id and C_Spell and C_Spell.GetSpellName(id) or nil
end

-- Meme sort, ou meme nom : un talent remplace parfois l'identifiant du sort
-- lance (la note porte l'identifiant de base).
local function SameSpell(a, b)
    if a == b then return true end
    local na, nb = SpellName(a), SpellName(b)
    return na ~= nil and na == nb
end

-- Noms proches : l'un commence par l'autre (« Spirit Link Totem » et
-- « Spirit Link »), pour retrouver un CD dans le detail du compteur.
local function NamesMatch(a, b)
    if not (a and b) then return false end
    a, b = a:lower(), b:lower()
    return a == b or a:sub(1, #b) == b or b:sub(1, #a) == a
end

--[[ Enregistrement pendant le pull ---------------------------------------]]

local rec       -- pull en cours
local pending   -- pull fini, en attente de la sortie de combat

local function Now() return rec and (GetTime() - rec.start) or 0 end

local function IsGroupUnit(unit)
    if type(unit) ~= "string" or isSecret(unit) then return false end
    if IsInRaid() then return unit:match("^raid%d+$") ~= nil end
    return unit == "player" or unit:match("^party%d$") ~= nil
end

local function NSRTNotes()
    local nsi = _G["NorthernSkyRaidTools"]
    local shared = nsi and nsi.Reminder
    local personal = nsi and nsi.PersonalReminder
    return (Readable(shared) and type(shared) == "string") and shared or nil,
           (Readable(personal) and type(personal) == "string") and personal or nil
end

local function OnEncounterStart(encID, encName, diffID)
    rec = nil
    local difficulty = DIFF_BY_ID[diffID]
    local known = EP.WowTimelineEncounterNames and EP.WowTimelineEncounterNames[encID]
    if not (difficulty and known) then return end
    local shared, personal = NSRTNotes()
    local specIdx = GetSpecialization and GetSpecialization()
    local specID = specIdx and GetSpecializationInfo(specIdx)
    rec = {
        encID = encID,
        encName = Readable(encName) and encName or nil,
        difficulty = difficulty,
        start = GetTime(),
        phases = {},
        casts = {},
        deaths = {},
        dead = {},
        shared = shared,
        personal = personal,
        me = Short(UnitName("player")),
        spec = specID and tostring(specID) or nil,
    }
end

local function OnPhase(_, phase, encID, testrun)
    if not rec or testrun then return end
    if encID and encID ~= rec.encID then return end
    phase = tonumber(phase)
    if not phase then return end
    for _, p in ipairs(rec.phases) do
        if p.phase == phase then return end
    end
    rec.phases[#rec.phases + 1] = { phase = phase, t = Now() }
end

local function OnOwnCast(unit, spellID)
    if not rec or isSecret(unit) or unit ~= "player" or not Readable(spellID) then return end
    if #rec.casts >= MAX_CASTS then return end
    rec.casts[#rec.casts + 1] = { t = Now(), spell = spellID }
end

local function OnHealth(unit)
    if not rec or not IsGroupUnit(unit) then return end
    local dead = UnitIsDeadOrGhost(unit)
    if not Readable(dead) then return end
    local name = GetUnitName(unit, true)
    if not Readable(name) or not name then return end
    if dead and not rec.dead[name] then
        rec.dead[name] = true
        local _, class = UnitClass(unit)
        rec.deaths[#rec.deaths + 1] = {
            t = Now(), name = name, class = Readable(class) and class or nil,
        }
    elseif not dead then
        rec.dead[name] = nil
    end
end

--[[ Lecture des notes NSRT -------------------------------------------------
  Meme decoupage que NSRT (Reminders.lua, ProcessReminder) : une ligne
  `EncounterID:` ouvre le bloc d'un boss, `time:`/`ph:`/`spellid:`/`tag:`
  font un rappel. On garde aussi la `Difficulty:` de l'en-tete, que nos
  notes ecrivent : un bloc d'une autre difficulte est ignore.
------------------------------------------------------------------------]]

local function ParseNote(str, encID, difficulty)
    local out = {}
    if type(str) ~= "string" or str == "" then return out end
    if not str:find("\n$") then str = str .. "\n" end
    local cur, curDiff = 0, nil
    for line in str:gmatch("([^\n]*)\n") do
        if line:find("EncounterID:") then
            cur = tonumber(line:match("EncounterID:(%d+)")) or cur
            curDiff = line:match("Difficulty:(%a+)")
        elseif line:match("^Name:[^;]+") then
            cur, curDiff = 0, nil
        else
            local spell = tonumber(line:match("spellid:(%d+)"))
            local time = tonumber(line:match("time:(%-?%d*%.?%d+)"))
            local tag = line:match("tag:([^;]+)")
            if cur == encID and spell and time and tag
                and (not curDiff or curDiff == difficulty) then
                out[#out + 1] = {
                    spell = spell, rel = time, tag = tag,
                    phase = tonumber(line:match("ph:(%d*%.?%d+)")) or 1,
                }
            end
        end
    end
    return out
end

-- Debut REEL d'une phase dans ce pull. nil : phase pas atteinte.
local function PhaseStart(r, phase)
    for _, p in ipairs(r.phases) do
        if p.phase == phase then return p.t end
    end
    if phase == 1 then return 0 end
    -- NSRT a suivi les phases et celle-ci n'est jamais venue.
    if r.phases[1] then return nil end
    local bounds = EP.PhaseBoundaries and EP.PhaseBoundaries(r.encID, r.difficulty)
    for _, b in ipairs(bounds or {}) do
        if b.phase == phase then return b.start end
    end
    return nil
end

-- Heure (depuis le pull) d'un rappel (phase, temps relatif). nil si le
-- pull n'y est pas arrive : ce n'est alors ni un oubli ni un retard.
local function Absolute(r, phase, rel)
    local s = PhaseStart(r, phase)
    if not s then return nil end
    local t = s + rel
    if t > r.duration + 1 then return nil end
    return t
end

local function TagWords(tag)
    local words = {}
    for w in tag:gmatch("%S+") do words[#words + 1] = w end
    return words
end

--[[ Construction du bilan --------------------------------------------------]]

local function BuildMine(r)
    local lines = {}
    local function Take(list)
        for _, l in ipairs(list) do
            for _, w in ipairs(TagWords(l.tag)) do
                if Short(w) == r.me or (r.spec and w == r.spec) then
                    lines[#lines + 1] = l
                    break
                end
            end
        end
    end
    Take(ParseNote(r.shared, r.encID, r.difficulty))
    Take(ParseNote(r.personal, r.encID, r.difficulty))

    local planned, seen = {}, {}
    for _, l in ipairs(lines) do
        local t = Absolute(r, l.phase, l.rel)
        local key = l.spell .. "|" .. math.floor((t or -1) + 0.5)
        if t and not seen[key] then
            seen[key] = true
            planned[#planned + 1] = { spell = l.spell, planned = t }
        end
    end
    table.sort(planned, function(a, b) return a.planned < b.planned end)

    local used = {}
    for _, p in ipairs(planned) do
        local best, bestD
        for i, c in ipairs(r.casts) do
            if not used[i] and SameSpell(c.spell, p.spell) then
                local d = c.t - p.planned
                if d >= -MATCH_BEFORE and d <= MATCH_AFTER
                    and (not bestD or math.abs(d) < math.abs(bestD)) then
                    best, bestD = i, d
                end
            end
        end
        if best then
            used[best] = true
            p.cast, p.delta = r.casts[best].t, bestD
        end
        p.status = (not best and "missed") or (bestD > ON_TIME and "late")
            or (bestD < -ON_TIME and "early") or "ok"
    end
    return planned, #lines > 0
end

-- Compteur de degats de Blizzard, lu apres le combat.
local Meter = {}

function Meter.Session(r)
    local DM = C_DamageMeter
    if not (DM and DM.GetAvailableCombatSessions and Enum and Enum.DamageMeterType) then
        return nil
    end
    local ok, list = pcall(DM.GetAvailableCombatSessions)
    if not ok or type(list) ~= "table" or isSecret(list) then return nil end
    local pick
    for _, s in ipairs(list) do
        if type(s) == "table" and Readable(s.name) and r.encName
            and s.name:find(r.encName, 1, true) then
            pick = s
        end
    end
    pick = pick or list[#list]
    return pick and Readable(pick.sessionID) and pick.sessionID or nil
end

function Meter.Sources(sid, typ)
    local ok, s = pcall(C_DamageMeter.GetCombatSessionFromID, sid, typ)
    if not ok or type(s) ~= "table" or isSecret(s) then return {} end
    local list = s.combatSources
    return (type(list) == "table" and not isSecret(list)) and list or {}
end

function Meter.Spells(sid, typ, guid)
    local ok, s = pcall(C_DamageMeter.GetCombatSessionSourceFromID, sid, typ, guid)
    if not ok or type(s) ~= "table" or isSecret(s) then return {} end
    local list = s.combatSpells
    return (type(list) == "table" and not isSecret(list)) and list or {}
end

local function BuildRaidCDs(r, sid)
    local byKey, out = {}, {}
    for _, l in ipairs(ParseNote(r.shared, r.encID, r.difficulty)) do
        local group = EP.GetRaidCDSpellGroup and EP.GetRaidCDSpellGroup(l.spell)
        if group and group ~= "other" and Absolute(r, l.phase, l.rel) then
            for _, w in ipairs(TagWords(l.tag)) do
                local who = Short(w)
                if who and not tonumber(w) and who ~= "everyone" then
                    local key = who .. "|" .. l.spell
                    local e = byKey[key]
                    if not e then
                        e = { name = w, who = who, spell = l.spell, planned = 0 }
                        byKey[key] = e
                        out[#out + 1] = e
                    end
                    e.planned = e.planned + 1
                end
            end
        end
    end

    if sid then
        local T = Enum.DamageMeterType
        local types = { T.HealingDone, T.Absorbs }
        local sources = {}
        for _, typ in ipairs(types) do
            for _, src in ipairs(Meter.Sources(sid, typ)) do
                local who = type(src) == "table" and Short(src.name)
                if who and Readable(src.sourceGUID) and not sources[who] then
                    sources[who] = { guid = src.sourceGUID,
                                     class = Readable(src.classFilename) and src.classFilename or nil }
                end
            end
        end
        local spellCache = {}
        for _, e in ipairs(out) do
            local src = sources[e.who]
            if src then e.class = src.class end
            if MEASURABLE[e.spell] then
                local amount, cdName = 0, SpellName(e.spell)
                if src then
                    for _, typ in ipairs(types) do
                        local ck = src.guid .. "|" .. typ
                        spellCache[ck] = spellCache[ck] or Meter.Spells(sid, typ, src.guid)
                        for _, sp in ipairs(spellCache[ck]) do
                            if type(sp) == "table" and Readable(sp.spellID) and Readable(sp.totalAmount)
                                and (sp.spellID == e.spell or NamesMatch(SpellName(sp.spellID), cdName)) then
                                amount = amount + (tonumber(sp.totalAmount) or 0)
                            end
                        end
                    end
                end
                e.used = amount > 0
                e.amount = amount
            end
        end
    end
    table.sort(out, function(a, b)
        if a.who ~= b.who then return a.who < b.who end
        return (SpellName(a.spell) or "") < (SpellName(b.spell) or "")
    end)
    return out
end

local function BuildAvoidable(sid)
    local T = Enum and Enum.DamageMeterType
    if not (sid and T and T.AvoidableDamageTaken) then return nil end
    local list = {}
    for _, src in ipairs(Meter.Sources(sid, T.AvoidableDamageTaken)) do
        if type(src) == "table" and Readable(src.name) and Readable(src.totalAmount)
            and (tonumber(src.totalAmount) or 0) > 0 then
            list[#list + 1] = {
                name = src.name, total = tonumber(src.totalAmount),
                class = Readable(src.classFilename) and src.classFilename or nil,
                guid = Readable(src.sourceGUID) and src.sourceGUID or nil,
            }
        end
    end
    table.sort(list, function(a, b) return a.total > b.total end)
    local out = {}
    for i = 1, math.min(#list, AVOIDABLE_TOP) do
        local p = list[i]
        p.spells = {}
        if p.guid then
            for _, sp in ipairs(Meter.Spells(sid, T.AvoidableDamageTaken, p.guid)) do
                if type(sp) == "table" and Readable(sp.spellID) and Readable(sp.totalAmount) then
                    p.spells[#p.spells + 1] = { spell = sp.spellID, amount = tonumber(sp.totalAmount) or 0 }
                end
            end
            table.sort(p.spells, function(a, b) return a.amount > b.amount end)
            while #p.spells > 3 do table.remove(p.spells) end
        end
        p.guid = nil
        out[#out + 1] = p
    end
    return out
end

-- Moments dangereux du plan, a l'heure de CE pull (les moments sont mesures
-- sur les logs : on les recale phase par phase). Mode « Standard logs » :
-- ceux du plan standard (kills classes a partir du 500e rang).
local function PullMoments(r)
    local planKey = EP.GetLogMode and EP.GetLogMode() == "standard"
        and (r.difficulty .. "Standard") or nil
    local moments = EP.GetDangerMoments and EP.GetDangerMoments(r.encID, r.difficulty, planKey)
    if not moments then return {} end
    local bounds = EP.PhaseBoundaries and EP.PhaseBoundaries(r.encID, r.difficulty)
    local out = {}
    for _, m in ipairs(moments) do
        local ph, rel = EP.SplitPhase(m.from, bounds)
        local from = Absolute(r, ph, rel)
        if from then
            out[#out + 1] = { from = from, to = from + (m.to - m.from), need = m.need,
                              level = m.level, bossSpell = m.bossSpell }
        end
    end
    return out
end

local function BuildDeaths(r)
    local moments = PullMoments(r)
    -- CD heal/raid prevus dans la note partagee, a l'heure de ce pull.
    local cover = {}
    for _, l in ipairs(ParseNote(r.shared, r.encID, r.difficulty)) do
        local t = EP.IsRaidCDCoverSpell and EP.IsRaidCDCoverSpell(l.spell)
            and Absolute(r, l.phase, l.rel)
        if t then cover[#cover + 1] = t end
    end
    local out = {}
    for _, d in ipairs(r.deaths) do
        local e = { t = d.t, name = d.name, class = d.class }
        for _, m in ipairs(moments) do
            if d.t >= m.from - DEATH_BEFORE and d.t <= m.to + DEATH_AFTER then
                local n = 0
                for _, t in ipairs(cover) do
                    if t >= m.from - COVER_LEAD and t <= m.to then n = n + 1 end
                end
                e.moment = { from = m.from, to = m.to, need = m.need,
                             bossSpell = m.bossSpell, cover = n }
                break
            end
        end
        out[#out + 1] = e
    end
    return out
end

local function BuildReview(r)
    local sid = Meter.Session(r)
    local mine, hasMine = BuildMine(r)
    return {
        encID = r.encID,
        difficulty = r.difficulty,
        success = r.success,
        duration = r.duration,
        at = time(),
        nsrtPhases = r.phases[1] ~= nil,
        hasShared = r.shared ~= nil and ParseNote(r.shared, r.encID, r.difficulty)[1] ~= nil,
        hasMine = hasMine,
        meter = sid ~= nil,
        deaths = BuildDeaths(r),
        mine = mine,
        raidCDs = BuildRaidCDs(r, sid),
        avoidable = BuildAvoidable(sid),
    }
end

local function Finish()
    local r = pending
    pending = nil
    if not r then return end
    local ok, review = pcall(BuildReview, r)
    if not ok then
        print("|cFF33CCFFAutoReminders|r: |cFFFFB347" .. L["The pull review failed:"] .. " "
            .. tostring(review) .. "|r")
        return
    end
    local db = DB()
    db.reviews = db.reviews or {}
    table.insert(db.reviews, 1, review)
    while #db.reviews > MAX_REVIEWS do table.remove(db.reviews) end
    if EP.IsReviewAutoOpen() and EP.ShowReview then
        EP.ShowReview(1)
    else
        print("|cFF33CCFFAutoReminders|r: " .. L["Pull review ready: type /ar review to open it."])
    end
end

local function OnEncounterEnd(encID, success)
    if not rec or encID ~= rec.encID then return end
    rec.duration = Now()
    rec.success = success == 1
    rec.dead = nil
    pending = rec
    rec = nil
    -- Le compteur ne se lit qu'hors combat : on attend d'en sortir.
    if not InCombatLockdown() then C_Timer.After(1, Finish) end
end

local f = CreateFrame("Frame")
f:RegisterEvent("ENCOUNTER_START")
f:RegisterEvent("ENCOUNTER_END")
f:RegisterEvent("UNIT_SPELLCAST_SUCCEEDED")
f:RegisterEvent("UNIT_HEALTH")
f:RegisterEvent("PLAYER_REGEN_ENABLED")
f:SetScript("OnEvent", function(_, event, a1, a2, a3, a4, a5)
    if event == "UNIT_HEALTH" then
        OnHealth(a1)
    elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
        OnOwnCast(a1, a3)
    elseif event == "ENCOUNTER_START" then
        OnEncounterStart(a1, a2, a3)
    elseif event == "ENCOUNTER_END" then
        OnEncounterEnd(a1, a5)
    elseif event == "PLAYER_REGEN_ENABLED" and pending then
        C_Timer.After(1, Finish)
    end
end)

-- Phases reelles du pull, annoncees par NSRT (meme branchement que
-- NSRT_REMINDER_CHANGED dans Integration.lua). CallbackHandler ne garde
-- qu'un rappel par (cible, evenement) : cible a part pour ne rien ecraser.
local phaseTarget = {}
local function TryRegisterPhase()
    local api = _G["NSAPI"]
    if api and api.RegisterCallback then
        return (pcall(api.RegisterCallback, phaseTarget, "NSRT_PHASE", OnPhase))
    end
    return false
end
if not TryRegisterPhase() then C_Timer.After(3, TryRegisterPhase) end
