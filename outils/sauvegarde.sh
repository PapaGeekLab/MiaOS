#!/usr/bin/env bash
# MiaOS — copie des fichiers de config dans backups/<étiquette>-<date>/ avant modification.
# Usage : outils/sauvegarde.sh <étiquette> <fichier>...
set -euo pipefail
dest="$(dirname "$0")/../backups/$1-$(date +%Y%m%d-%H%M%S)"; shift
mkdir -p "$dest"
for f in "$@"; do [ -e "$f" ] && cp -a --parents "$f" "$dest/" ; done
echo "Sauvegarde : $(realpath "$dest")"
