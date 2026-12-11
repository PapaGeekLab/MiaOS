#!/usr/bin/env bash
# MiaOS — recommandation n°15 : « MiaOS docteur ». Rejouable.
#  - bilan : SSD (UDisks2), espace, instantanés, sauvegarde, dépôt, mises à jour, services, noyau, coins arrondis, RAM
#  - minuteur : 10 min après l'ouverture de session puis toutes les 6 h ; notification si un problème apparaît
#  - carte « État du système » : verte seulement si Surface + docteur + Uptime Kuma sont OK ; un appui ouvre le bilan
#  - menu : « MiaOS docteur »
set -euo pipefail
cd "$(dirname "$0")"
install -Dm755 outils/miaos-docteur ~/.local/bin/miaos-docteur
install -Dm644 config/docteur/miaos-docteur.desktop ~/.local/share/applications/miaos-docteur.desktop
install -Dm644 config/docteur/miaos-docteur.service ~/.config/systemd/user/miaos-docteur.service
install -Dm644 config/docteur/miaos-docteur.timer ~/.config/systemd/user/miaos-docteur.timer
systemctl --user daemon-reload
systemctl --user enable --now miaos-docteur.timer >/dev/null
~/.local/bin/miaos-docteur
kpackagetool6 -t Plasma/Applet -u widgets/org.miaos.cartes >/dev/null
systemctl --user restart plasma-plasmashell
outils/miaos-theme --reapplique   # garde la couleur choisie avec miaos-theme (recommandation 18)
echo "MiaOS docteur : $(sed -n 's/^ "resume": "\(.*\)",\{0,1\}$/\1/p' ~/.local/share/miaos/docteur.json)"

# Recommandation 19 (20/11/2026) : le bilan part aussi au serveur (Uptime Kuma « Surface — santé »), si KUMA_PUSH_DOCTEUR est dans secrets.env
install -Dm755 outils/miaos-docteur-serveur ~/.local/bin/miaos-docteur-serveur
install -d ~/.config/systemd/user/miaos-docteur.service.d
printf '[Service]\nExecStartPost=-%%h/.local/bin/miaos-docteur-serveur\n' > ~/.config/systemd/user/miaos-docteur.service.d/serveur.conf
systemctl --user daemon-reload
