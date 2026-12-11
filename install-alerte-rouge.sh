#!/usr/bin/env bash
# MiaOS — recommandation 16 : mode alerte rouge. Rejouable, sans sudo.
# Quand Uptime Kuma signale un service en panne (2 relevés de suite, ~2 min), tout MiaOS passe
# en « rouge-alerte » (bouton Démarrer, halo, cartes, barre, fond) puis revient à la couleur choisie
# quand tout est de nouveau en ligne. Serveur injoignable = aucun changement.
# Commandes : miaos-alerte-rouge etat | test | fin | off | on
# Retour arrière : systemctl --user disable --now miaos-alerte-rouge.timer ; miaos-alerte-rouge fin
set -euo pipefail
cd "$(dirname "$0")"
[ -x ~/.local/bin/miaos-theme ] || { echo "Lance d'abord ./install-selecteur-theme.sh"; exit 1; }
install -Dm755 outils/miaos-alerte-rouge ~/.local/bin/miaos-alerte-rouge
install -Dm644 config/alerte-rouge/miaos-alerte-rouge.service ~/.config/systemd/user/miaos-alerte-rouge.service
install -Dm644 config/alerte-rouge/miaos-alerte-rouge.timer ~/.config/systemd/user/miaos-alerte-rouge.timer
systemctl --user daemon-reload
systemctl --user enable --now miaos-alerte-rouge.timer >/dev/null
~/.local/bin/miaos-alerte-rouge etat
echo "Fini. Essai : miaos-alerte-rouge test   (puis miaos-alerte-rouge fin)"
