# MiaOS

**Un bureau KDE Plasma qui parle à votre maison.** MiaOS transforme un PC ou une tablette sous Fedora KDE en tableau de bord pour la maison connectée : la météo et les pièces sur le bureau, vos films et votre musique, l'état de votre serveur, l'assistant vocal, la sauvegarde automatique. Tout reste chez vous.

Né sur une vieille **Surface Pro (2017)** qui a retrouvé une seconde vie, MiaOS marche aussi sur n'importe quel PC Fedora KDE.

> 🇵🇹 Feito em Portugal. L'interface est en français, l'assistant vocal en portugais.

<!-- CAPTURES : à ajouter (aucune donnée de la maison, aucun nom, aucune adresse) -->

## Ce qu'il fait

| | |
|---|---|
| 🎨 **Apparence** | 6 thèmes de couleur (hologramme cyan, or, argent, violet…), coins arrondis, écran de démarrage et écran de verrouillage assortis, sons, icônes |
| 🏠 **Maison** | Widget Home Assistant (températures des pièces, interrupteurs), recherche « Maison » dans KRunner, raccourcis clavier (lumière, allumer le PC, « Boa noite »), caméras |
| 🎬 **Médias** | Jellyfin et Navidrome : reprendre la lecture, nouveautés, recherche, copie hors ligne « à emporter », mode cinéma (ne pas déranger pendant un film), enceinte Music Assistant |
| 🗣️ **Voix** | « Parler à MiaOS » : Whisper + Piper (portugais) dans Home Assistant, 100 % local |
| 🌅 **Briefing du matin** | Météo, maison, serveur, nuit, santé de la machine, à la première ouverture de session |
| 🩺 **Docteur** | Bilan régulier : disque, espace, instantanés, sauvegarde, services, mises à jour |
| 🚨 **Alerte rouge** | Tout le bureau passe au rouge quand Uptime Kuma signale une panne, puis revient tout seul |
| 🔒 **Sécurité** | Instantanés Btrfs (snapper), sauvegarde chiffrée quotidienne (restic), mises à jour encadrées, verrouillage automatique quand vous quittez la maison |
| 🌍 **Mode dehors** | Hors du Wi-Fi de la maison : Internet passe par la maison (Tailscale) et les pubs restent bloquées (AdGuard) |
| ✍️ **Tablette** | Gestes depuis les bords de l'écran, raccourcis du stylet, barre adaptée au tactile |

## Ce qu'il vous faut

- **Fedora KDE Plasma** (testé sur Fedora 45, Surface Pro 2017).
- Un **serveur à la maison** avec **Home Assistant**. Facultatifs : Jellyfin, Navidrome, Music Assistant, Uptime Kuma, Glances, AdGuard Home, Tailscale.
- Un accès SSH par clé à ce serveur.

Les secrets (jeton Home Assistant, identifiants Jellyfin…) ne sont **jamais** dans le dépôt : ils vont dans `~/.config/miaos/secrets.env` (droits 600), avec `outils/enregistre-secret.sh`.

## Installation

> 🧪 **Première version publique.** MiaOS tourne tous les jours chez nous, mais l'installation sur une autre machine (`configurer.sh`) est toute neuve. Un souci ? Ouvrez une *issue*, ça aide beaucoup.

```bash
sudo dnf install git ImageMagick
git clone https://github.com/PapaGeekLab/MiaOS.git ~/miaos
cd ~/miaos
./configurer.sh        # 1re fois : crée reglages.env
nano reglages.env      # votre prénom, l'adresse du serveur, le Wi-Fi de la maison…
./configurer.sh        # applique vos réglages
./installer.sh --liste # voir ce qui sera fait, sans rien toucher
./installer.sh         # tout installer (demande le mot de passe sudo une fois)
```

Chaque partie peut aussi s'installer seule (`./install-theme.sh`, `./install-maison.sh`…). Les scripts sont **rejouables** et gardent une copie de vos réglages avant de les changer.

## Ce que MiaOS ne fait pas

- Il ne fournit aucun film, aucune musique, aucun jeu : il se branche sur **vos** services.
- Il n'envoie rien sur Internet : tout passe par votre réseau (ou votre Tailscale).

## Soutenir le projet ❤️

MiaOS est gratuit et le restera. S'il vous rend service, vous pouvez soutenir son développement :

[![Offrez-moi un café sur Ko-fi](https://ko-fi.com/img/githubbutton_sm.svg)](https://ko-fi.com/papageeklab)

Le bouton « ❤️ Sponsor » en haut de la page mène au même endroit. Vous pouvez aussi laisser une ⭐ sur GitHub : ça fait toujours plaisir, et ça aide d'autres personnes à trouver le projet.

Les tutos, l'histoire du projet et nos autres bricolages : **[PapaGeekLab](https://papageeklab.com)**.

## Licence

[MIT + Commons Clause](LICENSE) : vous pouvez utiliser, modifier et partager MiaOS librement et gratuitement, mais **pas le vendre** (ni vendre un service qui repose surtout sur lui).

Projet indépendant, sans lien avec KDE, Fedora, Microsoft ni Home Assistant.
