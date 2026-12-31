local ADDON_NAME, EP = ...

--[[----------------------------------------------------------------------
  NSRT AutoReminders — Registre des sources de données

  Chaque fichier Data_<Source>.lua (ou Data/<Source>/Register.lua pour les
  sources multi-fichiers) s'enregistre ici avec ses propres raids, boss et
  plans. L'ordre d'enregistrement (= l'ordre du .toc) définit l'ordre
  d'affichage dans le sélecteur de source.

  Une seule source est active à la fois : la sélection est exclusive
  (voir EP.SelectSource dans Core.lua).

  Deux modèles de données possibles selon la source :

  1. Spé-filtrée (Timeline) : `Plans` contient une variante par spé du joueur.
     EP.RegisterSource({
         id = "timeline",
         label = "Personal CD",
         GeneratedAt = "2026-07-23",
         CurrentSeason = 1,
         Raid = { { name, season, current, encounters = {...} }, ... },
         EncounterNames = { [encID] = "Nom", ... },
         Plans = { [encID] = { [difficulty] = { [specID] = { variantes } } } },
     })

  2. Note complète (Raid CD, Core/RaidCD.lua) : `fullRaid = true`,
     `FullNotes` contient des notes couvrant tout le raid (toutes les spés
     d'un coup) — pas de filtrage par spé du joueur, elles se partagent
     au groupe entier plutôt que de se charger en note personnelle.
     EP.RegisterSource({
         id = "raidcd",
         label = "Raid CD",
         GeneratedAt = "2026-07-23",
         CurrentSeason = 1,
         Raid = { { name, season, current, encounters = {...} }, ... },
         EncounterNames = { [encID] = "Nom", ... },
         Plans = {},
         FullNotes = { [encID] = { { name, author, difficulty, duration,
                                      specs = { [specID] = { rappels } } }, ... } },
         fullRaid = true,
     })
------------------------------------------------------------------------]]

EP.PlanNamePrefix = "[AR] "

EP.Sources = {}
EP.SourceOrder = {}

local function DecodeReminders(s)
    local out = {}
    for t, ph, id in s:gmatch("([^,;]+),([^,;]+),([^,;]+)") do
        out[#out + 1] = { time = tonumber(t), ph = tonumber(ph), spellid = tonumber(id) }
    end
    return out
end

local LazyVariant = {
    __index = function(variant, key)
        if key ~= "reminders" then return nil end
        local packed = rawget(variant, "r")
        if type(packed) ~= "string" then return nil end
        local list = DecodeReminders(packed)
        rawset(variant, "reminders", list)
        rawset(variant, "r", nil)
        return list
    end,
}

local function AttachLazyReminders(plans)
    for _, byDiff in pairs(plans) do
        for _, bySpec in pairs(byDiff) do
            for _, variants in pairs(bySpec) do
                for _, variant in ipairs(variants) do
                    if type(rawget(variant, "r")) == "string" then
                        setmetatable(variant, LazyVariant)
                    end
                end
            end
        end
    end
end

function EP.ForEachVariantSpell(variant, fn)
    local list = rawget(variant, "reminders")
    if list then
        for _, r in ipairs(list) do
            if r.spellid then fn(r.spellid) end
        end
        return
    end
    local packed = rawget(variant, "r")
    if type(packed) == "string" then
        for id in packed:gmatch("[^,;]+,[^,;]+,([^,;]+)") do
            id = tonumber(id)
            if id then fn(id) end
        end
    end
end

-- Echos d'un sort dans une variante Timeline. Les logs comptent parfois
-- comme des lancers distincts les composantes d'un MEME sort, qui portent
-- un autre identifiant mais le meme nom : les soins de chaque tick d'Hymne
-- divin (64844) a cote du lancer (64843), etc. Resultat : une deuxieme
-- piste « Hymne divin x10 » et dix rappels en jeu pour deux lancers.
--
-- Regle generique (toutes les spes) : parmi les identifiants d'un meme
-- nom, le principal est celui que connait le catalogue (Data/Spells.lua),
-- sinon le moins frequent (un tick revient plus souvent que son lancer).
-- Une occurrence d'un autre identifiant tombant dans la duree d'effet d'un
-- lancer principal (10 s sans duree connue) est un echo. Sans lancer
-- principal autour, seule la premiere d'une salve est gardee.
--
-- On MARQUE les echos (ensemble d'index) au lieu de les retirer de la
-- liste : les modifications du joueur sont rangees par index de ligne
-- (EP.LineKey("toplogs", idx)) et ne doivent pas glisser.
function EP.VariantEchoes(variant)
    local cached = rawget(variant, "_echoes")
    if cached then return cached end
    local echoes = {}
    local GetName = C_Spell and C_Spell.GetSpellName
    if not GetName then return echoes end
    local list = variant.reminders or {}

    local byName, nameOf = {}, {}
    for idx, r in ipairs(list) do
        local id = r.spellid
        local name = id and GetName(id)
        if name then
            local g = byName[name]
            if not g then
                g = { ids = {}, distinct = 0 }
                byName[name] = g
            end
            if not g.ids[id] then
                g.ids[id] = 0
                g.distinct = g.distinct + 1
            end
            g.ids[id] = g.ids[id] + 1
            nameOf[idx] = name
        end
    end

    local spells = EP.SpellTable or {}
    for name, g in pairs(byName) do
        if g.distinct > 1 then
            local primary
            for id, count in pairs(g.ids) do
                if not primary then
                    primary = id
                else
                    local ka, kb = spells[id] and 1 or 0, spells[primary] and 1 or 0
                    local pc = g.ids[primary]
                    if ka > kb or (ka == kb and (count < pc
                        or (count == pc and id < primary))) then
                        primary = id
                    end
                end
            end
            local dur = tonumber(spells[primary] and spells[primary].dur) or 0
            local window = dur > 0 and (dur + 2) or 10

            -- Temps relatifs a la phase : on ne compare qu'a phase egale.
            local anchors, others = {}, {}
            for idx, r in ipairs(list) do
                if nameOf[idx] == name then
                    local ph = r.ph or 1
                    if r.spellid == primary then
                        anchors[ph] = anchors[ph] or {}
                        table.insert(anchors[ph], r.time or 0)
                    else
                        table.insert(others, idx)
                    end
                end
            end
            table.sort(others, function(a, b)
                local ra, rb = list[a], list[b]
                if (ra.ph or 1) ~= (rb.ph or 1) then return (ra.ph or 1) < (rb.ph or 1) end
                if (ra.time or 0) ~= (rb.time or 0) then return (ra.time or 0) < (rb.time or 0) end
                return a < b
            end)
            for _, idx in ipairs(others) do
                local r = list[idx]
                local ph, t = r.ph or 1, r.time or 0
                local near = false
                for _, at in ipairs(anchors[ph] or {}) do
                    if t >= at - 1 and t <= at + window then
                        near = true
                        break
                    end
                end
                if near then
                    echoes[idx] = true
                else
                    anchors[ph] = anchors[ph] or {}
                    table.insert(anchors[ph], t)
                end
            end
        end
    end
    rawset(variant, "_echoes", echoes)
    return echoes
end

-- Nom affiche d'une source, dans la langue choisie. Les fichiers de donnees
-- portent le nom anglais, qui sert de cle de traduction.
function EP.GetSourceLabel(id)
    local def = id and EP.Sources[id]
    local label = def and def.label
    return label and ((EP.L or {})[label] or label) or nil
end

function EP.RegisterSource(def)
    if not (def and def.id) or EP.Sources[def.id] then return end
    def.Raid = def.Raid or {}
    def.EncounterNames = def.EncounterNames or {}
    def.Plans = def.Plans or {}
    AttachLazyReminders(def.Plans)
    def.FullNotes = def.FullNotes or {}
    def.fullRaid = def.fullRaid or false
    EP.Sources[def.id] = def
    table.insert(EP.SourceOrder, def.id)
    -- Les fichiers de données sont chargés avant Core.lua : à ce moment le
    -- cache n'existe pas encore, d'où le test.
    if EP.InvalidateCache then EP.InvalidateCache() end
end
