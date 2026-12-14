local ADDON_NAME, EP = ...
local L = setmetatable({}, { __index = function(_, k) return (EP.L or {})[k] or k end })

--[[----------------------------------------------------------------------
  NSRT AutoReminders — Notes importees par le joueur

  Remplace l'ancienne source de notes completes integree a l'addon
  (14.0.0) : le joueur colle ici une note NSRT qu'il a lui-meme. Rien n'est
  telecharge, rien n'est livre avec l'addon : la note vit uniquement dans
  les SavedVariables du joueur qui l'a collee.

  Le texte attendu est une note NSRT standard, celle que NSRT lui-meme
  accepte dans Shared Notes -> Import :
      EncounterID:3513;Difficulty:Mythic;Name:Kith'ix
      time:31;ph:1;tag:Abraa;spellid:31821;
      time:12;ph:2;tag:257;spellid:64843;
  N'importe quelle note NSRT convient, quelle que soit son origine.
------------------------------------------------------------------------]]

local SOURCE_ID = "imported"

local function Say(msg) print("|cFF33CCFFAutoReminders|r: " .. msg) end
local function Warn(msg) print("|cFF33CCFFAutoReminders|r: |cFFFFB347" .. msg .. "|r") end

local function Store()
    NSRTAutoRemindersDB = NSRTAutoRemindersDB or {}
    NSRTAutoRemindersDB.importedNotes = NSRTAutoRemindersDB.importedNotes or {}
    return NSRTAutoRemindersDB.importedNotes
end

--[[ Source ----------------------------------------------------------------
  FullNotes / EncounterNames / Raid sont reconstruits depuis les
  SavedVariables (EP.RebuildImportedSource) : au chargement du fichier, les
  SavedVariables n'existent pas encore.

  Pas de GeneratedAt : EP.GetRaid donne alors la priorite au decoupage en
  raids des sources generees. Le raid « Notes importees » ne recoit que les
  boss qu'aucune autre source ne connait, et disparait s'il est vide.
------------------------------------------------------------------------]]

local def = {
    id = SOURCE_ID,
    color = { 0.35, 0.80, 0.65 },
    Raid = {},
    EncounterNames = {},
    Plans = {},
    FullNotes = {},
    fullRaid = true,
}
-- Libelle traduit a chaque lecture, pour suivre un changement de langue.
setmetatable(def, { __index = function(_, k)
    if k == "label" then return L["Imported notes"] end
end })
EP.RegisterSource(def)

function EP.RebuildImportedSource()
    local store = Store()
    if wipe then
        wipe(def.FullNotes); wipe(def.EncounterNames)
    else
        def.FullNotes, def.EncounterNames = {}, {}
    end
    local encounters = {}
    for encID, notes in pairs(store) do
        encID = tonumber(encID)
        if encID and type(notes) == "table" and #notes > 0 then
            def.FullNotes[encID] = notes
            def.EncounterNames[encID] = notes[1].bossName
            table.insert(encounters, encID)
        end
    end
    table.sort(encounters)
    def.Raid = {}
    if #encounters > 0 then
        def.Raid[1] = {
            name = L["Imported notes"],
            season = EP.GetCurrentSeason and EP.GetCurrentSeason() or 0,
            current = true,
            encounters = encounters,
        }
    end
    if EP.InvalidateCache then EP.InvalidateCache() end
end

--[[ Lecture du texte ---------------------------------------------------]]

-- Nom anglais « <Spe> <Classe> » de chaque specialisation : c'est la forme
-- des emplacements non nommes d'un plan (« Holy Priest #1 »). Les noms
-- localises du client sont ajoutes a la volee (voir SpecLookup).
local SPEC_NAMES = {
    [71] = "Arms Warrior", [72] = "Fury Warrior", [73] = "Protection Warrior",
    [65] = "Holy Paladin", [66] = "Protection Paladin", [70] = "Retribution Paladin",
    [253] = "Beast Mastery Hunter", [254] = "Marksmanship Hunter", [255] = "Survival Hunter",
    [259] = "Assassination Rogue", [260] = "Outlaw Rogue", [261] = "Subtlety Rogue",
    [256] = "Discipline Priest", [257] = "Holy Priest", [258] = "Shadow Priest",
    [250] = "Blood Death Knight", [251] = "Frost Death Knight", [252] = "Unholy Death Knight",
    [262] = "Elemental Shaman", [263] = "Enhancement Shaman", [264] = "Restoration Shaman",
    [62] = "Arcane Mage", [63] = "Fire Mage", [64] = "Frost Mage",
    [265] = "Affliction Warlock", [266] = "Demonology Warlock", [267] = "Destruction Warlock",
    [268] = "Brewmaster Monk", [269] = "Windwalker Monk", [270] = "Mistweaver Monk",
    [102] = "Balance Druid", [103] = "Feral Druid", [104] = "Guardian Druid",
    [105] = "Restoration Druid",
    [577] = "Havoc Demon Hunter", [581] = "Vengeance Demon Hunter",
    [1480] = "Devourer Demon Hunter",
    [1467] = "Devastation Evoker", [1468] = "Preservation Evoker",
    [1473] = "Augmentation Evoker",
}

