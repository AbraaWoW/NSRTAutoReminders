local ADDON_NAME, EP = ...

--[[----------------------------------------------------------------------
  NSRT AutoReminders — Personal CD : reperes par role

  Au-dessus des pistes d'un plan Personal CD, une ou deux cartes de
  courbe, choisies selon le ROLE de la spe affichee :

    healer       : degats subis par le raid (Data/RaidCD), et ses moments
                   dangereux, couverts par les CD de soin/raid du plan ;
    tank         : degats subis par le tank des top logs (Data/PersonalCD),
                   et ses gros coups, couverts par les CD DEFENSIFS ;
    DPS          : degats infliges par le joueur des top logs
                   (Data/PersonalCD), et ses fenetres de burst, couvertes par
                   les CD OFFENSIFS ;
    Augmentation : les deux — moments dangereux du raid (Zephyr...) ET
                   fenetres de burst (Breath of Eons, Ebon Might...).

  Un DPS ou un tank dont la courbe n'est pas encore generee (premier run du
  build sur la VM) garde la carte des degats du raid, sans moments : le
  comportement d'avant.

  Les moments sont ceux de EP.GetCurveMoments (Core/RaidCD.lua) : seuil
  relatif a la courbe, longs pics decoupes. Pas de moments « reguliers »
  sur une courbe plate de spe : rien a montrer, on n'en invente pas.

  Raid CD n'est pas touche : meme carte, memes moments qu'avant.
------------------------------------------------------------------------]]

-- Roles par specID Blizzard. Tout ce qui n'est ni healer, ni tank, ni
-- Augmentation est DPS.
local HEALERS = { [65] = true, [105] = true, [256] = true, [257] = true,
                  [264] = true, [270] = true, [1468] = true }
local TANKS = { [66] = true, [73] = true, [104] = true, [250] = true,
                [268] = true, [581] = true }
local AUGMENTATION = 1473

function EP.GetSpecRole(specID)
    if HEALERS[specID] then return "healer" end
    if TANKS[specID] then return "tank" end
    if specID == AUGMENTATION then return "aug" end
    return "dps"
end

--[[ Nature des sorts -------------------------------------------------------
  off  : CD offensif (burst DPS, Bloodlust compris) ;
  def  : defensif personnel, ou CD actif de tank ;
  heal : gros CD de soin d'un healer ;
  raid : CD de groupe qui reduit ou soigne les degats de tout le raid.
  Releve sur les sorts reellement presents dans Data/WowTimeline (saison 2).
  Un sort absent de la table est demande a LibOpenRaid (fournie par
  Details!) s'il est la ; sinon il ne compte pour rien (rotation,
  utilitaire, controle...).
------------------------------------------------------------------------]]

local KIND = {}
local function Mark(kind, ids)
    for _, id in ipairs(ids) do KIND[id] = kind end
end

Mark("off", {
    -- Mage
    365350, 321507, 190319, 12472, 84714, 205021, 80353,
    -- Paladin
    31884, 231895, 343527, 343721, 255937, 375576,
    -- Guerrier
    107574, 1719, 167105, 262161, 227847, 446035, 228920, 385059, 376079, 436358,
    -- Chevalier de la mort
    47568, 51271, 279302, 152279, 42650, 275699, 63560, 207289, 49206, 383269, 439843,
    -- Chasseur
    19574, 359844, 288613, 360952, 260243, 272678, 203415,
    -- Voleur
    360194, 385627, 13750, 51690, 121471, 185313, 381989,
    -- Pretre
    10060, 228260, 391109, 263165, 34433, 123040,
    -- Chaman
    114050, 114051, 191634, 192249, 198067, 51533, 384352, 2825, 32182,
    -- Demoniste
    265187, 1122, 205180, 442726, 111898,
    -- Moine
    123904, 137639, 392983, 443028, 322109, 132578,
    -- Druide
    194223, 102560, 383410, 391528, 202770, 205636, 106951, 102543, 274837,
    -- Chasseur de demons
    191427, 200166, 258860, 370965, 390163,
    -- Evocateur
    375087, 357210, 433874, 403631, 395152, 404977, 370553, 390386,
    -- Raciaux
    26297, 20572, 33697, 33702, 274738, 255647, 265221,
})

