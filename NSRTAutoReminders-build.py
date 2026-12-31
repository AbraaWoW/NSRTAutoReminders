#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
NSRTAutoReminders-build.py — construction des données Lua de l'addon.

UNE SEULE COMMANDE, AUCUN ARGUMENT NÉCESSAIRE :

    python3 NSRTAutoReminders-build.py --addon-dir <dossier de l'addon>

UNE SEULE SOURCE DE DONNEES :

  Timeline (https://wowtools.fr/timeline/api) — les top logs Warcraft Logs.
  Les cooldowns joueurs, les bornes de phase (`fight.phases`) et le
  déroulement des capacités du boss (`fight.boss.casts`) viennent tous de là,
  mesurés sur des pulls réels.

Les plans Raid CD (Data/RaidCD/<boss>.lua), les courbes Personal CD
(Data/PersonalCD/<boss>.lua) et la liste des saisons et raids viennent aussi
de Timeline (routes /api/v1/export/<boss>/<diff>/raidcd et /curves,
/api/v1/seasons). Depuis la 7.0.0, le script ne contacte plus JAMAIS
Warcraft Logs directement : c'est le service qui le lit pour nous.

Les notes de raid completes ne sont plus generees (14.0.0) : les joueurs
importent eux-memes leurs notes directement dans NSRT.

Ce que le script va encore chercher chez NSRT, et pourquoi ce n'est PAS une
source de timeline :
  - EncounterAlerts/*.lua : le modèle de phases RUNTIME, c'est-à-dire quelles
    phases NSRT ouvre réellement pendant le combat. Sans lui, des rappels
    partent dans une phase que StartReminders n'ouvre jamais et sont détruits
    silencieusement à l'import (régression 8.1.1). Il ne fournit aucun temps.
  - BossData.lua : les noms de boss et la liste « saison courante ».
  --no-nsrt-fetch coupe ces deux lectures et s'en tient aux tables du script.

Les BossTimelines de NSRT ne sont plus lues du tout : c'était un relevé figé
sur UN pull de référence, que la médiane des top logs remplace avantageusement
(écart mesuré sur Nek'zali Mythique : table figée 197,9 s, logs 102–163 s).

Dépendance : requests  (pip install requests)

Fichier .env local (optionnel) :
    TIMELINE_API=...   autre adresse du service (defaut : https://wowtools.fr/timeline/api)
    TIMELINE_CA=...    certificat racine de Caddy pour son HTTPS
Les routes /api/v1/export/* sont reservees aux IP de la liste blanche du
service (RATE_LIMIT_ALLOW) : sans elles, ni Raid CD ni Personal CD.
"""

import argparse
import datetime
import email.utils
import json
import math
import os
import re
import urllib.parse
import shutil
import stat as stat_module
import statistics
import subprocess
import sys
import time
import unicodedata
from collections import defaultdict

try:
    import requests
except ImportError:
    requests = None

import builtins

SCRIPT_VERSION = "7.2.0"


def console_text(value):
    """Retourne un texte ASCII lisible même avec un terminal mal configuré."""
    text = str(value)
    text = (text.replace("œ", "oe").replace("Œ", "OE")
            .replace("’", "'").replace("«", '"').replace("»", '"')
            .replace("–", "-").replace("—", "-").replace("…", "..."))
    return unicodedata.normalize("NFKD", text).encode(
        "ascii", "ignore").decode("ascii")


def console_print(*values, **kwargs):
    """Affichage immédiat et indépendant de l'encodage du terminal.

    `flush` est impose, mais via setdefault : un appelant qui le passe lui
    aussi ne doit pas faire tomber tout le script sur un « got multiple
    values for keyword argument », a 3000 lignes du vrai probleme.
    """
    kwargs.setdefault("flush", True)
    builtins.print(
        *(console_text(value) for value in values),
        **kwargs,
    )


print = console_print

###############################################################################
#
#   CONFIGURATION SAISON  —  C'EST ICI QU'ON CHANGE DE SAISON
#
#   Au lancement d'une nouvelle saison : RIEN a changer ici. Il suffit que
#   le config.yaml du service Timeline ait la nouvelle saison en
#   `current: true`, nommee « <Extension> Season <N> » (ex. « Midnight
#   Season 3 »). Le script en tire le numero, la liste NSRT de la saison et
#   le dossier EncounterAlerts/<Extension>S<N>, archive l'ancienne saison et
#   genere les nouveaux boss comme les autres. Un boss ou un raid ajoute en
#   cours de saison est range dans la saison courante.
#   Les tables ci-dessous ne servent que de repli (service injoignable, nom
#   de saison sans numero) ; --current-season N force le numero.
#
###############################################################################

# Saison de chaque raid (slug -> numéro). À compléter d'une ligne par
# nouveau raid. CURRENT_SEASON pilote l'ordre d'affichage dans l'addon
# (saison courante en premier) et le filtre --season current.
# >>> À passer à 2 au lancement de la Saison 2 de Midnight. <<<
SEASONS = {
    # Saison 1 (patch 12.0)
    "voidspire": 1,
    "the-voidspire": 1,
    "sporefall": 1,
    "march-on-queldanas": 1,
    "march-on-qualdanas": 1,   # orthographe utilisée par Lorrgs
    "the-dreamrift": 1,
    "dreamrift": 1,
    # Warcraft Logs regroupe parfois ces 3 raids sous un seul nom de zone
    # abrégé ("VS / DR / MQD") — sans cette entrée, ce nom ne matche rien
    # ici et le script le confond avec du contenu jamais vu, proposant de
    # lui assigner une NOUVELLE saison à chaque lancement.
    "vs-dr-mqd": 1,
    # Saison 2 (patch 12.1) : TROIS raids — The Venomous Abyss, The Tidebound
    # Grotto, et The Unbinding of Kith'ix ajoute le 14 octobre. Ula'tek est un
    # boss DANS Venomous Abyss, pas un raid separe.
    "the-venomous-abyss": 2,
    "venomous-abyss": 2,
    # Kith'ix est un RAID a lui seul, et non le 9e boss de Venomous Abyss
    # comme je l'avais suppose avant sa sortie. Deux formes du slug existent :
    # "the-unbinding-of-kithix" et "unbinding-of-kithix".
    "the-unbinding-of-kithix": 2,
    "unbinding-of-kithix": 2,
    # Deuxième raid de la saison 2 (Nymrissa Wavecaller : tombait sinon en
    # saison 0/"Autre" faute de correspondance dans cette table).
    "the-tidebound-grotto": 2,
    "tidebound-grotto": 2,
    # Ula'tek : confirmé être un BOSS dans The Venomous Abyss, pas un
    # troisième raid séparé (saison 2 ne compte que deux raids : The
    # Venomous Abyss et The Tidebound Grotto). Slugs gardés ici pour la
    # saison, mais RAID_NAMES pointe maintenant vers Venomous Abyss.
    "curse-of-ulatek": 2,
    "curse-of-ula-tek": 2,
    "ulatek": 2,
}
# Saison d'une RENCONTRE, par ID. Sert de repli quand le nom de zone ne
# correspond a rien dans SEASONS : un contenu annonce avant sa sortie apparait
# chez l'API sous un nom de raid qu'on ne connait pas encore, et
# tombait alors en "saison 0 / Autre", donc invisible dans l'addon.
#
# Rattacher par ID plutot que par nom evite d'avoir a deviner le nom a l'avance
# — l'ID de rencontre, lui, est connu des l'annonce (Warcraft Logs l'expose
# avant la sortie). Ce repli ne peut jamais FAIRE AVANCER la saison courante :
# il n'alimente pas la detection, il ne fait que ranger une rencontre deja
# connue dans la bonne saison.
ENCOUNTER_SEASONS = {
    3513: 2,   # Kith'ix — raid "The Unbinding of Kith'ix", sorti le 14 octobre
}

# Repli seulement : remplace a l'execution par la saison courante du service.
CURRENT_SEASON = 2

# La saison courante et ses raids viennent de Timeline (/api/v1/seasons),
# sans état persistant (voir sync_seasons_from_site et le cross-check avec
# NSRT plus bas, qui signalent ce qui ne concorde pas).
#
# Depuis la 7.0.0, le script ne contacte JAMAIS Warcraft Logs directement :
# tout passe par Timeline, qui lit Warcraft Logs pour nous (un seul accès,
# un seul quota, et des rapports lus tant qu'ils sont encore publics). Aucun
# identifiant Warcraft Logs n'est plus nécessaire dans le .env.


class SourceBuildAborted(RuntimeError):
    """La source (Timeline) n'a rien eu à générer.

    Utilisée à la place de sys.exit() À L'INTÉRIEUR de build_toplogs() :
    un sys.exit() y lève SystemExit, qui remonte direct
    hors de main() et saute prune_stale_toc_entries() en fin de script.
    Résultat observé : si par exemple l'API ne renvoie rien un jour
    donné, tout le script s'arrête AVANT le nettoyage final du .toc, qui
    garde alors des lignes fantômes (fichiers plus jamais régénérés).
    main() attrape cette exception source par source pour que le nettoyage
    du .toc ait toujours lieu, même quand une des deux sources échoue.
    """


# (classe, spé) slugs du site -> specID Blizzard
SPEC_IDS = {
    ("warrior", "arms"): 71, ("warrior", "fury"): 72, ("warrior", "protection"): 73,
    ("paladin", "holy"): 65, ("paladin", "protection"): 66, ("paladin", "retribution"): 70,
    ("hunter", "beastmastery"): 253, ("hunter", "beast-mastery"): 253,
    ("hunter", "marksmanship"): 254, ("hunter", "survival"): 255,
    ("rogue", "assassination"): 259, ("rogue", "outlaw"): 260, ("rogue", "subtlety"): 261,
    ("priest", "discipline"): 256, ("priest", "holy"): 257, ("priest", "shadow"): 258,
    ("deathknight", "blood"): 250, ("deathknight", "frost"): 251, ("deathknight", "unholy"): 252,
    ("shaman", "elemental"): 262, ("shaman", "enhancement"): 263, ("shaman", "restoration"): 264,
    ("mage", "arcane"): 62, ("mage", "fire"): 63, ("mage", "frost"): 64,
    ("warlock", "affliction"): 265, ("warlock", "demonology"): 266, ("warlock", "destruction"): 267,
    ("monk", "brewmaster"): 268, ("monk", "windwalker"): 269, ("monk", "mistweaver"): 270,
    ("druid", "balance"): 102, ("druid", "feral"): 103,
    ("druid", "guardian"): 104, ("druid", "restoration"): 105,
    ("demonhunter", "havoc"): 577, ("demonhunter", "vengeance"): 581,
    ("demonhunter", "devourer"): 1480,  # nouvelle spé Midnight (ID confirmé via le code Lorrgs)
    ("evoker", "devastation"): 1467, ("evoker", "preservation"): 1468,
    ("evoker", "augmentation"): 1473,
}

# Role de chaque spe (tank/heal/dps) -> metrique a utiliser pour
# /spec_ranking. Confirme via l'onglet Reseau du navigateur : la requete
# reelle pour deathknight-blood (un TANK) utilise bien metric=dps, pas un
# metrique dedie aux tanks — donc tank et dps partagent le meme metrique.
# Seuls les soigneurs utilisent hps. Codee en dur plutot que devinee
# depuis un champ "role"/"type" de l'API /specs, dont le nom exact et le
# format ne sont pas garantis stables d'une version a l'autre.
HEALER_SPECS = {
    ("paladin", "holy"), ("priest", "discipline"), ("priest", "holy"),
    ("shaman", "restoration"), ("monk", "mistweaver"),
    ("druid", "restoration"), ("evoker", "preservation"),
}


# ---------------------------------------------------------------------------
# Phases : numerotation NSRT, instants pris dans les logs
# ---------------------------------------------------------------------------
# L'API et NSRT ne numerotent PAS les phases de la meme facon, et c'est la
# numerotation NSRT qui fait foi : c'est elle qui decide si un rappel se
# declenche (Reminders.lua : StartReminders(phase) -> ProcessedReminder[
# encID][phase]) et c'est elle que l'UI timeline de NSRT reapplique quand on
# edite une note (Timeline.lua : PhaseFromTime + RewriteNoteLine).
#
# Exemple concret, Nek'zali the Soulcoiler (3470) :
#     NSRT      : 1@0s   1.5@134s   1.75@214s   2@277s
#     le report : 1@0s   2@165s     3@276s
# La "phase 3" du report est la phase 2 de NSRT, et NSRT n'a pas de phase 3
# jouable sur ce boss. Ecrire ph:3 rangeait donc les rappels dans un
# compartiment jamais ouvert : ils ne se declenchaient jamais, sans erreur.
#
# Noter les phases FRACTIONNAIRES (1.5, 1.75, 2.5) : NSRT les utilise
# vraiment au runtime (EncounterAlerts .../NekzaliTheSoulcoiler.lua fait
# newPhase = 1.5 puis self:StartReminders(self.Phase)). Tout ce qui touche
# aux phases doit donc accepter des flottants, pas seulement des entiers.
#
# CE QU'ON LIT CHEZ NSRT, ET CE QU'ON N'Y LIT PLUS.
# On n'y lit plus aucun INSTANT : les BossTimelines etaient un relevé fige sur
# un pull de reference ("based on vod" dans leur changelog), qui ne
# correspondait a aucun autre pull. Les bornes viennent maintenant de la
# mediane des top logs servis par l'API (voir write_phase_table).
# On y lit uniquement le MODELE : quelles phases NSRT ouvre vraiment au
# runtime, lu dans EncounterAlerts, qui est le code reellement execute en
# combat. C'est la seule facon de savoir qu'un ph:2 sur Sszorak est injouable.
# Saison courante UNIQUEMENT : les boss de la saison 1 ne sont plus jamais
# generes. Valeur de repli : remplacee a l'execution par apply_current_season
# d'apres la saison courante du service (« Midnight Season 3 » -> MidnightS3).
NSRT_ALERT_DIRS = ["MidnightS2"]
NSRT_ALERTS_API = ("https://api.github.com/repos/Reloe/"
                   "NorthernSkyRaidTools/contents/NorthernSkyRaidTools/"
                   "EncounterAlerts")
NSRT_ALERTS_RAW = ("https://raw.githubusercontent.com/Reloe/"
                   "NorthernSkyRaidTools/main/NorthernSkyRaidTools/"
                   "EncounterAlerts")

_RE_ENC_ID = re.compile(r"^\s*local\s+encID\s*=\s*(\d+)", re.M)
# Affectation de phase AU RUNTIME. `self.Phase = ...` et `newphase = ...`
# comptent ; `phase = 1,` (champ de table dans la definition d'une alerte)
# ne compte pas, c'est une etiquette statique.
# Le `=(?!=)` est indispensable : sans lui, la COMPARAISON
# `if self.Phase == 1 then` etait lue comme une affectation de la
# valeur "=", donc classee indirecte, et le modele passait a tort en
# "phases non bornees".
_RE_PHASE_SET = re.compile(
    r"(?:self\.Phase|newphase|newPhase)\s*=(?!=)\s*([^\s,;)]+)")


def detect_nsrt_phase_model(text):
    """Modele de phases d'un boss, lu dans son fichier EncounterAlerts.

    Renvoie (encID, modele) ou (None, None) si le fichier n'est pas lisible.

    Le fichier EncounterAlerts est la SEULE autorite : c'est lui qui fait
    `self.Phase = N` puis `self:StartReminders(self.Phase)`. Un BossTimelines
    peut declarer des phases que personne n'active — Ula'tek en est l'exemple,
    et Kith'ix declare une phase 3 jamais atteinte.

    Deux niveaux de certitude, assumes comme tels :
      - "ce boss change-t-il de phase ?" est binaire et fiable : il y a une
        affectation, ou il n'y en a pas ;
      - "quelles phases exactement ?" ne l'est pas toujours. The Coiled Altar
        fait `self.Phase = newphase`, ou newphase vient d'une table. On releve
        alors les valeurs litterales ET on marque le modele comme non borne
        (`allowed = None`), plutot que de publier une liste incomplete qui
        ferait disparaitre les rappels des phases oubliees.
    """
    m = _RE_ENC_ID.search(text or "")
    if not m:
        return None, None
    enc = int(m.group(1))
    literals, indirect, uncertain = set(), False, False
    for raw in _RE_PHASE_SET.findall(text):
        try:
            literals.add(float(raw))
        except ValueError:
            indirect = True
            # `self.Phase = self.Phase + 1` : NSRT COMPTE les transitions
            # (Entombed Sentinels, The Lost Explorers) — le modele non borne
            # le reproduit exactement. Toute autre valeur calculee
            # (`self.Phase = newphase`, tiree d'une table) laisse inconnue la
            # correspondance entre les phases du log et celles de NSRT :
            # c'est le cas de The Coiled Altar, ou il a fallu la relever a la
            # main (1/2/3/4 dans le log, 1/2/2.5/3 chez NSRT).
            if raw != "self.Phase":
                uncertain = True
    if not literals and not indirect:
        return enc, {"type": "none"}
    if indirect:
        return enc, {"type": "log", "allowed": None, "uncertain": uncertain}
    allowed = sorted({1.0} | literals)
    return enc, {"type": "log",
                 "allowed": [int(v) if float(v).is_integer() else v for v in allowed]}


_PHASE_MODELS = None


def nsrt_phase_models(offline=False):
    """Modeles de phases pour tous les boss, lus chez NSRT puis fusionnes
    avec la table ecrite a la main.

    La table en dur GAGNE systematiquement : elle porte des nuances qu'aucun
    automate ne peut deduire, notamment l'`alias` de Nek'zali, qui corrige la
    numerotation des stages cote Warcraft Logs et non cote NSRT. La detection
    sert donc a deux choses : couvrir les boss absents de la table — c'etait
    le cas de Kith'ix — et signaler une divergence quand NSRT a change.
    """
    global _PHASE_MODELS
    if _PHASE_MODELS is not None:
        return _PHASE_MODELS
    _PHASE_MODELS = dict(NSRT_RUNTIME_PHASES)
    if offline:
        return _PHASE_MODELS

    detected, diverging, discovered = {}, [], []
    for folder in NSRT_ALERT_DIRS:
        try:
            r = request_get(f"{NSRT_ALERTS_API}/{folder}", timeout=20)
            entries = r.json() if r is not None and r.status_code == 200 else None
        except Exception:                                    # noqa: BLE001
            entries = None
        if not isinstance(entries, list):
            continue
        for it in entries:
            name = it.get("name") or ""
            if it.get("type") != "file" or not name.endswith(".lua"):
                continue
            try:
                rf = request_get(f"{NSRT_ALERTS_RAW}/{folder}/{name}", timeout=20)
            except Exception:                                # noqa: BLE001
                rf = None
            if rf is None or rf.status_code != 200:
                continue
            enc, model = detect_nsrt_phase_model(rf.text)
            if enc is None:
                continue
            detected[enc] = model
            known = NSRT_RUNTIME_PHASES.get(enc)
            if known is None:
                _PHASE_MODELS[enc] = model
                discovered.append((enc, name, model))
            elif known.get("type") != model.get("type"):
                diverging.append((enc, name, known.get("type"), model.get("type")))
            elif model.get("allowed") is None and model.get("uncertain"):
                # `self.Phase = newphase` / `newPhase` : la detection ne connait
                # pas la liste des phases, elle ne peut donc pas la contredire.
                # Comparer ce None a la table levait une fausse divergence sur
                # The Coiled Altar et Nek'zali, dont la table est pourtant
                # exacte. Un passage a `self.Phase + 1` (non borne, certain)
                # reste, lui, signale ci-dessous.
                pass
            elif list(known.get("allowed") or []) != list(model.get("allowed") or []):
                # Ecart sur les phases atteignables, pas sur le type. Il passait
                # inapercu : c'est exactement ce qui a laisse The Coiled Altar
                # avec une liste incomplete pendant que NSRT en ouvrait une de
                # plus. La table ecrite a la main reste prioritaire, mais
                # l'ecart doit se voir.
                diverging.append((
                    enc, name,
                    "allowed=" + str(known.get("allowed")),
                    "allowed=" + str(model.get("allowed"))))

    if discovered:
        print(f"  {len(discovered)} boss absent(s) de la table de phases, "
              f"deduit(s) de EncounterAlerts :")
        for enc, name, model in sorted(discovered):
            detail = ("aucun changement de phase" if model["type"] == "none"
                      else f"phases {model.get('allowed') or 'non bornees'}")
            print(f"       - {enc} ({name}) : {detail}")
    if diverging:
        print(f"  [WARN] {len(diverging)} divergence(s) avec NSRT_RUNTIME_PHASES "
              f"— la table en dur reste prioritaire, mais elle a vieilli :")
        for enc, name, a, b in sorted(diverging):
            print(f"       - {enc} ({name}) : table \"{a}\", NSRT \"{b}\"")
    return _PHASE_MODELS


# Controle des phases, boss par boss : [logs vus, logs refuses, phases du log
# hors modele]. Lu par le rapport de fin de build.
PHASE_CHECK = defaultdict(lambda: [0, 0, set()])


def out_of_model_phases(transitions, model):
    """Numeros de phase du log que le modele NSRT ne sait pas placer."""
    if not model or model.get("type") == "none" or model.get("allowed") is None:
        return set()
    ids = []
    for _ts, pid in transitions:
        try:
            ids.append(float(pid))
        except (TypeError, ValueError):
            continue
    fractional = any(not v.is_integer() for v in ids)
    alias = model.get("alias") or {}
    allowed = {float(a) for a in model["allowed"]}
    bad = set()
    for pid in ids:
        if not fractional and alias:
            pid = float(alias.get(int(pid), pid))
        if pid not in allowed:
            bad.add(pid)
    return bad


def phase_refusal(enc, transitions, model):
    """Raison de refuser ce log, ou None.

    Ne concerne QUE les boss absents de NSRT_RUNTIME_PHASES, dont le modele a
    ete deduit automatiquement (typiquement : le premier build d'une nouvelle
    saison). Pour eux, une phase du log que NSRT ne connait pas, ou un modele
    dont la correspondance est inconnue, ne se devine pas : le log est ecarte
    plutot que de produire des rappels ranges dans une phase que NSRT
    n'ouvrira jamais. Les boss de la table ecrite a la main ne sont jamais
    refuses (Kith'ix ecarte volontairement sa phase 3, par exemple).
    """
    if enc in NSRT_RUNTIME_PHASES or not model:
        return None
    if model.get("uncertain"):
        return "correspondance des phases inconnue (self.Phase calcule par NSRT)"
    bad = out_of_model_phases(transitions, model)
    if bad:
        return "phases du log inconnues de NSRT : " + ", ".join(
            format_lua_phase(b) for b in sorted(bad))
    return None


def phase_model_for(enc):
    """Modele de phases d'une rencontre, table en dur + detection."""
    return nsrt_phase_models().get(enc)


# ---------------------------------------------------------------------------
# Modele de phases RUNTIME de NSRT
# ---------------------------------------------------------------------------
# ATTENTION : il existe DEUX notions de phase dans NSRT, et les confondre est
# exactement l'erreur qui a cause la regression 8.1.1.
#
#   - BossTimelines/*.lua  : releve sur UN pull de reference ("based on vod"
#                            dans le changelog NSRT). Temps FIGES, ne
#                            correspondant a aucun autre pull. CE SCRIPT NE LES
#                            LIT PLUS : les instants viennent des top logs.
#   - EncounterAlerts/*.lua: detection LIVE pendant le combat. C'est elle qui
#                            appelle StartReminders(phase) et decide donc si
#                            un rappel part ou non. C'EST ELLE QUI FAIT FOI,
#                            et c'est la seule chose qu'on lise encore ici.
#
# Releve depuis EncounterAlerts/MidnightS2, recoupe avec les modules BigWigs
# de TheVenomousAbyss (qui confirment le decoupage, sauf Ula'tek — voir plus
# bas) :
#
#   "none" : aucune detection, self.Phase reste a 1 tout le combat. Un rappel
#            avec ph != 1 y est INJOUABLE ; temps absolus.
#   "log"   : on suit les phases du log (phase_id + ts), le modele ne dit plus
#            que lesquelles NSRT peut atteindre ("allowed") et comment traduire
#            la convention Warcraft Logs quand un report l'utilise ("alias").
#
# Piege Ula'tek : BigWigs y declare des stages 1/2/2.5/3, mais NSRT ne change
# JAMAIS de phase sur ce boss. S'aligner sur BigWigs aurait casse un boss qui
# fonctionne : BigWigs sert de recoupement, pas de reference.
NSRT_RUNTIME_PHASES = {
    # "none"  : NSRT ne change JAMAIS de phase sur ce boss — tout part en ph:1,
    #           meme si le log annonce des stages. C'est verifie dans
    #           EncounterAlerts/MidnightS2 et c'est ce qui a casse en 8.1.1 :
    #           Sszorak s'etait vu attribuer 27 rappels en phase 2 alors que
    #           StartReminders(2) n'y est jamais appele.
    # "allowed": phases que NSRT peut reellement atteindre. None = non borne
    #           (le boss incremente autant de fois que l'evenement se repete).
    #           Une phase du log absente de cette liste est ignoree : les casts
    #           qui tombent dedans restent dans la derniere phase valide, ce
    #           qui correspond a ce que fait NSRT.
    # "alias" : certains reports numerotent les stages a la maniere de Warcraft
    #           Logs (2, 3) au lieu de celle de NSRT (1.5, 2). On ne l'applique
    #           qu'aux reports SANS aucune phase fractionnaire, seule facon de
    #           distinguer les deux conventions — cf. detect dans
    #           resolve_log_phases.
    3379: {"type": "none"},                       # Nymrissa Wavecaller
    3420: {"type": "none"},                       # Sszorak
    3421: {"type": "none"},                       # The Twin Fangs
    3455: {"type": "none"},                       # Vashnik the Malignant
    3492: {"type": "none"},                       # Ula'tek
    3445: {"type": "log", "allowed": None},       # Entombed Sentinels
    3497: {"type": "log", "allowed": None},       # The Lost Explorers
    # Nek'zali : l'API renvoie soit [1.5, 1.75, 2] (convention NSRT), soit
    # [2, 3] (convention Warcraft Logs) selon le report. Verifie sur les
    # reports Wyz4a3DTjKYMFAtr (fractionnaire) et cbxdRCFmVLPz8Bqy (entier).
    3470: {"type": "log", "allowed": [1, 1.5, 1.75, 2], "alias": {2: 1.5, 3: 2}},
    # The Coiled Altar : l'API numerote 1, 2, 3, 4 — verifie sur les 21 logs
    # servis par /timeline/3429/{5,4}/Priest/Holy, aucun n'emet de phase
    # fractionnaire. NSRT, lui, enchaine 1 -> 2 -> 2.5 -> 3 et s'arrete la.
    # Les deux decrivent le MEME combat, avec le meme nombre d'etapes dans le
    # meme ordre : la correspondance est donc determinee, 2->2, 3->2.5, 4->3.
    # L'ecart entre les etapes 3 et 4 du log vaut 37,5 a 38,7 s sur les quinze
    # logs mythiques — une etape courte de duree fixe, ce qu'est la 2.5.
    # Sans cet alias, les cooldonws de la derniere etape etaient comptes depuis
    # le debut de l'etape precedente, donc decales d'environ 38 secondes.
    3429: {"type": "log", "allowed": [1, 2, 2.5, 3], "alias": {2: 2, 3: 2.5, 4: 3}},
    # Kith'ix : verifie dans EncounterAlerts/MidnightS2/Kithix.lua, qui fait
    # `self.Phase = 2` puis `self:StartReminders(self.Phase)` sur un
    # ENCOUNTER_TIMELINE_EVENT_STATE_CHANGED annule. Seules les phases 1 et 2
    # sont atteintes au runtime : BossTimelines declare bien une phase 3
    # (360 s en Heroique, 420 s en Mythique) mais aucun code ne l'active, et
    # aucune capacite n'y est rattachee. `allowed` la plafonne donc a 2,
    # sinon les rappels d'apres 360 s partiraient dans un compartiment que
    # StartReminders n'ouvre jamais.
    3513: {"type": "log", "allowed": [1, 2]},
}


def resolve_log_phases(transitions, model):
    """[(ts_ms, phase_id)] -> [(debut_s, phase_NSRT)], phase 1 a 0 incluse.

    On utilise le `phase_id` que l'API donne, et NON la position dans la liste.
    C'etait le defaut de fond des versions precedentes : la position supposait
    que tous les reports annoncent les memes stages dans le meme ordre, ce qui
    est faux. Sur Nek'zali un report peut renvoyer [1.75, 2] sans 1.5 du tout,
    ou [2, 3] dans l'autre convention — dans les deux cas la 1re transition
    devenait "1.5" par position, donc fausse. `phase_id` porte de surcroit les
    sous-phases (1.75, 2.5) avec leur VRAI instant, la ou l'ancien code les
    devinait depuis un pull de reference.
    """
    if not model or model.get("type") == "none":
        return [(0.0, 1)]

    clean = []
    for ts, pid in transitions:
        try:
            pid = float(pid)
        except (TypeError, ValueError):
            continue
        clean.append((ts, pid))

    # Convention du report : une seule phase fractionnaire suffit a affirmer
    # qu'il numerote comme NSRT ; sinon on traduit depuis les stages WCL.
    fractional = any(not float(pid).is_integer() for _, pid in clean)
    alias = model.get("alias") or {}
    allowed = model.get("allowed")

    # MODELE NON BORNE : le `phase_id` du log ne dit PAS le numero de phase
    # NSRT, et s'y fier casse ces boss. Entombed Sentinels (3445) et The Lost
    # Explorers (3497) font, dans EncounterAlerts, `self.Phase = self.Phase + 1`
    # a chaque detection : NSRT COMPTE les transitions, il ne lit aucun
    # identifiant. Warcraft Logs, lui, ALTERNE les siens. Releve sur le pull
    # 7-phases de 七宝宝欺七七 (3445 Mythique) :
    #     log  : 1@0  2@46  1@64  2@155  1@163  2@254  1@263
    #     NSRT : 1@0  2@46  3@64  4@155  5@163  6@254  7@263
    # En reprenant l'identifiant du log, les quatre segments "phase 1" se
    # confondaient en une seule phase : leurs temps, relatifs a quatre origines
    # differentes, etaient tous ecrits en ph:1, et `phaseStarts[1]` ne gardait
    # que la DERNIERE origine (263 s). Degat visible dans l'addon : trois Hymne
    # divin a 0:21, 0:33 et 0:44 — un sort de 3 minutes de recharge lance trois
    # fois en 23 secondes. 391 des 471 variantes de ce boss portaient un
    # `phaseStarts` ou la phase 1 ne demarre pas a zero.
    if allowed is None:
        out, phase = [(0.0, 1)], 1
        for ts, _pid in clean:
            phase += 1
            out.append((ts / 1000.0, phase))
        out.sort()
        return out

    out = [(0.0, 1)]
    for ts, pid in clean:
        if not fractional and alias:
            pid = float(alias.get(int(pid), pid))
        # Hors du modele : on NE CREE PAS la transition. Les casts qui suivent
        # restent donc dans la derniere phase valide, avec un temps compte
        # depuis le debut de celle-ci. Ils se declenchent au bon instant, au
        # lieu d'etre ecrits dans une phase fantome et detruits a l'import.
        #
        # Un modele `allowed = None` n'est PAS borne, et ce n'est pas un oubli :
        # The Lost Explorers (3497) et Entombed Sentinels (3445) font
        # `self.Phase = self.Phase + 1` dans leur DetectPhaseChange, sans
        # plafond. Les versions precedentes coupaient ces boss au nombre de
        # phases declare par BossTimelines (5 pour 3497) : c'etait un plafond
        # emprunte a la timeline d'affichage, qui n'a rien a voir avec ce que
        # StartReminders ouvre reellement. Il est tombe avec BossTimelines.
        if allowed is not None and pid not in allowed:
            continue
        out.append((ts / 1000.0, pid))
    out.sort()
    return out


def nsrt_runtime_phase(seconds, resolved):
    """(phase NSRT, temps relatif au debut de cette phase).

    Le temps est relatif parce que NSRT remet le chrono a zero a chaque phase :
    StartReminders(phase) passe par HideAllReminders(), qui annule chaque timer
    en attente, puis ne replanifie que la phase qui commence.
    """
    phase, start = 1, 0.0
    for st, ph in resolved:
        if seconds >= st:
            phase, start = ph, st
        else:
            break
    return phase, max(seconds - start, 0.0)


def format_lua_phase(phase):
    """1.0 -> "1" mais 1.5 -> "1.5" (NSRT utilise des phases fractionnaires)."""
    return str(int(phase)) if float(phase).is_integer() else ("%g" % phase)


def log_phase_transitions(fight):
    """Normalise le champ `phases` d'un fight en une liste triee de
    transitions (ts_ms, phase_id).

    Format renvoye par l'API (confirme sur Timeline) :
        "phases": [ {"ts":165232,"phase_id":2}, {"ts":276147,"phase_id":3} ]
    - `ts` est en MILLISECONDES depuis le debut du combat ;
    - `phase_id` est la phase qui COMMENCE a cet instant ;
    - la phase 1 demarre toujours a ts=0. Une partie des reports la laissent
      implicite, une autre la liste explicitement ({"ts":0,"phase_id":1}) :
      on ne garde JAMAIS ce marqueur, cf. le commentaire dans la boucle.

    Certains reports renvoient des entrees SANS `phase_id` (ex. le report
    XptK2j9Fvb8mGBQV : [{"ts":189281},{"ts":303648}]). On retombe alors sur
    la position dans la liste (1re transition -> phase 2, 2e -> phase 3),
    ce qui correspond au comportement observe sur les reports complets.
    """
    transitions = []
    seen_ts = set()
    for idx, entry in enumerate(fight.get("phases") or []):
        ts = entry.get("ts")
        if ts is None:
            continue
        ts = int(ts)
        phase_id = entry.get("phase_id") or (idx + 2)
        # La phase 1 demarre toujours a 0 et elle est DEJA implicite dans le
        # modele (nsrt_runtime_phase prefixe la liste des debuts de stage par
        # 0.0). Une partie des reports la listent quand meme explicitement,
        # sous la forme {"ts":0,"phase_id":1}. La conserver ajoutait un second
        # 0 dans `starts`, et comme la recherche d'index garde le DERNIER
        # debut <= au cast, tout le combat se retrouvait decale d'une phase :
        # un cast a 37 s dans la phase 1 sortait en `ph:2 time:37`, et aucun
        # rappel n'etait plus jamais ecrit en phase 1. NSRT detruit
        # silencieusement les rappels d'une phase deja passee, donc la note
        # entiere devenait inerte.
        if ts <= 0:
            continue
        # Meme cause, autre forme : une premiere entree phase_id == 1 avec un
        # ts non nul reste un marqueur de debut de phase 1, pas une transition.
        if phase_id == 1 and not transitions:
            continue
        # Deux entrees au meme ts (stage + sous-stage annonces ensemble)
        # produiraient le meme decalage d'un cran.
        if ts in seen_ts:
            continue
        seen_ts.add(ts)
        transitions.append((ts, phase_id))
    transitions.sort()
    return transitions



def metric_for_spec(cls, spec):
    """dps pour DPS et tanks (confirme via DevTools), hps pour les
    soigneurs. Voir HEALER_SPECS ci-dessus."""
    if (cls, spec) in HEALER_SPECS:
        return "hps"
    return "dps"

# slug de boss (dans l'URL de la note) -> (EncounterID, nom affiché)
# Source : UI/BossData.lua de NSRT. Saison courante (Midnight S2) uniquement :
# les boss de la saison 1 ont ete retires, ils ne sont plus generes.
BOSSES = {
    "nymrissa-wavecaller": (3379, "Nymrissa Wavecaller"),
    "nekzali-the-soulcoiler": (3470, "Nek'zali the Soulcoiler"),
    "entombed-sentinels": (3445, "Entombed Sentinels"),
    "vashnik-the-malignant": (3455, "Vashnik the Malignant"),
    "the-lost-explorers": (3497, "The Lost Explorers"),
    "sszorak": (3420, "Sszorak"),
    "the-twin-fangs": (3421, "The Twin Fangs"),
    "the-coiled-altar": (3429, "The Coiled Altar"),
    "ulatek": (3492, "Ula'tek"),
    # Kith'ix : rencontre 3513, seul boss du raid "The Unbinding of Kith'ix".
    # Avant sa sortie je l'avais range comme 9e boss de The Venomous Abyss et
    # suppose qu'il partageait sa zone — c'etait faux, il a son propre raid.
    # "kith-ix" reste comme variante defensive : un slug sans
    # correspondance est sans effet.
    "kithix": (3513, "Kith'ix"),
    "kith-ix": (3513, "Kith'ix"),
}

# Ordre de KILL (pas l'EncounterID) pour chaque raid, utilisé pour trier
# les listes deroulantes de l'addon dans l'ordre "boss order" plutot que
# dans l'ordre numerique des EncounterID (qui n'a aucun rapport avec
# l'ordre de progression). Un boss absent de cette table est simplement
# trie par son EncounterID en dernier recours (voir key= plus bas et
# ENCOUNTER_KILL_ORDER dans Core/Core.lua, qui DOIT rester synchronise
# avec cette table).
BOSS_KILL_ORDER = {
    # The Venomous Abyss (saison 2) — cf. image officielle "Boss Order" :
    # Nek'zali -> (Entombed Sentinels / The Lost Explorers, en parallele)
    # -> (Vashnik the Malignant / Sszorak, en parallele) -> The Twin Fangs
    # -> The Coiled Altar -> Ula'tek.
    3470: 1,   # Nek'zali the Soulcoiler
    3445: 2,   # Entombed Sentinels
    3497: 3,   # The Lost Explorers
    3455: 4,   # Vashnik the Malignant
    3420: 5,   # Sszorak
    3421: 6,   # The Twin Fangs
    3429: 7,   # The Coiled Altar
    3492: 8,   # Ula'tek
    # The Unbinding of Kith'ix (saison 2) — un seul boss, donc premier
    # de SON raid. Le tri s'applique a la liste d'un raid a la fois,
    # il n'y a donc pas de conflit avec le 1 de Nek'zali.
    3513: 1,   # Kith'ix
}


def boss_sort_key(enc_id):
    """Cle de tri pour l'ordre d'affichage des boss dans une liste
    deroulante : ordre de kill connu (BOSS_KILL_ORDER) d'abord, puis repli
    sur l'EncounterID pour tout boss pas encore ajoute a la table (ex. un
    nouveau raid dont on n'a pas encore l'ordre officiel) — comportement
    identique a l'ancien tri numerique pour ces cas-la."""
    return (0, BOSS_KILL_ORDER[enc_id]) if enc_id in BOSS_KILL_ORDER else (1, enc_id)


def canonical_boss_name(enc_id, fallback):
    """Nom de boss stable pour un enc_id donné, utilisé pour nommer les
    fichiers Data/Timeline/<Boss>.lua.

    Les sources peuvent renvoyer des libellés différents pour le
    même boss (ex. "Chimaerus, the Undreamt God" vs le nom court
    "Chimaerus" utilisé par NSRT) : sans ça, le même enc_id produit
    deux noms de fichier différents selon la source, ce qui casse le lien
    visuel entre les deux dossiers pour un même boss. BOSSES (complété par
    sync_bosses_from_nsrt) reste la référence commune aux deux sources ;
    on n'utilise le nom propre à la source que si l'enc_id n'y figure pas.
    """
    for enc, name in BOSSES.values():
        if enc == enc_id:
            return name
    return fallback


RAID_NAMES = {
    "voidspire": "The Voidspire",
    "the-voidspire": "The Voidspire",
    "sporefall": "Sporefall",
    "march-on-queldanas": "March on Quel'Danas",
    "march-on-qualdanas": "March on Quel'Danas",
    "the-dreamrift": "The Dreamrift",
    "dreamrift": "The Dreamrift",
    "the-venomous-abyss": "The Venomous Abyss",
    "venomous-abyss": "The Venomous Abyss",
    # Variante de slug pour ce même deuxième raid de saison 2 — unifié sous le même nom d'affichage que ci-dessus plutôt
    # que de laisser apparaître le slug brut "the-tidebound-grotto".
    "the-tidebound-grotto": "The Tidebound Grotto",
    "tidebound-grotto": "The Tidebound Grotto",
    # Troisieme raid de la saison 2. Les deux slugs renvoient au meme nom
    # d'affichage, comme pour les raids ci-dessus.
    "the-unbinding-of-kithix": "The Unbinding of Kith'ix",
    "unbinding-of-kithix": "The Unbinding of Kith'ix",
    # Ula'tek est un BOSS dans The Venomous Abyss, pas un raid séparé.
    # "Vaults of Atal'Utek" (nom précédemment supposé ici) n'a jamais été
    # confirmé et est retiré.
    "curse-of-ulatek": "The Venomous Abyss",
    "curse-of-ula-tek": "The Venomous Abyss",
    "ulatek": "The Venomous Abyss",
}


# --- Source unique des top logs : Timeline -------------------------------
# Timeline lit Warcraft Logs et sert /zones, /specs, /spells et
# /spec_ranking. Lorrgs a ete entierement retire : il publiait avec plusieurs
# jours de retard (pas de Kith'ix deux jours apres la sortie du raid) et sa
# journalisation des capacites de boss repetait une meme incantation une fois
# par cible, ce qui noyait le deroulement affiche dans l'addon.
#
# Adresse : TIMELINE_DEFAULT ci-dessous, remplacable par --timeline-api
# ou par TIMELINE_API dans le .env.
#
# Certificat : le serveur est en HTTPS avec un certificat cree par Caddy
# (« tls internal »), que Python ne connait pas. Le script utilise la racine de
# Caddy UNIQUEMENT pour les requetes vers Timeline (Warcraft Logs garde la
# verification normale). Elle est cherchee dans cet ordre : --timeline-ca,
# TIMELINE_CA dans le .env, puis caddy-root.crt a cote du script.
#
# Au demarrage, /health est teste. S'il ne repond pas, l'etape des top logs
# est abandonnee proprement : il n'y a plus de source de secours, et mieux
# vaut conserver les donnees du run precedent que d'en ecrire des fausses.
TIMELINE_DEFAULT = "https://wowtools.fr/timeline/api"
TIMELINE_API = None          # renseigne dans main() si le service repond
TIMELINE_BASE = None         # adresse configuree (meme si injoignable)
TIMELINE_CA = None           # certificat racine de Caddy, ou None
SOURCE_LABELS = {"timeline": "Warcraft Logs via Timeline"}
SOURCE_COUNTS = defaultdict(int)  # timelines retenues par source


def tls_verify_for(url):
    """Verification TLS d'une URL : racine de Caddy pour Timeline seulement."""
    if TIMELINE_CA and TIMELINE_BASE:
        root = TIMELINE_BASE[:-4] if TIMELINE_BASE.endswith("/api") else TIMELINE_BASE
        if url.startswith(root):
            return TIMELINE_CA
    return True


def timeline_alive(base):
    """(True, "") si Timeline repond sur /health, sinon (False, raison)."""
    root = base[:-4] if base.endswith("/api") else base
    try:
        r = requests.get(root + "/health", timeout=5, headers=UA,
                         verify=tls_verify_for(root + "/health"))
        if r.status_code == 200:
            return True, ""
        return False, f"HTTP {r.status_code}"
    except requests.exceptions.SSLError:
        if TIMELINE_CA:
            return False, (f"certificat refuse, meme avec {TIMELINE_CA} "
                           f"(est-ce bien la racine de CE serveur Caddy ?)")
        return False, ("certificat HTTPS non reconnu. Recupere la racine de Caddy sur "
                       "le serveur (docker compose cp caddy:/data/caddy/pki/authorities/"
                       "local/root.crt ./caddy-root.crt) et pose caddy-root.crt a cote "
                       "de ce script")
    except requests.RequestException as exc:
        return False, f"injoignable ({exc.__class__.__name__})"


# Apres ce nombre d'echecs CONSECUTIFS de Timeline, on cesse de
# l'interroger pour le reste du run : sur ~800 requetes, continuer a attendre
# son delai a chaque appel couterait des dizaines de minutes.
def source_get(path, cache_hours):
    """GET d'une route Timeline. Renvoie (donnees, "timeline").

    Source unique : plus aucun repli. Une reponse vide est une reponse, et
    une panne est une panne — l'appelant decide quoi en faire.
    """
    if not TIMELINE_API:
        return None, "timeline"
    return api_fetch(TIMELINE_API + path, cache_hours)[0], "timeline"


# ---------------------------------------------------------------------------
# Export complet : un boss et une difficulte en UNE requete
# ---------------------------------------------------------------------------
# /api/v1/export/<encounterID>/<difficulte> renvoie TOUTES les spes d'un boss
# d'un coup. La route est reservee aux IP de RATE_LIMIT_ALLOW cote serveur
# (app/protect.py : export_allowed) ; une autre IP recoit un 403 et le script
# retombe alors sur /spec_ranking, une requete par spe, comme avant.
#
# Ce que ca change en nombre d'appels : 1 requete par boss et par difficulte,
# au lieu d'une par (boss, spe, difficulte). Avec les 40 spes servies par
# /specs, un boss passe de 80 requetes a 2.
#
# Les deux routes ne servent PAS le meme schema, et c'est tout l'objet de la
# conversion ci-dessous. L'export suit le format de la page d'analyse :
#   {"encounter": {"id", "name"}, "difficulty": 5, "all_spells": false,
#    "specs": {"<Classe>-<Spe>": {..., "logs": [...]}}, "spells": {...}}
#   un log : {"rank", "player", "amount", "report", "fight", "duration",
#             "phases": [{"t", "id"}], "casts": [[t_ms, spell_id]],
#             "boss": [[t_ms, spell_id]]}
# alors que tout le reste du script consomme le schema de /spec_ranking
# (reports -> fights -> players, phases en {"ts", "phase_id"}). On convertit
# donc vers CE schema : la suite du pipeline ne voit aucune difference.
TIMELINE_EXPORT = False        # True si /api/v1/export repond a cette IP
TIMELINE_EXPORT_INDEX = set()  # (encounterID, difficulte) exportables
EXPORT_CONSENSUS = True           # ajouter la variante « Plan consensus »
EXPORT_CONSENSUS_SHARE = 0.4      # cf. consensus_min_share dans config.yaml
EXPORT_DIFFICULTY_IDS = {"normal": 3, "heroic": 4, "mythic": 5}
EXPORT_STANDARD = True            # logs standard (--no-standard pour les retirer)
# Personal CD : timelines par spe et par boss, en Top logs comme en Standard
# logs (--mythic-logs / --heroic-logs). Le plan consensus des top logs vient
# en plus.
PERSONAL_LOGS = {"Mythic": 3, "Heroic": 2}
_EXPORT_CACHE = {}                # (enc, diffID) -> {slug de spe: format Lorrgs}

# Plan consensus : repris de app/analysis.py du service. L'export ne le fournit
# pas (c'est une route a part, /api/v1/consensus, une requete PAR SPE — ce qui
# annulerait tout le benefice de l'export), mais il se calcule entierement a
# partir des logs deja recus. Le calcul est donc refait ici A L'IDENTIQUE.
# >>> Si analysis.consensus() change cote service, mettre a jour ces trois
#     fonctions, sinon la variante consensus divergera de celle du site. <<<
CONSENSUS_GAP_MS = 15_000   # deux casts a plus de 15 s d'ecart = deux moments
CONSENSUS_MIN_LOGS = 3      # en dessous, pas de consensus

# Combats anormalement courts. Releve sur Nek'zali Heroique : 14 timelines, dont
# plusieurs Top #1, duraient 14 s pour une duree mediane de 213 s — de vrais
# logs, tres hauts au classement justement parce que le combat a ete bref,
# mais sans valeur comme plan (un seul « Wake of Ashes a 6 s »). Un combat
# plus court que SHORT_FIGHT_SHARE fois la duree MEDIANE des logs de la meme
# spe, du meme boss et de la meme difficulte est ecarte, et le log suivant du
# classement prend sa place. Le seuil vient des logs eux-memes ; sous
# SHORT_FIGHT_MIN_LOGS logs, pas de mediane fiable, donc pas de filtre.
# >>> Meme regle dans app/analysis.py du service (consensus). <<<
SHORT_FIGHT_SHARE = 0.4
SHORT_FIGHT_MIN_LOGS = 5
SHORT_FIGHTS = []           # (encID, difficulte, spe, joueur, duree_s, mediane_s)


def short_fight_limit(durations_ms):
    """Duree minimale (ms) d'un combat exploitable, ou None sans mediane fiable."""
    durs = [float(d) for d in durations_ms if d and float(d) > 0]
    if len(durs) < SHORT_FIGHT_MIN_LOGS:
        return None
    return SHORT_FIGHT_SHARE * statistics.median(durs)


def drop_short_fights(logs):
    """logs au format consensus ({"duration": ms, ...}) sans les combats trop courts."""
    limit = short_fight_limit(lg.get("duration") for lg in logs)
    if limit is None:
        return logs
    return [lg for lg in logs if (lg.get("duration") or 0) >= limit]


def _consensus_phase_of(t_ms, transitions):
    """(phase, debut de la phase en ms) pour un instant du combat."""
    phase, start = 1, 0
    for ts, pid in transitions:
        if t_ms >= ts:
            phase, start = pid, ts
    return phase, start


def consensus_plan(logs, min_share=EXPORT_CONSENSUS_SHARE):
    """logs : [{"duration": ms, "phases": [(ts_ms, id)], "casts": [(t_ms, sid)]}].

    Renvoie {"duration", "phases", "casts", "logs"} ou None. Les temps sont
    reconstruits comme debut median de la phase + temps median depuis le debut
    de cette phase : un plan ancre sur les phases reste juste meme quand les
    kills n'ont pas tous la meme duree.
    """
    logs = [lg for lg in drop_short_fights(logs) if lg.get("casts")]
    n = len(logs)
    if n < CONSENSUS_MIN_LOGS:
        return None
    need = max(CONSENSUS_MIN_LOGS, math.ceil(min_share * n))

    starts = {}
    for lg in logs:
        for ts, pid in lg.get("phases") or []:
            starts.setdefault(pid, []).append(ts)
    phase_start = {1: 0}
    phase_start.update({pid: int(statistics.median(v)) for pid, v in starts.items()
                        if len(v) * 2 >= n and pid != 1})

    buckets = {}
    for i, lg in enumerate(logs):
        tr = sorted(lg.get("phases") or [])
        for t, sid in lg["casts"]:
            ph, st = _consensus_phase_of(t, tr)
            buckets.setdefault((sid, ph), []).append((t - st, i))

    plan = []
    for (sid, ph), items in buckets.items():
        if ph not in phase_start:
            continue
        items.sort()
        groups, cur = [], [items[0]]
        for it in items[1:]:
            if it[0] - cur[-1][0] <= CONSENSUS_GAP_MS:
                cur.append(it)
            else:
                groups.append(cur)
                cur = [it]
        groups.append(cur)
        for g in groups:
            if len({i for _, i in g}) >= need:
                plan.append((phase_start[ph] + int(statistics.median(r for r, _ in g)), sid))

    if not plan:
        return None
    plan.sort()
    return {
        "duration": int(statistics.median(lg["duration"] for lg in logs)),
        "phases": sorted((ts, pid) for pid, ts in phase_start.items() if pid != 1),
        "casts": plan,
        "logs": n,
    }


def _export_spec_to_reports(spec_data, consensus=True):
    """Une spe de l'export -> le schema de /spec_ranking, consensus compris
    (sauf consensus=False : logs standard)."""
    logs = (spec_data or {}).get("logs") or []
    reports = []
    for lg in logs:
        phases = [{"ts": p.get("t"), "phase_id": p.get("id")}
                  for p in (lg.get("phases") or [])
                  if p.get("t") is not None and p.get("id") is not None]
        reports.append({
            "report_id": lg.get("report"),
            "fights": [{
                "fight_id": lg.get("fight"),
                "duration": lg.get("duration"),
                "phases": phases,
                # Frise du boss DE CE PULL, deja dedoublonnee par le service
                # (analysis.collapse_boss_casts) exactement comme pour
                # /spec_ranking : rien a refaire ici.
                "boss": {"casts": [{"ts": t, "id": sid}
                                   for t, sid in (lg.get("boss") or [])]},
                "players": [{
                    "name": lg.get("player"),
                    "total": lg.get("amount"),
                    "casts": [{"ts": t, "id": sid}
                              for t, sid in (lg.get("casts") or [])],
                }],
            }],
        })
    out = {"reports": reports}
    if not (consensus and EXPORT_CONSENSUS and reports):
        return out
    plan = consensus_plan(
        [{"duration": lg.get("duration") or 0,
          "phases": [(p.get("t"), p.get("id")) for p in (lg.get("phases") or [])],
          "casts": [(t, sid) for t, sid in (lg.get("casts") or [])]}
         for lg in logs],
        EXPORT_CONSENSUS_SHARE)
    if plan:
        # Meme forme que extra_reports de /spec_ranking : la frise du boss est
        # celle du rang 1, et le nom porte le nombre de logs concordants.
        out["extra_reports"] = [{
            "report_id": "consensus",
            "fights": [{
                "fight_id": 0,
                "duration": plan["duration"],
                "phases": [{"ts": ts, "phase_id": pid} for ts, pid in plan["phases"]],
                "boss": reports[0]["fights"][0]["boss"],
                "players": [{
                    "name": f"Plan consensus (top {plan['logs']})",
                    "total": None,
                    "casts": [{"ts": t, "id": sid} for t, sid in plan["casts"]],
                }],
            }],
        }]
    return out


def standard_plan_report(reports):
    """« Plan standard » : plan consensus calcule sur TOUS les logs standard
    recus (schema /spec_ranking), au meme format qu'un report. None sous
    CONSENSUS_MIN_LOGS logs concordants. Montre en mode « Standard logs »."""
    logs = []
    for rep in reports or []:
        try:
            fight = rep["fights"][0]
            casts = fight["players"][0].get("casts") or []
        except (KeyError, IndexError, TypeError):
            continue
        logs.append({
            "duration": fight.get("duration") or 0,
            "phases": [(p.get("ts"), p.get("phase_id")) for p in fight.get("phases") or []
                       if p.get("ts") is not None and p.get("phase_id") is not None],
            "casts": [(c.get("ts"), c.get("id")) for c in casts
                      if c.get("ts") is not None and c.get("id") is not None],
        })
    plan = consensus_plan(logs, EXPORT_CONSENSUS_SHARE)
    if not plan:
        return None
    return {
        "report_id": "standard-consensus",
        "fights": [{
            "fight_id": 0,
            "duration": plan["duration"],
            "phases": [{"ts": ts, "phase_id": pid} for ts, pid in plan["phases"]],
            # Frise du boss : celle du premier log standard.
            "boss": reports[0]["fights"][0].get("boss") or {"casts": []},
            "players": [{
                # Nom anglais, traduit a l'affichage par l'addon (UI.lua).
                "name": f"Standard plan ({plan['logs']} logs)",
                "total": None,
                "casts": [{"ts": t, "id": sid} for t, sid in plan["casts"]],
            }],
        }],
    }


def timeline_export_ready(base):
    """(True, raison) si /api/v1/export repond a cette IP. Remplit l'index."""
    url = base + "/v1/export"
    try:
        r = requests.get(url, timeout=20, headers=UA, verify=tls_verify_for(url))
    except requests.RequestException as exc:
        return False, f"injoignable ({exc.__class__.__name__})"
    if r.status_code == 403:
        return False, ("IP non autorisee — ajoute-la a RATE_LIMIT_ALLOW dans le "
                       ".env du service, ou lance ce script depuis le serveur")
    if r.status_code != 200:
        return False, f"HTTP {r.status_code}"
    try:
        rows = r.json()
    except ValueError:
        return False, "reponse non-JSON"
    if not isinstance(rows, list):
        return False, "schema inattendu (liste attendue)"
    for row in rows:
        try:
            TIMELINE_EXPORT_INDEX.add(
                (int(row["encounter_id"]), int(row["difficulty"])))
        except (KeyError, TypeError, ValueError):
            continue
    return True, f"{len(TIMELINE_EXPORT_INDEX)} couple(s) boss/difficulte"


def fetch_boss_export(enc, difficulty, cache_hours):
    """Toutes les spes d'un boss pour une difficulte, en une requete.

    Renvoie {slug de spe: donnees au format /spec_ranking}, {} si ce boss n'a
    rien a exporter, ou None quand l'export n'est pas utilisable — et c'est
    alors, et seulement alors, que l'appelant repart sur /spec_ranking.
    """
    diff_id = EXPORT_DIFFICULTY_IDS.get(str(difficulty).lower())
    if not (TIMELINE_EXPORT and TIMELINE_API) or diff_id is None:
        return None
    key = (enc, diff_id)
    if key in _EXPORT_CACHE:
        return _EXPORT_CACHE[key]
    # L'index dit deja quels couples existent : inutile d'aller chercher un
    # 404 pour chaque boss sans log dans cette difficulte.
    if TIMELINE_EXPORT_INDEX and key not in TIMELINE_EXPORT_INDEX:
        _EXPORT_CACHE[key] = {}
        return {}
    data, ok = api_fetch(f"{TIMELINE_API}/v1/export/{enc}/{diff_id}", cache_hours)
    if not ok:
        return None
    specs = (data or {}).get("specs")
    if data and not isinstance(specs, dict):
        print(f"[WARN] Export {enc}/{diff_id} : pas de cle 'specs' "
              f"(cles recues : {sorted(data)}) — retour au mode spe par spe.")
        return None
    out = {str(name).lower(): _export_spec_to_reports(spec)
           for name, spec in (specs or {}).items()}
    # Logs STANDARD (tranche standard : rangs 400 a 410 du classement de
    # chaque spe) : variantes en plus des top logs. Un service
    # trop ancien ignore `kind` et renverrait les top logs : sa reponse doit
    # porter kind = "standard", sinon rien n'est ajoute.
    if EXPORT_STANDARD:
        std, ok = api_fetch(f"{TIMELINE_API}/v1/export/{enc}/{diff_id}?kind=standard",
                            cache_hours)
        if ok and isinstance(std, dict) and std.get("kind") == "standard":
            for name, spec in (std.get("specs") or {}).items():
                # Dans l'ordre des rangs (400, 401...) : build_toplogs
                # garde les PERSONAL_LOGS premiers de chaque difficulte.
                reports = _export_spec_to_reports(
                    {"logs": (spec or {}).get("logs") or []}, consensus=False)["reports"]
                if reports:
                    out.setdefault(str(name).lower(), {"reports": []})[
                        "standard_reports"] = reports
        elif ok and std:
            print(f"[WARN] Export {enc}/{diff_id} : logs standard absents (service "
                  "Timeline antérieur à la v0.17 ?)")
    _EXPORT_CACHE[key] = out
    return out


def fetch_spec_ranking(sslug, bslug, enc, difficulty, metric, cache_hours):
    """Top logs d'une spe sur un boss. Renvoie (donnees, source).

    Passe par l'export du boss quand il est autorise (une requete pour toutes
    les spes), sinon par /spec_ranking (une requete par spe).
    """
    if not TIMELINE_API:
        return {}, "timeline"
    exported = fetch_boss_export(enc, difficulty, cache_hours)
    if exported is not None:
        return exported.get(sslug) or {}, "timeline"
    query = f"?difficulty={difficulty}&metric={metric}"
    data, _ok = api_fetch(
        f"{TIMELINE_API}/spec_ranking/{sslug}/{bslug}{query}", cache_hours)
    return data or {}, "timeline"


NSRT_BOSSDATA_URL = ("https://raw.githubusercontent.com/Reloe/"
                     "NorthernSkyRaidTools/main/NorthernSkyRaidTools/BossData.lua")


def slugify(name):
    s = name.lower()
    s = s.replace("&", "and").replace("'", "")
    s = re.sub(r"[^a-z0-9]+", "-", s).strip("-")
    return s


def normalize_name(name):
    return re.sub(r"[^a-z0-9]", "", (name or "").lower())


def load_dotenv(path=".env"):
    """Charge un .env minimal sans dépendance supplémentaire.

    Les variables déjà présentes dans l'environnement restent prioritaires.
    """
    if not os.path.isfile(path):
        return
    try:
        with open(path, encoding="utf-8") as env_file:
            for raw_line in env_file:
                line = raw_line.strip()
                if not line or line.startswith("#") or "=" not in line:
                    continue
                key, value = line.split("=", 1)
                key = key.strip()
                value = value.strip()
                if len(value) >= 2 and value[0] == value[-1] and value[0] in "\"'":
                    value = value[1:-1]
                if re.fullmatch(r"[A-Za-z_][A-Za-z0-9_]*", key):
                    os.environ.setdefault(key, value)
    except OSError as exc:
        print(f"[WARN] Impossible de lire {path} : {exc}")


def known_season_for_raid(raid_name):
    raid_norm = normalize_name(raid_name)
    matches = []
    for raid_slug, season in SEASONS.items():
        known_name = RAID_NAMES.get(raid_slug, raid_slug)
        known_norm = normalize_name(known_name)
        slug_norm = normalize_name(raid_slug)
        if raid_norm in {known_norm, slug_norm}:
            matches.append(season)
    return max(matches) if matches else None


# Rencontres telles que Timeline les sert (/api/v1/seasons), remplies a
# l'execution par sync_seasons_from_site. Source d'identite du script : id,
# nom, raid, saison. SITE_CURRENT_ENCOUNTER_IDS : boss de la saison courante
# du service (verification croisee avec NSRT).
SITE_ENCOUNTERS = {}
SITE_CURRENT_ENCOUNTER_IDS = set()

# Raid d'une rencontre. Warcraft Logs ne publie pas ce decoupage : sa "zone"
# est un conteneur de classements, et la 53 contient les trois raids de la
# saison 2. Table tenue a la main d'apres le Guide d'aventure du jeu ; un boss
# absent garde le nom de sa zone Warcraft Logs (visible, au pire mal range).
# L'addon affiche de toute facon le nom localise du Guide d'aventure.
RAID_BY_ENCOUNTER = {
    3470: "The Venomous Abyss",   # Nek'zali the Soulcoiler
    3445: "The Venomous Abyss",   # Entombed Sentinels
    3497: "The Venomous Abyss",   # The Lost Explorers
    3455: "The Venomous Abyss",   # Vashnik the Malignant
    3420: "The Venomous Abyss",   # Sszorak
    3421: "The Venomous Abyss",   # The Twin Fangs
    3429: "The Venomous Abyss",   # The Coiled Altar
    3492: "The Venomous Abyss",   # Ula'tek
    3379: "The Tidebound Grotto",  # Nymrissa Wavecaller
    3513: "The Unbinding of Kith'ix",  # Kith'ix
}


_RE_SEASON_NAME = re.compile(r"^\s*(.*?)\s*(?:season|saison)\s*(\d+)\b", re.I)


def season_from_name(name):
    """("Midnight", 3) pour "Midnight Season 3", nom d'une saison du
    config.yaml du service ; (None, None) si le nom ne porte pas de numero."""
    m = _RE_SEASON_NAME.match(name or "")
    if not m:
        return None, None
    return re.sub(r"[^A-Za-z0-9]", "", m.group(1)) or None, int(m.group(2))


def apply_current_season(current, expansion=None):
    """Saison courante pour tout le run : CURRENT_SEASON (liste NSRT de la
    saison) et NSRT_ALERT_DIRS (dossier EncounterAlerts/<Extension>S<n>)."""
    global CURRENT_SEASON, NSRT_ALERT_DIRS
    prefix = expansion or re.sub(r"S\d+$", "", NSRT_ALERT_DIRS[0])
    NSRT_ALERT_DIRS = [f"{prefix}S{current}"]
    CURRENT_SEASON = current


def sync_seasons_from_site(args):
    """Saisons et raids selon Timeline ; renvoie la saison courante.

    /api/v1/seasons donne les saisons du service (son config.yaml), la
    courante marquee `current`, chacune avec ses raids et leurs boss. Le
    NUMERO de saison vient du nom de la saison chez le service (« Midnight
    Season 3 » -> 3) ; a defaut, de SEASONS/RAID_NAMES par nom de raid.
    Changer de saison = passer la nouvelle saison en `current` dans le
    config.yaml du service, rien a modifier ici. Un raid ajoute en cours de
    saison est range dans la saison du service qui le contient : il ne fait
    jamais changer de saison.

    Les boss decouverts sont ajoutes a BOSSES plus tard, par
    add_site_bosses, apres la synchro NSRT (dont les noms courts gagnent).

    /api/v1/new-raids liste les raids que le service a reperes chez Warcraft
    Logs sans encore les suivre : a ajouter a une saison de son config.yaml.
    """
    fallback = CURRENT_SEASON
    if args.no_seasons_check:
        return args.current_season or fallback
    if not TIMELINE_API:
        print("[INFO] Timeline injoignable : saisons locales utilisées.")
        return args.current_season or fallback

    print("\n=== Raids et saisons (Timeline) ===")
    seasons, ok = api_fetch(f"{TIMELINE_API}/v1/seasons", args.cache_hours)
    if not ok or not isinstance(seasons, list) or not seasons:
        print("[WARN] Timeline : liste des saisons illisible — saisons "
              "locales utilisées.")
        return args.current_season or fallback

    # Saison COURANTE du site : tous ses boss, y compris ceux d'un raid que
    # nos tables ne connaissent pas encore (contenu neuf de la saison). Autres
    # saisons : les raids dont on connait la saison (nom de saison numerote
    # ou SEASONS), pour pouvoir ignorer leurs boss (ancien contenu).
    detected_seasons, unresolved = [], []
    site_current, site_expansion = None, None
    for season in seasons:
        if not isinstance(season, dict):
            continue
        is_current = bool(season.get("current"))
        expansion, season_no = season_from_name(season.get("name"))
        if is_current and season_no:
            site_current, site_expansion = season_no, expansion
        for raid in season.get("zones") or []:
            if not isinstance(raid, dict):
                continue
            raid_name = (raid.get("name") or "").strip()
            known = season_no or (known_season_for_raid(raid_name) if raid_name else None)
            if known is None and not is_current:
                continue
            encounters = [e for e in (raid.get("encounters") or [])
                          if isinstance(e, dict) and isinstance(e.get("id"), int)]
            for e in encounters:
                ename = (e.get("name") or "").strip()
                if not ename:
                    continue
                SITE_ENCOUNTERS[e["id"]] = {
                    "name": ename, "slug": slugify(ename),
                    "raid": raid_name, "season": known,
                }
                if is_current:
                    SITE_CURRENT_ENCOUNTER_IDS.add(e["id"])
            if not is_current:
                continue
            if known is None:
                unresolved.append((raid_name, len(encounters)))
            else:
                print(f"  [OK  ] {raid_name} : saison {known}, "
                      f"{len(encounters)} rencontre(s)")
                detected_seasons.append(known)

    if unresolved:
        print(f"  [WARN] {len(unresolved)} raid(s) de la saison courante de "
              f"Timeline sans numéro de saison (nom de saison sans « Season N » "
              f"et raid absent de SEASONS/RAID_NAMES) :")
        for raid_name, n in unresolved:
            print(f"       - \"{raid_name}\" ({n} rencontre(s))")
        print("       -> ses boss sont rangés dans la saison courante.")
    if not SITE_CURRENT_ENCOUNTER_IDS:
        print("[WARN] Timeline n'annonce aucun boss en saison courante.")

    # CHANGEMENT DE SAISON : la saison marquee `current` chez le service, par
    # son numero (« Midnight Season 3 »). A defaut de numero, les raids
    # CONNUS de SEASONS. Un raid ajoute en cours de saison (Kith'ix le 14
    # octobre) est dans la saison courante du service : pas de changement.
    current = (args.current_season or site_current
               or max(detected_seasons, default=fallback))
    apply_current_season(current, site_expansion)
    print(f"  Saison courante utilisée : {current} "
          f"(dossier NSRT : {', '.join(NSRT_ALERT_DIRS)})")

    # Raids repérés par le service chez Warcraft Logs, pas encore collectés.
    new_raids, ok = api_fetch(f"{TIMELINE_API}/v1/new-raids", args.cache_hours)
    for zone in (new_raids if ok and isinstance(new_raids, list) else []):
        if not isinstance(zone, dict):
            continue
        print(f"  [NOUVEAU RAID] {zone.get('name')} (zone Warcraft Logs "
              f"{zone.get('id')}, {len(zone.get('encounters') or [])} boss) : "
              f"repéré par Timeline mais pas encore collecté — l'ajouter à "
              f"une saison dans le config.yaml du service.")
    return current


def add_site_bosses(current):
    """Ajoute a BOSSES les boss de la saison courante servis par Timeline et
    absents de la table (nouveaux boss, nouvelle saison). Appele APRES
    sync_bosses_from_nsrt : pour un boss connu des deux, le nom NSRT reste
    celui des fichiers (canonical_boss_name)."""
    # Un boss d'une AUTRE saison est ignore. Un boss sans saison connue,
    # servi en saison courante par le site, est du contenu neuf : saison
    # courante.
    known_ids = {enc for enc, _ in BOSSES.values()}
    discovered = old_season_skipped = 0
    for enc_id, info in SITE_ENCOUNTERS.items():
        if info["season"] is not None and info["season"] != current:
            old_season_skipped += 1
            continue
        if (info["slug"] and enc_id not in known_ids
                and info["slug"] not in BOSSES):
            BOSSES[info["slug"]] = (enc_id, info["name"])
            known_ids.add(enc_id)
            discovered += 1
            if info["season"] is None:
                print(f"  [NOUVEAU] {info['name']} ({enc_id}), raid \"{info['raid']}\" "
                      f"inconnu : rangé dans la saison courante ({current}).")
    if discovered:
        print(f"  {discovered} rencontre(s) de la saison courante découverte(s) "
              f"sur Timeline et absente(s) de la table locale — ajoutées "
              f"automatiquement.")
    if old_season_skipped:
        print(f"  {old_season_skipped} rencontre(s) d'anciennes saisons ignorée(s).")


NSRT_CURRENT_ENCOUNTER_IDS = set()  # rempli par sync_bosses_from_nsrt()


def sync_bosses_from_nsrt(offline=False):
    """Complète BOSSES avec les boss connus de NSRT (nouveaux raids inclus).

    Reloe maintient NorthernSkyRaidTools/BossData.lua à chaque nouveau tier ;
    on en hérite. Les entrées manuelles de BOSSES restent prioritaires (elles
    couvrent les slugs du site qui diffèrent du nom du boss, ex.
    beloren-child-of-alar).

    Ce sont des NOMS de boss, pas des timelines : aucun instant n'en sort.
    --no-nsrt-fetch (offline=True) s'en tient à la table du script.
    """
    if offline:
        print("  --no-nsrt-fetch : liste des boss du script uniquement "
              f"({len({e for e, _ in BOSSES.values()})} boss).")
        return
    print("  téléchargement de la liste des boss depuis GitHub (NSRT)…")
    try:
        r = request_get(NSRT_BOSSDATA_URL, timeout=10)
        if r is None:
            return
        if r.status_code != 200:
            print(f"[WARN] BossData NSRT injoignable (HTTP {r.status_code}) — table locale seulement.")
            return
    except requests.RequestException as e:
        print(f"[WARN] BossData NSRT injoignable ({e}) — table locale seulement.")
        return
    # NSRT maintient à la main sa propre liste "saison courante" (voir
    # currentEncounterIDs dans BossData.lua) — un troisième signal
    # indépendant de WCL, tenu à jour par le mainteneur de NSRT
    # lui-même à chaque nouveau tier.
    #
    # Format actuel (verifie le 14/12/2026) : une liste par saison,
    #     NSI.EncounterIDsBySeason = { [1] = { 3176, -- Imperator Averzian ... },
    #                                  [2] = { 3379, ... }, [3] = { ... } }
    # NSRT y liste deja les boss de la saison SUIVANTE (annonces) : on ne
    # prend que la liste de NOTRE saison courante (CURRENT_SEASON), jamais
    # la plus haute. L'ancien format (currentEncounterIDs = {...}) reste lu
    # en repli.
    NSRT_CURRENT_ENCOUNTER_IDS.clear()
    by_season = re.search(r"EncounterIDsBySeason\s*=\s*\{(.*?)\n\}", r.text, re.S)
    if by_season:
        body = re.sub(r"--[^\n]*", "", by_season.group(1))   # commentaires = noms
        for season, ids in re.findall(r"\[(\d+)\]\s*=\s*\{([^}]*)\}", body):
            if int(season) == CURRENT_SEASON:
                NSRT_CURRENT_ENCOUNTER_IDS.update(int(n) for n in re.findall(r"\d+", ids))
    if not NSRT_CURRENT_ENCOUNTER_IDS:
        m = re.search(r"currentEncounterIDs\s*=\s*\{(.*?)\}", r.text, re.S)
        if m:
            NSRT_CURRENT_ENCOUNTER_IDS.update(
                int(n) for n in re.findall(r"\d+", re.sub(r"--[^\n]*", "", m.group(1))))
    if NSRT_CURRENT_ENCOUNTER_IDS:
        print(f"  {len(NSRT_CURRENT_ENCOUNTER_IDS)} rencontre(s) de la saison "
              f"{CURRENT_SEASON} selon NSRT.")

    # Seuls les boss de la SAISON COURANTE (selon NSRT) sont ajoutes : le
    # BossData de NSRT garde aussi ceux des saisons passees, qu'on ne genere
    # plus. Sans la liste "saison courante", on n'ajoute rien plutot que de
    # faire revenir l'ancienne saison.
    if not NSRT_CURRENT_ENCOUNTER_IDS:
        print("  [WARN] Liste \"saison courante\" absente du BossData de NSRT : "
              "aucun boss ajouté, table du script seulement.")
    added, skipped_old = 0, 0
    known_ids = {enc for enc, _ in BOSSES.values()}
    for enc_id, name in re.findall(r'\[(\d+)\]\s*=\s*"([^"]+)"', r.text):
        enc_id = int(enc_id)
        if enc_id not in NSRT_CURRENT_ENCOUNTER_IDS:
            skipped_old += enc_id not in known_ids
            continue
        slug = slugify(name)
        if enc_id not in known_ids and slug not in BOSSES:
            BOSSES[slug] = (enc_id, name)
            known_ids.add(enc_id)
            added += 1
    if added:
        print(f"  [SYNC] {added} boss de la saison courante ajoutés depuis le BossData de NSRT.")
    if skipped_old:
        print(f"  {skipped_old} boss de NSRT hors saison {CURRENT_SEASON} ignorés "
              "(saisons passées, ou suivante déjà annoncée).")
    print(f"  {len({e for e, _ in BOSSES.values()})} boss connus au total.")




# ---------------------------------------------------------------------------
# Requetes HTTP
# ---------------------------------------------------------------------------

UA = {"User-Agent": "NSRTAutoReminders-pipeline/0.2 (addon companion; contact via CurseForge)"}
SLEEP = 1.0
DEFAULT_CACHE_HOURS = 0


def request_get(url, timeout=30, attempts=3):
    """GET avec nouvelles tentatives pour erreurs réseau et HTTP temporaires."""
    last_error = None
    for attempt in range(1, attempts + 1):
        try:
            response = requests.get(url, timeout=timeout, headers=UA,
                                    verify=tls_verify_for(url))
            if response.status_code < 500 and response.status_code != 429:
                return response
            last_error = f"HTTP {response.status_code}"
        except requests.RequestException as exc:
            last_error = str(exc)
        if attempt < attempts:
            time.sleep(min(2 ** (attempt - 1), 4))
    print(f"[erreur réseau] {url} — {last_error or 'échec inconnu'}")
    return None


def cache_is_fresh(path, max_age_hours):
    if max_age_hours <= 0 or not os.path.exists(path):
        return False
    age = time.time() - os.path.getmtime(path)
    return age <= max_age_hours * 3600


# ---------------------------------------------------------------------------
# Génération du Lua
# ---------------------------------------------------------------------------

def lua_escape(s):
    """Texte sur pour une chaine Lua entre guillemets : antislash, guillemets
    et caracteres de controle (retours a la ligne compris) echappes. Un nom
    venu de l'API ne peut ainsi ni casser le fichier ni y ajouter du code."""
    out = []
    for ch in str(s):
        if ch == "\\":
            out.append("\\\\")
        elif ch == '"':
            out.append('\\"')
        elif ch == "\n":
            out.append("\\n")
        elif ch == "\r":
            out.append("\\r")
        elif ord(ch) < 32 or ord(ch) == 127:
            out.append(f"\\{ord(ch):03d}")
        else:
            out.append(ch)
    return "".join(out)


def lua_comment(s):
    """Texte sur une seule ligne pour un commentaire Lua « -- ... ». Un retour
    a la ligne venu de l'API (nom de boss ou de sort) ferait sinon du reste
    du texte du code Lua, execute chez tous les joueurs de l'addon."""
    return re.sub(r"[\x00-\x1f\x7f]+", " ", str(s or "")).strip()


def validate_plans(plans, encounter_names, source_label, allow_dense=False):
    """Contrôle les anomalies qui produiraient des timelines Lua inutilisables."""
    errors, warnings = [], []
    timeline_count = reminder_count = 0
    for (enc_id, difficulty, spec_id), variants in sorted(plans.items()):
        if enc_id not in encounter_names:
            errors.append(f"EncounterID {enc_id} sans nom")
        if difficulty not in {"Mythic", "Heroic"}:
            errors.append(f"{enc_id}/{spec_id} : difficulté invalide {difficulty!r}")
        if not isinstance(spec_id, int) or spec_id <= 0:
            errors.append(f"{enc_id} : specID invalide {spec_id!r}")
        if not variants:
            errors.append(f"{enc_id}/{difficulty}/{spec_id} : aucune timeline")
            continue
        for variant in variants:
            timeline_count += 1
            casts = variant.get("casts") or []
            if not casts:
                errors.append(
                    f"{enc_id}/{difficulty}/{spec_id}/{variant.get('name', '?')} : vide")
                continue
            if len(casts) > 300 and not allow_dense:
                warnings.append(
                    f"{enc_id}/{spec_id}/{variant.get('name', '?')} : "
                    f"{len(casts)} rappels (anormalement long)")
            seen = set()
            for cast in casts:
                # Les top logs produisent des casts (secondes, spellID, phase) depuis
                # l'ajout du support des phases ; l'ancien format est
                # (secondes, spellID). On accepte les deux plutot que de
                # supposer une forme unique — un unpack fige a 2 elements
                # plantait ici alors que TOUTES les donnees etaient deja
                # generees et ecrites correctement.
                if len(cast) >= 3:
                    seconds, spell_id, phase = cast[0], cast[1], cast[2]
                else:
                    seconds, spell_id, phase = cast[0], cast[1], 1
                reminder_count += 1
                if (
                    not isinstance(seconds, (int, float))
                    or isinstance(seconds, bool)
                    or seconds < -60
                    or seconds > 7200
                ):
                    warnings.append(
                        f"{enc_id}/{spec_id} : temps inhabituel {seconds!r}")
                if not isinstance(spell_id, int) or spell_id <= 0:
                    errors.append(
                        f"{enc_id}/{spec_id} : spellID invalide {spell_id!r}")
                # Les phases NSRT peuvent etre FRACTIONNAIRES (1.5, 1.75,
                # 2.5) : refuser les non-entiers rejetterait des donnees
                # parfaitement valides.
                if (not isinstance(phase, (int, float)) or isinstance(phase, bool)
                        or phase < 1):
                    errors.append(
                        f"{enc_id}/{spec_id} : phase invalide {phase!r}")
                # Le doublon se juge PAR PHASE : les temps repartent de zero
                # a chaque phase, donc (25s, phase 1) et (25s, phase 2) sont
                # deux rappels distincts, pas un duplicata.
                if (seconds, spell_id, phase) in seen:
                    warnings.append(
                        f"{enc_id}/{spec_id} : rappel dupliqué "
                        f"{seconds}/{spell_id} (phase {phase})")
                seen.add((seconds, spell_id, phase))

    print(f"\n=== Validation {source_label} ===")
    print(f"  {timeline_count} timelines, {reminder_count} rappels")
    for message in warnings[:25]:
        print(f"[WARN] {message}")
    if len(warnings) > 25:
        print(f"[WARN] … {len(warnings) - 25} avertissements supplémentaires")
    for message in errors:
        print(f"[ERR ] {message}")
    if errors:
        raise RuntimeError(
            f"Validation échouée : {len(errors)} erreur(s), aucun fichier produit.")
    print(f"  Validation réussie ({len(warnings)} avertissement(s)).")


def addon_root(args, out_file=None):
    """Dossier de l'addon : --addon-dir, sinon le dossier du fichier de sortie."""
    if args.addon_dir:
        return os.path.abspath(args.addon_dir)
    return os.path.dirname(os.path.abspath(out_file or args.out))


def ensure_toc_entry(hint_dir, entry):
    """Ajoute `entry` au .toc, juste avant Core\\Core.lua, si elle n'y est pas.

    Pour les fichiers qui ne dependent d'aucune source (Phases.lua,
    BossTimelines.lua, Spells.lua) : ils vivent HORS des blocs
    « # BEGIN <SOURCE> DATA », pour ne pas etre emportes par
    prune_stale_toc_entries quand une source ne genere rien."""
    toc_path = os.path.join(hint_dir, "NSRTAutoReminders.toc")
    if not os.path.isfile(toc_path):
        return
    with open(toc_path, encoding="utf-8") as f:
        toc = f.read()
    if entry in toc:
        return
    anchor = "Core\\Core.lua"
    toc = (toc.replace(anchor, entry + "\n" + anchor, 1) if anchor in toc
           else toc.rstrip("\n") + "\n" + entry + "\n")
    write_file_atomic(toc_path, toc)
    print(f"[OK  ] .toc : {entry} ajouté.")


def file_identity(path):
    """(uid, gid, mode) d'un fichier existant, ou None s'il n'existe pas."""
    if os.name != "posix":
        return None
    try:
        st = os.stat(path)
    except OSError:
        return None
    return st.st_uid, st.st_gid, stat_module.S_IMODE(st.st_mode)


def apply_identity(path, identity):
    """Repose proprietaire, groupe et droits sur un fichier qu'on vient de
    reecrire.

    L'ecriture est atomique (fichier temporaire puis os.replace), donc le
    fichier final est un NOUVEL inode : il porte l'utilisateur courant, son
    groupe principal et le umask, et perd ce qu'avait l'ancien. Concretement,
    un fichier `nino:root` en rw-rw-r-- revenait en `nino:nino` apres chaque
    generation, et en `root:root` si le script tournait en sudo — plus
    editable sans repasser en sudo.

    `identity` vient de file_identity() AVANT l'ecriture. A defaut (fichier
    cree pour la premiere fois), on herite du dossier parent, qui est le bon
    reperage dans tous les cas rencontres.

    Silencieux par conception : changer de groupe demande d'appartenir au
    groupe vise, et un echec ne doit jamais interrompre une generation.
    """
    if os.name != "posix":
        return
    uid = gid = mode = None
    if identity:
        uid, gid, mode = identity
    else:
        try:
            st = os.stat(os.path.dirname(os.path.abspath(path)) or ".")
            uid, gid = st.st_uid, st.st_gid
            # Droits alignes sur le dossier, bits d'execution retires : un
            # fichier neuf suit ainsi la convention du dossier (775 -> 664) au
            # lieu de dependre du umask de celui qui lance le script.
            parent_mode = stat_module.S_IMODE(st.st_mode)
            # Un dossier reprend les droits du parent tels quels ; un fichier
            # les reprend sans les bits d'execution (775 -> 664).
            mode = parent_mode if os.path.isdir(path) else parent_mode & 0o666
        except OSError:
            return
    # Lance en sudo : viser l'utilisateur reel plutot que root.
    try:
        if os.geteuid() == 0 and not identity:
            uid = int(os.environ.get("SUDO_UID", uid))
            gid = int(os.environ.get("SUDO_GID", gid))
    except (AttributeError, TypeError, ValueError):
        pass
    try:
        os.chown(path, uid, gid)
    except OSError:
        # Groupe inaccessible : au moins garder le proprietaire.
        try:
            os.chown(path, uid, -1)
        except OSError:
            pass
    if mode is not None:
        try:
            os.chmod(path, mode)
        except OSError:
            pass


def write_file_atomic(path, content):
    """Écriture atomique (fichier temporaire puis remplacement) : l'ancien
    fichier reste intact si l'écriture échoue. Sert à tous les fichiers
    générés (Data/*.lua, Index.lua, Register.lua, .toc)."""
    directory = os.path.dirname(os.path.abspath(path))
    # Tous les dossiers manquants, du plus profond au plus proche de la racine.
    # Les creer puis ne traiter que le dernier ne suffit pas : il heriterait
    # d'un parent cree a la meme seconde, donc deja mauvais. On les reprend
    # dans l'ordre inverse, chacun heritant d'un parent deja corrige.
    missing = []
    probe = directory
    while probe and not os.path.isdir(probe):
        missing.append(probe)
        parent = os.path.dirname(probe)
        if parent == probe:
            break
        probe = parent
    os.makedirs(directory, exist_ok=True)
    for created in reversed(missing):
        apply_identity(created, None)
    # Releve AVANT l'ecriture : apres os.replace l'ancien inode a disparu.
    identity = file_identity(path)
    temp_path = path + ".tmp"
    with open(temp_path, "w", encoding="utf-8", newline="\n") as output:
        output.write(content)
    # Pose l'identite sur le TEMPORAIRE : le remplacement reste atomique et le
    # fichier final n'existe jamais avec de mauvais droits, meme une fraction
    # de seconde.
    apply_identity(temp_path, identity)
    os.replace(temp_path, path)


# ---------------------------------------------------------------------------
# Main
# ---------------------------------------------------------------------------

# ---------------------------------------------------------------------------
# Source Timeline : top parses Warcraft Logs par spé et par boss
# ---------------------------------------------------------------------------

# Nombre d'observations en dessous duquel on ne tire aucune conclusion
# statistique d'une distribution (sert au reperage des phases volatiles).
PHASE_MIN_SAMPLES = 20

# Au-dela de cet ecart entre le pull le plus rapide et le plus lent, une
# transition de phase n'est pas pilotee par un minuteur et aucune valeur unique
# ne peut la representer. 20 s : Entombed Sentinels derive de 8 a 21 s et reste
# exploitable, Nek'zali s'etale sur 102 s et ne l'est pas.
PHASE_SPREAD_WARN = 20.0

_SPELL_META = None


def spell_meta_table(cache_hours):
    """{spell_id: {"cooldown": s, "name": str, "spell_type": str}} depuis
    /api/spells, l'endpoint dont le site se sert pour dessiner ses barres de
    cooldown. Une seule requete par execution.

    En cas d'echec on renvoie {} : le filtrage est alors simplement desactive,
    jamais bloquant.
    """
    global _SPELL_META
    if _SPELL_META is not None:
        return _SPELL_META
    _SPELL_META = {}
    data, _ = source_get("/spells", cache_hours)
    if not isinstance(data, dict):
        print("[WARN] /api/spells illisible : pas de contrôle de cooldown.")
        return _SPELL_META
    for key, entry in data.items():
        if not isinstance(entry, dict):
            continue
        try:
            sid = int(entry.get("spell_id") or key)
        except (TypeError, ValueError):
            continue
        try:
            cd = float(entry.get("cooldown") or 0)
        except (TypeError, ValueError):
            cd = 0.0
        # Duree de l'effet, servie par le meme endpoint. Elle ne sert pas au
        # filtrage, mais l'addon en a besoin pour dessiner la barre "effet
        # actif" a cote de la barre "en recharge", comme le fait le site.
        try:
            dur = float(entry.get("duration") or 0)
        except (TypeError, ValueError):
            dur = 0.0
        _SPELL_META[sid] = {
            "cooldown": cd,
            "duration": dur,
            "name": entry.get("name") or "",
            "spell_type": entry.get("spell_type") or "",
        }
    print(f"  {len(_SPELL_META)} sorts connus de Timeline (cooldowns)")
    return _SPELL_META


def is_foreign_cast(spell_id, meta):
    """True si ce sort n'est pas lance PAR le joueur classe.

    L'API fait figurer sur la timeline d'un joueur les externals qu'il a
    RECUS : verifie sur Innervate (29166), donne comme
    spell_type "other-externals" et present 14 fois chez des chamans
    restauration, qui ne peuvent pas le lancer. Un rappel demandant a un
    chaman d'appuyer sur Innervate n'a aucun sens.

    On ne filtre QUE sur cette valeur, seule categorie verifiee. Les types
    inconnus, vides ou non reconnus sont conserves : mieux vaut un rappel en
    trop qu'un bijou supprime parce que sa categorie ne nous disait rien.
    """
    stype = (meta.get(spell_id) or {}).get("spell_type") or ""
    return stype.startswith("other-external")


def api_fetch(url, cache_hours):
    """GET sur UNE racine d'API. Renvoie (donnees, ok).

    `ok` separe deux cas que l'ancien code confondait en renvoyant None :
      - ok=False : l'API n'a pas repondu correctement (reseau, code HTTP,
        corps non-JSON). C'est le seul cas qui justifie un repli.
      - ok=True avec donnees vides : l'API a repondu, et sa reponse est
        "rien". Un 404 ou des reports vides sont des REPONSES legitimes
        (une spe sans parse sur ce boss), pas des pannes. Replier dessus
        doublerait le nombre d'appels pour toutes les spes sans donnee.
    """
    # cache_hours <= 0 (defaut) : pas de cache DU TOUT — ni lecture, ni
    # ecriture, ni meme creation du dossier de cache.
    cache_dir = ".cache_timeline"
    cache_file = None
    if cache_hours > 0:
        os.makedirs(cache_dir, exist_ok=True)
        host = urllib.parse.urlparse(url).netloc
        key = re.sub(r"[^a-z0-9]+", "_", (host + "_" + url.split("/api/")[-1]).lower())
        cache_file = os.path.join(cache_dir, key + ".json")
        if cache_is_fresh(cache_file, cache_hours):
            try:
                with open(cache_file, encoding="utf-8") as f:
                    return json.load(f), True
            except (OSError, ValueError):
                print(f"[WARN] Cache invalide, nouveau téléchargement : {cache_file}")
    time.sleep(1.0)
    try:
        r = request_get(url)
    except Exception as e:
        print(f"[erreur] {url} — {e}")
        return None, False
    if r is None:
        return None, False
    if r.status_code == 404:
        data = {}
    elif r.status_code != 200:
        print(f"[http {r.status_code}] {url}")
        return None, False
    else:
        try:
            data = r.json()
        except ValueError:
            # Avant : échec avalé en silence (return None sans rien
            # afficher), ce qui donnait "0 spés" partout sans aucun indice
            # sur la cause réelle (ex. page de blocage anti-bot renvoyée
            # avec un code 200 mais un corps HTML au lieu de JSON).
            ctype = r.headers.get("Content-Type", "?")
            snippet = r.text[:200].replace("\n", " ") if r.text else "(vide)"
            print(f"[JSON invalide] {url}")
            print(f"    Content-Type: {ctype}")
            print(f"    Début de la réponse : {snippet!r}")
            return None, False
    if isinstance(data, dict) and "reports" not in data and "/spec_ranking/" in url:
        # Schéma inattendu pour cet endpoint précis : ni "reports" ni objet
        # vide franc. Peut signaler un changement de schéma côté API plutôt
        # qu'un vrai résultat vide — on le signale une fois plutôt que de
        # traiter ça silencieusement comme "aucun parse pour cette spé".
        print(f"[WARN] Pas de clé 'reports' dans la réponse de {url} "
              f"— clés reçues : {sorted(data.keys())}")
    # On ne met en cache que les résultats non vides, et seulement si le
    # cache est actif (cache_file non None). Un résultat vide (404, ou
    # JSON {}/[]) est souvent légitime (ex. un boss sans ranking pour
    # telle spé) mais peut aussi être une erreur transitoire (service
    # indisponible, rate-limit, endpoint temporairement cassé) — surtout sur les
    # endpoints critiques /zones et /specs. Ne pas le cacher évite qu'un
    # faux "vide" reste figé jusqu'à --cache-hours et bloque tout le build
    # derrière un message "aucune donnée" trompeur.
    if data and cache_file:
        with open(cache_file, "w", encoding="utf-8") as f:
            json.dump(data, f)
    return data, True


def _write_toplogs_boss_file(data_root, enc_id, plans, encounter_names):
    """Écrit le fichier Data/Timeline/<Boss>.lua d'UN SEUL boss (extrait de
    write_toplogs_boss_files pour pouvoir être appelé boss par boss, au fil
    de l'eau, plutôt qu'une seule fois à la toute fin — voir build_toplogs.
    Retourne le nom de fichier écrit."""
    base = slugify(canonical_boss_name(enc_id, encounter_names.get(enc_id, ""))) or f"encounter-{enc_id}"
    filename = f"{base}.lua"
    lines = [
        "-- Généré par NSRTAutoReminders-build.py — ne pas éditer.",
        "local ADDON_NAME, EP = ...",
        "EP.TimelinePlans = EP.TimelinePlans or {}",
        f"EP.TimelinePlans[{enc_id}] = {{ -- {lua_comment(encounter_names.get(enc_id, ''))}",
    ]
    # Mythic avant Heroic dans les données générées (et donc dans l'ordre
    # d'affichage du menu déroulant de l'addon) — un tri alphabétique brut
    # mettrait "Heroic" avant "Mythic".
    diffs = sorted(
        {d for (e, d, _) in plans if e == enc_id},
        key=lambda d: (0 if d == "Mythic" else 1, d))
    for diff in diffs:
        lines.append(f'    ["{diff}"] = {{')
        spec_ids = sorted({s for (e, d, s) in plans if e == enc_id and d == diff})
        for spec_id in spec_ids:
            lines.append(f"        [{spec_id}] = {{")
            for variant in plans[(enc_id, diff, spec_id)]:
                lines.append("            {")
                lines.append(f'                name = "{lua_escape(variant["name"])}",')
                lines.append(f'                author = "{lua_escape(variant["author"])}",')
                # Log standard (rangs 400 a 410 du classement de la spe) :
                # montre seulement en mode « Standard logs » de l'addon.
                if variant.get("standard"):
                    lines.append("                standard = true,")
                # Duree REELLE du combat, calculee sur les temps absolus et
                # transportee depuis build_toplogs. Depuis le passage aux
                # phases, c[0] est un temps RELATIF au debut de sa phase :
                # en prendre le max donnait la duree de la plus longue
                # phase, pas celle du combat. Sur un boss en 7 phases comme
                # The Lost Explorers, un log de 6 minutes s'affichait en
                # "1:14" et la timeline paraissait tronquee de moitie.
                duration = variant.get("duration") or max(
                    (c[0] for c in variant["casts"]), default=0)
                lines.append(f"                duration = {duration},")
                # Debut absolu de chaque phase dans ce log : permet a l'addon
                # d'afficher une piste chronologique correcte a partir de
                # temps qui sont, eux, relatifs a leur phase.
                starts = variant.get("phase_starts") or {}
                if starts:
                    pairs = ", ".join(
                        f"[{format_lua_phase(p)}] = {int(v)}"
                        for p, v in sorted(starts.items()))
                    lines.append(f"                phaseStarts = {{ {pairs} }},")
                packed = []
                for cast in variant["casts"]:
                    seconds, spell, phase = cast[0], cast[1], cast[2]
                    # spellID 0 : aucun sort reel (NSRT n'afficherait rien).
                    if not spell or int(spell) <= 0:
                        continue
                    packed.append(
                        f"{seconds},{format_lua_phase(phase)},{int(spell)}")
                lines.append(f'                r = "{";".join(packed)}",')
                lines.append("            },")
            lines.append("        },")
        lines.append("    },")
    lines.extend(("}", ""))
    write_file_atomic(os.path.join(data_root, filename), "\n".join(lines))
    return filename


def write_toplogs_boss_files(output_hint, plans, raids_order, current_season,
                             plans_raid_map, encounter_names, raid_metadata,
                             addon_dir=None):
    """Écrit les données des top logs : un fichier Lua par boss
    (Data/Timeline/<Boss>.lua), regroupant toutes les spés et difficultés de
    ce boss. Régénère systématiquement tous les fichiers de boss présents dans
    plans et supprime les fichiers orphelins (boss retiré). Le bloc
    « # BEGIN TOPLOGS DATA » du .toc est reconstruit à partir de
    Data/Timeline/*.lua. (Les restes de l'ancienne source Lorrgs sont
    retirés au début du run par migrate_lorrgs_layout.)

    Les fichiers par boss ont déjà été écrits au fil de l'eau par
    build_toplogs (voir _write_toplogs_boss_file) : les réécrire ici est sans
    effet (mêmes données) mais garantit un état cohérent même si l'écriture
    incrémentale a été sautée pour une raison quelconque. Cette fonction
    reste seule responsable d'Index.lua, du nettoyage des orphelins, de
    Register.lua et du .toc, qui n'ont de sens qu'une fois TOUS les boss
    connus (pas boss par boss)."""
    hint_dir = os.path.abspath(addon_dir) if addon_dir else os.path.dirname(os.path.abspath(output_hint))
    data_root = os.path.join(hint_dir, "Data", "Timeline")
    os.makedirs(data_root, exist_ok=True)

    index = [
        "-- Généré par NSRTAutoReminders-build.py — ne pas éditer.",
        "-- Source : Timeline (Top Logs)",
        "local ADDON_NAME, EP = ...",
        "EP.TimelineRaid = {",
    ]
    ordered = (
        [r for r in raids_order
         if raid_metadata.get(r, {}).get("season") == current_season]
        + [r for r in raids_order
           if raid_metadata.get(r, {}).get("season") != current_season]
    )
    for raid in ordered:
        encs = sorted(
            (e for e in encounter_names if plans_raid_map.get(e) == raid),
            key=boss_sort_key)
        meta = raid_metadata.get(raid, {})
        index.append(
            f'    {{ name = "{lua_escape(raid)}", '
            f'season = {meta.get("season") or 0}, '
            f'current = {"true" if meta.get("season") == current_season else "false"}, '
            f'encounters = {{ {", ".join(map(str, encs))} }} }},')
    index.extend(("}", "EP.TimelineEncounterNames = {"))
    for enc_id in sorted(encounter_names):
        index.append(f'    [{enc_id}] = "{lua_escape(encounter_names[enc_id])}",')
    index.extend(("}", ""))
    write_file_atomic(os.path.join(data_root, "Index.lua"), "\n".join(index))

    kept_filenames = set()
    encs_with_fresh_data = {e for (e, _, _) in plans}
    all_known_encs = sorted(encounter_names.keys())
    for enc_id in all_known_encs:
        base = slugify(canonical_boss_name(enc_id, encounter_names.get(enc_id, ""))) or f"encounter-{enc_id}"
        filename = f"{base}.lua"
        kept_filenames.add(filename)
        if enc_id in encs_with_fresh_data:
            _write_toplogs_boss_file(data_root, enc_id, plans, encounter_names)
        # Sinon (boss amorcé depuis un Index.lua précédent mais pas encore
        # retraité par CETTE exécution) : le fichier existant est déjà
        # correct — on le laisse tel quel plutôt que de l'écraser avec un
        # bloc EP.TimelinePlans[enc_id] vide, ce qui perdrait ses données.

    for existing in os.listdir(data_root):
        if existing in ("Index.lua", "Register.lua"):
            continue
        if existing.endswith(".lua") and existing not in kept_filenames:
            os.remove(os.path.join(data_root, existing))

    register = f"""local ADDON_NAME, EP = ...
EP.RegisterSource({{
    id = "timeline",
    label = "Personal CD",
    GeneratedAt = "{datetime.date.today().isoformat()}",
    CurrentSeason = {current_season},
    Raid = EP.TimelineRaid,
    EncounterNames = EP.TimelineEncounterNames,
    Plans = EP.TimelinePlans,
}})
"""
    write_file_atomic(os.path.join(data_root, "Register.lua"), register)

    toc_entries = [r"Data\Timeline\Index.lua"]
    for filename in sorted(kept_filenames):
        toc_entries.append(os.path.join("Data", "Timeline", filename).replace(os.sep, "\\"))
    toc_entries.append(r"Data\Timeline\Register.lua")

    toc_path = os.path.join(hint_dir, "NSRTAutoReminders.toc")
    if os.path.isfile(toc_path):
        with open(toc_path, encoding="utf-8") as f:
            toc = f.read()
        begin, end = "# BEGIN TOPLOGS DATA", "# END TOPLOGS DATA"
        block = begin + "\n" + "\n".join(toc_entries) + "\n" + end
        if begin in toc and end in toc:
            toc = re.sub(
                re.escape(begin) + r".*?" + re.escape(end), lambda _: block, toc, flags=re.S)
        else:
            anchor = "Sources.lua"
            toc = toc.replace(anchor, anchor + "\n" + block, 1) if anchor in toc else (
                toc.rstrip("\n") + "\n" + block + "\n")
        write_file_atomic(toc_path, toc)
    else:
        write_file_atomic(
            os.path.join(data_root, "TOC_entries.txt"),
            "\n".join(toc_entries) + "\n")
        print(
            f"  [ATTENTION] Aucun NSRTAutoReminders.toc trouvé dans "
            f"{hint_dir} — le .toc N'A PAS été mis à jour automatiquement. "
            f"La liste des fichiers a été écrite dans "
            f"{os.path.join(data_root, 'TOC_entries.txt')} à défaut. "
            f"Relance avec --addon-dir pointant vers le dossier de l'addon "
            f"en jeu pour que ce soit fait automatiquement la prochaine fois."
        )

    return data_root, len(toc_entries) - 2


# Debuts de phase REELLEMENT observes dans les top logs, par (encID,
# difficulte, phase) -> [secondes]. Rempli pendant build_toplogs, consomme par
# write_phase_table : la mediane des vrais pulls est la seule reference
# pour les notes completes, la ou BossTimelines n'etait qu'UN pull
# enregistre a la main. Ecart mesure sur Nek'zali Mythique : la table figee
# annonce l'intermission a 197,9 s, les logs la placent entre 102 et 163 s.
OBSERVED_PHASE_STARTS = defaultdict(list)


def build_toplogs(args):
    out_file = args.out
    current = args.current_season

    # Calculé ici (même logique que dans write_toplogs_boss_files) pour
    # pouvoir écrire chaque boss — ET tenir Index.lua/Register.lua/.toc à
    # jour — au fil de l'eau, dès que ses spés sont toutes traitées, plutôt
    # que d'attendre la toute fin de l'étape 3/3. Avant : une interruption
    # (Ctrl+C, erreur réseau fatale) pendant l'étape 3/3 perdait TOUT le
    # travail déjà fait, même si 8 boss sur 9 avaient déjà répondu — rien
    # n'était écrit avant la fin de la boucle complète, y compris le .toc
    # qui ne référençait donc jamais les boss fraîchement traités tant que
    # le run entier n'avait pas fini.
    hint_dir = addon_root(args, out_file)
    data_root = os.path.join(hint_dir, "Data", "Timeline")

    # Les phases d'une timeline viennent du log lui-meme (phase_id + ts).
    # Les bornes servies aux notes importees (Data/Phases.lua) en sont la
    # mediane, relevee ici dans OBSERVED_PHASE_STARTS — voir
    # write_phase_table. Aucune table de reference n'intervient.

    print("\n=== Étape 1/3 : boss et raids (Timeline) ===")
    zones, _ = source_get("/zones", args.cache_hours)
    zones = zones or []
    zone_list = zones.get("zones", []) if isinstance(zones, dict) else zones
    boss_info = {}    # slug -> (encID, nom, raid, saison)
    for z in zone_list:
        zname = z.get("name") or "?"
        # normalisation agressive (sans tirets ni apostrophes) pour matcher
        # "March on Quel'Danas" avec notre slug "march-on-queldanas"
        z_norm = re.sub(r"[^a-z0-9]", "", zname.lower())
        season, raid_name = 0, zname
        for known_slug, known_season in SEASONS.items():
            if known_slug.replace("-", "") in z_norm:
                season = known_season
                raid_name = RAID_NAMES.get(known_slug, zname)
        for b in z.get("bosses", []):
            slug = b.get("full_name_slug")
            enc = b.get("id")
            name = b.get("full_name") or b.get("name")
            if slug and enc:
                # Nom de zone inconnu : on rattache par ID de rencontre
                # plutot que de laisser la saison a 0 (voir ENCOUNTER_SEASONS).
                boss_season = season or ENCOUNTER_SEASONS.get(enc, 0)
                # Toujours inconnu : les saisons de Timeline tranchent.
                # Raid connu de nos tables -> sa saison ; raid inconnu de la
                # saison courante du site -> contenu ajoute en cours de
                # saison, donc saison COURANTE (jamais la suivante). Absent
                # du site (ou saisons non lues) : 0, ignore comme avant.
                site = SITE_ENCOUNTERS.get(enc)
                if not boss_season and site:
                    boss_season = site["season"] if site["season"] is not None else current
                if boss_season and not season:
                    print(f"  [INFO] {name} rattaché à la saison "
                          f"{boss_season} par son ID ({enc}) — zone "
                          f"\"{zname}\" absente de SEASONS.")
                # Le raid vient de RAID_BY_ENCOUNTER ; le nom de
                # zone de l'API des top logs n'est qu'un repli, car il suit
                # le decoupage de Warcraft Logs et peut couvrir plusieurs
                # raids a la fois.
                # Boss neuf (absent de la table) : le raid que lui donne la
                # saison du service, plus juste que la zone Warcraft Logs.
                boss_raid = (RAID_BY_ENCOUNTER.get(enc)
                             or (site or {}).get("raid") or raid_name)
                boss_info[slug] = (enc, name, boss_raid, boss_season)
    if not boss_info:
        raise SourceBuildAborted(
            "Timeline : aucune donnée de zones. Copie ce message à Claude.")
    print(f"  {len(boss_info)} boss connus, {len(zone_list)} raids")

    dropped = sum(1 for v in boss_info.values() if v[3] == 0)
    boss_info = {s: v for s, v in boss_info.items() if v[3] != 0}
    if dropped:
        print(f"  {dropped} boss d'anciennes extensions ignorés (hors Midnight)")
    if (args.season or "current") != "all":
        boss_info = {s: v for s, v in boss_info.items() if v[3] == current}
        print(f"  filtre saison courante ({current}) : {len(boss_info)} boss retenus")
    if args.raid:
        boss_info = {s: v for s, v in boss_info.items() if args.raid in v[2].lower()}

    print("\n=== Étape 2/3 : spécialisations ===")
    specs, _ = source_get("/specs", args.cache_hours)
    specs = specs or []
    spec_list = specs.get("specs", []) if isinstance(specs, dict) else specs
    spec_slugs = {}   # slug -> (specID, metric)
    for s in spec_list:
        slug = s.get("full_name_slug", "")
        cls, _, spec = slug.partition("-")
        spec_id = SPEC_IDS.get((cls, spec)) or SPEC_IDS.get((cls, spec.replace("-", "")))
        if spec_id:
            spec_slugs[slug] = (spec_id, metric_for_spec(cls, spec))
        elif cls == "other":
            pass  # pseudo-catégories (externals/potions/trinkets), pas des spés
        else:
            print(f"[WARN] Spé inconnue : {slug} (à ajouter dans SPEC_IDS)")
    print(f"  {len(spec_slugs)} spécialisations")

    print(f"\n=== Étape 3/3 : top parses ({len(boss_info)} boss x {len(spec_slugs)} spés) ===")
    plans = defaultdict(list)
    plans_raid, enc_names, raids_meta = {}, {}, {}
    raids_order = []
    warned_no_phases = set()
    warned_refused = set()
    # Phases reellement emises par boss, pour le controle de coherence en fin
    # de boss : les boss dont "allowed" vaut None ne sont pas bornes, donc un
    # log qui annonce plus de phases que NSRT n'en gere (The Lost Explorers
    # monte a phase_id 7 alors que NSRT n'en connait que 5) produit des rappels
    # dans une phase que StartReminders n'ouvre peut-etre jamais.
    phases_emitted = defaultdict(set)
    # Casts ecartes parce que le sort etait encore en recharge, et un exemple
    # par sort pour que le resume de fin soit verifiable.
    foreign_dropped = 0
    foreign_examples = {}
    spell_meta = spell_meta_table(args.cache_hours)

    # Amorcage : les boss pas encore retraites par la boucle ci-dessous
    # doivent figurer dans Index.lua/.toc, sinon chaque ecriture
    # incrementale les ferait disparaitre (et le nettoyage des orphelins
    # supprimerait leurs fichiers) jusqu'a ce que leur tour vienne.
    #
    # L'amorcage vient de `boss_info`, c'est-a-dire la REPONSE DU JOUR de
    # /zones — et NON de l'Index.lua du run precedent.
    #
    # C'est la correction d'un vrai defaut : le rattachement boss -> raid
    # n'etait reecrit que si le boss avait rendu au moins une spe ce run
    # (`if not added_any: continue`). Un boss liste par l'API mais sans
    # parse exploitable gardait donc, indefiniment, le raid du run
    # precedent, et une erreur de classement devenait permanente : seul un
    # effacement manuel d'Index.lua en sortait.
    for enc, bname, raid_name, season in sorted(boss_info.values()):
        enc_names[enc] = bname
        plans_raid[enc] = raid_name
        raids_meta[raid_name] = {"season": season}
        if raid_name not in raids_order:
            raids_order.append(raid_name)

    # Repli Mythic -> Heroic : un raid tout juste sorti (contenu "current")
    # peut n'avoir aucun log Mythic pendant plusieurs semaines,
    # le temps que les guildes progressent, alors que l'Héroïque est déjà
    # bien fourni. Avant : difficulté "mythic" figée en dur, donc un raid
    # en cours de progression Mythic ne remontait STRICTEMENT rien (0 spés
    # partout) même quand des données Héroïque existaient bel et bien.
    # --difficulty force une difficulté unique (comportement explicite,
    # pas de repli) ; sans l'option, on tente mythic puis heroic par
    # boss/spé et on garde ce qui répond.
    if args.difficulty:
        difficulties_to_try = [args.difficulty]
    else:
        difficulties_to_try = ["mythic", "heroic"]

    for bslug, (enc, bname, raid, season) in sorted(boss_info.items()):
        for sslug, (spec_id, metric) in sorted(spec_slugs.items()):
            added_any = False
            # On garde les DEUX difficultés séparément (au lieu de choisir
            # Mythic OU Heroic) : --top logs de chaque, l'une n'excluant
            # plus l'autre. Utile tant qu'une progression Mythic est encore
            # naissante — les logs Heroic (souvent plus stables/nombreux à
            # ce stade) restent visibles à côté des Mythic dans l'addon
            # plutôt que d'être totalement écartés dès qu'un seul parse
            # Mythic existe.
            for difficulty in difficulties_to_try:
                # &metric=... est requis par l'API depuis Midnight S2 —
                # confirme via l'onglet Reseau du navigateur (la requete
                # reelle envoyee par lorrgs.io est bien
                # ".../entombed-sentinels?difficulty=heroic&metric=dps").
                # Sans ce parametre l'API repond 200 avec un JSON valide
                # mais "reports": [] — pas d'erreur, juste un resultat vide
                # qui donnait "0 spes" partout sans aucun indice. dps pour
                # les DPS/tanks, hps pour les soigneurs (voir metric plus
                # haut), sinon l'API semble ignorer les logs de heal.
                data, source = fetch_spec_ranking(
                    sslug, bslug, enc, difficulty, metric, args.cache_hours)
                reports = (data or {}).get("reports") or []
                # Une spe peut n'avoir que des logs standard (ou que des top
                # logs) : on continue tant que l'un des deux existe.
                if not reports and not (data or {}).get("standard_reports"):
                    continue
                SOURCE_COUNTS[source] += 1
                used_difficulty = difficulty.capitalize()
                # Rang REEL de chaque log dans le classement, conserve meme
                # quand un log mieux classe est ecarte (combat trop court) :
                # « Top #2 » reste le 2e du classement, pas le 1er retenu.
                ranked = list(enumerate(reports, start=1))
                durations = []
                for _, rep_ in ranked:
                    try:
                        durations.append(rep_["fights"][0].get("duration") or 0)
                    except (KeyError, IndexError, AttributeError):
                        durations.append(0)
                limit = short_fight_limit(durations)
                if limit is not None:
                    kept = []
                    for (rank_, rep_), dur in zip(ranked, durations):
                        if dur and dur < limit:
                            try:
                                who = rep_["fights"][0]["players"][0].get("name")
                            except (KeyError, IndexError, AttributeError):
                                who = "?"
                            SHORT_FIGHTS.append((enc, used_difficulty, spec_id, who,
                                                 round(dur / 1000),
                                                 round(limit / SHORT_FIGHT_SHARE / 1000)))
                            continue
                        kept.append((rank_, rep_))
                    ranked = kept
                # Top logs : 3 en Mythique, 2 en Heroique (PERSONAL_LOGS) ;
                # --top N force le meme nombre partout (0 = tout garder).
                if args.top is not None:
                    top_n = args.top if args.top > 0 else len(ranked)
                else:
                    top_n = PERSONAL_LOGS.get(used_difficulty, 3)
                selected = ranked[:top_n]
                # Timeline ajoute un « Plan consensus » : les moments communs
                # a la majorite du top, plus fiables que le plan d'un seul joueur.
                # Il vient en plus des --top logs, sans en prendre la place.
                if source == "timeline" and not args.no_consensus:
                    selected += [(None, r) for r in (data or {}).get("extra_reports") or []]
                # Logs STANDARD : rangs 400 a 410 du classement de la spe
                # (fetch_boss_export), les PERSONAL_LOGS premiers. Marques
                # `standard = true` : l'addon ne les montre qu'en mode
                # « Standard logs ». Rang note
                # « S1 », « S2 » : ni short_fight_limit (leur duree est
                # normale pour eux) ni les tables de phases et de deroulement
                # du boss, calees sur les top logs.
                std_n = PERSONAL_LOGS.get(used_difficulty, 3)
                std_reports = (data or {}).get("standard_reports") or []
                selected += [(f"S{i}", r) for i, r in enumerate(std_reports[:std_n], start=1)]
                # « Plan standard » : les moments communs a la majorite des
                # logs standard (tous, pas seulement les std_n affiches), en
                # plus d'eux. Rang « SP » : variante standard, sans numero.
                if source == "timeline" and not args.no_consensus and std_reports:
                    plan_rep = standard_plan_report(std_reports)
                    if plan_rep:
                        selected.append(("SP", plan_rep))
                for rank, report in selected:
                    standard = isinstance(rank, str)
                    try:
                        fight = report["fights"][0]
                        player = fight["players"][0]
                        casts = player.get("casts") or []
                    except (KeyError, IndexError):
                        continue
                    # Modele de phases RUNTIME : il ne sert plus qu'a savoir
                    # QUELLES phases NSRT peut atteindre et a traduire la
                    # convention du report ; les instants viennent du log
                    # lui-meme (phase_id + ts). Un boss absent de la table est
                    # traite comme "aucune phase" (tout en ph:1, temps
                    # absolus) : comportement d'avant les phases, sans risque
                    # de produire des rappels injouables.
                    model = phase_model_for(enc)
                    if model is None and enc not in warned_no_phases:
                        warned_no_phases.add(enc)
                        print(f"[WARN] {bname} : aucune donnee de phase chez NSRT — "
                              f"tout en phase 1 (temps absolus).")
                    # Controle avant usage : un log dont les phases ne se
                    # rangent pas dans le modele NSRT est ecarte (voir
                    # phase_refusal) au lieu d'etre devine.
                    transitions = log_phase_transitions(fight)
                    check = PHASE_CHECK[enc]
                    check[0] += 1
                    check[2].update(out_of_model_phases(transitions, model))
                    refusal = phase_refusal(enc, transitions, model)
                    if refusal:
                        check[1] += 1
                        if enc not in warned_refused:
                            warned_refused.add(enc)
                            print(f"[REFUS] {bname} : {refusal}. Logs ecartes ; "
                                  f"ajouter ce boss a NSRT_RUNTIME_PHASES.")
                        continue
                    # Phases REELLES de ce log : instants ET numeros donnes
                    # par l'API, traduits dans la convention NSRT.
                    resolved = resolve_log_phases(transitions, model)
                    for start_s, ph in resolved:
                        if start_s > 0 and not standard:
                            OBSERVED_PHASE_STARTS[
                                (enc, used_difficulty, ph)].append(start_s)
                    # Capacites du boss DANS CE LOG : instants reels, pas une
                    # table de reference. Ne sert qu'a construire le
                    # deroulement affiche a cote des rappels (BossTimelines) :
                    # aucun rappel n'est rattache a une capacite, faute de
                    # donnee etablissant ce lien.
                    #
                    # DEDOUBLONNAGE EXACT sur le couple (ts, id). Une capacite
                    # qui touche tout le raid est journalisee une fois PAR
                    # CIBLE, au meme horodatage a la milliseconde pres : sur
                    # Nek'zali Heroique, le sort 1297624 apparait 31 fois a
                    # ts=3037 puis 12 fois a ts=4049. Numerotees par
                    # occurrence, ces 43 lignes devenaient "Brulure rituelle
                    # (1)" a "(43)" en deux secondes dans l'addon.
                    #
                    # Ce n'est pas une tolerance : les horodatages sont
                    # IDENTIQUES, donc c'est la meme incantation, pas deux.
                    # On garde un `set` plutot qu'une fenetre, pour ne jamais
                    # fusionner deux incantations reellement distinctes.
                    #
                    # (Le Mythique de ce meme boss n'a pas le defaut — 12
                    # incantations en tout. Avoir mesure sur le Mythique seul
                    # m'avait fait conclure a tort qu'il n'y avait rien a
                    # dedoublonner.)
                    boss_casts = sorted({
                        (c.get("ts"), c.get("id"))
                        for c in ((fight.get("boss") or {}).get("casts") or [])
                        if c.get("ts") is not None and c.get("id") is not None})
                    # Deroulement du boss, pour l'afficher a cote des rappels.
                    # Numerote par occurrence : "Ravage (3)" n'est pas au meme
                    # instant que "Ravage (1)".
                    if boss_casts and not standard:
                        occ = defaultdict(int)
                        for bts, bspell in boss_casts:
                            occ[bspell] += 1
                            OBSERVED_BOSS_CASTS[
                                (enc, used_difficulty, bspell, occ[bspell])
                            ].append(bts / 1000.0)
                    seen, reminders = set(), []
                    # Duree du combat en temps ABSOLU. Indispensable depuis
                    # le passage aux phases : les temps stockes dans
                    # `reminders` repartent de zero a chaque phase et ne
                    # permettent donc plus de deduire la longueur du log.
                    # `duration` de l'API est en millisecondes ; on retombe
                    # sur le dernier cast absolu si le champ manque.
                    fight_duration = (fight.get("duration") or 0) // 1000
                    last_cast_abs = 0
                    phase_starts = {}
                    for c in casts:
                        spell, ts = c.get("id"), c.get("ts")
                        if spell is None or ts is None:
                            continue
                        # Sort recu d'un autre joueur : pas une action de
                        # celui a qui la note est destinee.
                        if is_foreign_cast(spell, spell_meta):
                            foreign_dropped += 1
                            foreign_examples.setdefault(spell, bname)
                            continue
                        phase, rel_s = nsrt_runtime_phase(ts / 1000.0, resolved)
                        # Debut ABSOLU de cette phase dans CE log. Emis avec
                        # la variante pour que l'addon puisse replacer chaque
                        # rappel sur une piste chronologique : `time` etant
                        # relatif a sa phase, l'apercu superposait sinon
                        # toutes les phases au debut de la piste (marques qui
                        # reculent, duree de piste fausse).
                        phase_starts[phase] = int(ts / 1000.0 - rel_s)
                        # Temps RELATIF au debut de la phase : verifie dans
                        # le code source de NSRT (Reminders.lua). NSRT
                        # appelle StartReminders(phase) a chaque changement
                        # de phase ; cette fonction remet a zero
                        # self.ReminderTimer puis planifie les rappels de
                        # la phase via C_Timer.NewTimer(info.time-info.dur).
                        # Le timer part donc du DEBUT DE LA PHASE, et tous
                        # les timers de la phase precedente sont annules.
                        # C'est la cause du bug remonte : un rappel ecrit
                        # {time:126, ph:1} lancait un timer de 126 s au
                        # pull, detruit au passage en phase 2 (~60-90 s sur
                        # Entombed Sentinels) avant d'avoir tire — rappel
                        # jamais affiche, sans aucune erreur.
                        seconds = int(rel_s)
                        # Dedup par (sort, phase, seconde) : deux casts du
                        # meme sort peuvent tomber a la meme seconde
                        # RELATIVE dans deux phases differentes sans etre
                        # des doublons.
                        if (spell, phase, seconds) in seen:
                            continue
                        seen.add((spell, phase, seconds))
                        last_cast_abs = max(last_cast_abs, ts // 1000)
                        phases_emitted[enc].add(phase)
                        reminders.append((seconds, spell, phase))
                    if not reminders:
                        continue
                    # Tri par (phase, temps) : les phases doivent rester
                    # groupees et dans l'ordre, sinon les temps relatifs
                    # s'entremelent d'une phase a l'autre.
                    reminders.sort(key=lambda r: (r[2], r[0]))
                    pname = player.get("name") or "?"
                    if standard and not rank[1:].isdigit():
                        label = pname   # « Standard plan (N logs) »
                    elif standard:
                        label = f"Standard #{rank[1:]} : {pname}"
                    else:
                        label = f"Top #{rank} : {pname}" if rank else pname
                    plans[(enc, used_difficulty, spec_id)].append({
                        "standard": standard,
                        "name": label,
                        "author": SOURCE_LABELS[source],
                        "casts": reminders,
                        "duration": max(fight_duration, last_cast_abs),
                        "phase_starts": dict(phase_starts),
                    })
                    added_any = True
            if not added_any:
                continue
            enc_names[enc] = bname
            plans_raid[enc] = raid
            raids_meta[raid] = {"season": season}
            if raid not in raids_order:
                raids_order.append(raid)
        print(f"[OK  ] {bname} : "
              f"{sum(1 for k in plans if k[0] == enc)} spés")

        # Contrôle de cohérence : aucun rappel ne doit sortir en dehors de la
        # phase 1, et aucune phase émise ne doit manquer au modèle runtime.
        # Les deux cas produisent des rappels que StartReminders ne déclenchera
        # jamais, sans la moindre erreur visible en jeu.
        #
        # Le plafond ne vient plus de BossTimelines : un modèle borné filtre
        # déjà en amont (resolve_log_phases), donc seule la phase 1 reste à
        # vérifier. Pour un modèle non borné, il n'y a rien à plafonner —
        # NSRT incrémente sans limite sur ces boss.
        emitted = phases_emitted.get(enc) or set()
        if emitted:
            if 1 not in emitted:
                print(f"[WARN] {bname} : aucun rappel en phase 1 "
                      f"(phases émises : {sorted(emitted)}) — décalage de "
                      f"phase probable, vérifier fight['phases'].")
            model = phase_model_for(enc) or {}
            allowed = model.get("allowed")
            unexpected = sorted(p for p in emitted if allowed and p not in allowed)
            if unexpected:
                print(f"[WARN] {bname} : phases {unexpected} émises alors que "
                      f"le modèle NSRT ne connaît que {allowed} — ces rappels "
                      f"risquent de ne jamais se déclencher.")

        # Écriture incrémentale COMPLETE : dès que ce boss est entièrement
        # traité (toutes ses spés interrogées), son fichier
        # Data/Timeline/<boss>.lua ET Index.lua/Register.lua/.toc sont mis à
        # jour tout de suite plutôt que d'attendre les 8 autres boss. Si le
        # script est interrompu juste après, ce boss garde ses nouvelles
        # données ET reste bien référencé dans le .toc — il est donc
        # immédiatement utilisable en jeu, pas seulement présent sur le
        # disque. Sûr grâce à l'amorçage plus haut : les boss pas encore
        # atteints restent référencés avec leurs anciennes données, et ne
        # sont ni effacés ni supprimés par le nettoyage des orphelins.
        write_toplogs_boss_files(
            out_file, plans, raids_order, current, plans_raid, enc_names,
            raids_meta, addon_dir=args.addon_dir)
        print(f"       -> Data/Timeline/ et NSRTAutoReminders.toc mis à jour "
              f"({bname})")

    if not plans:
        raise SourceBuildAborted("Rien à générer (API vide ?).")

    top_label = (f"Timeline top {args.top}" if args.top and args.top > 0
                 else "Timeline top logs")
    validate_plans(plans, enc_names, top_label)
    data_root, file_count = write_toplogs_boss_files(
        out_file, plans, raids_order, current, plans_raid, enc_names, raids_meta,
        addon_dir=args.addon_dir)
    bosses = {e for (e, _, _) in plans}
    specs_n = {s for (_, _, s) in plans}
    print(f"\n=== Terminé : {data_root} ===")
    print(f"  {len(raids_order)} raid(s), {len(bosses)} boss, {len(specs_n)} spés, "
          f"{sum(len(v) for v in plans.values())} timelines")
    print(f"  {file_count} fichier(s) de boss dans {data_root}, "
          "un seul par boss (toutes spés et difficultés confondues).")
    print("  Le fichier NSRTAutoReminders.toc a été mis à jour automatiquement "
          "lorsqu'il est trouvé (--addon-dir ou dossier de --out).")

    if foreign_dropped:
        names = ", ".join(
            ((spell_meta.get(sid) or {}).get("name") or str(sid))
            for sid in list(foreign_examples)[:5])
        print(f"\n  {foreign_dropped} cast(s) écarté(s) : sorts reçus d'un "
              f"autre joueur, pas lancés par le destinataire ({names}).")

    if SHORT_FIGHTS:
        by_boss = defaultdict(list)
        for enc_, diff_, spec_, who, dur, med in SHORT_FIGHTS:
            by_boss[(enc_, diff_, dur, med)].append(f"{spec_}:{who}")
        print(f"\n  {len(SHORT_FIGHTS)} combat(s) anormalement court(s) écarté(s) "
              f"(moins de {int(SHORT_FIGHT_SHARE * 100)} % de la durée médiane, "
              f"remplacés par le log suivant du classement) :")
        for (enc_, diff_, dur, med), who in sorted(by_boss.items()):
            print(f"    {enc_} {diff_} : {dur} s pour une médiane de {med} s — "
                  f"{len(who)} log(s) ({', '.join(who[:4])}"
                  + (", ..." if len(who) > 4 else "") + ")")



def migrate_lorrgs_layout(hint_dir):
    """Retire les traces de l'ancienne source Lorrgs dans une installation.

    Lorrgs a ete remplace par Timeline : les donnees s'ecrivent desormais
    sous Data/Timeline/. Sans ce nettoyage, l'ancien dossier resterait sur
    le disque ET resterait declare dans le .toc, donc CHARGE par le jeu — on
    aurait deux sources enregistrees, l'ancienne figee a la date de son
    dernier run. Les fichiers concernes sont entierement generes : les
    supprimer ne perd rien qu'un run ne reecrive.

    L'addon migre de son cote le reglage « source active » (voir
    MigrateSourceIds dans Core/Core.lua), pour que la bascule soit invisible.
    """
    removed_files, removed_block = 0, False
    # Anciens dossiers : Lorrgs, puis l'ancien nom de Timeline (avant son
    # renommage en Data/Timeline), avec son cache local.
    legacy = "Wow" + "Timeline"
    old_dirs = [os.path.join(hint_dir, "Data", "Lorrgs"),
                os.path.join(hint_dir, "Data", legacy),
                os.path.join(hint_dir, ".cache_" + legacy.lower())]
    for old_dir in old_dirs:
        if not os.path.isdir(old_dir):
            continue
        for root, _dirs, files in os.walk(old_dir, topdown=False):
            for name in files:
                os.remove(os.path.join(root, name))
                removed_files += 1
            os.rmdir(root)

    old_monolith = os.path.join(hint_dir, "Data_Lorrgs.lua")
    if os.path.isfile(old_monolith):
        os.remove(old_monolith)
        removed_files += 1

    toc_path = os.path.join(hint_dir, "NSRTAutoReminders.toc")
    if os.path.isfile(toc_path):
        with open(toc_path, encoding="utf-8") as f:
            toc = f.read()
        before = toc
        toc = re.sub(r"# BEGIN LORRGS DATA.*?# END LORRGS DATA\n?", "", toc, flags=re.S)
        # Lignes isolees laissees par une version anterieure aux marqueurs.
        toc = "\n".join(l for l in toc.splitlines()
                         if "Data\\Lorrgs\\" not in l and l.strip() != "Data_Lorrgs.lua"
                         and f"Data\\{legacy}\\" not in l)
        if not toc.endswith("\n"):
            toc += "\n"
        if toc != before:
            removed_block = True
            write_file_atomic(toc_path, toc)

    if removed_files or removed_block:
        print(f"  [MIGRATION] Anciennes sources retirees : "
              f"{removed_files} fichier(s) supprime(s)"
              f"{', bloc .toc retire' if removed_block else ''}.")
    return removed_files, removed_block


def archive_previous_season_if_needed(args):
    """Si la saison qu'on s'apprête à générer est plus récente que celle
    actuellement enregistrée dans Register.lua, archive tout le contenu
    existant de Data/Timeline (au lieu de le laisser se faire
    silencieusement écraser/supprimer par le nettoyage normal des fichiers
    orphelins) dans Data/Archive/Season<ancienne>/, puis vide les dossiers
    Data/Timeline pour que la génération reparte sur une base
    propre, saison courante uniquement.
    """
    hint_dir = addon_root(args)

    old_season = None
    register_path = os.path.join(hint_dir, "Data", "Timeline", "Register.lua")
    if os.path.isfile(register_path):
        with open(register_path, encoding="utf-8") as f:
            m = re.search(r"CurrentSeason\s*=\s*(\d+)", f.read())
        if m:
            old_season = int(m.group(1))

    new_season = args.current_season
    if old_season is None or new_season is None or new_season <= old_season:
        return

    print(f"\n=== Nouvelle saison détectée ({old_season} -> {new_season}) : "
          f"archivage de la saison {old_season} ===")
    archive_root = os.path.join(hint_dir, "Data", "Archive", f"Season{old_season}")
    for sub in ("Timeline", "Lorrgs"):
        src = os.path.join(hint_dir, "Data", sub)
        if not os.path.isdir(src):
            continue
        dst = os.path.join(archive_root, sub)
        if os.path.isdir(dst):
            shutil.rmtree(dst)
        os.makedirs(os.path.dirname(dst), exist_ok=True)
        shutil.move(src, dst)
        os.makedirs(src, exist_ok=True)
        print(f"  [ARCHIVE] {sub} -> {os.path.relpath(dst, hint_dir)}")
    print(f"  Saison {old_season} conservée intacte dans Data/Archive/, "
          f"mais plus référencée par l'addon (Index.lua régénéré pour la "
          f"saison {new_season} uniquement).")


def cross_check_site_nsrt(args):
    """Compare tot la saison courante selon Timeline et selon NSRT."""
    print("\n=== Vérification croisée Timeline <-> NSRT ===")
    if not SITE_CURRENT_ENCOUNTER_IDS:
        print("  Saisons de Timeline non lues : vérification ignorée.")
        return
    if not NSRT_CURRENT_ENCOUNTER_IDS:
        print("  Liste « saison courante » de NSRT non lue : vérification ignorée.")
        return
    # La liste "saison courante" tenue a la main par NSRT lui-meme (voir
    # sync_bosses_from_nsrt), face aux boss que le service collecte.
    missing_in_nsrt = sorted(SITE_CURRENT_ENCOUNTER_IDS - NSRT_CURRENT_ENCOUNTER_IDS)
    missing_on_site = sorted(NSRT_CURRENT_ENCOUNTER_IDS - SITE_CURRENT_ENCOUNTER_IDS)
    if not missing_in_nsrt and not missing_on_site:
        print("  [OK] NSRT est d'accord avec Timeline sur la composition "
              "de la saison courante.")
        return
    if missing_in_nsrt:
        print(f"  [WARN] Timeline collecte ces rencontres en saison courante, "
              f"mais NSRT ne les a pas (encore) dans sa liste \"saison "
              f"courante\" : {missing_in_nsrt}")
    if missing_on_site:
        print(f"  [WARN] NSRT classe ces rencontres comme \"saison courante\", "
              f"mais Timeline ne les collecte pas : {missing_on_site} — "
              f"les ajouter à la saison courante du config.yaml du service.")


# Version d'addon minimale capable de lire ce que ce script produit. A monter
# quand le FORMAT des donnees change (pas a chaque correction du script).
MIN_ADDON_VERSION = (8, 4, 0)


def version_is_unpublished(hint_dir, version):
    """True si le depot git a des tags mais aucun `v<version>`.

    False si git est absent, si le dossier n'est pas un depot ou s'il n'a
    aucun tag (clone sans tags) : dans le doute, on garde l'incrementation.
    """
    try:
        tags = subprocess.run(
            ["git", "-C", hint_dir, "tag", "--list"],
            capture_output=True, text=True, timeout=20, check=True,
        ).stdout.split()
    except (OSError, subprocess.SubprocessError):
        return False
    return bool(tags) and f"v{version}" not in tags


def bump_addon_version(hint_dir):
    """Incremente le dernier nombre de `## Version:` dans NSRTAutoReminders.toc.

    Sert de repere : WoW affiche cette version dans sa liste d'addons, donc un
    numero qui change dit « les donnees de ce dossier ont ete regenerees ».
    Sans ca, rien ne distingue un dossier a jour d'un dossier oublie.

    9.5.0 devient 9.5.1. Une version a deux nombres est d'abord completee
    (9.5 -> 9.5.1) plutot que de sauter une version mineure entiere.

    Le travail se fait sur les OCTETS, pas sur du texte decode : le .toc peut
    porter un BOM et des fins de ligne Windows, et seul le numero doit bouger.
    L'ecriture est atomique et repose proprietaire, groupe et droits — un .toc
    revenu en root:root ne serait plus editable (voir apply_identity).

    Renvoie (ancienne, nouvelle) ou None si rien n'a pu etre fait.
    """
    toc_path = os.path.join(hint_dir, "NSRTAutoReminders.toc")
    if not os.path.isfile(toc_path):
        return None

    with open(toc_path, "rb") as f:
        raw = f.read()

    m = re.search(rb"(?mi)^(##[ \t]*Version[ \t]*:[ \t]*)([0-9]+(?:\.[0-9]+)*)",
                  raw)
    if not m:
        print("[WARN] Pas de ligne '## Version:' dans le .toc : version non "
              "incrementee.")
        return None

    old = m.group(2).decode("ascii")
    # Version pas encore publiee (aucun tag git vX.Y.Z) : on la garde. C'est
    # le cas d'une version majeure preparee a la main (15.0.0) : sans ce
    # test, le bouton Release la publiait en 15.0.1 et sa section du
    # CHANGELOG n'etait jamais utilisee. Sans git lisible, on incremente
    # comme avant.
    if version_is_unpublished(hint_dir, old):
        print(f"[INFO] Version {old} pas encore publiée (aucun tag v{old}) : "
              "conservée telle quelle.")
        return None
    parts = [int(x) for x in old.split(".")]
    while len(parts) < 3:
        parts.append(0)
    parts[-1] += 1
    new = ".".join(str(x) for x in parts)

    updated = raw[:m.start(2)] + new.encode("ascii") + raw[m.end(2):]

    identity = file_identity(toc_path)
    tmp = toc_path + ".tmp"
    with open(tmp, "wb") as f:
        f.write(updated)
    apply_identity(tmp, identity)
    os.replace(tmp, toc_path)
    return old, new


def check_addon_version(hint_dir):
    """Avertit quand le script ecrit dans un dossier d'addon plus ancien que
    les donnees qu'il genere.

    Cas reel rencontre : le script est lance sur le dossier installe, il
    rafraichit Data/ et les entrees du .toc, mais l'utilisateur n'a jamais
    remplace les fichiers de l'addon. Resultat, une fenetre qui annonce
    "v8.0.2 - Donnees du 2026-09-29" : des donnees neuves lues par du code qui
    ne sait pas les interpreter, sans le moindre message d'erreur.
    """
    toc_path = os.path.join(hint_dir, "NSRTAutoReminders.toc")
    if not os.path.isfile(toc_path):
        return
    version = None
    with open(toc_path, encoding="utf-8-sig") as f:
        for line in f:
            m = re.match(r"##\s*Version\s*:\s*([0-9.]+)", line)
            if m:
                version = m.group(1)
                break
    if not version:
        return
    try:
        parts = tuple(int(x) for x in version.split("."))
    except ValueError:
        return
    parts = parts + (0,) * (3 - len(parts))
    if parts[:3] < MIN_ADDON_VERSION:
        want = ".".join(str(x) for x in MIN_ADDON_VERSION)
        print(
            f"\n[WARN] L'addon installé dans ce dossier est en v{version}, "
            f"or ces données demandent au moins la v{want}.\n"
            f"       Les fichiers de l'addon n'ont probablement pas été "
            f"remplacés : seul Data/ vient d'être régénéré.\n"
            f"       Dézippe la nouvelle version par-dessus "
            f"{os.path.basename(hint_dir)}, puis relance WoW (un /reload ne "
            f"relit pas le .toc).\n"
        )


# Capacites du boss observees, par (encID, difficulte, spellID, occurrence) ->
# [secondes]. Rempli pendant build_lorrgs, consomme par write_boss_timelines.
# ---------------------------------------------------------------------------
# Raid CD : plan de cooldowns de raid par boss (Data/RaidCD/<boss>.lua)
# ---------------------------------------------------------------------------
# Source : Timeline, /api/v1/export/<boss>/<diff>/raidcd. Les top logs
# par spe ne suffisent pas ici (un log n'y montre qu'UN joueur, donc jamais
# tous les CD d'un meme kill) : le service collecte a part quelques kills
# entiers par boss (section `raidcd` de son config.yaml).
#
# Methode, par boss et par difficulte (Heroique, Mythique) :
#   1. RAIDCD_TOP_KILLS kills du classement « speed », choisis par le
#      service : les plus rapides en Mythique, des kills de duree mediane en
#      Heroique ;
#   2. dans chaque kill, les casts des CD de raid de NOTRE liste
#      (EP.RaidCDSpells dans Core/RaidCD.lua, lue telle quelle ; le service
#      doit avoir la meme dans raidcd.spells), par tout le raid, et les
#      changements de phase ;
#   3. temps cales sur le debut de chaque phase, puis comparaison : un CD est
#      retenu s'il tombe au meme moment (± RAIDCD_TOLERANCE_MS) dans au moins
#      RAIDCD_MIN_AGREE kills. Temps retenu : la mediane. Deux casts du meme
#      CD au meme moment dans un kill (deux paladins) donnent deux lignes ;
#   4. REPLI : si la comparaison garde trop peu de CD (strategies
#      differentes, voir RAIDCD_FALLBACK_SHARE) ou qu'un seul kill est
#      lisible, le plan reprend tous les CD du kill n°1 (method = "top1") ;
#   5. les CD a moins de RAIDCD_WINDOW_MS du debut d'un groupe forment une
#      FENETRE de degats (champ `w`), base du futur rapport de couverture.

RAIDCD_DIFFICULTIES = {"Heroic": 4, "Mythic": 5}   # identifiants de difficulte
# Choix des kills compares pour le plan des meilleurs : les plus rapides,
# dans les deux difficultes (le service decide ; valeur ecrite si sa reponse
# n'en dit rien). Le cas des groupes surstuffes qui lancent peu de CD est
# couvert par les plans Standard (RAIDCD_PLANS).
RAIDCD_SELECTION = {"Heroic": "fastest", "Mythic": "fastest"}
RAIDCD_TOP_KILLS = 3
RAIDCD_MIN_AGREE = 2
RAIDCD_TOLERANCE_MS = 10_000
RAIDCD_WINDOW_MS = 10_000
# Repli : si la comparaison garde moins de cette part des CD du kill n°1, les
# 3 guildes ne jouent pas la meme strategie ; le plan reprend alors le kill
# n°1 tel quel (meme chose quand un seul kill est lisible).
RAIDCD_FALLBACK_SHARE = 0.5
# Plans « Standard » : ceux d'un raid MOYEN, a cote des plans des meilleurs.
# Timeline sert les kills classes aux rangs 400 a 410 en vitesse
# (`?kind=standard`, 11 kills ; moins de kills classes : les derniers du
# classement). Un CD est garde s'il tombe au meme moment
# dans au moins RAIDCD_STANDARD_SHARE des kills lus (40 % : 5 kills sur 11),
# puis RAIDCD_STANDARD_RETRY_SHARE si cela en garde trop peu : des raids
# moyens s'accordent moins que les meilleurs.
RAIDCD_STANDARD_KILLS = 11
RAIDCD_STANDARD_SHARE = 0.4
RAIDCD_STANDARD_RETRY_SHARE = 0.25
# Blocs ecrits dans chaque Data/RaidCD/<boss>.lua : (difficulte, type de kills).
RAIDCD_PLANS = {
    "Heroic": (4, "top"),
    "Mythic": (5, "top"),
    "HeroicStandard": (4, "standard"),
    "MythicStandard": (5, "standard"),
}
_RAIDCD_SPELLS = None


def raidcd_spell_ids(hint_dir):
    """{spellID: classe} lus dans Core/RaidCD.lua (une seule liste a tenir).

    Seuls les groupes places automatiquement (heal, raid, external) : un sort
    du groupe "other" (Avenging Wrath, Tip the Scales...) ne s'ajoute qu'a la
    main dans le jeu, il n'a donc rien a faire dans le plan d'origine."""
    global _RAIDCD_SPELLS
    if _RAIDCD_SPELLS is not None:
        return _RAIDCD_SPELLS
    _RAIDCD_SPELLS = {}
    path = os.path.join(hint_dir, "Core", "RaidCD.lua")
    try:
        with open(path, encoding="utf-8") as f:
            text = f.read()
    except OSError:
        print(f"[WARN] Raid CD : {path} introuvable — aucun CD de raid relevé.")
        return _RAIDCD_SPELLS
    block = re.search(r"EP\.RaidCDSpells\s*=\s*\{(.*?)\n\}", text, flags=re.S)
    for sid, cls, group in re.findall(
            r'id\s*=\s*(\d+)\s*,\s*class\s*=\s*"([A-Z]+)"(?:\s*,\s*group\s*=\s*"(\w+)")?',
            block.group(1) if block else ""):
        if group != "other":
            _RAIDCD_SPELLS[int(sid)] = cls
    if not _RAIDCD_SPELLS:
        print("[WARN] Raid CD : EP.RaidCDSpells vide ou illisible dans Core/RaidCD.lua.")
    return _RAIDCD_SPELLS


def raidcd_encounters(hint_dir):
    """{encID: nom} : les boss de l'addon, tels que Data/Timeline/Index.lua
    les declare. Raid CD propose exactement ces boss-la (Core/RaidCD.lua)."""
    path = os.path.join(hint_dir, "Data", "Timeline", "Index.lua")
    try:
        with open(path, encoding="utf-8") as f:
            text = f.read()
    except OSError:
        return {}
    block = re.search(r"EncounterNames\s*=\s*\{(.*?)\n\}", text, flags=re.S)
    return {int(e): n for e, n in re.findall(r'\[(\d+)\]\s*=\s*"([^"]*)"',
                                             block.group(1) if block else "")}


RAIDCD_DAMAGE_STEP = 5   # secondes par case de la bande des degats


def site_phase_transitions(raw):
    """[(ts_ms, id)] depuis les phases brutes du service ([[ms, id]] ou
    [{"t", "id"}]), meme regle que log_phase_transitions : la phase 1 est
    implicite (une transition 1 en tete est ignoree), ts > 0."""
    phases = []
    for p in raw or []:
        if isinstance(p, dict):
            ts, pid = p.get("t"), p.get("id")
        elif isinstance(p, (list, tuple)) and len(p) >= 2:
            ts, pid = p[0], p[1]
        else:
            continue
        try:
            ts, pid = int(ts), int(pid)
        except (TypeError, ValueError):
            continue
        if pid and ts > 0 and not (pid == 1 and not phases):
            phases.append((ts, pid))
    return sorted(phases)


def site_damage(values):
    """Courbe du service (une valeur par seconde depuis le pull) -> liste de
    floats, ou None si elle est absente ou entierement a zero."""
    if not isinstance(values, list):
        return None
    out = [float(v) if isinstance(v, (int, float)) else 0.0 for v in values]
    return out if any(v > 0 for v in out) else None


def raidcd_damage_profile(kills, label="Raid CD"):
    """(pas en s, chaine de chiffres 0-9) : degats subis, moyenne des kills,
    ou None. Meme calage sur les phases que les CD (raidcd_compare_kills),
    pour que des kills de durees differentes restent comparables. Chaque
    kill est ramene a son propre pic avant la moyenne : un raid plus fragile
    ou plus nombreux ne pese pas plus que les autres."""
    kills = [k for k in kills if k.get("damage")]
    if not kills:
        return None
    n = len(kills)
    starts = defaultdict(list)
    for k in kills:
        for ts, pid in k["phases"]:
            starts[pid].append(ts)
    phase_start = {1: 0}
    phase_start.update({pid: int(statistics.median(v)) for pid, v in starts.items()
                        if pid != 1 and len(v) >= min(RAIDCD_MIN_AGREE, n)})
    per_kill = []
    for k in kills:
        buckets = defaultdict(float)
        for sec, value in enumerate(k["damage"]):
            if value <= 0:
                continue
            ph, st = _consensus_phase_of(sec * 1000, k["phases"])
            if ph not in phase_start:
                continue
            at = phase_start[ph] + sec * 1000 - st
            buckets[int(at / 1000 // RAIDCD_DAMAGE_STEP)] += value
        peak = max(buckets.values(), default=0)
        if peak > 0:
            per_kill.append({b: v / peak for b, v in buckets.items()})
    if not per_kill:
        return None
    last = max(max(b) for b in per_kill)
    avg = []
    for b in range(last + 1):
        # Un kill deja termine a ce moment ne compte pas dans la moyenne.
        covering = [pk for pk in per_kill if max(pk) >= b]
        avg.append(sum(pk.get(b, 0.0) for pk in covering) / len(covering))
    top = max(avg) or 1.0
    packed = "".join(str(min(9, round(9 * v / top))) for v in avg)
    if packed.count("0") > len(packed) / 2:
        print(f"[WARN] {label} : plus de la moitié des tranches de dégâts sont à 0, "
              "courbe sans doute mal lue par Timeline (voir les lignes "
              "« Forme du graph » des journaux de son collecteur).")
    return RAIDCD_DAMAGE_STEP, packed


_RAIDCD_SPELLS_WARNED = False


def raidcd_fetch_site(enc, diff_id, spells, cache_hours, kind="top"):
    """(kills, description du choix, mode de selection) collectes par WoW
    Timeline pour ce boss et cette difficulte (/api/v1/export/<boss>/<diff>/
    raidcd), dans l'ordre de preference du service. Un kill :
    {"duration", "phases": [(ts_ms, id)], "casts": [(t_ms, spellID)],
     "damage": [par seconde] ou None, "source": "code#fight"}.
    kind="standard" : les kills d'un raid moyen (RAIDCD_STANDARD_KILLS).
    ([], raison, None) si le service n'a encore rien ; RuntimeError s'il n'a
    pas repondu."""
    global _RAIDCD_SPELLS_WARNED
    standard = kind == "standard"
    url = f"{TIMELINE_API}/v1/export/{enc}/{diff_id}/raidcd"
    data, ok = api_fetch(url + ("?kind=standard" if standard else ""), cache_hours)
    if not ok:
        raise RuntimeError("Timeline n'a pas répondu")
    if not data:
        return [], "aucun kill collecté par Timeline", None
    # Un service anterieur a la v0.17 ignore `kind` et renverrait les kills
    # les plus rapides : ils ne doivent pas devenir le plan standard.
    if standard and data.get("kind") != "standard":
        return [], "kills standard non servis (Timeline antérieur à la v0.17)", None
    collected = set()
    for s in data.get("spells") or []:
        if isinstance(s, int):
            collected.add(s)
    missing = sorted(set(spells) - collected)
    if missing and not _RAIDCD_SPELLS_WARNED:
        _RAIDCD_SPELLS_WARNED = True
        print(f"[WARN] Raid CD : {len(missing)} sort(s) de Core/RaidCD.lua non "
              f"collecté(s) par Timeline : {', '.join(map(str, missing))} — "
              "les ajouter à raidcd.spells dans le config.yaml du service.")
    kills = []
    for k in data.get("kills") or []:
        if not isinstance(k, dict):
            continue
        duration = k.get("duration")
        if not isinstance(duration, (int, float)) or duration <= 0:
            continue
        casts = set()
        for c in k.get("casts") or []:
            if (isinstance(c, (list, tuple)) and len(c) >= 2
                    and isinstance(c[0], (int, float)) and c[1] in spells):
                casts.add((int(c[0]), int(c[1])))
        kills.append({
            "duration": int(duration),
            "phases": site_phase_transitions(k.get("phases")),
            "casts": sorted(casts),
            "damage": site_damage(k.get("damage")),
            "source": f"{k.get('report')}#{k.get('fight')}",
        })
    limit = RAIDCD_STANDARD_KILLS if standard else RAIDCD_TOP_KILLS
    return kills[:limit], data.get("how") or "", data.get("selection")


def raidcd_compare_kills(kills, min_agree=RAIDCD_MIN_AGREE):
    """Compare les kills : [(t_ms, spellID, kills d'accord)], une entree par
    cast retenu (deux paladins au meme moment = deux entrees). Un CD est
    garde s'il tombe au meme moment dans au moins `min_agree` kills."""
    n = len(kills)
    starts = defaultdict(list)
    for k in kills:
        for ts, pid in k["phases"]:
            starts[pid].append(ts)
    phase_start = {1: 0}
    phase_start.update({pid: int(statistics.median(v)) for pid, v in starts.items()
                        if pid != 1 and len(v) >= min(RAIDCD_MIN_AGREE, n)})
    buckets = defaultdict(list)
    for i, k in enumerate(kills):
        for t, sid in k["casts"]:
            ph, st = _consensus_phase_of(t, k["phases"])
            buckets[(sid, ph)].append((t - st, i))
    out = []
    for (sid, ph), items in buckets.items():
        if ph not in phase_start:
            continue
        items.sort()
        groups, cur = [], [items[0]]
        for it in items[1:]:
            # « Au meme moment » : a moins de la tolerance du cast precedent,
            # et le groupe ne s'etale jamais au-dela de deux fois la tolerance.
            if (it[0] - cur[-1][0] <= RAIDCD_TOLERANCE_MS
                    and it[0] - cur[0][0] <= 2 * RAIDCD_TOLERANCE_MS):
                cur.append(it)
            else:
                groups.append(cur)
                cur = [it]
        groups.append(cur)
        for g in groups:
            per_kill = defaultdict(int)
            for _, i in g:
                per_kill[i] += 1
            if len(per_kill) < min_agree:
                continue
            t = phase_start[ph] + int(statistics.median(r for r, _ in g))
            copies = max(1, int(statistics.median_low(per_kill.values())))
            out += [(t, sid, len(per_kill))] * copies
    return sorted(out)


def raidcd_previous_blocks(path):
    """{difficulte: texte du bloc} du fichier Raid CD deja sur le disque.

    Le bloc va de `    ["Mythic"] = {` a sa fermeture `    },` (4 espaces),
    forme commune aux fichiers generes et a ceux crees a la main. Un fichier
    absent ou illisible ne donne rien : la difficulte repart alors vide.
    """
    try:
        with open(path, encoding="utf-8") as f:
            text = f.read().replace("\r\n", "\n")
    except OSError:
        return {}
    blocks = {}
    for m in re.finditer(r'^    \["(\w+)"\] = \{\n.*?^    \},[ \t]*$', text,
                         flags=re.M | re.S):
        if m.group(1) in RAIDCD_PLANS:
            blocks[m.group(1)] = m.group(0)
    return blocks


def write_raidcd_files(args, hint_dir):
    """Ecrit Data/RaidCD/<boss>.lua (Heroic et Mythic dans le meme fichier)
    et le bloc « # BEGIN RAIDCD DATA » du .toc.

    Rien n'est ecrase sans donnees : sans l'export de Timeline, ou si un
    boss ne renvoie aucun kill dans AUCUNE difficulte, son fichier reste tel
    quel. Si UNE seule difficulte n'a rien de neuf (panne, aucun kill, aucun
    CD), son ancien bloc est recopie tel quel (raidcd_previous_blocks).
    """
    data_root = os.path.join(hint_dir, "Data", "RaidCD")
    if not (TIMELINE_API and TIMELINE_EXPORT):
        print("\n[INFO] Raid CD : export Timeline indisponible — Data/RaidCD/ conservé.")
        return
    spells = raidcd_spell_ids(hint_dir)
    encounters = raidcd_encounters(hint_dir)
    if not (spells and encounters):
        print("\n[WARN] Raid CD : liste de sorts ou de boss vide — Data/RaidCD/ conservé.")
        return
    print(f"\n=== Raid CD (Timeline, {RAIDCD_TOP_KILLS} kills les plus rapides, "
          f"accord {RAIDCD_MIN_AGREE}/{RAIDCD_TOP_KILLS} ; Standard : "
          f"{RAIDCD_STANDARD_KILLS} kills d'un raid moyen, accord "
          f"{int(RAIDCD_STANDARD_SHARE * 100)} % ; ±{RAIDCD_TOLERANCE_MS // 1000} s) ===")

    seen_spells, written = set(), 0
    for enc in sorted(encounters, key=boss_sort_key):
        bname = encounters[enc]
        plans, summary = {}, []
        for diff, (diff_id, kind) in RAIDCD_PLANS.items():
            standard = kind == "standard"
            selection = "standard" if standard else RAIDCD_SELECTION.get(diff, "fastest")
            chosen = ""
            try:
                kills, chosen, served = raidcd_fetch_site(enc, diff_id, spells,
                                                          args.cache_hours, kind)
                # Le service choisit les kills (config.yaml, raidcd.selection) :
                # c'est son mode qui est ecrit dans le fichier.
                if served in ("fastest", "median", "standard"):
                    selection = served
            except RuntimeError as exc:
                print(f"[WARN] Raid CD {bname} {diff} : {exc}")
                kills = []
            for k in kills:
                seen_spells.update(sid for _, sid in k["casts"])
            if not kills:
                summary.append(f"{diff} : aucun kill" + (f" ({chosen})" if chosen else ""))
                continue
            # Kill n°1 : le premier retenu qu'on a pu lire — le plus rapide en
            # mode "fastest", le premier des rangs standard en "standard"
            # (ordre de preference du service, conserve par raidcd_fetch_site).
            top = kills[0]
            if standard:
                # CALCUL MEDIAN sur les kills 400 a 410 : chaque CD garde est
                # place au temps MEDIAN des kills qui l'utilisent a ce moment
                # (raidcd_compare_kills), les phases a leur debut median, et
                # la duree du plan est la duree mediane des kills.
                # Accord exige : une part des kills lus (au moins
                # RAIDCD_MIN_AGREE), puis une part plus basse si trop peu de
                # CD passent. Reference : le nombre MEDIAN de CD par kill.
                # Kill de repli : celui dont la duree est la plus proche de la
                # mediane (le kill n°1, classe 400e, n'a rien de representatif).
                med = statistics.median(k["duration"] for k in kills)
                top = min(kills, key=lambda k: abs(k["duration"] - med))
                ref = statistics.median(len(k["casts"]) for k in kills)
                casts = []
                if len(kills) >= RAIDCD_MIN_AGREE:
                    for share in (RAIDCD_STANDARD_SHARE, RAIDCD_STANDARD_RETRY_SHARE):
                        need = max(RAIDCD_MIN_AGREE, math.ceil(share * len(kills)))
                        casts = raidcd_compare_kills(kills, need)
                        if len(casts) >= RAIDCD_FALLBACK_SHARE * ref:
                            break
            else:
                ref = len(top["casts"])
                casts = raidcd_compare_kills(kills) if len(kills) >= RAIDCD_MIN_AGREE else []
            # Repli sur le kill n°1 : un seul kill lisible, ou des strategies
            # trop differentes pour que la comparaison garde assez de CD
            # (moins de RAIDCD_FALLBACK_SHARE des CD de reference).
            # "compare" : comparaison des kills (standard : calcul median) ;
            # "top1" : repli sur un seul kill (standard : le kill median).
            method = "median" if standard else "compare"
            if len(casts) < RAIDCD_FALLBACK_SHARE * ref:
                casts = [(t, sid, 1) for t, sid in top["casts"]]
                method = "medianKill" if standard else "top1"
            lines, window, window_start = [], 0, None
            for t, sid, agree in casts:
                if window_start is None or t - window_start > RAIDCD_WINDOW_MS:
                    window += 1
                    window_start = t
                lines.append((max(0, round(t / 1000)), sid, window, agree))
            if not lines:
                # Des kills, mais aucun CD de la liste dedans : rien de neuf,
                # l'ancien plan de cette difficulte sera garde.
                summary.append(f"{diff} : aucun CD relevé dans {len(kills)} kill(s)")
                continue
            used = kills if method in ("compare", "median") else [top]
            # Degats : TOUS les kills lus, meme en repli sur le kill n°1 —
            # la courbe ne depend pas de la strategie de CD.
            damage = raidcd_damage_profile(kills)
            plans[diff] = {
                "damage": damage,
                "duration": round(statistics.median(k["duration"] for k in used) / 1000),
                "kills": [k["source"] for k in used],
                "method": method,
                "selection": selection,
                "lines": lines,
            }
            raw = sum(len(k["casts"]) for k in kills) / len(kills)
            if method == "compare":
                how = f"comparaison de {len(kills)} kills"
            elif method == "median":
                how = f"calcul médian sur {len(kills)} kills"
            elif method == "medianKill":
                how = (f"REPLI kill médian ({round(top['duration'] / 1000)} s, "
                       f"stratégies trop différentes entre les {len(kills)} kills)")
            elif len(kills) >= RAIDCD_MIN_AGREE:
                how = f"REPLI kill n°1 (stratégies trop différentes entre les {len(kills)} kills)"
            else:
                how = "REPLI kill n°1 (un seul kill lisible)"
            dmg_kills = sum(1 for k in kills if k.get("damage"))
            summary.append(f"{diff} : {len(lines)} CD en {window} fenêtres, {how}, "
                           f"{raw:.0f} CD par kill en moyenne, kills : {chosen}, "
                           + (f"dégâts sur {dmg_kills} kill(s)" if damage
                              else "dégâts ABSENTS"))
        if not plans:
            print(f"[SKIP] Raid CD {bname} : " + "; ".join(summary)
                  + " — fichier conservé.")
            continue

        base = slugify(canonical_boss_name(enc, bname)) or f"encounter-{enc}"
        path = os.path.join(data_root, f"{base}.lua")
        previous = raidcd_previous_blocks(path)
        out = [
            "-- Généré par NSRTAutoReminders-build.py — ne pas éditer.",
            "-- Plans Raid CD d'origine de ce boss : Heroique et Mythique, chacun en",
            f"-- deux versions : {RAIDCD_TOP_KILLS} kills Warcraft Logs les plus rapides "
            "(selection = \"fastest\"),",
            f"-- et {RAIDCD_STANDARD_KILLS} kills d'un raid moyen, classes aux rangs "
            "400 a 410 (\"standard\",",
            "-- blocs HeroicStandard et MythicStandard).",
            f"-- Un CD est garde s'il tombe au meme moment (±{RAIDCD_TOLERANCE_MS // 1000} s) "
            f"dans au moins {RAIDCD_MIN_AGREE} kills",
            f"-- (standard : {int(RAIDCD_STANDARD_SHARE * 100)} % des kills, "
            f"{int(RAIDCD_STANDARD_RETRY_SHARE * 100)} % si trop peu de CD passent).",
            "-- t = secondes depuis le pull, spell = spellID, w = fenetre de degats,",
            "-- n = nombre de kills ou ce CD tombe a ce moment.",
            "local ADDON_NAME, EP = ...",
            "EP.RaidCDPlans = EP.RaidCDPlans or {}",
            f"EP.RaidCDPlans[{enc}] = {{ -- {lua_comment(bname)}",
        ]
        for diff in RAIDCD_PLANS:
            plan = plans.get(diff)
            if not plan and diff in previous:
                # Rien de neuf pour cette difficulte ce run (panne, quota,
                # aucun kill) : son ancien plan est recopie tel quel.
                out.append(previous[diff])
                summary.append(f"{diff} : ancien plan conservé")
                continue
            out.append(f'    ["{diff}"] = {{')
            if plan:
                out.append(f"        duration = {plan['duration']},")
                # "compare" : comparaison des kills ; "top1" : repli sur le kill n°1.
                out.append(f'        method = "{plan["method"]}",')
                out.append(f'        selection = "{plan["selection"]}",')
                if plan["damage"]:
                    # Degats subis par le raid : un chiffre (0-9) par tranche
                    # de damageStep secondes depuis le pull ; 9 = le pic.
                    step, digits = plan["damage"]
                    out.append(f"        damageStep = {step},")
                    out.append(f'        damage = "{digits}",')
                out.append("        kills = { "
                           + ", ".join(f'"{lua_escape(s)}"' for s in plan["kills"]) + " },")
                out.append("        lines = {")
                for t, sid, w, agree in plan["lines"]:
                    out.append(f"            {{ t = {t}, spell = {sid}, w = {w}, n = {agree} }},")
                out.append("        },")
            else:
                out.append("        lines = {},")
            out.append("    },")
        out.append("}")
        write_file_atomic(path, "\n".join(out) + "\n")
        written += 1
        print(f"[OK  ] Raid CD {bname} : " + "; ".join(summary))

    # Sorts de notre liste jamais vus dans aucun kill : identifiant faux ou
    # change par un patch (le log porte un autre spellID).
    missing = sorted(set(spells) - seen_spells)
    if missing and written:
        print(f"[WARN] Raid CD : {len(missing)} sort(s) de la liste jamais vu(s) "
              f"dans les kills : {', '.join(map(str, missing))} — vérifier leur "
              "spellID dans Core/RaidCD.lua (ou personne ne les a joués).")

    if not os.path.isdir(data_root):
        return
    entries = sorted(
        os.path.join("Data", "RaidCD", n).replace(os.sep, "\\")
        for n in os.listdir(data_root) if n.endswith(".lua"))
    toc_path = os.path.join(hint_dir, "NSRTAutoReminders.toc")
    if os.path.isfile(toc_path) and entries:
        with open(toc_path, encoding="utf-8") as f:
            toc = f.read()
        begin, end = "# BEGIN RAIDCD DATA", "# END RAIDCD DATA"
        block = begin + "\n" + "\n".join(entries) + "\n" + end
        if begin in toc and end in toc:
            new_toc = re.sub(re.escape(begin) + r".*?" + re.escape(end),
                             lambda _m: block, toc, flags=re.S)
        else:
            anchor = "# END TOPLOGS DATA"
            new_toc = (toc.replace(anchor, anchor + "\n" + block, 1) if anchor in toc
                       else toc.rstrip("\n") + "\n" + block + "\n")
        if new_toc != toc:
            write_file_atomic(toc_path, new_toc)
    print(f"  {written} fichier(s) écrit(s) dans {data_root}.")


# ---------------------------------------------------------------------------
# Personal CD : courbe du joueur de chaque spe (Data/PersonalCD/<boss>.lua)
# ---------------------------------------------------------------------------
# DPS (et Augmentation) : degats INFLIGES par le joueur des top logs, pour
# montrer ses fenetres de burst. Tanks : degats SUBIS par le tank, pour
# montrer les gros coups. Healers : rien ici, l'addon prend les degats du
# raid de Data/RaidCD. Meme normalisation que la bande Raid CD
# (raidcd_damage_profile) : moyenne des logs, calee sur les phases, 0 a 9.
#
# Les courbes sont collectees par Timeline juste apres les logs, quand
# le rapport est encore public (/api/v1/export/<boss>/<diff>/curves) : une
# requete par boss et difficulte ici, rien sur Warcraft Logs. Le service
# decide du type de courbe (tank_specs de son config.yaml).
PERSONAL_CURVE_LOGS = 3
PERSONAL_HEALER_SPECS = {65, 105, 256, 257, 264, 270, 1468}


def spec_id_from_site(name):
    """« DeathKnight-Blood » (cle du service) -> specID Blizzard, ou None."""
    cls, _sep, spec = str(name or "").lower().partition("-")
    return SPEC_IDS.get((cls, spec))


def personal_previous_entries(path):
    """{(difficulte, specID): ligne Lua} du fichier deja sur le disque."""
    try:
        with open(path, encoding="utf-8") as f:
            text = f.read().replace("\r\n", "\n")
    except OSError:
        return {}
    out, diff = {}, None
    for line in text.split("\n"):
        m = re.match(r'^    \["(\w+)"\] = \{', line)
        if m:
            diff = m.group(1)
            continue
        m = re.match(r'^        \[(\d+)\] = \{.*\},$', line)
        if m and diff:
            out[(diff, int(m.group(1)))] = line
    return out


def write_personal_curves(args, hint_dir):
    """Ecrit Data/PersonalCD/<boss>.lua et le bloc « # BEGIN PERSONALCD
    DATA » du .toc, depuis les courbes collectees par Timeline. Rien
    n'est perdu sans donnees neuves : une spe sans nouvelle courbe ce run
    garde sa ligne precedente."""
    data_root = os.path.join(hint_dir, "Data", "PersonalCD")
    if getattr(args, "no_personal_curves", False):
        return
    if not (TIMELINE_API and TIMELINE_EXPORT):
        print("\n[INFO] Personal CD : export Timeline indisponible — "
              "Data/PersonalCD/ conservé.")
        return
    encounters = raidcd_encounters(hint_dir)
    if not encounters:
        print("\n[WARN] Personal CD : liste de boss vide — Data/PersonalCD/ conservé.")
        return
    print(f"\n=== Personal CD : courbes par spé (Timeline, {PERSONAL_CURVE_LOGS} "
          f"top logs, DPS = dégâts infligés, tanks = dégâts subis) ===")
    os.makedirs(data_root, exist_ok=True)
    total = failed = 0
    for enc in sorted(encounters, key=boss_sort_key):
        bname = encounters[enc]
        base = slugify(canonical_boss_name(enc, bname)) or f"encounter-{enc}"
        path = os.path.join(data_root, f"{base}.lua")
        entries = personal_previous_entries(path)
        fresh = 0
        # Blocs Mythic / Heroic (top logs) et MythicStandard / HeroicStandard
        # (logs standard, montres en mode « Standard logs » de l'addon).
        for diff, (diff_id, logs_kind) in RAIDCD_PLANS.items():
            standard = logs_kind == "standard"
            if standard and not EXPORT_STANDARD:
                continue
            data, ok = api_fetch(
                f"{TIMELINE_API}/v1/export/{enc}/{diff_id}/curves?top=5"
                + ("&kind=standard" if standard else ""),
                args.cache_hours)
            if not ok:
                failed += 1
                continue
            # Service anterieur a la v0.17 : il ignore `kind` et renverrait
            # les courbes des top logs.
            if standard and (data or {}).get("kind") != "standard":
                continue
            # Meme nombre de logs que les timelines : 3 Mythique, 2 Heroique.
            want = PERSONAL_LOGS.get(diff.replace("Standard", ""), PERSONAL_CURVE_LOGS)
            for name, logs in ((data or {}).get("specs") or {}).items():
                spec_id = spec_id_from_site(name)
                if spec_id is None or spec_id in PERSONAL_HEALER_SPECS:
                    continue
                kind, usable = None, []
                for lg in logs or []:
                    if len(usable) >= want:
                        break
                    if not isinstance(lg, dict) or lg.get("kind") not in ("done", "taken"):
                        continue
                    damage = site_damage(lg.get("damage"))
                    # Une seule sorte de courbe par spe (le service la fixe).
                    if not damage or (kind and lg["kind"] != kind):
                        continue
                    kind = lg["kind"]
                    usable.append({"phases": site_phase_transitions(lg.get("phases")),
                                   "damage": damage})
                profile = raidcd_damage_profile(
                    usable, f"Personal CD {bname} {diff} {spec_id}") if usable else None
                if not profile:
                    continue
                step, digits = profile
                entries[(diff, spec_id)] = (
                    f'        [{spec_id}] = {{ kind = "{kind}", step = {step}, '
                    f'curve = "{digits}", logs = {len(usable)} }},')
                fresh += 1
        total += fresh
        if not entries:
            continue
        out = [
            "-- Généré par NSRTAutoReminders-build.py — ne pas éditer.",
            "-- Personal CD : courbe du joueur des top logs de chaque spé (Mythic,",
            "-- Heroic) et des logs standard, rangs 400 à 410 du classement de la",
            "-- spé (MythicStandard, HeroicStandard).",
            "-- kind = \"done\" : dégâts infligés (DPS) ; \"taken\" : dégâts subis (tanks).",
            "-- curve : un chiffre (0-9) par tranche de `step` secondes ; 9 = le pic.",
            "local ADDON_NAME, EP = ...",
            "EP.PersonalCurves = EP.PersonalCurves or {}",
            f"EP.PersonalCurves[{enc}] = {{ -- {lua_comment(bname)}",
        ]
        for diff in ("Mythic", "Heroic", "MythicStandard", "HeroicStandard"):
            rows = [line for (d, _s), line in sorted(entries.items()) if d == diff]
            if not rows:
                continue
            out.append(f'    ["{diff}"] = {{')
            out += rows
            out.append("    },")
        out.append("}")
        write_file_atomic(path, "\n".join(out) + "\n")
        print(f"[OK  ] Personal CD {bname} : {fresh} courbe(s) à jour, "
              f"{len(entries)} au total")

    if failed:
        print(f"[WARN] Personal CD : Timeline n'a pas répondu pour {failed} "
              "couple(s) boss/difficulté — leurs courbes gardent leur version "
              "précédente.")
    print(f"  {total} courbe(s) reçue(s) de Timeline.")

    entries_toc = sorted(
        os.path.join("Data", "PersonalCD", n).replace(os.sep, "\\")
        for n in os.listdir(data_root) if n.endswith(".lua"))
    toc_path = os.path.join(hint_dir, "NSRTAutoReminders.toc")
    if os.path.isfile(toc_path) and entries_toc:
        with open(toc_path, encoding="utf-8") as f:
            toc = f.read()
        begin, end = "# BEGIN PERSONALCD DATA", "# END PERSONALCD DATA"
        block = begin + "\n" + "\n".join(entries_toc) + "\n" + end
        if begin in toc and end in toc:
            new_toc = re.sub(re.escape(begin) + r".*?" + re.escape(end),
                             lambda _m: block, toc, flags=re.S)
        else:
            anchor = "# END RAIDCD DATA"
            new_toc = (toc.replace(anchor, anchor + "\n" + block, 1) if anchor in toc
                       else toc.rstrip("\n") + "\n" + block + "\n")
        if new_toc != toc:
            write_file_atomic(toc_path, new_toc)


OBSERVED_BOSS_CASTS = defaultdict(list)

# Une occurrence n'est retenue que si elle apparait dans au moins cette part des
# logs du boss : les derniers casts n'existent que dans les pulls les plus longs
# et ne font pas partie du deroulement normal.
BOSS_CAST_MIN_SHARE = 0.5


def write_boss_timelines(hint_dir):
    """Ecrit Data/BossTimelines.lua : le deroulement des capacites de chaque
    boss, en secondes absolues depuis le pull.

    Mesure sur Ula'tek Mythique, deux pulls differents : les memes capacites
    tombent a 44 ms a 700 ms pres. Le script d'un boss est deterministe, donc
    une mediane sur les top logs donne un deroulement fidele, pas une
    approximation — contrairement aux bornes de phase, qui elles dependent du
    rythme du groupe.

    Sert a afficher dans l'addon la timeline du boss a cote des rappels, pour
    voir a quelle capacite chacun repond et pouvoir en placer un soi-meme.
    """
    # Les capacites du boss ne viennent QUE de l'API : elles sont lues dans
    # `fight.boss.casts`. Un run ou l'API n'a rien renvoye laisse donc cette
    # table vide.
    #
    # Avant, on sortait ici sans rien dire : la timeline du boss disparaissait
    # de l'addon sans le moindre message, et plus rien n'expliquait pourquoi
    # un cooldown etait place a tel instant. On prefere le dire, et preciser
    # si un fichier existant a ete conserve.
    if not OBSERVED_BOSS_CASTS:
        path = os.path.join(hint_dir, "Data", "BossTimelines.lua")
        if os.path.isfile(path):
            print("\n[WARN] Aucune capacite de boss relevee ce run : "
                  "Data/BossTimelines.lua est CONSERVE tel quel.")
        else:
            print("\n[WARN] Aucune capacite de boss relevee, et "
                  "Data/BossTimelines.lua n'existe pas.")
            print("       L'addon n'affichera donc aucune ligne de capacite "
                  "de boss dans la timeline.")
        print("       Ces donnees ne viennent que de Timeline : verifier "
              "que le service repond.")
        return

    logs_seen = defaultdict(int)
    for (enc, diff, _, occ), times in OBSERVED_BOSS_CASTS.items():
        if occ == 1:
            logs_seen[(enc, diff)] = max(logs_seen[(enc, diff)], len(times))

    by_boss = defaultdict(lambda: defaultdict(list))
    kept = 0
    for (enc, diff, spell, occ), times in OBSERVED_BOSS_CASTS.items():
        total = logs_seen.get((enc, diff)) or len(times)
        if total and len(times) / total < BOSS_CAST_MIN_SHARE:
            continue
        by_boss[enc][diff].append(
            (round(statistics.median(times), 1), spell, occ))
        kept += 1
    if not by_boss:
        return

    # RENUMEROTATION PAR LE TEMPS.
    #
    # `occ` est le rang de l'incantation DANS UN LOG. La mediane etant prise
    # log par log, et deux logs n'ayant pas forcement le meme nombre
    # d'incantations, le rang 15 d'un log peut tomber plus tard que le rang
    # 30 d'un autre : l'addon affichait "Lancer de camelote (15)" a 3:55
    # apres "(30)" a 3:31. On renumerote donc chaque sort dans l'ordre
    # chronologique de la piste finale, ce qui rend l'ordre croissant par
    # construction. Deux entrees du meme sort tombant a la meme seconde sont
    # la meme incantation vue par deux logs : on n'en garde qu'une.
    for enc in by_boss:
        for diff in list(by_boss[enc]):
            seen_tp, ordered = set(), []
            for t, spell, _occ in sorted(by_boss[enc][diff]):
                if (t, spell) in seen_tp:
                    continue
                seen_tp.add((t, spell))
                ordered.append((t, spell))
            seq = defaultdict(int)
            renumbered = []
            for t, spell in ordered:
                seq[spell] += 1
                renumbered.append((t, spell, seq[spell]))
            by_boss[enc][diff] = renumbered
    kept = sum(len(v) for d in by_boss.values() for v in d.values())

    lines = [
        "-- Généré automatiquement par NSRTAutoReminders-build.py — NE PAS ÉDITER.",
        "-- Déroulement des capacités de chaque boss, en secondes depuis le pull.",
        "-- Médiane des top logs : le script d'un boss étant déterministe, l'écart",
        "-- entre deux pulls se compte en dixièmes de seconde.",
        "local _, EP = ...",
        "EP.BossTimeline = {",
    ]
    for enc in sorted(by_boss, key=boss_sort_key):
        lines.append(f"    [{enc}] = {{")
        for diff in sorted(by_boss[enc]):
            lines.append(f'        ["{diff}"] = {{')
            for t, spell, occ in sorted(by_boss[enc][diff]):
                lines.append(
                    f"            {{ t = {t:g}, id = {spell}, n = {occ} }},")
            lines.append("        },")
        lines.append("    },")
    lines.append("}")

    data_dir = os.path.join(hint_dir, "Data")
    os.makedirs(data_dir, exist_ok=True)
    write_file_atomic(os.path.join(data_dir, "BossTimelines.lua"),
                             "\n".join(lines) + "\n")

    ensure_toc_entry(hint_dir, r"Data\BossTimelines.lua")
    print(f"[OK  ] Data/BossTimelines.lua : {len(by_boss)} boss, {kept} capacités.")


PHASE_BOUND_MIN_LOGS = 3


def write_phase_table(hint_dir):
    """Ecrit Data/Phases.lua : les bornes de phase de chaque boss, en secondes
    ABSOLUES depuis le debut du combat, par difficulte.

    Pourquoi l'addon en a besoin. Depuis 8.3.0 l'utilisateur ne voit et
    n'edite qu'UNE timeline continue en temps absolu ; c'est l'addon qui
    redecoupe en (phase, temps relatif) au moment de l'import, parce que NSRT
    remet le chrono a zero a chaque phase et detruit les rappels d'une phase
    deja passee (Reminders.lua : StartReminders -> HideAllReminders ->
    v:Cancel() sur chaque timer, puis ReminderTimer = {}).

    Pour les timelines issues des top logs, les bornes exactes du pull sont
    deja embarquees dans chaque variante (`phaseStarts`) et ont la priorite.
    Cette table sert aux notes importees, qui ne viennent d'aucun log et
    n'avaient donc aucune phase du tout : tout etait ecrit en ph:1, donc perdu
    des le premier changement de phase.

    D'OU VIENNENT LES BORNES. Uniquement de l'API : pour chaque (boss,
    difficulte, phase), la MEDIANE des instants releves dans les top logs
    (OBSERVED_PHASE_STARTS, rempli par build_toplogs). Mediane et non moyenne :
    un seul pull avec un enrage tres tardif ne doit pas deplacer la borne.

    Les BossTimelines de NSRT servaient de base avant, et ne servent plus :
    c'est un relevé fige sur un pull de reference, mesure a 197,9 s pour
    l'intermission de Nek'zali Mythique la ou les vrais pulls la placent entre
    102 et 163 s. Un boss sans assez de logs n'a donc plus de bornes du tout —
    c'est volontaire : mieux vaut pas de borne qu'une borne fausse, l'addon
    retombant alors sur ph:1, exactement comme pour un boss sans phases.
    """
    def allowed_phases(enc):
        """Phases que NSRT peut REELLEMENT atteindre sur ce boss.

        Le log annonce des stages que le detecteur live (EncounterAlerts)
        n'ouvre jamais. Sszorak en est l'exemple : les reports y passent en
        stage 2 alors que NSRT ne quitte jamais la phase 1 — emettre ph:2
        la-bas etait exactement la regression de 8.1.1 (27 rappels ranges dans
        une phase qui ne s'ouvre pas). On n'expose donc a l'addon que les
        phases du modele runtime, et rien du tout (phase 1 seule) pour un boss
        inconnu du modele.
        """
        model = phase_model_for(enc)
        if not model or model.get("type") == "none":
            return {1}
        allowed = model.get("allowed")
        if allowed is None:
            return None          # non borne : on garde tout
        return set(allowed) | {1}

    phases, measured, thin = {}, 0, []
    for enc in sorted({e for e, _, _ in OBSERVED_PHASE_STARTS}):
        ok = allowed_phases(enc)
        out = defaultdict(dict)
        for (e, diff, ph), starts in OBSERVED_PHASE_STARTS.items():
            if e != enc:
                continue
            if ok is not None and ph not in ok:
                continue
            if len(starts) < PHASE_BOUND_MIN_LOGS:
                # Une borne tiree d'un ou deux pulls n'est pas une mediane,
                # c'est un exemple. On la laisse de cote plutot que de la
                # publier comme une reference.
                thin.append((enc, diff, ph, len(starts)))
                continue
            out[diff][ph] = round(statistics.median(starts), 2)
            measured += 1
        for diff in list(out):
            out[diff].setdefault(1, 0)
        if out:
            phases[enc] = dict(out)

    if not phases:
        print("[WARN] Aucune borne de phase mesurée dans les top logs : "
              "Data/Phases.lua non écrit (les notes completes resteront en ph:1).")
        return
    print(f"[OK  ] {measured} bornes de phase mesurées sur la médiane des "
          f"top logs ({len(phases)} boss"
          + (f", {len(thin)} ignorée(s) faute de {PHASE_BOUND_MIN_LOGS} logs"
             if thin else "") + ").")

    # Dispersion des transitions : une borne tres variable signale une phase
    # declenchee par un SEUIL DE VIE et non par un minuteur. Mesure sur
    # Nek'zali Mythique : la sortie de phase 1 s'etale de 97,6 s a 199,3 s
    # selon les logs. Aucune source ne peut dire quand CE raid l'atteindra, et
    # une mediane y est donc une approximation irreductible — autant le dire,
    # plutot que de laisser croire a une valeur exacte. Les timelines des top
    # logs ne sont pas concernees : chacune porte les bornes de son propre pull.
    volatile = []
    for (enc, diff, ph), starts in OBSERVED_PHASE_STARTS.items():
        if len(starts) < PHASE_MIN_SAMPLES:
            continue
        spread = max(starts) - min(starts)
        if spread > PHASE_SPREAD_WARN:
            volatile.append((spread, enc, diff, ph, min(starts), max(starts)))
    if volatile:
        # Une seule ligne : c'est une information de jeu, pas un defaut du
        # build. Detail par boss et difficulte, phases entre parentheses.
        by_boss = defaultdict(list)
        for _spread, enc, diff, ph, _lo, _hi in sorted(volatile, key=lambda v: (v[1], v[2], v[3])):
            by_boss[(enc, diff)].append("P" + format_lua_phase(ph))
        short = {"Mythic": "MM", "Heroic": "HM"}
        detail = ", ".join(f"{enc} {short.get(diff, diff)} ({' '.join(phs)})"
                           for (enc, diff), phs in sorted(by_boss.items()))
        print(f"[INFO] Phases à durée variable selon les dégâts : {detail} — "
              f"notes completes : vérifier en raid les rappels proches d'une transition.")

    lines = [
        "-- Généré automatiquement par NSRTAutoReminders-build.py — NE PAS ÉDITER.",
        "-- Source : médiane des top logs (Timeline), filtrée par le",
        "-- modèle de phases runtime de NSRT (EncounterAlerts).",
        "-- Bornes de phase NSRT, en secondes absolues depuis le début du combat.",
        "local _, EP = ...",
        "EP.PhaseTable = {",
    ]
    for enc in sorted(phases, key=boss_sort_key):
        lines.append(f"    [{enc}] = {{")
        for diff in sorted(phases[enc]):
            pairs = ", ".join(
                f"[{format_lua_phase(ph)}] = {start:g}"
                for ph, start in sorted(phases[enc][diff].items()))
            lines.append(f'        ["{diff}"] = {{ {pairs} }},')
        lines.append("    },")
    lines.append("}")

    data_dir = os.path.join(hint_dir, "Data")
    os.makedirs(data_dir, exist_ok=True)
    write_file_atomic(os.path.join(data_dir, "Phases.lua"),
                             "\n".join(lines) + "\n")

    ensure_toc_entry(hint_dir, r"Data\Phases.lua")
    print(f"[OK  ] Data/Phases.lua : {len(phases)} boss (top logs).")


def write_spell_table(hint_dir, meta):
    """Ecrit Data/Spells.lua : recharge et duree d'effet de chaque sort suivi.

    Source unique : /api/spells de Timeline, le meme catalogue que le site
    utilise pour dessiner ses barres. Rien n'est deduit ici — un sort dont le
    catalogue ne donne ni recharge ni duree n'est pas ecrit, et l'addon se
    contente alors de la marque, sans barre.

    Permet a l'addon de montrer, pour chaque cooldown, la duree pendant
    laquelle il agit puis le temps qu'il met a revenir : c'est ce qui rend
    visible un trou de trois minutes dans un plan.
    """
    rows = []
    for spell_id in sorted(meta):
        entry = meta[spell_id] or {}
        try:
            if int(spell_id) <= 0:
                continue                    # pas un sort reel
        except (TypeError, ValueError):
            continue
        cd = float(entry.get("cooldown") or 0)
        dur = float(entry.get("duration") or 0)
        if cd <= 0 and dur <= 0:
            continue
        rows.append((int(spell_id), cd, dur, entry.get("name") or ""))
    if not rows:
        print("[WARN] Aucune recharge connue : Data/Spells.lua non ecrit.")
        return

    lines = [
        "-- Généré automatiquement par NSRTAutoReminders-build.py — NE PAS ÉDITER.",
        "-- Recharge (cd) et durée d'effet (dur) en secondes, depuis",
        "-- /api/spells de Timeline. Sert aux barres de la timeline.",
        "local _, EP = ...",
        "EP.SpellTable = {",
    ]
    for spell_id, cd, dur, name in rows:
        parts = []
        if cd > 0:
            parts.append(f"cd = {cd:g}")
        if dur > 0:
            parts.append(f"dur = {dur:g}")
        comment = f"  -- {lua_comment(name)}" if name else ""
        lines.append(f"    [{spell_id}] = {{ {', '.join(parts)} }},{comment}")
    lines.append("}")

    data_dir = os.path.join(hint_dir, "Data")
    os.makedirs(data_dir, exist_ok=True)
    write_file_atomic(os.path.join(data_dir, "Spells.lua"),
                             "\n".join(lines) + "\n")

    ensure_toc_entry(hint_dir, r"Data\Spells.lua")
    print(f"[OK  ] Data/Spells.lua : {len(rows)} sorts (recharge et durée).")


def prune_stale_toc_entries(hint_dir):
    """Passe finale, indépendante de --source : vérifie chaque ligne de
    fichier à l'intérieur de chaque bloc "# BEGIN ... DATA / # END ... DATA"
    du .toc contre ce qui existe réellement sur le disque, et retire ce qui
    n'existe plus — plutôt que de laisser un bloc entier figé (jamais
    retouché) dès qu'un lancement ne couvre qu'une seule source. C'est
    exactement le genre de résidu ("Data\\Timeline\\vaelgor-and-ezzorak.lua"
    provoquant une LUA_WARNING en jeu) que cette fonction élimine.
    """
    toc_path = os.path.join(hint_dir, "NSRTAutoReminders.toc")
    if not os.path.isfile(toc_path):
        return
    with open(toc_path, encoding="utf-8") as f:
        toc = f.read()

    removed_lines, removed_blocks = 0, 0
    for label in ("TOPLOGS", "LORRGS", "RAIDCD", "PERSONALCD"):
        begin, end = f"# BEGIN {label} DATA", f"# END {label} DATA"
        m = re.search(re.escape(begin) + r"(.*?)" + re.escape(end), toc, flags=re.S)
        if not m:
            continue
        block_body = m.group(1)
        lines = [l for l in block_body.splitlines() if l.strip()]
        kept_lines = []
        for line in lines:
            rel_path = line.strip().replace("\\", os.sep)
            if os.path.isfile(os.path.join(hint_dir, rel_path)):
                kept_lines.append(line.strip())
            else:
                removed_lines += 1
        if not kept_lines:
            # Plus un seul fichier valide pour cette source : le dossier
            # Data correspondant n'existe sans doute plus du tout, on
            # retire le bloc entier plutôt que de laisser des marqueurs
            # vides trainer dans le .toc.
            toc = toc.replace(begin + block_body + end + "\n", "")
            toc = toc.replace(begin + block_body + end, "")
            removed_blocks += 1
        elif len(kept_lines) != len(lines):
            new_block = begin + "\n" + "\n".join(kept_lines) + "\n" + end
            toc = toc[:m.start()] + new_block + toc[m.end():]

    if removed_lines or removed_blocks:
        write_file_atomic(toc_path, toc)
        print("\n=== Nettoyage final du .toc ===")
        if removed_lines:
            print(f"  {removed_lines} ligne(s) fantôme(s) retirée(s) "
                  f"(fichier référencé mais absent du disque).")
        if removed_blocks:
            print(f"  {removed_blocks} bloc(s) de données entièrement "
                  f"retiré(s) (plus aucun fichier valide dedans).")


def print_phase_check():
    """Resume du controle des phases (voir phase_refusal)."""
    rows = [(enc, c) for enc, c in sorted(PHASE_CHECK.items()) if c[1] or c[2]]
    if not rows:
        return
    print("\nControle des phases (logs Timeline) :")
    for enc, (seen, refused, bad) in rows:
        phases = ", ".join(format_lua_phase(b) for b in sorted(bad)) or "-"
        if refused:
            print(f"  [REFUS] {enc} : {refused}/{seen} logs ecartes "
                  f"(phases hors modele : {phases}).")
        else:
            print(f"  [INFO] {enc} : phases {phases} du log ignorees, comme prevu "
                  f"par NSRT_RUNTIME_PHASES ({seen} logs).")


def main():
    # Declarees ici, avant tout usage : argparse lit certains de ces
    # reglages comme valeur par defaut d'option plus bas.
    global TIMELINE_API, TIMELINE_BASE, TIMELINE_CA
    global TIMELINE_EXPORT, EXPORT_CONSENSUS, EXPORT_CONSENSUS_SHARE, EXPORT_STANDARD
    # argparse(action="version") quitte déjà normalement. Ce chemin explicite
    # garantit aussi qu'un lanceur Python inhabituel ne poursuive jamais la
    # génération après une simple demande de version.
    if sys.argv[1:] == ["--version"]:
        print(f"NSRTAutoReminders-build.py {SCRIPT_VERSION}")
        return

    ap = argparse.ArgumentParser(
        prog="NSRTAutoReminders-build.py",
        description=(
            "Construit les fichiers de donnees Lua de NSRT AutoReminders "
            "depuis Timeline (https://wowtools.fr/timeline/), seule source : "
            "top logs, plans Raid CD, courbes Personal CD, raids et saisons. "
            "Le script ne contacte jamais Warcraft Logs directement."
        ),
        epilog="""EXEMPLES
  Afficher cette aide :
    python3 NSRTAutoReminders-build.py --help

  Verifier uniquement les raids et saisons de Timeline :
    python3 NSRTAutoReminders-build.py --seasons-only

  Generer les donnees avec les reglages recommandes :
    python3 NSRTAutoReminders-build.py

  Personal CD avec 4 timelines Mythique et 2 Heroique, sans logs standard :
    python3 NSRTAutoReminders-build.py --mythic-logs 4 --no-standard

  Ne pas lire les saisons du site et utiliser les tables locales :
    python3 NSRTAutoReminders-build.py --no-seasons-check

WARCRAFT LOGS
  Depuis la 7.0.0, plus aucune requete ne part vers Warcraft Logs : WoW
  Timeline les lit pour nous (un seul acces, un seul quota) et sert tout ce
  dont l'addon a besoin. Les routes /api/v1/export/* (top logs en une
  requete, Raid CD, Personal CD) sont reservees aux IP de la liste blanche
  du service (RATE_LIMIT_ALLOW) ou a un lancement depuis le serveur.
  --wcl-only et --no-wcl restent acceptes comme anciens noms de
  --seasons-only et --no-seasons-check ; --wcl-delay et --wcl-max-retries
  sont ignores.

GESTION DES TIMELINES INVALIDES
  Par defaut, 3 logs Mythique et 2 Heroique par boss et par spe, en top
  logs comme en logs standard (--mythic-logs, --heroic-logs ; --top N force
  N top logs partout). Les logs standard sont marques `standard = true` :
  l'addon ne les montre qu'en mode « Standard logs ». Un log vide ou
  illisible est ignore sans consommer le quota. Le script continue alors
  avec la candidate suivante classee par popularite. Un bilan n'est affiche
  que si toutes les candidates sont epuisees avant d'obtenir le quota
  demande.

FICHIERS LOCAUX
  .env                 optionnel : TIMELINE_API, TIMELINE_CA
  .cache_timeline/  cree seulement si --cache-hours > 0 (voir plus haut)

SECURITE
  Ne publie jamais le fichier .env. Le script n'a plus besoin d'identifiants
  Warcraft Logs : s'il en reste dans le .env, ils ne sont plus lus.
""",
        formatter_class=argparse.RawDescriptionHelpFormatter,
        add_help=False,
    )
    ap._optionals.title = "Options generales"
    ap.add_argument(
        "-h", "--help", action="help",
        help="Afficher cette aide detaillee puis quitter.",
    )
    ap.add_argument(
        "--version", action="version",
        version=f"%(prog)s {SCRIPT_VERSION}",
        help="Afficher la version du script puis quitter.",
    )

    generation = ap.add_argument_group("Generation des donnees")
    generation.add_argument(
        "--source", choices=["timeline", "lorrgs", "both"],
        default="timeline",
        help=(
            "Source a generer. Seule 'timeline' existe depuis la 14.0.0 "
            "; 'both' et 'lorrgs' restent "
            "acceptes comme synonymes pour ne pas casser les scripts."
        ),
    )
    generation.add_argument(
        "--out", default="Data_Timeline.lua", metavar="FICHIER",
        help=(
            "Chemin indicatif (utilise seulement pour retrouver le dossier "
            "de l'addon si --addon-dir n'est pas fourni). Les donnees sont "
            "ecrites sous Data/Timeline/<Boss>.lua et le .toc est mis a "
            "jour automatiquement. Defaut : Data_Timeline.lua."
        ),
    )
    generation.add_argument(
        "--addon-dir", default=None, metavar="DOSSIER",
        help=(
            "Dossier de l'addon en jeu (celui qui contient "
            "NSRTAutoReminders.toc), si ce n'est pas celui du script ou "
            "de --out. Permet de generer les donnees depuis n'importe quel "
            "dossier de travail tout en mettant a jour le vrai .toc "
            "installe en jeu (WoW/_retail_/Interface/AddOns/NSRTAutoReminders "
            "par exemple). Sans cette option, le dossier de --out est "
            "utilise."
        ),
    )
    generation.add_argument(
        "--raid", metavar="SLUG",
        help=(
            "Limiter la generation a un raid. Utile pour tester rapidement "
            "un nouveau raid. Exemple : the-voidspire."
        ),
    )
    generation.add_argument(
        "--difficulty", choices=["mythic", "heroic"],
        help="Sans effet depuis la 14.0.0.",
    )
    generation.add_argument(
        "--season", choices=["current", "all"], default=None,
        help=(
            "Choisir la saison courante seulement ou toutes les saisons. "
            "Sans cette option : saison courante seulement."
        ),
    )
    generation.add_argument(
        "--no-nsrt-fetch", action="store_true",
        help=(
            "Ne rien lire chez NSRT sur GitHub : ni le modele de phases "
            "(EncounterAlerts), ni la liste des boss (BossData). Le script "
            "s'en tient alors a ses tables internes. Les BORNES de phase ne "
            "sont pas concernees : elles viennent des top logs de l'API, "
            "jamais de NSRT."
        ),
    )
    generation.add_argument(
        "--no-version-bump", action="store_true",
        help=(
            "Ne pas incrementer '## Version:' dans NSRTAutoReminders.toc a la "
            "fin du run. Par defaut le dernier nombre augmente de 1 "
            "(9.5.0 -> 9.5.1), pour que la liste d'addons de WoW montre que "
            "les donnees ont ete regenerees."
        ),
    )
    generation.add_argument(
        "--timeline-api", default=None, metavar="URL",
        help=(
            "Adresse de Timeline, interroge en priorite pour les top "
            "logs (ex. http://serveur:8000/api). Peut aussi venir de "
            "TIMELINE_API dans le .env. Si le service ne repond pas, "
            "l'etape des top logs est abandonnee et les donnees existantes "
            "sont conservees. "
            f"Defaut : {TIMELINE_DEFAULT}."
        ),
    )
    generation.add_argument(
        "--timeline-ca", default=None, metavar="FICHIER",
        help=(
            "Certificat racine de Caddy pour le HTTPS de Timeline. Defaut : "
            "TIMELINE_CA dans le .env, sinon caddy-root.crt a cote du script."
        ),
    )
    generation.add_argument(
        "--no-export", action="store_true",
        help=(
            "Ne pas utiliser /api/v1/export : interroger /spec_ranking une "
            "spe a la fois, comme avant. Par defaut l'export est tente au "
            "demarrage et utilise s'il repond (une requete par boss et "
            "difficulte au lieu d'une par spe). Il est reserve aux IP de "
            "RATE_LIMIT_ALLOW cote service ; un refus fait repartir le script "
            "sur l'ancien mode pour les top logs. Sans export, Raid CD et "
            "Personal CD ne sont pas mis a jour (leurs fichiers sont gardes)."
        ),
    )
    generation.add_argument(
        "--consensus-share", type=float, default=EXPORT_CONSENSUS_SHARE,
        metavar="PART",
        help=(
            "Part des top logs qui doivent concorder pour qu'un moment entre "
            "dans le « Plan consensus » calcule depuis l'export. A garder "
            "egal a consensus_min_share du config.yaml du service, sinon la "
            "variante differera de celle du site. "
            f"Defaut : {EXPORT_CONSENSUS_SHARE}."
        ),
    )
    generation.add_argument(
        "--no-consensus", action="store_true",
        help=(
            "Ne pas ajouter les variantes « Plan consensus » (moments communs "
            "a la majorite des top logs) et « Plan standard » (meme calcul "
            "sur les logs standard) fournies par Timeline."
        ),
    )
    generation.add_argument(
        "--top", type=int, default=None, metavar="N",
        help=(
            "Force N top logs par boss, specialisation ET difficulte, au lieu "
            "de --mythic-logs / --heroic-logs. 0 pour tout conserver."
        ),
    )
    generation.add_argument(
        "--mythic-logs", type=int, default=3, metavar="N",
        help=(
            "Personal CD : N timelines Mythique par spe et par boss, en Top "
            "logs comme en Standard logs. Defaut : 3."
        ),
    )
    generation.add_argument(
        "--heroic-logs", type=int, default=2, metavar="N",
        help=(
            "Personal CD : N timelines Heroique par spe et par boss, en Top "
            "logs comme en Standard logs. Defaut : 2."
        ),
    )
    generation.add_argument(
        "--no-standard", action="store_true",
        help=(
            "Ne pas ecrire les Standard logs ni le Plan standard (rangs "
            "400 a 410 du classement de la spe, export Timeline)."
        ),
    )
    seasons = ap.add_argument_group("Saisons et donnees de l'addon")
    seasons.add_argument(
        "--seasons-only", "--wcl-only", dest="seasons_only", action="store_true",
        help=(
            "Synchroniser les boss NSRT, lire les raids/saisons sur WoW "
            "Timeline, puis quitter sans generer de fichier Lua. "
            "(--wcl-only : ancien nom.)"
        ),
    )
    seasons.add_argument(
        "--no-seasons-check", "--no-wcl", dest="no_seasons_check", action="store_true",
        help=(
            "Ne pas lire les raids/saisons sur Timeline : le script s'en "
            "tient a ses tables (SEASONS, RAID_NAMES). (--no-wcl : ancien nom.)"
        ),
    )
    seasons.add_argument(
        "--no-personal-curves", action="store_true",
        help=(
            "Ne pas lire les courbes Personal CD (degats infliges des DPS, "
            "subis des tanks) sur Timeline : Data/PersonalCD/ reste tel "
            "quel."
        ),
    )
    seasons.add_argument(
        "--current-season", type=int, default=None, metavar="N",
        help=(
            "Forcer la saison courante. A utiliser pour corriger ou imposer "
            "un choix; sinon le script utilise ses tables internes et les "
            "saisons de Timeline."
        ),
    )
    seasons.add_argument(
        "--env-file", default=".env", metavar="FICHIER",
        help=(
            "Fichier .env (TIMELINE_API, TIMELINE_CA). Defaut : .env."
        ),
    )
    # Anciennes options Warcraft Logs : acceptees pour ne pas casser les
    # scripts de lancement, sans effet depuis la 7.0.0.
    seasons.add_argument("--wcl-delay", type=float, default=None,
                         help=argparse.SUPPRESS)
    seasons.add_argument("--wcl-max-retries", type=int, default=None,
                         help=argparse.SUPPRESS)

    execution = ap.add_argument_group("Cache et execution")
    execution.add_argument(
        "--cache-hours", type=float, default=DEFAULT_CACHE_HOURS,
        metavar="HEURES",
        help=(
            "Duree de validite du cache Timeline. Par defaut (0), "
            "le cache est entierement desactive : rien n'est lu ni ecrit, "
            "le dossier .cache_timeline n'est meme "
            "crees, chaque execution retelecharge tout. Mets une valeur "
            "positive (ex. 24) pour reactiver le cache et eviter de "
            "retelecharger a chaque run."
        ),
    )
    args = ap.parse_args()

    # Source des top logs : Timeline si configure et joignable, sinon Lorrgs.
    load_dotenv(args.env_file)
    wt_api = (args.timeline_api or os.environ.get("TIMELINE_API", "")
              or TIMELINE_DEFAULT).strip().rstrip("/")
    ca = args.timeline_ca or os.environ.get("TIMELINE_CA", "").strip()
    if not ca:
        beside = os.path.join(os.path.dirname(os.path.abspath(__file__)), "caddy-root.crt")
        ca = beside if os.path.isfile(beside) else ""
    if ca and not os.path.isfile(ca):
        print(f"[WARN] Certificat Timeline introuvable : {ca} (ignore).")
        ca = ""
    TIMELINE_CA = ca or None
    EXPORT_CONSENSUS = not args.no_consensus
    EXPORT_CONSENSUS_SHARE = args.consensus_share
    EXPORT_STANDARD = not args.no_standard
    PERSONAL_LOGS["Mythic"] = max(1, args.mythic_logs)
    PERSONAL_LOGS["Heroic"] = max(1, args.heroic_logs)
    if wt_api:
        TIMELINE_BASE = wt_api
        ok, why = timeline_alive(wt_api)
        if ok:
            TIMELINE_API = wt_api
            print(f"[OK  ] Timeline joignable ({wt_api}) : source des top logs.")
            # Export complet : une requete par boss et difficulte au lieu
            # d'une par spe. Teste une seule fois ; un refus (403 : IP hors
            # liste blanche) n'est pas une panne, juste l'ancien mode.
            if not args.no_export:
                ready, why_export = timeline_export_ready(wt_api)
                TIMELINE_EXPORT = ready
                if ready:
                    print(f"[OK  ] Export complet autorise ({why_export}) : "
                          f"1 requete par boss et difficulte, toutes spes "
                          f"comprises.")
                else:
                    print(f"[INFO] Export complet indisponible : {why_export}.")
                    print("       Lecture spe par spe (/spec_ranking), "
                          "comportement inchange.")
        else:
            # Plus aucune source de secours depuis le retrait de Lorrgs.
            # L'etape des top logs est donc abandonnee, et les donnees du run
            # precedent sont conservees telles quelles : mieux vaut une
            # timeline datee qu'une timeline fausse ou absente.
            print(f"[ERR ] Timeline indisponible ({wt_api}) : {why}.")
            print("       L'etape des top logs est abandonnee ; les fichiers "
                  "existants sont conserves.")
    else:
        print("[ERR ] Adresse de Timeline non configuree : renseigner "
              "TIMELINE_API dans le .env ou --timeline-api.")

    if requests is None:
        ap.error(
            "le module 'requests' est requis. Installe-le avec : "
            "python3 -m pip install requests"
        )
    if args.seasons_only and args.no_seasons_check:
        ap.error("--seasons-only et --no-seasons-check ne peuvent pas etre "
                 "utilises ensemble")
    # "lorrgs" reste accepte comme ancien nom de la source des top logs, pour
    # ne pas casser les scripts et les habitudes. Un seul nom circule ensuite.
    if args.source in ("lorrgs", "both"):
        args.source = "timeline"
    if args.difficulty:
        print("[INFO] --difficulty : sans effet depuis la 14.0.0, ignoree.")
    if args.current_season is not None and args.current_season <= 0:
        ap.error("--current-season doit etre superieur a zero")
    if args.wcl_delay is not None or args.wcl_max_retries is not None:
        print("[INFO] --wcl-delay / --wcl-max-retries : sans effet depuis la "
              "7.0.0 (plus aucune requête Warcraft Logs), ignorées.")
    if args.top is not None and args.top < 0:
        ap.error("--top doit etre egal ou superieur a zero")
    if args.mythic_logs < 1 or args.heroic_logs < 1:
        ap.error("--mythic-logs et --heroic-logs doivent etre superieurs a zero")
    if args.cache_hours < 0:
        ap.error("--cache-hours doit etre egal ou superieur a zero")

    print("=== Préparation : boss connus (synchro NSRT) ===")
    migrate_lorrgs_layout(addon_root(args))
    # Saison d'abord : la liste NSRT de la saison et son dossier
    # EncounterAlerts en dependent (nouvelle saison sans rien modifier ici).
    args.current_season = sync_seasons_from_site(args)
    apply_current_season(args.current_season)
    sync_bosses_from_nsrt(offline=args.no_nsrt_fetch)
    add_site_bosses(args.current_season)
    # Modele de phases charge ici, une fois pour tout le run : phase_model_for()
    # lit ensuite le cache memorise, et --no-nsrt-fetch est donc respecte par
    # tous ses appels sans avoir a le propager partout.
    nsrt_phase_models(offline=args.no_nsrt_fetch)
    cross_check_site_nsrt(args)
    if args.seasons_only:
        print("\nLecture des raids et saisons terminée.")
        return
    archive_previous_season_if_needed(args)
    aborted_sources = []
    if not TIMELINE_API:
        # Service injoignable : signale comme un abandon, pour que
        # l'incrementation de version en tienne compte et que le
        # nettoyage du .toc ne retire pas les fichiers existants.
        aborted_sources.append("Timeline")
        print("[ABANDON] Timeline : service injoignable, "
              "donnees existantes conservees.")
    else:
        try:
            build_toplogs(args)
        except SourceBuildAborted as exc:
            aborted_sources.append("Timeline")
            print(f"[ABANDON] Timeline : {exc}")

    # Le nettoyage doit tourner meme si une (ou les deux) source(s) ci-dessus
    # n'a rien eu a generer : sinon le .toc garde des lignes fantomes vers
    # des fichiers qui ne seront jamais regeneres (voir SourceBuildAborted).
    hint_dir = addon_root(args)
    # Independant des sources : l'addon en a besoin pour redecouper une
    # timeline absolue en phases NSRT, y compris pour les notes importees.
    write_phase_table(hint_dir)
    write_boss_timelines(hint_dir)
    write_raidcd_files(args, hint_dir)
    write_personal_curves(args, hint_dir)
    write_spell_table(hint_dir, spell_meta_table(args.cache_hours))
    prune_stale_toc_entries(hint_dir)

    print_phase_check()

    # Incrementation de version : seulement si la generation a produit quelque
    # chose. Un run ou toutes les sources ont echoue ne doit pas faire croire,
    # par un numero neuf, que les donnees ont ete rafraichies.
    all_failed = bool(aborted_sources)
    if not (all_failed or args.no_version_bump):
        bumped = bump_addon_version(hint_dir)
        if bumped:
            print(f"\nVersion de l'addon : {bumped[0]} -> {bumped[1]}")

    # En dernier, pour que l'avertissement soit la derniere chose lue.
    check_addon_version(hint_dir)

    if all_failed:
        sys.exit(
            f"\nAucune source n'a produit de donnees ({', '.join(aborted_sources)}). "
            f"Le .toc a quand meme ete nettoye des fichiers absents."
        )


if __name__ == "__main__":
    main()
