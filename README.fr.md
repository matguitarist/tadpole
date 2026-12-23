# Tadpole

> [English version](README.md)

[![Tests](https://github.com/matguitarist/tadpole/actions/workflows/tests.yml/badge.svg)](https://github.com/matguitarist/tadpole/actions/workflows/tests.yml)

*Un gestionnaire de mods pour Baldur’s Gate 3 sur macOS.*

Installez, ordonnez et mettez à jour vos mods Baldur’s Gate 3 sur Mac : parcourez Nexus Mods et installez des mods ou collections dans l’app, réglez l’ordre de chargement, lancez des mods Script Extender et sauvegardez vos parties.

**[Télécharger Tadpole pour Mac](https://github.com/matguitarist/tadpole/releases/latest/download/Tadpole.dmg)** (macOS 14 Sonoma ou plus récent)

![Ordre de chargement dans Tadpole avec les détails et l’image d’un mod depuis Nexus](docs/screenshots/load-order.webp)

## Installation

Ouvrez l’image disque et glissez **Tadpole** dans **Applications**. Tadpole est signé avec un identifiant Apple Developer ID et notarié par Apple ; il s’ouvre comme n’importe quelle app et se met à jour automatiquement.

## Bien démarrer

1. Lancez Baldur’s Gate 3 une première fois jusqu’au menu principal afin que le jeu crée ses dossiers.
2. Pour télécharger des mods dans l’app, ajoutez votre clé API personnelle Nexus Mods dans **Réglages → Nexus Mods** (`⌘,`). La navigation fonctionne sans clé.
   - Les comptes *Premium* téléchargent directement.
   - Les comptes *gratuits* cliquent une fois sur **Slow download** par mod dans la page Nexus ouverte dans Tadpole, puis le mod s’installe tout seul.
3. Choisissez vos mods, puis cliquez sur **Jouer**.

Tout est expliqué dans **Aide → Aide de Tadpole** (`⌘?`).

## Ce qu’il fait

### Vos mods

- **Ordre de chargement :** activez, désactivez et réordonnez vos mods par glisser-déposer avec aperçu Nexus, filtre et annulation. Tadpole met à jour `modsettings.lsx` en gardant une copie de sauvegarde et signale les mods venus de mod.io.
- **Profils :** enregistrez plusieurs ordres de chargement nommés (une partie, une collection), importez des listes (`.json` de BG3 Mod Manager ou `modsettings.lsx`) et exportez les vôtres.
- **Prérequis :** avertit lorsqu’un mod manque, est désactivé ou charge trop tard, et corrige l’ordre avec **Ordonner par prérequis**.
- **Installation :** glissez des fichiers `.pak` ou des archives `.zip`, `.7z` et `.rar` sur la fenêtre. Les doublons sont signalés avec **Garder le plus récent**.
- **Respecte le jeu en cours :** tant que Baldur’s Gate 3 tourne, Tadpole ne touche pas à l’ordre de chargement ; les mods installés entre-temps s’activent dès sa fermeture.

![Profils dans Tadpole](docs/screenshots/profiles.webp)

### Nexus Mods

- **Parcourir et installer** directement dans l’app (comptes gratuits ou Premium), recommander et suivre des mods, et intercepter les liens **Mod Manager Download** du navigateur (partagé avec [Starseed](https://github.com/matguitarist/starseed)).
- **Collections :** repère les mods que vous possédez déjà et installe le reste dans son propre profil si vous le souhaitez.
- **Mises à jour :** vérifie Nexus au lancement et toutes les 6 heures, affiche les changements et met tout à jour sans perdre votre ordre de chargement.

![Collection Nexus dans Tadpole avec les mods exigeant le Script Extender signalés](docs/screenshots/collections.webp)

### Script Extender

Tadpole repère les mods qui exigent Norbyte’s Script Extender et peut installer [bg3se-macos](https://github.com/tdimino/bg3se-macos) (Apple Silicon) ou [le fork de mageweaver](https://github.com/mageweaver/bg3se-macos) depuis **Réglages → Script Extender**, le maintenir à jour, vous prévenir quand il ne prend pas en charge votre build du jeu ou que Steam va mettre le jeu à jour, et afficher son journal en direct avec filtres et recherche.

<img src="docs/screenshots/script-extender-settings.webp" alt="Réglages Script Extender" width="460">

![Journal du Script Extender](docs/screenshots/script-extender-log.webp)

### Et aussi

- **Sauvegardes :** affiche vos sauvegardes avec capture, groupe, difficulté et liste des mods utilisés, permet de recharger exactement ces mods en un clic, et sauvegarde automatiquement en `.zip` avant de jouer si vos mods ont changé.
- **Icône de barre des menus**, barre d’état en bas de fenêtre, assistant de premier lancement, et interface complète en français et en anglais.

![Navigation dans les mods Baldur’s Gate 3 sur Nexus](docs/screenshots/browse.webp)

![Sauvegardes avec groupe et difficulté](docs/screenshots/saves.webp)

---

Tadpole est libre et open source (licence MIT). Non affilié à Larian Studios, Nexus Mods, Norbyte ou au projet bg3se-macos.