Mark("def", {
    6262, 452930,                                       -- pierres de soins
    45438, 414658, 110959, 55342, 342245, 235450, 235313, 11426,  -- Mage
    642, 498, 403876, 184662, 633, 31850, 86659, 212641, 389539, 432459, 205191, -- Paladin
    118038, 184364, 871, 12975, 23920, 1160,            -- Guerrier
    48792, 48707, 49039, 48743, 55233, 49028, 194679, 219809, 327574, -- DK
    186265, 109304, 264735, 388035, 5384,               -- Chasseur
    31224, 5277, 185311, 1966, 1856,                    -- Voleur
    47585, 19236, 586,                                  -- Pretre
    108271, 30884,                                      -- Chaman
    104773, 108416,                                     -- Demoniste
    122470, 115203, 122278, 122783, 115176, 115399, 322507, 325153, -- Moine
    22812, 61336, 108238, 22842, 102558, 50334, 200851, 155835, 204066, -- Druide
    198589, 196555, 187827, 204021, 203720, 263648, 212084, -- Chasseur de demons
    363916, 374348,                                     -- Evocateur
    59542, 59543, 59544, 59545, 59547, 59548, 28880, 121093, 416250, 20594, -- raciaux
})

Mark("heal", {
    31821, 216331, 200025,                              -- Paladin Sacre
    421453, 472433, 47536,                              -- Discipline
    64843, 200183, 265202, 372835,                      -- Pretre Sacre
    740, 33891, 197721,                                 -- Druide Restauration
    108280, 114052, 16191, 207399,                      -- Chaman Restauration
    115310, 388615, 322118, 325197,                     -- Tisse-brume
    363534, 359816, 370537,                             -- Preservation
})

Mark("raid", {
    97462, 51052, 196718, 15286, 374227, 62618, 98008, 108281,
})

-- LibOpenRaid : LIB_OPEN_RAID_COOLDOWNS_INFO[spellID].type. Format NON
-- VERIFIE en jeu : 1 offensif, 2 defensif perso, 3 defensif cible, 4
-- defensif de raid. Tout autre type (ou une table absente) : rien.
local OPENRAID_KIND = { [1] = "off", [2] = "def", [4] = "raid" }

function EP.GetSpellKind(spellID)
    spellID = tonumber(spellID)
    if not spellID then return nil end
    local kind = KIND[spellID]
    if kind then return kind end
    local info = type(LIB_OPEN_RAID_COOLDOWNS_INFO) == "table"
        and LIB_OPEN_RAID_COOLDOWNS_INFO[spellID]
    return type(info) == "table" and OPENRAID_KIND[tonumber(info.type)] or nil
end

local function IsOff(id) return EP.GetSpellKind(id) == "off" end
local function IsDef(id) return EP.GetSpellKind(id) == "def" end
local function IsRaid(id) return EP.GetSpellKind(id) == "raid" end
-- Healer : ses gros CD de soin, ceux de groupe, et ses CD « offensifs »
-- (Avenging Wrath, Convoke, Ascendance...) qui chez lui soignent.
local function IsHealerCover(id)
    local kind = EP.GetSpellKind(id)
    return kind == "heal" or kind == "raid" or kind == "off"
end

--[[ Courbes par spe ---------------------------------------------------------
  Ecrites par le build dans Data/PersonalCD/<boss>.lua :
      EP.PersonalCurves[encID]["Mythic"][specID] =
          { kind = "done" | "taken", step = 5, curve = "0123...", logs = 3 }
  done  : degats infliges par le joueur du top log (DPS, Augmentation) ;
  taken : degats subis par le tank du top log.
------------------------------------------------------------------------]]

