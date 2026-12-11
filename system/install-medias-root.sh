#!/usr/bin/env bash
# MiaOS — médias, partie système (sudo). Rejouable.
#  - installe squeezelite : le Surface devient une enceinte pour Music Assistant (≈ 5 Mo de RAM)
#  - retire Elisa : remplacée par « Musique » (Supersonic, client Navidrome)
# Annuler : sudo dnf remove squeezelite ; sudo dnf install elisa-player
set -euo pipefail
[ "$(id -u)" = 0 ] || { echo "À lancer avec sudo : sudo $0"; exit 1; }
cd "$(dirname "$0")/.."
etat="backups/medias-root-$(date +%Y%m%d-%H%M%S).txt"
rpm -q squeezelite elisa-player > "$etat" 2>&1 || true
chown "${SUDO_USER:-root}:" "$etat" 2>/dev/null || true

dnf install -y -q squeezelite
if rpm -q elisa-player >/dev/null 2>&1; then
  dnf remove -y -q elisa-player && echo "retiré : Elisa"
fi
rpm -q squeezelite
echo "Relance ensuite (sans sudo) : ./install-medias.sh"
