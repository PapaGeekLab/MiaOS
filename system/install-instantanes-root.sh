#!/usr/bin/env bash
# MiaOS — recommandation n°1 : instantanés Btrfs automatiques (à lancer avec sudo). Rejouable.
#  - snapper + Btrfs Assistant (restauration en clics) + greffon dnf5 « actions »
#  - config « root » (/)    : avant/après chaque dnf + 1 par jour (7 jours, 4 semaines, 3 mois)
#  - config « home » (/home) : 1 par heure (12 h), 7 jours, 4 semaines — fichiers effacés par erreur
# Ne touche PAS à GRUB : /boot est une partition ext4 séparée, on restaure depuis Btrfs Assistant.
# Retour arrière : sudo snapper -c home delete-config ; sudo snapper -c root delete-config ;
#                  sudo rm /etc/dnf/libdnf5-plugins/actions.d/snapper.actions ; sudo dnf remove snapper btrfs-assistant
set -euo pipefail
[ "$(id -u)" = 0 ] || { echo "Lance-moi avec sudo."; exit 1; }
cd "$(dirname "$0")/.."
utilisateur="${SUDO_USER:-{{UTILISATEUR}}}"

echo "→ Paquets"
dnf install -y -q snapper btrfs-assistant libdnf5-plugin-actions

regle() {  # regle <config> <clé> <valeur>
  snapper -c "$1" set-config "$2=$3"
}
for cfg in root:/ home:/home; do
  nom=${cfg%%:*}; chemin=${cfg#*:}
  if ! snapper -c "$nom" get-config >/dev/null 2>&1; then
    echo "→ Configuration snapper « $nom » ($chemin)"
    snapper -c "$nom" create-config "$chemin"
  fi
  regle "$nom" ALLOW_USERS "$utilisateur"
  regle "$nom" SYNC_ACL yes
  regle "$nom" TIMELINE_CREATE yes
  regle "$nom" TIMELINE_CLEANUP yes
  regle "$nom" NUMBER_CLEANUP yes
  regle "$nom" NUMBER_LIMIT 10
  regle "$nom" NUMBER_LIMIT_IMPORTANT 5
  regle "$nom" TIMELINE_LIMIT_YEARLY 0
  regle "$nom" TIMELINE_LIMIT_WEEKLY 4
  regle "$nom" TIMELINE_LIMIT_DAILY 7
done
regle root TIMELINE_LIMIT_HOURLY 0
regle root TIMELINE_LIMIT_MONTHLY 3
regle home TIMELINE_LIMIT_HOURLY 12
regle home TIMELINE_LIMIT_MONTHLY 0

echo "→ Instantanés avant/après chaque dnf"
install -Dm644 system/snapper/snapper.actions /etc/dnf/libdnf5-plugins/actions.d/snapper.actions

echo "→ Minuteurs (création + nettoyage)"
systemctl enable --now snapper-timeline.timer snapper-cleanup.timer >/dev/null

echo "→ Instantané de référence"
snapper -c root create -c important -d "MiaOS — référence (phases 1 à 7 validées)" 2>/dev/null || true
snapper -c home create -c important -d "MiaOS — référence (phases 1 à 7 validées)" 2>/dev/null || true
snapper -c root list | tail -3
echo "Fini. Restauration : appli « Btrfs Assistant » → onglet Snapper."
