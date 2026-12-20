# Changelog

## v15.0.7

### Added
- **Pull review**: after each boss pull of the season (Normal, Heroic, Mythic), a window
  sums up the pull in four parts:
  - **Deaths**: who died and when, and the danger moment of the plan they fall on, with
    the number of raid cooldowns planned on it.
  - **Your cooldowns**: each cooldown the NSRT notes give you (shared note and personal
    note), planned at what time and cast at what time, late, early or missed. Phases are
    followed live, so the times stay right when your raid is slower than the top logs.
  - **Raid cooldowns**: for the cooldowns planned for the other players in the shared
    note, whether they were used, read from Blizzard's damage meter after the pull. Only
    cooldowns that heal or absorb can be checked this way (Spirit Link Totem, Healing Tide
    Totem, Divine Hymn, Tranquility, Revival, Rewind, Ultimate Penitence, Life Cocoon).
  - **Avoidable damage**: the players who took the most avoidable damage, and from which
    boss abilities.
  The window opens by itself after each pull (untick the option at the bottom to stop
  it), or with `/ar review`. The arrows show the last 10 pulls.
- **Top logs / Standard logs**: a new menu next to **Personal CD / Raid CD**. Most raids
  don't kill the boss as fast as the top logs, so you can now pick the plans of a standard
  raid: kills ranked from 500th in the Warcraft Logs speed ranking (Heroic and Mythic, via
  WoW Timeline). Your choice is kept between sessions.
  - **Personal CD**: 3 Mythic and 2 Heroic timelines per boss and spec, from the top logs
    (plus the consensus plan) or, in Standard logs, from players of that spec in the kills
    ranked from 500th. Damage curves and burst windows follow the chosen logs.
  - **Raid CD**: one Mythic plan and one Heroic plan. Top logs: built from the 3 fastest
    kills. Standard logs: a median over the kills ranked 500 to 509 (each cooldown at its
    median time, phases at their median start, the plan at the median kill length), with
    its own raid damage curve and danger moments. "Fill with my raid", the danger moments
    window and the pull review follow the chosen plan.

### Changed
- **Raid CD, Heroic**: the top logs plan now uses the fastest kills, like Mythic (it used
  kills of median length). Slower kills now have their own plan in Standard logs.
- **Personal CD**: 3 Mythic and 2 Heroic top logs per spec instead of 5.

### Français

#### Ajouts
- **Bilan du pull** : après chaque pull d'un boss de la saison (Normal, Héroïque,
  Mythique), une fenêtre résume le pull en quatre parties :
  - **Morts** : qui est mort et quand, et le moment dangereux du plan sur lequel la mort
    tombe, avec le nombre de CD de raid prévus dessus.
  - **Vos CD** : chaque CD que les notes NSRT vous donnent (note partagée et note
    perso), prévu à quelle heure et lancé à quelle heure, en retard, en avance ou oublié.
    Les phases sont suivies en direct : les heures restent justes quand votre raid est
    plus lent que les top logs.
  - **CD de raid** : pour les CD prévus pour les autres joueurs dans la note partagée,
    s'ils ont été utilisés, d'après le compteur de dégâts de Blizzard lu après le pull.
    Seuls les CD qui soignent ou absorbent se vérifient ainsi (Spirit Link Totem, Healing
    Tide Totem, Divine Hymn, Tranquility, Revival, Rewind, Ultimate Penitence, Life Cocoon).
  - **Dégâts évitables** : les joueurs qui ont pris le plus de dégâts évitables, et par
    quelles capacités du boss.
  La fenêtre s'ouvre seule après chaque pull (décochez l'option en bas pour l'arrêter),
  ou avec `/ar review`. Les flèches montrent les 10 derniers pulls.