local profileCache = {}

-- `difficulty` : "Mythic", "Heroic", ou un bloc standard ("MythicStandard",
-- courbe des logs standard). Un bloc standard absent reprend la courbe des
-- top logs de la meme difficulte.
function EP.GetPersonalProfile(encID, difficulty, specID)
    local byDiff = EP.PersonalCurves and EP.PersonalCurves[encID]
    local entry = byDiff and byDiff[difficulty] and byDiff[difficulty][specID]
    if type(entry) ~= "table" or type(entry.curve) ~= "string" or entry.curve == "" then
        local base = type(difficulty) == "string" and difficulty:match("^(%a-)Standard$")
        if base and base ~= "" then return EP.GetPersonalProfile(encID, base, specID) end
        return nil
    end
    local key = encID .. "|" .. difficulty .. "|" .. specID
    local profile = profileCache[key]
    if not profile then
        profile = { step = tonumber(entry.step) or 5, values = {},
                    kind = entry.kind == "taken" and "taken" or "done" }
        for digit in entry.curve:gmatch("%d") do
            profile.values[#profile.values + 1] = tonumber(digit)
        end
        profileCache[key] = profile
    end
    return profile
end

--[[ Cartes a afficher -------------------------------------------------------
  Liste de { kind, profile, moments, isCover } pour la frise :
    kind    : "raid" (degats du raid, CD de raid), "heal" (degats du raid,
              CD d'un healer), "done" (burst), "taken" (gros coups du tank) ;
    moments : nil = carte sans moments (comportement d'avant) ;
    isCover : function(spellID) -> vrai si ce CD couvre un moment.
  `personalSpec` : specID du plan Personal CD affiche, nil pour toute autre
  source (qui garde la carte des degats du raid, sans moments).
------------------------------------------------------------------------]]

-- `standard` : plan tire des logs standard (rangs 500 et suivants) ; les
-- courbes viennent alors des blocs "MythicStandard" / "HeroicStandard",
-- avec repli sur celles des top logs quand le build ne les a pas encore.
function EP.GetTimelineBands(encID, difficulty, raidCD, personalSpec, standard)
    local bands = {}
    if not (encID and difficulty) then return bands end
    local key = standard and (difficulty .. "Standard") or difficulty
    local planKey = standard and key or nil
    local raid = EP.GetDamageProfile and EP.GetDamageProfile(encID, key)
    if raidCD then
        if raid then
            bands[1] = { kind = "raid", profile = raid,
                         moments = EP.GetDangerMoments(encID, difficulty, planKey) }
        end
        return bands
    end
    if not personalSpec then
        if raid then bands[1] = { kind = "raid", profile = raid } end
        return bands
    end

    local role = EP.GetSpecRole(personalSpec)
    local own = EP.GetPersonalProfile(encID, key, personalSpec)
    local function OwnBand(isCover)
        return { kind = own.kind, profile = own, isCover = isCover,
                 moments = EP.GetCurveMoments(
                     "spec|" .. encID .. "|" .. key .. "|" .. personalSpec,
                     own, encID, difficulty, false) }
    end

    if role == "healer" then
        if raid then
            bands[1] = { kind = "heal", profile = raid, isCover = IsHealerCover,
                         moments = EP.GetDangerMoments(encID, difficulty, planKey) }
        end
    elseif role == "aug" then
        if raid then
            bands[#bands + 1] = { kind = "raid", profile = raid, isCover = IsRaid,
                                  moments = EP.GetDangerMoments(encID, difficulty, planKey) }
        end
        if own then bands[#bands + 1] = OwnBand(IsOff) end
    elseif own then
        bands[1] = OwnBand(role == "tank" and IsDef or IsOff)
    elseif raid then
        -- Courbe de la spe pas encore generee : la carte d'avant.
        bands[1] = { kind = "raid", profile = raid }
    end
    return bands
end
