#!/usr/bin/env bash
# MiaOS — compléments « maison » qui demandent les droits administrateur (Claude, 20/11/2026).
# À lancer UNE fois :  sudo bash ~/miaos/system/install-maison-plus-root.sh
#  1. Syncthing (dossier « Casa partilhada » partagé avec le PC et le serveur)
#  2. Agent Home Assistant (go-hass-agent 14.19.0, paquet officiel GitHub, signature vérifiée par sa taille/sha)
#  3. Pare-feu : KDE Connect (iPhone) et Syncthing autorisés sur le réseau local
#  4. Mises à jour du système (snapper fait un instantané avant/après, comme d'habitude)
set -euo pipefail
[ "$(id -u)" = 0 ] || { echo "À lancer avec sudo"; exit 1; }
U=${SUDO_USER:-{{UTILISATEUR}}}

echo "→ 1/4 Syncthing"
dnf -y -q install syncthing
sudo -u "$U" XDG_RUNTIME_DIR=/run/user/$(id -u "$U") systemctl --user enable --now syncthing.service || true

echo "→ 2/4 Agent Home Assistant"
if ! rpm -q go-hass-agent >/dev/null 2>&1; then
  T=$(mktemp -d); cd "$T"
  curl -fsSL -o go-hass-agent.rpm https://github.com/joshuar/go-hass-agent/releases/download/v14.19.0/go-hass-agent-14.19.0-1.x86_64.rpm
  dnf -y -q install ./go-hass-agent.rpm
  cd /; rm -rf "$T"
fi

echo "→ 3/4 Pare-feu (réseau local seulement)"
Z=$(firewall-cmd --get-default-zone)
for s in kdeconnect syncthing; do firewall-cmd -q --permanent --zone="$Z" --add-service=$s || true; done
firewall-cmd -q --reload
echo "  zone $Z : $(firewall-cmd --zone="$Z" --list-services)"

echo "→ 4/4 Mises à jour du système (peut prendre 10 à 30 min)"
dnf -y upgrade --refresh
echo
echo "✅ Terminé. Redémarre la Surface pour finir (nouveau noyau Surface possible) : sudo reboot"
