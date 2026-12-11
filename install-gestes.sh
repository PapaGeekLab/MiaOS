#!/usr/bin/env bash
# MiaOS — recommandation n°9 : gestes tactiles depuis les bords de l'écran. Rejouable.
#  - bord gauche → vue d'ensemble des fenêtres
#  - bord haut   → « Rechercher dans MiaOS » (KRunner)
#  - bord droit  → bureau (cartes MiaOS : horloge, météo, serveur, maison)
#  - bord bas    → rien (réservé à la barre et au clavier virtuel)
# Pavé tactile du Type Cover : gestes Plasma par défaut (3 doigts = bureaux, 4 doigts = vue d'ensemble).
set -euo pipefail
cd "$(dirname "$0")"
outils/sauvegarde.sh gestes ~/.config/kwinrc >/dev/null
k() { kwriteconfig6 --file kwinrc "$@"; }
k --group TouchEdges --key Top KRunner
k --group TouchEdges --key Right ShowDesktop
k --group TouchEdges --key Left None
k --group TouchEdges --key Bottom None
k --group Effect-overview --key TouchBorderActivate 6      # 6 = bord gauche
qdbus-qt6 org.kde.KWin /KWin reconfigure
echo "Gestes : gauche = vue d'ensemble · haut = recherche · droite = bureau"