- **Top logs / Logs standard** : un nouveau menu à côté de **Personal CD / Raid CD**. La
  plupart des raids ne tuent pas le boss aussi vite que les top logs : vous pouvez
  maintenant choisir les plans d'un raid standard, tirés des kills classés à partir du
  500e rang du classement de vitesse de Warcraft Logs (Héroïque et Mythique, via WoW
  Timeline). Le choix est gardé d'une session à l'autre.
  - **Personal CD** : 3 timelines Mythique et 2 Héroïque par boss et par spé, tirées des
    top logs (plus le plan consensus) ou, en Logs standard, de joueurs de cette spé dans
    les kills classés à partir du 500e rang. Les courbes de dégâts et les fenêtres de
    burst suivent les logs choisis.
  - **Raid CD** : un plan Mythique et un plan Héroïque. Top logs : tiré des 3 kills les
    plus rapides. Logs standard : un calcul médian sur les kills classés de 500 à 509
    (chaque CD à son heure médiane, les phases à leur début médian, le plan à la durée
    médiane des kills), avec sa propre courbe de dégâts du raid et ses moments dangereux.
    « Remplir avec mon raid », la fenêtre des moments dangereux et le bilan du pull
    suivent le plan choisi.

#### Changements
- **Raid CD, Héroïque** : le plan des top logs prend maintenant les kills les plus
  rapides, comme en Mythique (il prenait des kills de durée médiane). Les kills plus
  lents ont désormais leur propre plan en Logs standard.
- **Personal CD** : 3 top logs Mythique et 2 Héroïque par spé au lieu de 5.

## v15.0.6 (2026-12-18)

- Data update (WoW Timeline) - 2026-12-18 21:47 UTC

## v15.0.5 (2026-12-18)

- Data update (WoW Timeline) - 2026-12-18 17:39 UTC

## v15.0.4

- Data update (WoW Timeline) - 2026-12-15 08:51 UTC
### Added
- **Raid CD — danger moments**: the raid damage chart now highlights the moments where the
  raid takes heavy damage. Each one is tinted green (enough raid cooldowns), orange (not
  enough) or red (none), and hovering it shows when it happens, how strong it is, the boss
  ability behind it and how many cooldowns are placed versus recommended. The moments are
  the peaks above the fight's usual level, and a long peak is split into 25-second moments.
  When damage is steady with no clear peak, the moments are spread evenly and the window
  says so.
- **Raid CD — Danger moments window**: the same moments as a written list, with the
  cooldowns (and players) placed on each one, and an **Add a CD** button on every moment
  that lacks cooldowns.
- **Raid CD — Fill with my raid**: reads your group and places its healing and damage
  reduction raid cooldowns on the danger moments, biggest moments first, respecting
  cooldowns. External and other cooldowns are kept; **Reset all** brings back the
  original plan. A healer priest whose spec is unknown (not inspected) is reported so you
  can place their cooldowns by hand.
- **Raid CD — cooldown check**: a cooldown planned while it is still on cooldown for that
  player is shown in orange, with the time it comes back.
- **Raid CD — cooldowns per player, talents included**: when a player has **Details!**,
  the real cooldown they send (talents included) is used. Otherwise, type it by hand in
  each cooldown line of the plan (the field next to the player), or in the new
  **Cooldowns** window (toolbar button) that lists every player of your group, once per player and
  spell for the whole season. The cooldown check and **Fill with my raid** both use it.
- **Raid CD — personal defensive reminder** (optional, off by default): on very heavy
  moments, NSRT shows a text reminder to the whole raid. Test it on a pull first.
- **Raid CD — new cooldowns**: Healing Tide Totem, Power Word: Barrier, Incarnation: Tree of
  Life, Revival, Invoke Yu'lon, Invoke Chi-Ji (Mistweaver monks are now covered), and the
  external cooldowns Pain Suppression, Ironbark, Life Cocoon, Blessing of Protection,
  Blessing of Spellwarding, Spatial Paradox, Innervate and Power Infusion.

- **Personal CD — highlights by role**: above your cooldown lanes, the timeline now
  shows what matters for your spec. **Healers**: the raid's danger moments, covered by your
  healing cooldowns. **DPS**: your burst windows (your damage done in the top logs), covered by
  your offensive cooldowns. **Tanks**: the big hits you take, covered by your defensive
  cooldowns. **Augmentation**: both the raid's danger moments and your burst windows. Each
  moment is green, orange or red depending on the cooldowns placed on it. DPS and tank curves
  arrive with the next data update; until then the raid damage chart stays as before.