local function Normalize(s)
    return (s or ""):lower():gsub("[%s%p%d]", "")
end

local specLookup
local function SpecLookup()
    if specLookup then return specLookup end
    specLookup = {}
    for specID, english in pairs(SPEC_NAMES) do
        specLookup[Normalize(english)] = specID
        if GetSpecializationInfoByID then
            local _, specName, _, _, _, classFile = GetSpecializationInfoByID(specID)
            local className = classFile and LOCALIZED_CLASS_NAMES_MALE
                and LOCALIZED_CLASS_NAMES_MALE[classFile]
            if specName and className then
                specLookup[Normalize(specName .. className)] = specID
                specLookup[Normalize(className .. specName)] = specID
            end
        end
    end
    return specLookup
end

-- Une cible de ligne NSRT -> (specID, nomParDefaut).
--   « 257 »             -> 257, « 257 »  (toute la spe, comme l'auteur l'a voulu)
--   « Holy Priest #1 »  -> 257, nil      (emplacement a nommer par le RL)
--   « Abraa », « everyone », « healer » -> 0, la cible telle quelle
local function ResolveTag(tag)
    local n = tonumber(tag)
    if n and SPEC_NAMES[n] then return n, tag end
    local base = tag:gsub("%s*#%s*%d+%s*%-?%s*$", "")
    local spec = SpecLookup()[Normalize(base)]
    if spec and Normalize(base) ~= "" then return spec, nil end
    return 0, tag
end

local function Trim(s) return (s:gsub("^%s+", ""):gsub("%s+$", "")) end

local function CanonicalDifficulty(d)
    d = (d or ""):lower()
    if d:find("heroic") or d == "hc" or d == "h" then return "Heroic" end
    return "Mythic"
end

