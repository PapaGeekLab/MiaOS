#!/bin/sh
# MiaOS — sonde légère pour les cartes du bureau (lancée toutes les minutes).
# drkonqi-coredump-pickup s'arrête en « échec » après 30 min sans plantage à traiter : bénin, ignoré.
echo "echecs=$( { systemctl --failed --no-legend --plain; systemctl --user --failed --no-legend --plain; } | grep -vc drkonqi-coredump-pickup)"
awk '/^MemTotal/{print "memtotal="$2} /^MemAvailable/{print "memdispo="$2}' /proc/meminfo
df -B1 --output=size,avail / | awk 'NR==2{print "disque="$1; print "disquelibre="$2}'
# MiaOS docteur (recommandation n°15) : niveau 0 ok / 1 attention / 2 problème + résumé
d="$HOME/.local/share/miaos/docteur.json"
if [ -f "$d" ]; then
  sed -n 's/^ "niveau": \([0-9]\).*/docteur=\1/p; s/^ "resume": "\(.*\)",\{0,1\}$/docteurmsg=\1/p' "$d"
fi
