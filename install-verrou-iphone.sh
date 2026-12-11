#!/usr/bin/env bash
# MiaOS — verrouillage automatique quand {{PRENOM}} quitte la maison (iPhone en localisation « Toujours »). Rejouable.
# Lit {{PERSONNE_HA}} dans Home Assistant chaque minute ; passage de « home » à autre chose = écran verrouillé.
# Retour arrière : systemctl --user disable --now miaos-verrou-iphone.service
set -euo pipefail
cd "$(dirname "$0")"
install -Dm755 outils/miaos-verrou-iphone ~/.local/bin/miaos-verrou-iphone
install -Dm644 config/verrou/miaos-verrou-iphone.service ~/.config/systemd/user/miaos-verrou-iphone.service
systemctl --user daemon-reload
systemctl --user enable --now miaos-verrou-iphone.service >/dev/null
systemctl --user restart miaos-verrou-iphone.service
echo "Verrouillage automatique : $(systemctl --user is-active miaos-verrou-iphone.service) — $(~/.local/bin/miaos-verrou-iphone etat)"
