#!/usr/bin/env bash
# MiaOS — recommandation n°4 : mises à jour encadrées, partie utilisateur. Rejouable.
#  - vérification 15 min après l'ouverture de session puis chaque jour à 18 h → notification « Installer »
#  - entrée « Mises à jour » dans le menu ; installation = sudo dnf upgrade (instantanés snapper avant/après)
# Partie système (téléchargement nocturne) : sudo system/install-mises-a-jour-root.sh
set -euo pipefail
cd "$(dirname "$0")"
install -Dm755 outils/miaos-mises-a-jour ~/.local/bin/miaos-mises-a-jour
install -Dm644 config/mises-a-jour/miaos-mises-a-jour.service ~/.config/systemd/user/miaos-mises-a-jour.service
install -Dm644 config/mises-a-jour/miaos-mises-a-jour.timer ~/.config/systemd/user/miaos-mises-a-jour.timer
install -Dm644 config/mises-a-jour/miaos-mises-a-jour.desktop ~/.local/share/applications/miaos-mises-a-jour.desktop
systemctl --user daemon-reload
systemctl --user enable --now miaos-mises-a-jour.timer >/dev/null
echo "Minuteur : $(systemctl --user list-timers miaos-mises-a-jour.timer --no-legend | awk '{print $1, $2, $3}')"
