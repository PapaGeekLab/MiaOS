#!/bin/sh
# MiaOS — note la RAM utilisée 3 min après l'ouverture de session (« au repos »).
# Journal : ~/.local/share/miaos/ram-repos.log   (objectif : < 1 500 Mo)
sleep 180
mkdir -p "$HOME/.local/share/miaos"
free -m | awk -v d="$(date '+%F %H:%M')" 'NR==2{print d "  utilisés " $3 " Mo / " $2 " Mo"}' >> "$HOME/.local/share/miaos/ram-repos.log"
