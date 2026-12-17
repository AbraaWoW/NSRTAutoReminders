# Changelog

## v15.0.4

### Added
- **Raid CD — danger moments**: the raid damage chart now highlights the moments where the
  raid takes heavy damage. Each one is tinted green (enough raid cooldowns), orange (not
  enough) or red (none), and hovering it shows when it happens, how strong it is, the boss
  ability behind it and how many cooldowns are placed versus recommended. Raid CD only:
  Personal CD does not change.
- **Raid CD — new cooldowns**: Healing Tide Totem, Power Word: Barrier, Incarnation: Tree of
  Life, Revival, Invoke Yu'lon, Invoke Chi-Ji (Mistweaver monks are now covered), and the
  external cooldowns Pain Suppression, Ironbark, Life Cocoon, Blessing of Protection,
  Blessing of Spellwarding, Spatial Paradox, Innervate and Power Infusion.

### Changed
- **Raid CD**: cooldowns are sorted into four groups: healer raid cooldowns, raid damage
  reduction, externals, and others. The spell menu lists them in that order. The "others"
  (Avenging Wrath, Tip the Scales, Stasis, Time Spiral, Blessing of Freedom, Stampeding
  Roar, Wind Rush Totem) are no longer placed in the suggested plan, but you can still add
  them by hand.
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
  Raid CD seulement : Personal CD ne change pas.
- **Raid CD — nouveaux CD** : Healing Tide Totem, Power Word: Barrier, Incarnation: Tree of
  Life, Revival, Invoke Yu'lon, Invoke Chi-Ji (les moines Tisse-brume sont enfin couverts),
  et les CD externes Pain Suppression, Ironbark, Life Cocoon, Blessing of Protection,
  Blessing of Spellwarding, Spatial Paradox, Innervate et Power Infusion.

#### Modifications
- **Raid CD** : les CD sont rangés en quatre groupes : CD de raid des healers, réduction de
  dégâts de raid, externes et autres. Le menu de sorts suit cet ordre. Les « autres »
  (Avenging Wrath, Tip the Scales, Stasis, Time Spiral, Blessing of Freedom, Stampeding
  Roar, Wind Rush Totem) ne sont plus placés dans le plan proposé, mais restent ajoutables
  à la main.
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
