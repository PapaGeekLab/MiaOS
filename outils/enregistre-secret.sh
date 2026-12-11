#!/usr/bin/env bash
# MiaOS — enregistre un secret dans ~/.config/miaos/secrets.env (chmod 600), sans l'afficher.
# Usage : outils/enregistre-secret.sh NOM_VARIABLE   (ex. HA_TOKEN)
set -euo pipefail
nom="${1:?Usage : $0 NOM_VARIABLE}"
fichier="$HOME/.config/miaos/secrets.env"
install -d -m 700 "$(dirname "$fichier")"
touch "$fichier"; chmod 600 "$fichier"
read -rsp "Colle la valeur de $nom puis Entrée (rien ne s'affiche) : " valeur; echo
[ -n "$valeur" ] || { echo "Valeur vide, rien enregistré."; exit 1; }
grep -v "^${nom}=" "$fichier" > "$fichier.tmp" || true
printf '%s=%q\n' "$nom" "$valeur" >> "$fichier.tmp"
mv "$fichier.tmp" "$fichier"; chmod 600 "$fichier"
echo "✔ $nom enregistré dans $fichier"
