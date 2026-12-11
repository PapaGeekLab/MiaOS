#!/usr/bin/env bash
# MiaOS — recommandation n°4, partie système (à lancer avec sudo). Rejouable.
#  - dnf5-automatic : téléchargement quotidien des mises à jour, sans installation
# Retour arrière : sudo systemctl disable --now dnf5-automatic.timer ; sudo dnf remove dnf5-plugin-automatic
set -euo pipefail
[ "$(id -u)" = 0 ] || { echo "Lance-moi avec sudo."; exit 1; }
cd "$(dirname "$0")/.."
sauve="backups/mises-a-jour-root-$(date +%Y%m%d-%H%M%S)"; mkdir -p "$sauve"
cp -a --parents /etc/dnf/automatic.conf "$sauve/" 2>/dev/null || true
chown -R "${SUDO_USER:-root}": "$sauve"

dnf install -y -q dnf5-plugin-automatic
install -Dm644 system/mises-a-jour/automatic.conf /etc/dnf/automatic.conf
systemctl enable --now dnf5-automatic.timer
systemctl list-timers dnf5-automatic.timer --no-legend