### Fixed
- **Timeline**: the scroll bar and dragging the timeline no longer stutter.

### Changed
- **Damage chart colors**: blue (calm) to amber to bright red, and the scale now follows each
  fight's own range, from its quietest moment to its peak. Before, most bars came out the same
  red because the curves sit near their peak most of the time.
- **Raid CD**: cooldowns are sorted into four groups: healer raid cooldowns, raid damage
  reduction, externals, and others. The spell menu lists them in that order. The "others"
  (Avenging Wrath, Tip the Scales, Stasis, Time Spiral, Blessing of Freedom, Stampeding
  Roar, Wind Rush Totem) are no longer placed in the suggested plan, but you can still add
  them by hand.
- Personal CD does not change.
- The **WoW Timeline (Top Logs)** source is now called **Personal CD**, next to **Raid CD**.
  Only the name changes: same data, and your settings are kept.
- **Raid CD**: the Mythic plan now comes first, before Heroic.
- **Raid damage**: a bar chart replaces the thin red strip. Bar height and color (yellow,
  orange, red) show how hard the raid is hit, the biggest peaks are carried down through
  the cooldown lanes, and hovering a bar shows its time and strength.

### Removed
- The **Imported notes** source, its **Import note** and **Delete this note** buttons, and
  `/ar import`: NSRT already imports raid notes directly. Notes already sent to NSRT are
  not touched.

### Français

#### Ajouts
- **Raid CD — moments dangereux** : la carte des dégâts du raid met en évidence les moments
  où le raid prend de gros dégâts. Chacun est teinté en vert (assez de CD de raid), orange
  (pas assez) ou rouge (aucun), et son survol indique quand il arrive, sa force, la
  capacité du boss qui le cause et le nombre de CD placés par rapport au nombre conseillé.
  Les moments sont les pics au-dessus du niveau habituel du combat, et un long pic est
  découpé en moments de 25 secondes. Quand les dégâts sont constants, sans pic net, les
  moments sont répartis régulièrement et la fenêtre l'indique.
- **Raid CD — fenêtre Moments dangereux** : les mêmes moments sous forme de liste écrite,
  avec les CD (et les joueurs) placés sur chacun, et un bouton **Ajouter un CD** sur chaque
  moment qui en manque.
- **Raid CD — Remplir avec mon raid** : lit votre groupe et place ses CD de raid de soin et
  de réduction de dégâts sur les moments dangereux, les plus forts d'abord, en respectant
  les temps de recharge. Les CD externes et les autres sont conservés ; **Tout
  réinitialiser** rend le plan d'origine. Un prêtre heal dont la spé est inconnue (non
  inspecté) est signalé, pour placer ses CD à la main.
- **Raid CD — vérification des recharges** : un CD prévu alors qu'il est encore en
  recharge pour ce joueur s'affiche en orange, avec l'heure à laquelle il revient.
