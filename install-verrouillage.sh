#!/usr/bin/env bash
# MiaOS — recommandation n°17 : écran de verrouillage au style MiaOS. Rejouable.
# Reprend le fond animé de l'écran de connexion (org.miaos.accueil : fond cyan, anneaux HUD,
# « Bom dia / Boa tarde / Boa noite {{PRENOM}} », heure + date) ; la carte mot de passe reste celle de KDE.
# Prérequis : ./install-identite.sh (installe le fond org.miaos.accueil).
# Retour arrière : restaurer backups/verrouillage-*/…/kscreenlockerrc dans ~/.config/
set -euo pipefail
cd "$(dirname "$0")"
nom="${1:-{{PRENOM}}}"
outils/sauvegarde.sh verrouillage ~/.config/kscreenlockerrc >/dev/null || true

kpackagetool6 -t Plasma/Wallpaper -l 2>/dev/null | grep -q org.miaos.accueil \
  || { echo "Fond org.miaos.accueil absent : lance d'abord ./install-identite.sh"; exit 1; }

k() { kwriteconfig6 --file kscreenlockerrc "$@"; }
k --group Greeter --key WallpaperPlugin org.miaos.accueil
k --group Greeter --group Wallpaper --group org.miaos.accueil --group General --key nom "$nom"
k --group Greeter --group LnF --group General --key showMediaControls true
k --group Daemon --key Autolock true
k --group Daemon --key LockOnResume true
k --group Daemon --key Timeout 10          # verrouillage après 10 min d'inactivité
k --group Daemon --key LockGrace 5         # 5 s pour annuler en bougeant
echo "Écran de verrouillage MiaOS configuré — essaie Meta+L."
