-- Généré automatiquement par NSRTAutoReminders-build.py — NE PAS ÉDITER.
-- Recharge (cd) et durée d'effet (dur) en secondes, depuis
-- /api/spells de Timeline. Sert aux barres de la timeline.
local _, EP = ...
EP.SpellTable = {
    [498] = { cd = 60, dur = 8 },  -- Divine Protection
    [586] = { cd = 30, dur = 5 },  -- Fade
    [642] = { cd = 300, dur = 8 },  -- Divine Shield
    [740] = { cd = 150, dur = 6 },  -- Tranquility
    [871] = { cd = 120, dur = 8 },  -- Shield Wall
    [1022] = { cd = 300, dur = 10 },  -- Blessing of Protection
    [1122] = { cd = 180, dur = 30 },  -- Summon Infernal
    [1160] = { cd = 45, dur = 8 },  -- Demoralizing Shout
    [1719] = { cd = 60, dur = 10 },  -- Recklessness
    [1856] = { cd = 120 },  -- Vanish
    [1966] = { cd = 15, dur = 6 },  -- Feint
    [2825] = { dur = 40 },  -- Bloodlust
    [5217] = { cd = 30, dur = 6 },  -- Tiger's Fury
    [5277] = { cd = 120, dur = 10 },  -- Evasion
    [5938] = { cd = 25 },  -- Shiv
    [6940] = { cd = 120 },  -- Blessing of Sacrifice
    [10060] = { cd = 120, dur = 20 },  -- Power Infusion
    [11426] = { cd = 25 },  -- Ice Barrier
    [12051] = { cd = 90, dur = 6 },  -- Evocation
    [13750] = { dur = 20 },  -- Adrenaline Rush
    [15286] = { cd = 120, dur = 15 },  -- Vampiric Embrace
    [19236] = { cd = 90, dur = 10 },  -- Desperate Prayer
    [19574] = { cd = 30, dur = 15 },  -- Bestial Wrath
    [20572] = { cd = 120, dur = 15 },  -- Blood Fury
    [22812] = { cd = 60, dur = 8 },  -- Barkskin
    [22842] = { cd = 36, dur = 3 },  -- Frenzied Regeneration
    [23920] = { cd = 10, dur = 5 },  -- Spell Reflection
    [26297] = { cd = 180, dur = 12 },  -- Berserking
    [29166] = { cd = 180, dur = 8 },  -- Innervate
    [31224] = { cd = 60, dur = 5 },  -- Cloak of Shadows
    [31821] = { cd = 180, dur = 8 },  -- Aura Mastery
    [31850] = { cd = 120, dur = 8 },  -- Ardent Defender
    [31884] = { cd = 120, dur = 20 },  -- Avenging Wrath
    [32375] = { cd = 120 },  -- Mass Dispel
    [33206] = { cd = 180, dur = 8 },  -- Pain Suppression
    [33891] = { cd = 120, dur = 30 },  -- Incarnation: Tree of Life
    [42650] = { cd = 240, dur = 30 },  -- Army of the Dead
    [45182] = { cd = 360, dur = 3 },  -- Cheating Death
    [45438] = { cd = 240 },  -- Ice Block
    [46585] = { cd = 120, dur = 60 },  -- Raise Dead
    [47585] = { cd = 120, dur = 6 },  -- Dispersion
    [47788] = { cd = 180 },  -- Guardian Spirit
    [48265] = { cd = 45, dur = 10 },  -- Death's Advance
    [48707] = { cd = 60, dur = 5 },  -- Anti-Magic Shell
    [48792] = { cd = 180, dur = 8 },  -- Icebound Fortitude
    [49028] = { cd = 120, dur = 8 },  -- Dancing Rune Weapon
    [49039] = { cd = 120, dur = 10 },  -- Lichborne
    [51052] = { cd = 120, dur = 10 },  -- Anti-Magic Zone
    [51271] = { cd = 60, dur = 12 },  -- Pillar of Frost
    [51690] = { cd = 120 },  -- Killing Spree
    [55233] = { cd = 90, dur = 10 },  -- Vampiric Blood
    [55342] = { cd = 120, dur = 40 },  -- Mirror Image
    [58984] = { cd = 120 },  -- Shadowmeld
    [61336] = { cd = 180, dur = 6 },  -- Survival Instincts
    [62618] = { cd = 180, dur = 10 },  -- Power Word: Barrier
    [64843] = { cd = 180, dur = 8 },  -- Divine Hymn
    [65116] = { cd = 120, dur = 8 },  -- Stoneform
    [73325] = { cd = 90 },  -- Leap of Faith
    [79206] = { cd = 120, dur = 15 },  -- Spiritwalker's Grace
    [80240] = { cd = 30, dur = 12 },  -- Havoc
    [84714] = { cd = 60 },  -- Frozen Orb
    [87023] = { cd = 300, dur = 6 },  -- Cauterize
    [97462] = { cd = 180, dur = 10 },  -- Rallying Cry
    [98008] = { cd = 180, dur = 6 },  -- Spirit Link Totem
    [102342] = { cd = 90, dur = 12 },  -- Ironbark
    [102558] = { cd = 180, dur = 30 },  -- Incarnation: Guardian of Ursoc
    [104773] = { cd = 300, dur = 8 },  -- Unending Resolve
    [106898] = { cd = 120, dur = 8 },  -- Stampeding Roar
    [106951] = { cd = 120, dur = 15 },  -- Berserk
    [107574] = { cd = 90, dur = 20 },  -- Avatar
    [108271] = { cd = 90, dur = 12 },  -- Astral Shift
    [108280] = { cd = 180, dur = 10 },  -- Healing Tide Totem
    [108416] = { cd = 60 },  -- Dark Pact
    [109304] = { cd = 120 },  -- Exhilaration
    [114050] = { dur = 15 },  -- Ascendance
    [114051] = { cd = 10, dur = 15 },  -- Ascendance
    [114052] = { cd = 180 },  -- Ascendance
    [114165] = { cd = 30 },  -- Holy Prism
    [115176] = { cd = 300, dur = 8 },  -- Zen Meditation
    [115203] = { cd = 180, dur = 15 },  -- Fortifying Brew
    [115310] = { cd = 180 },  -- Revival
    [116680] = { cd = 30 },  -- Thunder Focus Tea
    [116849] = { cd = 120 },  -- Life Cocoon
    [118038] = { cd = 120, dur = 8 },  -- Die by the Sword
    [120517] = { cd = 60 },  -- Halo
    [120644] = { cd = 60 },  -- Halo
    [121471] = { cd = 180, dur = 20 },  -- Shadow Blades
    [122470] = { cd = 90, dur = 10 },  -- Touch of Karma
    [123904] = { cd = 120, dur = 24 },  -- Invoke Xuen, the White Tiger
    [123981] = { cd = 240, dur = 3 },  -- Purgatory
    [132578] = { cd = 180, dur = 25 },  -- Invoke Niuzao the Black Ox
    [153561] = { cd = 45 },  -- Meteor
    [167105] = { cd = 45, dur = 10 },  -- Colossus Smash
    [184364] = { cd = 180, dur = 8 },  -- Enraged Regeneration
    [185311] = { cd = 30, dur = 4 },  -- Crimson Vial
    [185313] = { dur = 8 },  -- Shadow Dance
    [186257] = { cd = 180, dur = 12 },  -- Aspect of the Cheetah
    [186265] = { cd = 120 },  -- Aspect of the Turtle
    [186289] = { cd = 90, dur = 15 },  -- Aspect of the Eagle
    [187827] = { cd = 180, dur = 15 },  -- Metamorphosis
    [190319] = { cd = 60, dur = 10 },  -- Combustion
    [191634] = { cd = 60 },  -- Stormkeeper
    [192077] = { cd = 120, dur = 15 },  -- Windrush Totem
    [194509] = { cd = 20 },  -- Power Word: Radiance
    [196718] = { cd = 180, dur = 8 },  -- Darkness
    [197214] = { cd = 30 },  -- Sundering
    [198013] = { cd = 40, dur = 2 },  -- Eye Beam
    [198589] = { cd = 60, dur = 10 },  -- Blur
    [198793] = { cd = 25 },  -- Vengeful Retreat
    [200025] = { cd = 15, dur = 8 },  -- Beacon of Virtue
    [200166] = { cd = 120, dur = 20 },  -- Metamorphosis
    [200183] = { cd = 120, dur = 20 },  -- Apotheosis
    [202770] = { cd = 60, dur = 8 },  -- Fury of Elune
    [204018] = { cd = 300, dur = 10 },  -- Blessing of Spellwarding
    [204021] = { cd = 60, dur = 10 },  -- Fiery Brand
    [204066] = { cd = 60, dur = 8 },  -- Lunar Beam
    [205021] = { cd = 60, dur = 5 },  -- Ray of Frost
    [205180] = { cd = 120, dur = 8 },  -- Summon Darkglare
    [205636] = { cd = 60, dur = 10 },  -- Force of Nature
    [209261] = { cd = 480, dur = 15 },  -- Last Resort
    [212084] = { cd = 40, dur = 2 },  -- Fel Devastation
    [212431] = { cd = 30, dur = 3 },  -- Explosive Shot
    [212641] = { cd = 300, dur = 8 },  -- Guardian of Ancient Kings
    [216331] = { cd = 60, dur = 12 },  -- Avenging Crusader
    [228260] = { cd = 120, dur = 15 },  -- Voidform
    [235313] = { cd = 25 },  -- Blazing Barrier
    [235450] = { cd = 25 },  -- Prismatic Barrier
    [255937] = { cd = 45, dur = 15 },  -- Wake of Ashes
    [258860] = { cd = 40, dur = 4 },  -- Essence Break
    [260243] = { cd = 45, dur = 6 },  -- Volley
    [260708] = { cd = 30, dur = 15 },  -- Sweeping Strikes
    [263165] = { cd = 30, dur = 3 },  -- Void Torrent
    [264735] = { cd = 180, dur = 8 },  -- Survival of the Fittest
    [265187] = { cd = 60, dur = 15 },  -- Summon Demonic Tyrant
    [273104] = { cd = 120, dur = 8 },  -- Fireblood
    [274837] = { cd = 45, dur = 6 },  -- Feral Frenzy
    [279302] = { cd = 90 },  -- Frostwyrm's Fury
    [280719] = { cd = 25 },  -- Secret Technique
    [288613] = { cd = 120 },  -- Trueshot
    [321507] = { cd = 45, dur = 8 },  -- Touch of the Magi
    [322109] = { cd = 180 },  -- Touch of Death
    [322118] = { cd = 120, dur = 4.5 },  -- Invoke Yu'lon, the Jade Serpent
    [322507] = { cd = 60 },  -- Celestial Brew
    [325153] = { cd = 60, dur = 3 },  -- Exploding Keg
    [325197] = { cd = 120, dur = 25 },  -- Invoke Chi-Ji, the Red Crane
    [342246] = { cd = 60 },  -- Alter Time
    [343527] = { cd = 60, dur = 8 },  -- Execution Sentence
    [355936] = { cd = 30 },  -- Dream Breath
    [357170] = { cd = 60, dur = 8 },  -- Time Dilation
    [359816] = { cd = 120, dur = 15 },  -- Dreamflight
    [360194] = { cd = 120, dur = 16 },  -- Deathmark
    [363534] = { cd = 180 },  -- Rewind
    [363916] = { cd = 150, dur = 12 },  -- Obsidian Scales
    [365350] = { cd = 90, dur = 12 },  -- Arcane Surge
    [368847] = { cd = 20, dur = 12 },  -- Firestorm
    [370537] = { cd = 90, dur = 30 },  -- Stasis
    [370553] = { cd = 120 },  -- Tip the Scales
    [370665] = { cd = 60 },  -- Rescue
    [370960] = { cd = 180, dur = 5 },  -- Emerald Communion
    [370966] = { cd = 90, dur = 6 },  -- The Hunt
    [374227] = { cd = 120, dur = 8 },  -- Zephyr
    [374968] = { cd = 120, dur = 10 },  -- Time Spiral
    [375087] = { cd = 120, dur = 14 },  -- Dragonrage
    [375576] = { cd = 60 },  -- Divine Toll
    [381755] = { cd = 300 },  -- Earth Elemental
    [381989] = { dur = 30 },  -- Keep It Rolling
    [382266] = { cd = 30 },  -- Fire Breath
    [382411] = { cd = 30 },  -- Eternity Surge
    [383410] = { cd = 120, dur = 15 },  -- Celestial Alignment
    [384352] = { cd = 60, dur = 8 },  -- Doom Winds
    [385059] = { cd = 45, dur = 4 },  -- Odyn's Fury
    [385627] = { cd = 60, dur = 14 },  -- Kingsbane
    [385954] = { cd = 45 },  -- Shield Charge
    [388007] = { cd = 45, dur = 30 },  -- Blessing of Summer
    [388010] = { cd = 45, dur = 30 },  -- Blessing of Autumn
    [390163] = { cd = 60, dur = 2 },  -- Sigil of Spite
    [391528] = { cd = 60, dur = 4 },  -- Convoke the Spirits
    [392360] = { dur = 9 },  -- Reforestation
    [392983] = { cd = 40, dur = 6 },  -- Strike of the Windlord
    [403631] = { cd = 120, dur = 12 },  -- Breath of Eons
    [404977] = { cd = 180 },  -- Time Skip
    [406732] = { cd = 120, dur = 10 },  -- Spatial Paradox
    [406789] = { cd = 120, dur = 10 },  -- Spatial Paradox
    [414658] = { cd = 240, dur = 6 },  -- Ice Cold
    [421453] = { cd = 240, dur = 6 },  -- Ultimate Penitence
    [426591] = { cd = 45, dur = 14 },  -- Goremaw's Bite
    [433874] = { cd = 120 },  -- Deep Breath
    [436358] = { cd = 45, dur = 2 },  -- Demolish
    [439843] = { cd = 45, dur = 12 },  -- Reaper's Mark
    [442726] = { cd = 60, dur = 20 },  -- Malevolence
    [443028] = { cd = 90, dur = 4 },  -- Celestial Conduit
    [446035] = { cd = 90, dur = 6 },  -- Bladestorm
    [452930] = { cd = 60, dur = 6 },  -- Demonic Healthstone
    [472433] = { cd = 90 },  -- Evangelism
    [1233272] = { cd = 32, dur = 15 },  -- Lunar Eclipse
    [1233346] = { cd = 32, dur = 15 },  -- Solar Eclipse
    [1233448] = { cd = 45, dur = 15 },  -- Dark Transformation
    [1234768] = { cd = 300 },  -- Silvermoon Health Potion
    [1236616] = { cd = 300, dur = 30 },  -- Light's Potential
    [1236648] = { cd = 300 },  -- Lightfused Mana Potion
    [1236994] = { cd = 300, dur = 30 },  -- Potion of Recklessness
    [1241059] = { cd = 45 },  -- Celestial Infusion
    [1246167] = { cd = 90, dur = 6 },  -- The Hunt
    [1249625] = { cd = 90, dur = 15 },  -- Zenith
    [1249658] = { cd = 90 },  -- Breath of Sindragosa
    [1250646] = { cd = 90, dur = 8 },  -- Takedown
    [1257052] = { cd = 60, dur = 3 },  -- Dark Harvest
    [1258150] = { dur = 2 },  -- Pop!
    [1258673] = { dur = 4 },  -- Swirling Whirlpools
    [1260837] = { dur = 4 },  -- Abyssal Rain
    [1261193] = { cd = 60, dur = 3 },  -- Boomstick
    [1276452] = { cd = 120, dur = 20 },  -- Grimoire: Imp Lord
    [1276467] = { cd = 120, dur = 20 },  -- Grimoire: Fel Ravager
    [1276672] = { cd = 120, dur = 12 },  -- Summon Doomguard
    [1277027] = { dur = 3 },  -- Mutilate
    [1280935] = { dur = 2 },  -- Dripping Fangs
    [1281951] = { dur = 6 },  -- Water Jet
    [1282287] = { cd = 14, dur = 2 },  -- Venomfang
    [1282487] = { dur = 8 },  -- Fangs of the Coiled Altar
    [1282516] = { dur = 5 },  -- Malignant Catalyst
    [1282937] = { dur = 5 },  -- Iceblade Flurry
    [1283489] = { dur = 5 },  -- Guillotine
    [1283832] = { dur = 3 },  -- Axegrinder
    [1284015] = { dur = 45 },  -- Alluring Bubble
    [1284103] = { dur = 6 },  -- Possession Barrage
    [1284251] = { dur = 1.5 },  -- Venom Coagulation
    [1284434] = { dur = 16 },  -- Toxic Droplets
    [1284458] = { dur = 1.5 },  -- Empowering Slam
    [1284483] = { dur = 8 },  -- Blighted Blood
    [1284487] = { dur = 1.5 },  -- Bloodvenom Injection
    [1284588] = { dur = 30 },  -- Vitriolic Stasis
    [1284663] = { dur = 4 },  -- Imbibe
    [1285425] = { dur = 8 },  -- Raging Crosswinds
    [1285643] = { dur = 5 },  -- Dreadmarch
    [1285681] = { dur = 4 },  -- Soulcoil Ignition
    [1286033] = { dur = 25 },  -- Dig In
    [1286441] = { dur = 3 },  -- Spiritcackle
    [1286620] = { dur = 4 },  -- Soul Sever
    [1286860] = { dur = 20 },  -- Rage of the Shackled
    [1286918] = { dur = 15 },  -- Eternal Nightfall
    [1288232] = { dur = 8 },  -- Unstable Miasma
    [1288538] = { dur = 1.5 },  -- Stone Breaker
    [1289192] = { dur = 5 },  -- Caustic Deluge
    [1290516] = { dur = 4 },  -- Ravenous Feast
    [1290809] = { dur = 12 },  -- Coiling Ichor
    [1290956] = { dur = 6 },  -- Stir the Depths
    [1291404] = { dur = 3 },  -- Venomous Emergence
    [1291894] = { cd = 120, dur = 20 },  -- Soulcoiler Ritual Vessel
    [1292248] = { dur = 15 },  -- Soul Transfer
    [1294293] = { cd = 14, dur = 4 },  -- Vile Flood
    [1295124] = { dur = 20 },  -- Ritual of Awakening
    [1295132] = { cd = 300, dur = 30 },  -- Liquid Luster
    [1295854] = { dur = 3.5 },  -- Shredding Shards
    [1296021] = { dur = 9 },  -- Blink Nova
    [1296062] = { dur = 4 },  -- Shell Spin
    [1296301] = { dur = 4 },  -- Mephitic Thrash
    [1296878] = { dur = 8 },  -- Shifting Protovenom
    [1297075] = { cd = 60 },  -- Final Ascension
    [1297761] = { cd = 90, dur = 20 },  -- Voracious Heart of Ula'tek
    [1297908] = { cd = 240, dur = 2 },  -- Font of Venomous Rage
    [1298367] = { dur = 5 },  -- Mother's Wrath
    [1298381] = { dur = 8 },  -- Defilement of the Coiled Altar
    [1299267] = { dur = 3.5 },  -- Grim Guillotine
    [1299526] = { dur = 20 },  -- Venomous Heart
    [1299673] = { dur = 5 },  -- Invoke
    [1299684] = { dur = 3 },  -- Sever
    [1299960] = { dur = 3 },  -- Toxic Deluge
    [1301117] = { dur = 2 },  -- Grasping Fangs
    [1301213] = { dur = 3 },  -- Shadow Molt
    [1301511] = { dur = 6 },  -- Voidswarm
    [1302950] = { dur = 3 },  -- Writhing Gestation
    [1302951] = { dur = 44 },  -- Suffocating Darkness
    [1303230] = { dur = 5 },  -- Blood Torrent
    [1303406] = { dur = 8 },  -- Abyssal Grasp
    [1304012] = { dur = 4 },  -- Call of the Serpent
    [1304032] = { dur = 35 },  -- Soulbinding
    [1304045] = { dur = 6 },  -- Unspeakable Horrors
    [1304424] = { dur = 8 },  -- Extinguish
    [1305959] = { dur = 12 },  -- Venomous Surge
    [1306872] = { dur = 18 },  -- Sanguine Storm
    [1307292] = { dur = 3 },  -- Blighted Sever
    [1308356] = { dur = 3 },  -- Rouse the Brood
    [1308927] = { dur = 12 },  -- Spectral Coils
    [1310882] = { dur = 5 },  -- Gloombomb
    [1311807] = { dur = 6 },  -- Caustic Waves
    [1313393] = { dur = 7.5 },  -- Chilling Frost
}