- **Raid CD — recharges par joueur, talents compris** : quand un joueur a **Details!**, la
  vraie recharge qu'il envoie (talents compris) est utilisée. Sinon, saisissez-la à la main
  sur chaque ligne de CD du plan (le champ à côté du joueur), ou dans la nouvelle fenêtre
  **Temps de recharge** (bouton de la barre d'outils) qui liste tous les joueurs du groupe,
  une fois par joueur et par sort pour toute la saison. La vérification des recharges et
  **Remplir avec mon raid** l'utilisent.
- **Raid CD — rappel défensif perso** (option, désactivée par défaut) : sur les moments
  très forts, NSRT affiche un rappel texte à tout le raid. À tester sur un pull d'abord.
- **Raid CD — nouveaux CD** : Healing Tide Totem, Power Word: Barrier, Incarnation: Tree of
  Life, Revival, Invoke Yu'lon, Invoke Chi-Ji (les moines Tisse-brume sont enfin couverts),
  et les CD externes Pain Suppression, Ironbark, Life Cocoon, Blessing of Protection,
  Blessing of Spellwarding, Spatial Paradox, Innervate et Power Infusion.

- **Personal CD — repères selon le rôle** : au-dessus de vos pistes de CD, la frise montre
  maintenant ce qui compte pour votre spé. **Healers** : les moments dangereux du raid,
  couverts par vos CD de soin. **DPS** : vos fenêtres de burst (vos dégâts infligés dans les
  top logs), couvertes par vos CD offensifs. **Tanks** : les gros coups que vous prenez,
  couverts par vos CD défensifs. **Augmentation** : les moments dangereux du raid et vos
  fenêtres de burst. Chaque moment est vert, orange ou rouge selon les CD placés dessus. Les
  courbes DPS et tank arrivent avec la prochaine mise à jour des données ; d'ici là, la carte
  des dégâts du raid reste comme avant.

#### Corrections
- **Timeline** : le curseur de défilement et le glisser de la frise ne saccadent plus.

#### Modifications
- **Couleurs de la carte des dégâts** : du bleu (calme) à l'ambre puis au rouge vif, et l'échelle
  suit maintenant la plage de chaque combat, de son moment le plus calme à son pic. Avant, la
  plupart des barres sortaient du même rouge, car les courbes restent souvent près de leur pic.
- **Raid CD** : les CD sont rangés en quatre groupes : CD de raid des healers, réduction de
  dégâts de raid, externes et autres. Le menu de sorts suit cet ordre. Les « autres »
  (Avenging Wrath, Tip the Scales, Stasis, Time Spiral, Blessing of Freedom, Stampeding
  Roar, Wind Rush Totem) ne sont plus placés dans le plan proposé, mais restent ajoutables
  à la main.
- Personal CD ne change pas.
- La source **WoW Timeline (Top Logs)** s'appelle maintenant **Personal CD**, à côté de
  **Raid CD**. Seul le nom change : mêmes données, et vos réglages sont conservés.
- **Raid CD** : le plan Mythique passe en premier, avant l'Héroïque.
- **Dégâts du raid** : des barres remplacent la fine bande rouge. Leur hauteur et leur
  couleur (jaune, orange, rouge) montrent la force des dégâts, les plus gros pics se
  prolongent à travers les pistes de CD, et le survol d'une barre donne son moment et
  sa force.

#### Retraits
- La source **Notes importées**, ses boutons **Importer une note** et **Supprimer cette
  note**, et `/ar import` : NSRT importe déjà les notes de raid directement. Les notes
  déjà envoyées à NSRT ne sont pas touchées.

## v15.0.3 (2026-12-14)

- Data update (WoW Timeline) - 2026-12-14 23:29 UTC
- Data update (WoW Timeline) - 2026-12-14 23:21 UTC

## v15.0.2 (2026-12-14)

-  Raid CD: Heroic plans now use kills of typical length - 2026-12-14 22:51 UTC

## v15.0.1 (2026-12-14)

- Data update (WoW Timeline) - 2026-12-14 22:41 UTC

## v15.0.0 (2026-12-14)

- Data update (WoW Timeline) - 2026-12-14 22:29 UTC
### Added
- **Raid CD**: a new source with one raid cooldown plan per boss, in **Heroic** and
  **Mythic**, for every boss of the WoW Timeline source.
  - Built from Warcraft Logs: 3 kills of each boss are compared, and a cooldown is
    kept when it lands at the same moment (±10 s) in at least 2 of them. Mythic uses
    the **3 fastest kills**; Heroic uses **3 kills of typical length**, because the
    fastest Heroic kills are overgeared and barely use cooldowns. When the 3 kills use
    different strategies, the plan follows the first one.
  - Every line can be edited: **assign it to a player** (pick a raid member or type
    any name), **change its time**, or **swap the cooldown** for another one. The
    list covers 24 raid cooldowns of every class, with the chosen player's class
    first, so the plan fits your own roster.
  - Your changes are **saved** between sessions. **Reset all** brings back the
    original plan.
  - Share the plan to the raid through NSRT Shared Notes, one player per line.
  - Spell names follow your game language; every new text is translated.

### Français

#### Ajouts
- **Raid CD** : une nouvelle source avec un plan de CD de raid par boss, en
  **Héroïque** et en **Mythique**, pour tous les boss de la source WoW Timeline.
  - Construit à partir de Warcraft Logs : 3 kills de chaque boss sont comparés, et un
    CD est gardé s'il tombe au même moment (±10 s) dans au moins 2 d'entre eux. Le
    Mythique utilise les **3 kills les plus rapides** ; l'Héroïque, **3 kills de durée
    habituelle**, car les kills Héroïque les plus rapides sont surstuffés et n'utilisent
    presque pas de CD. Quand les 3 kills suivent des stratégies différentes, le plan
    reprend le premier.
  - Chaque ligne se modifie : **l'attribuer à un joueur** (un membre du raid ou
    n'importe quel pseudo tapé), **changer son temps**, ou **remplacer le CD** par un
    autre. La liste couvre 24 CD de raid de toutes les classes, ceux de la classe du
    joueur choisi en premier, pour coller à votre propre roster.
  - Vos modifications sont **sauvegardées** d'une session à l'autre. **Tout
    réinitialiser** rend le plan d'origine.
  - Le plan se partage au raid par les Shared Notes de NSRT, un joueur par ligne.
  - Les noms de sorts suivent la langue du jeu ; tous les nouveaux textes sont traduits.

## v14.0.1 (2026-12-14)

- Data update (WoW Timeline) - 2026-12-14 20:37 UTC

## v14.0.0

> ### ⚠️ Important — the built-in full raid notes have been removed
>
> We received the following message, which requires us to remove them from the addon,
> the repository and the published releases:
>
> > Hey, Mitch from WoWUtils (Viserio Cooldowns). I've reviewed NSRTAutoReminders and its public repository. The addon bundles plans from our Library, including community-authored plans and our Supporter Templates. WoWUtils has not authorized this collection or redistribution.
> >
> > Your build script identifies wowutils.com as its source, collects plans through our internal Library endpoints, ranks them using our copy statistics and republishes them through automated addon releases. This is the type of bulk collection and redistribution prohibited by sections 6 and 7 of our terms: https://wowutils.com/terms-of-service
> >
> > We're happy for players to export, share and use individual raid notes. What's not permitted is systematically collecting and redistributing our Library as a bundled dataset. Your CurseForge listing credits Viserio, but does not identify WoWUtils
> >
> > Please stop the automated collection and redistribution immediately, and remove the scraped WoWUtils dataset, including the Season 1 archive, from the addon, repository and publicly available releases. Please confirm by Thursday, 17 December, how you're addressing this and when the updated release will be available.
> >
> > We're not asking you to discontinue the addon or remove independently sourced data. We'd prefer to resolve this directly, but if we can't, we'll pursue the appropriate platform reporting and legal
>
> **WoW Timeline (Warcraft Logs top logs) is not affected.**

### Added
- **Import note**: paste any NSRT note. It appears under the new **Imported notes**
  source and can be edited, assigned to players and shared to the raid like before.
  The original phases are kept exactly as pasted.
- **Delete this note** button for imported notes.
- One-time in-game message explaining the change (`/ar news` shows it again).
- `/ar import` opens the import window.

### Removed
- The built-in full raid notes source and all its data, including the Season 1 archive.

### Français

> ### ⚠️ Important — les notes de raid complètes intégrées ont été retirées
>
> Nous avons reçu le message ci-dessus (en anglais), qui nous impose de les retirer de
> l'addon, du dépôt et des versions publiées.
>
> **WoW Timeline (top logs Warcraft Logs) n'est pas concerné.**

#### Ajouts
- **Importer une note** : collez n'importe quelle note NSRT. Elle apparaît dans la
  nouvelle source **Notes importées** et peut être modifiée, attribuée aux joueurs et
  partagée au raid comme avant. Les phases d'origine sont conservées telles quelles.
- Bouton **Supprimer cette note** pour les notes importées.
- Message unique en jeu qui explique le changement (`/ar news` pour le revoir).
- `/ar import` ouvre la fenêtre d'import.

#### Retraits
- La source de notes de raid complètes intégrée et toutes ses données, archive de la
  Saison 1 comprise.
