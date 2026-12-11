#!/usr/bin/env bash
# MiaOS — coffre de secrets (recommandation 18, Claude 20/11/2026).
# Les jetons et mots de passe de MiaOS (~/.config/miaos/secrets.env) sont gardés CHIFFRÉS sur le serveur,
# avec une phrase de passe que toi seul connais (GnuPG, AES-256). Sur un nouveau PC : « coffre.sh recuperer ».
#   coffre.sh envoyer     chiffre secrets.env et l'envoie sur le serveur (à refaire après chaque nouveau secret)
#   coffre.sh recuperer   récupère et déchiffre le coffre dans ~/.config/miaos/secrets.env
#   coffre.sh etat        date de la dernière copie du coffre sur le serveur
set -euo pipefail
S=~/.config/miaos/secrets.env
DIST="serveur:depots/miaos-coffre/secrets.env.gpg"
case "${1:-etat}" in
  envoyer)
    [ -s "$S" ] || { echo "Pas de $S à envoyer"; exit 1; }
    t=$(mktemp); trap 'rm -f "$t"' EXIT
    gpg --symmetric --cipher-algo AES256 --pinentry-mode loopback -o "$t" --yes "$S"
    ssh serveur 'mkdir -p depots/miaos-coffre && chmod 700 depots/miaos-coffre'
    scp -q "$t" "$DIST" && ssh serveur 'chmod 600 depots/miaos-coffre/secrets.env.gpg'
    echo "✓ Coffre envoyé sur le serveur (chiffré). Garde bien ta phrase de passe : sans elle, il est illisible." ;;
  recuperer)
    t=$(mktemp); trap 'rm -f "$t"' EXIT
    scp -q "$DIST" "$t"
    install -d -m 700 ~/.config/miaos
    [ -s "$S" ] && cp "$S" "$S.avant-coffre-$(date +%Y%m%d%H%M)"
    gpg --decrypt --pinentry-mode loopback -o "$S" --yes "$t" && chmod 600 "$S" && echo "✓ Secrets récupérés." ;;
  etat)
    ssh serveur 'ls -la --time-style=+%d/%m/%Y\ %H:%M depots/miaos-coffre/secrets.env.gpg 2>/dev/null' || echo "Aucun coffre sur le serveur pour l'instant." ;;
  *) echo "Usage : $0 envoyer|recuperer|etat"; exit 2 ;;
esac
