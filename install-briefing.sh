#!/usr/bin/env bash
# MiaOS — recommandation n°14 : briefing du jour (« Bom dia {{PRENOM}} » + météo, maison, serveur, nuit, santé). Rejouable.
#  - 90 s après la première ouverture de session du jour, et à 7 h 30 si la session est déjà ouverte
#  - menu : « Briefing MiaOS » pour le relancer ; réglages : ~/.config/miaos/briefing.conf
set -euo pipefail
cd "$(dirname "$0")"
install -Dm755 outils/miaos-briefing ~/.local/bin/miaos-briefing
[ -e ~/.config/miaos/briefing.conf ] || install -Dm644 config/briefing/briefing.conf ~/.config/miaos/briefing.conf
install -Dm644 config/briefing/miaos-briefing.desktop ~/.local/share/applications/miaos-briefing.desktop
install -Dm644 config/briefing/miaos-briefing.service ~/.config/systemd/user/miaos-briefing.service
install -Dm644 config/briefing/miaos-briefing.timer ~/.config/systemd/user/miaos-briefing.timer
systemctl --user daemon-reload
systemctl --user enable --now miaos-briefing.timer >/dev/null
echo "Briefing installé."
