#!/usr/bin/env bash
# MiaOS — allègement, partie système (sudo). Rejouable et réversible.
# Désactive des services système inutiles sur le Surface (~140 Mo) :
#   abrt*         rapports de plantage automatiques (5 processus)
#   rsyslog       doublon du journal systemd (journalctl suffit)
#   ModemManager  modems 3G/4G — le Surface Pro 5 n'en a pas
#   stratisd      volumes Stratis — on utilise Btrfs
#   pcscd         lecteurs de cartes à puce (se relance seul via son socket si besoin)
# Annuler : sudo systemctl enable --now <service>
set -euo pipefail
[ "$(id -u)" = 0 ] || { echo "À lancer avec sudo : sudo $0"; exit 1; }
cd "$(dirname "$0")/.."
SERVICES=(abrtd abrt-journal-core abrt-oops abrt-xorg abrt-vmcore abrt-pstoreoops rsyslog ModemManager stratisd pcscd)
etat="backups/allegement-root-$(date +%Y%m%d-%H%M%S).txt"
for s in "${SERVICES[@]}"; do echo "$s $(systemctl is-enabled $s 2>/dev/null || echo absent)"; done > "$etat"
chown "${SUDO_USER:-root}:" "$etat" 2>/dev/null || true
echo "État d'avant sauvegardé : $etat"
for s in "${SERVICES[@]}"; do
  systemctl list-unit-files "$s.service" --no-legend | grep -q . || continue
  systemctl disable --now "$s.service" >/dev/null 2>&1 && echo "désactivé : $s"
done
free -h | awk 'NR==2{print "Mémoire : " $3 " utilisés / " $2}'
