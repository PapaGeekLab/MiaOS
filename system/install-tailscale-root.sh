#!/usr/bin/env bash
# MiaOS — Tailscale : tout MiaOS fonctionne aussi hors de la maison (sudo). Rejouable.
#  - installe Tailscale (dépôt officiel) et active tailscaled
#  - hors du Wi-Fi de la maison, l'adresse du serveur {{SERVEUR_IP}} est redirigée vers son adresse
#    Tailscale ({{SERVEUR_TAILSCALE}}) par une règle nftables propre à MiaOS (table « miaos_distant »).
#    Ainsi les cartes, applis web, voix, sauvegarde, ssh serveur… marchent partout sans rien changer.
#    La règle est posée/retirée automatiquement par NetworkManager à chaque changement de réseau.
#  Rien n'est modifié sur le serveur (son Tailscale tourne déjà en réseau hôte).
# Annuler : sudo nft delete table ip miaos_distant ; sudo rm /etc/NetworkManager/dispatcher.d/90-miaos-distant
#           sudo systemctl disable --now tailscaled ; sudo dnf remove tailscale
set -euo pipefail
[ "$(id -u)" = 0 ] || { echo "À lancer avec sudo : sudo $0"; exit 1; }
cd "$(dirname "$0")/.."
utilisateur="${SUDO_USER:-{{UTILISATEUR}}}"

if ! rpm -q tailscale >/dev/null 2>&1; then
  dnf config-manager addrepo --overwrite --from-repofile=https://pkgs.tailscale.com/stable/fedora/tailscale.repo
  dnf install -y -q tailscale
fi
systemctl enable --now tailscaled

install -Dm644 system/tailscale/reseau-maison /etc/miaos/reseau-maison
install -Dm755 system/tailscale/90-miaos-distant /etc/NetworkManager/dispatcher.d/90-miaos-distant
/etc/NetworkManager/dispatcher.d/90-miaos-distant - check

if ! tailscale status >/dev/null 2>&1; then
  echo
  echo "Connexion à ton réseau Tailscale (ouvre le lien affiché, même compte que l'iPhone) :"
  # --operator : « tailscale » utilisable sans sudo ; --accept-dns=false : garde AdGuard comme DNS
  tailscale up --operator="$utilisateur" --accept-dns=false --hostname=miaos-surface
fi
tailscale status | head -5
