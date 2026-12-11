#!/usr/bin/env bash
# MiaOS — recommandation n°3 : sauvegarde chiffrée quotidienne de /home vers le serveur. Rejouable.
#  - dépôt restic : serveur:{{DOSSIER_SAUVEGARDE}}/miaos-surface-sauvegarde (disque séparé du système du serveur)
#  - mot de passe : RESTIC_PASSWORD dans ~/.config/miaos/secrets.env + copie sur le serveur
#    (~/.config/miaos/restic-surface.pass, chmod 600) pour pouvoir restaurer si le Surface est perdu
#  - minuteur utilisateur quotidien (13 h, rattrapé au réveil), rétention 7 j / 4 sem. / 6 mois
# Prérequis (une fois) : sudo dnf install restic
set -euo pipefail
cd "$(dirname "$0")"
command -v restic >/dev/null || { echo "Installe d'abord restic : sudo dnf install restic"; exit 1; }
secrets="$HOME/.config/miaos/secrets.env"

if ! grep -q '^RESTIC_PASSWORD=' "$secrets" 2>/dev/null; then
  echo "→ Mot de passe de sauvegarde généré"
  install -d -m 700 "$(dirname "$secrets")"; touch "$secrets"; chmod 600 "$secrets"
  printf 'RESTIC_PASSWORD=%s\n' "$(head -c 32 /dev/urandom | base64 | tr -d '/+=' | head -c 40)" >> "$secrets"
fi
echo "→ Copie du mot de passe sur le serveur"
grep '^RESTIC_PASSWORD=' "$secrets" | cut -d= -f2- \
  | ssh serveur 'install -d -m 700 ~/.config/miaos && umask 077 && cat > ~/.config/miaos/restic-surface.pass'

echo "→ Outil, exclusions, minuteur"
install -Dm755 outils/miaos-sauvegarde ~/.local/bin/miaos-sauvegarde
install -Dm644 config/sauvegarde/exclusions.txt ~/.config/miaos/sauvegarde-exclusions.txt
install -Dm644 config/sauvegarde/miaos-sauvegarde.service ~/.config/systemd/user/miaos-sauvegarde.service
install -Dm644 config/sauvegarde/miaos-sauvegarde.timer ~/.config/systemd/user/miaos-sauvegarde.timer
systemctl --user daemon-reload

echo "→ Dépôt restic sur le serveur"
ssh serveur 'mkdir -p {{DOSSIER_SAUVEGARDE}}/miaos-surface-sauvegarde'
set -a; . "$secrets"; set +a
export RESTIC_REPOSITORY="sftp:serveur:{{DOSSIER_SAUVEGARDE}}/miaos-surface-sauvegarde"
restic cat config >/dev/null 2>&1 || restic init -q

echo "→ Première sauvegarde (quelques minutes)"
systemctl --user start miaos-sauvegarde.service
systemctl --user enable --now miaos-sauvegarde.timer >/dev/null
restic snapshots --compact | tail -3