-- Renvoie la note prete a stocker, ou nil + message d'erreur.
-- `fallbackEnc` / `fallbackDiff` : boss et difficulte a utiliser quand le
-- texte n'a pas de ligne d'en-tete EncounterID.
function EP.ParseNSRTNote(text, fallbackEnc, fallbackDiff)
    if type(text) ~= "string" or not text:find("%S") then
        return nil, L["Paste a note first."]
    end
    text = text:gsub("\r\n", "\n"):gsub("\r", "\n") .. "\n"

    local encID, difficulty, bossName
    local actors, order = {}, {}       -- cible -> { casts }, ordre d'apparition
    local skipped, count = 0, 0
    for raw in text:gmatch("([^\n]*)\n") do
        local line = Trim(raw)
        if line ~= "" then
            local e = line:match("EncounterID:%s*(%d+)")
            if e then
                encID = tonumber(e)
                difficulty = line:match("Difficulty:%s*([%a]+)") or difficulty
                bossName = line:match("Name:%s*([^;]+)") or bossName
            else
                local t = tonumber(line:match("time:%s*(%-?%d+%.?%d*)"))
                local sid = tonumber(line:match("spellid:%s*(%d+)"))
                if t and sid and sid > 0 then
                    local ph = tonumber(line:match("ph:%s*(%d*%.?%d+)")) or 1
                    local tag = Trim(line:match("tag:([^;]+)") or "everyone")
                    if tag == "" then tag = "everyone" end
                    local bossSpell = tonumber(line:match("bossSpell:%s*(%d+)"))
                    if not actors[tag] then
                        actors[tag] = {}
                        table.insert(order, tag)
                    end
                    table.insert(actors[tag], { ph = ph, rel = t, spellid = sid, bossSpell = bossSpell })
                    count = count + 1
                elseif t then
                    -- Ligne de texte (text:, TTS...) : pas de sort a afficher.
                    skipped = skipped + 1
                end
            end
        end
    end

    encID = encID or tonumber(fallbackEnc)
    if not encID then
        return nil, L["No EncounterID line found and no boss selected: select a boss in the main window first."]
    end
    if count == 0 then
        return nil, L["No spell reminder found in this text (lines with time: and spellid:)."]
    end
    difficulty = CanonicalDifficulty(difficulty or fallbackDiff)
    bossName = bossName and Trim(bossName) or EP.GetEncounterName(encID)

    -- Bornes de phase de reference, figees dans la note : l'affichage
    -- (temps absolus) ne bouge plus si une mise a jour change la table.
    -- La note partagee, elle, reprend les phases d'origine tant qu'un rappel
    -- n'est pas deplace (voir BuildFullNoteString).
    local bounds = EP.PhaseBoundaries(encID, difficulty, nil)
    local phaseStarts
    if bounds then
        phaseStarts = {}
        for _, b in ipairs(bounds) do phaseStarts[b.phase] = b.start end
    end

    local note = {
        encID = encID,
        bossName = bossName,
        difficulty = difficulty,
        author = UnitName("player") or "?",
        importedAt = date("%Y-%m-%d %H:%M"),
        phaseStarts = phaseStarts,
        specs = {},
        actorNames = {},
        composition = {},
        skippedLines = skipped,
    }
    local duration = 0
    for _, tag in ipairs(order) do
        local specID, defaultName = ResolveTag(tag)
        note.specs[specID] = note.specs[specID] or {}
        local casts = {}
        for _, c in ipairs(actors[tag]) do
            local abs = EP.JoinPhase(c.ph, c.rel, bounds)
            if abs > duration then duration = abs end
            table.insert(casts, { time = abs, ph = c.ph, rel = c.rel,
                                  spellid = c.spellid, bossSpell = c.bossSpell })
        end
        table.sort(casts, function(a, b) return a.time < b.time end)
        table.insert(note.specs[specID], casts)
        if defaultName then
            note.actorNames[specID .. "#" .. #note.specs[specID]] = defaultName
        end
        if specID ~= 0 then table.insert(note.composition, specID) end
    end
    table.sort(note.composition)
    note.duration = math.floor(duration + 0.5)
    return note, nil, count
end

--[[ Stockage -------------------------------------------------------------]]

local function UniqueName(encID, wanted)
    local existing = {}
    for _, n in ipairs(Store()[encID] or {}) do existing[n.name] = true end
    if not existing[wanted] then return wanted end
    local i = 2
    while existing[("%s (%d)"):format(wanted, i)] do i = i + 1 end
    return ("%s (%d)"):format(wanted, i)
end

-- Renvoie encID, index de la note dans la liste du boss ; ou nil, erreur.
function EP.ImportNSRTNote(text, name, fallbackEnc, fallbackDiff)
    if InCombatLockdown() then return nil, L["Not available during combat."] end
    local note, err, count = EP.ParseNSRTNote(text, fallbackEnc, fallbackDiff)
    if not note then return nil, err end
    -- L'en-tete a pu fournir un autre boss que celui selectionne.
    local encID = note.encID
    name = name and Trim(name) or ""
    if name == "" then
        name = ("%s — %s"):format(note.bossName, note.importedAt)
    end
    note.name = UniqueName(encID, name)
    local store = Store()
    store[encID] = store[encID] or {}
    table.insert(store[encID], note)
    EP.RebuildImportedSource()
    local msg = (L["\"%s\" imported: %d reminder(s)."]):format(note.name, count)
    if note.skippedLines > 0 then
        msg = msg .. " " .. (L["%d text-only line(s) ignored."]):format(note.skippedLines)
    end
    Say(msg)
    return encID, #store[encID]
end

function EP.IsImportedEntry(entry)
    return entry and entry.sourceId == SOURCE_ID
end

function EP.DeleteImportedNote(encID, note)
    local list = Store()[encID]
    if not list then return false end
    for i, n in ipairs(list) do
        if n == note then
            table.remove(list, i)
            if #list == 0 then Store()[encID] = nil end
            EP.RebuildImportedSource()
            Say((L["\"%s\" deleted."]):format(note.name or "?"))
            if EP.RefreshUI then EP.RefreshUI() end
            return true
        end
    end
    return false
end

--[[ Fenetre d'import -----------------------------------------------------]]

local win

local function Backdropify(frame, bg, border)
    if not frame.SetBackdrop then return end
    frame:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8x8",
        edgeFile = "Interface\\Buttons\\WHITE8x8",
        edgeSize = 1,
    })
    frame:SetBackdropColor(unpack(bg))
    frame:SetBackdropBorderColor(unpack(border))
end

local function CreateImportWindow()
    local f = CreateFrame("Frame", "NSRTAutoRemindersImportWindow", UIParent, "BackdropTemplate")
    f:SetSize(620, 520)
    f:SetPoint("CENTER")
    f:SetFrameStrata("DIALOG")
    f:SetToplevel(true)
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    f:SetMovable(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    Backdropify(f, { 0.07, 0.075, 0.09, 0.97 }, { 0.22, 0.24, 0.28, 1 })
    tinsert(UISpecialFrames, "NSRTAutoRemindersImportWindow")

    f.title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    f.title:SetPoint("TOPLEFT", 16, -14)

    f.close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    f.close:SetPoint("TOPRIGHT", -4, -4)

    f.help = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    f.help:SetPoint("TOPLEFT", f.title, "BOTTOMLEFT", 0, -10)
    f.help:SetPoint("RIGHT", -16, 0)
    f.help:SetJustifyH("LEFT")
    f.help:SetSpacing(2)

    f.nameLabel = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    f.nameLabel:SetPoint("TOPLEFT", f.help, "BOTTOMLEFT", 0, -12)
    f.name = CreateFrame("EditBox", nil, f, "InputBoxTemplate")
    f.name:SetHeight(22)
    f.name:SetPoint("LEFT", f.nameLabel, "RIGHT", 12, 0)
    f.name:SetPoint("RIGHT", -16, 0)
    f.name:SetAutoFocus(false)
    f.name:SetMaxLetters(60)
    f.name:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)

    f.target = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    f.target:SetPoint("TOPLEFT", f.nameLabel, "BOTTOMLEFT", 0, -10)
    f.target:SetPoint("RIGHT", -16, 0)
    f.target:SetJustifyH("LEFT")

    -- Zone de collage multiligne.
    f.box = CreateFrame("Frame", nil, f, "BackdropTemplate")
    f.box:SetPoint("TOPLEFT", f.target, "BOTTOMLEFT", 0, -8)
    f.box:SetPoint("BOTTOMRIGHT", -16, 56)
    Backdropify(f.box, { 0.03, 0.035, 0.045, 1 }, { 0.22, 0.24, 0.28, 1 })

    f.scroll = CreateFrame("ScrollFrame", nil, f.box, "UIPanelScrollFrameTemplate")
    f.scroll:SetPoint("TOPLEFT", 8, -8)
    f.scroll:SetPoint("BOTTOMRIGHT", -28, 8)

    f.edit = CreateFrame("EditBox", nil, f.scroll)
    f.edit:SetMultiLine(true)
    f.edit:SetAutoFocus(false)
    f.edit:SetFontObject(ChatFontNormal)
    f.edit:SetWidth(540)
    f.edit:SetMaxLetters(0)
    f.edit:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    if ScrollingEdit_OnTextChanged then
        f.edit:SetScript("OnTextChanged", function(self, ...) ScrollingEdit_OnTextChanged(self, f.scroll) end)
        f.edit:SetScript("OnCursorChanged", ScrollingEdit_OnCursorChanged)
        f.edit:SetScript("OnUpdate", function(self, elapsed) ScrollingEdit_OnUpdate(self, elapsed, f.scroll) end)
    end
    f.scroll:SetScrollChild(f.edit)
    f.box:EnableMouse(true)
    f.box:SetScript("OnMouseDown", function() f.edit:SetFocus() end)
    f.scroll:SetScript("OnSizeChanged", function(self, w) f.edit:SetWidth(math.max(w or 540, 50)) end)

    f.status = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    f.status:SetPoint("BOTTOMLEFT", 16, 22)
    f.status:SetPoint("RIGHT", -250, 0)
    f.status:SetJustifyH("LEFT")

    f.cancel = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    f.cancel:SetSize(110, 26)
    f.cancel:SetPoint("BOTTOMRIGHT", -16, 16)
    f.cancel:SetScript("OnClick", function() f:Hide() end)

    f.import = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    f.import:SetSize(110, 26)
    f.import:SetPoint("RIGHT", f.cancel, "LEFT", -8, 0)
    f.import:SetScript("OnClick", function()
        local encID, index = EP.ImportNSRTNote(f.edit:GetText(), f.name:GetText(),
            f.fallbackEnc, f.fallbackDiff)
        if not encID then
            f.status:SetTextColor(1, 0.7, 0.28)
            f.status:SetText(index or "?")
            return
        end
        f:Hide()
        EP.SelectSource(SOURCE_ID)
        if EP.FocusEncounter then EP.FocusEncounter(encID, index) end
    end)

    function f:Localize()
        self.title:SetText(L["Import a raid note"])
        self.help:SetText(L["Paste an NSRT note below (the same text NSRT accepts in Shared Notes -> Import). The note is stored only on your computer."])
        self.nameLabel:SetText(L["Name (optional):"])
        self.cancel:SetText(L["Cancel"])
        self.import:SetText(L["Import"])
    end
    return f
end

function EP.OpenImportWindow(fallbackEnc, fallbackDiff)
    if InCombatLockdown() then
        Warn(L["Not available during combat."])
        return
    end
    win = win or CreateImportWindow()
    win:Localize()
    win.fallbackEnc, win.fallbackDiff = fallbackEnc, fallbackDiff
    win.target:SetText(fallbackEnc
        and (L["If the text has no EncounterID line, it will be attached to: %s"]):format(
            EP.GetEncounterDisplayName and EP.GetEncounterDisplayName(fallbackEnc)
            or EP.GetEncounterName(fallbackEnc))
        or L["The text must start with its EncounterID line (NSRT export header)."])
    win.status:SetText("")
    win.edit:SetText("")
    win.name:SetText("")
    win:Show()
    win.edit:SetFocus()
end

--[[ News de la 14.0.0 ------------------------------------------------------
  Affichee UNE fois par compte (puis via /ar news) : les notes completes
  integrees ont disparu de l'addon, et le joueur doit savoir pourquoi. Le
  message recu est reproduit tel quel, sans traduction.
------------------------------------------------------------------------]]

local NOTICE_ID = "notes-removal-14.0.0"

local RECEIVED_MESSAGE = [[Hey, Mitch from WoWUtils (Viserio Cooldowns). I've reviewed NSRTAutoReminders and its public repository. The addon bundles plans from our Library, including community-authored plans and our Supporter Templates. WoWUtils has not authorized this collection or redistribution.
Your build script identifies wowutils.com as its source, collects plans through our internal Library endpoints, ranks them using our copy statistics and republishes them through automated addon releases. This is the type of bulk collection and redistribution prohibited by sections 6 and 7 of our terms: https://wowutils.com/terms-of-service
We're happy for players to export, share and use individual raid notes. What's not permitted is systematically collecting and redistributing our Library as a bundled dataset. Your CurseForge listing credits Viserio, but does not identify WoWUtils
Please stop the automated collection and redistribution immediately, and remove the scraped WoWUtils dataset, including the Season 1 archive, from the addon, repository and publicly available releases. Please confirm by Thursday, 17 December, how you're addressing this and when the updated release will be available.
We're not asking you to discontinue the addon or remove independently sourced data. We'd prefer to resolve this directly, but if we can't, we'll pursue the appropriate platform reporting and legal]]

StaticPopupDialogs["NSRTAUTOREMINDERS_REMOVAL_NOTICE"] = {
    text = "%s",
    button1 = OKAY or "OK",
    timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
    OnAccept = function()
        NSRTAutoRemindersDB = NSRTAutoRemindersDB or {}
        NSRTAutoRemindersDB.noticeSeen = NOTICE_ID
    end,
}

function EP.ShowRemovalNotice(force)
    NSRTAutoRemindersDB = NSRTAutoRemindersDB or {}
    if not force and NSRTAutoRemindersDB.noticeSeen == NOTICE_ID then return end
    local text = L["AutoReminders 14.0: the built-in full raid notes have been removed from the addon following this message:"]
        .. "\n\n" .. RECEIVED_MESSAGE
    Warn(L["The built-in full raid notes have been removed. Use \"Import note\" to paste your own notes. Details: /ar news"])
    StaticPopup_Show("NSRTAUTOREMINDERS_REMOVAL_NOTICE", text)
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function()
    EP.RebuildImportedSource()
    C_Timer.After(5, function() EP.ShowRemovalNotice(false) end)
end)
