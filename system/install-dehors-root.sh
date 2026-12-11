#!/usr/bin/env bash
# MiaOS — recommandations 8 et 9 : mode « dehors » (sudo). Rejouable. (Claude, 20/11/2026)
# Prérequis côté maison (une fois) : le serveur « miaos » est proposé comme nœud de sortie Tailscale,
# et tu l'as APPROUVÉ dans la console : login.tailscale.com → Machines → miaos → … → Edit route settings → Use as exit node.
# Annuler : sudo rm /etc/NetworkManager/dispatcher.d/91-miaos-dehors ; sudo tailscale set --exit-node=
set -euo pipefail
[ "$(id -u)" = 0 ] || { echo "À lancer avec sudo"; exit 1; }
cd "$(dirname "$0")/.."
U=${SUDO_USER:-{{UTILISATEUR}}}
install -Dm755 system/networkmanager/91-miaos-dehors /etc/NetworkManager/dispatcher.d/91-miaos-dehors
tailscale set --operator="$U"          # permet aussi au mode dehors d'être (dés)activé sans sudo depuis la session
/etc/NetworkManager/dispatcher.d/91-miaos-dehors none check
# Remet le DNS de chaque connexion active (répare l'effet du bug du 20/11, sans danger sinon)
for i in $(nmcli -t -f DEVICE,TYPE,STATE dev | awk -F: '($2=="wifi"||$2=="ethernet") && ($3=="connecté"||$3=="connected"){print $1}'); do
  nmcli device reapply "$i" >/dev/null 2>&1 || true
done
echo "✓ Mode dehors installé. Il s'active tout seul hors du Wi-Fi de la maison."
