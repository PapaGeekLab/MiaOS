#!/usr/bin/env bash
# MiaOS — recommandation 18 : sélecteur de thème. Rejouable, sans sudo.
#  - commande  miaos-theme [variante]  (voir outils/miaos-theme)
#  - lanceur « Thème MiaOS » dans le menu (appui long / clic droit : une action par couleur)
# Usage : ./install-selecteur-theme.sh [variante]   (applique aussi la variante si donnée)
set -euo pipefail
cd "$(dirname "$0")"

echo "→ Commande miaos-theme"
install -d ~/.local/bin
ln -sfn "$PWD/outils/miaos-theme" ~/.local/bin/miaos-theme

echo "→ Lanceur « Thème MiaOS »"
ids=$(python3 themes/palette.py liste | awk '{print $1}')
{
  cat <<EOF
[Desktop Entry]
Type=Application
Name=Thème MiaOS
GenericName=Couleur de MiaOS
Comment=Changer la couleur de tout le thème (cyan, or, violet…)
Exec=$HOME/.local/bin/miaos-theme
Icon=miaos
Categories=Settings;DesktopSettings;
Keywords=thème;couleur;accent;miaos;
Actions=$(echo $ids | tr ' ' ';');
EOF
  python3 -c "import sys; sys.path.insert(0,'themes'); import palette as p; [print(k, v[3]) for k, v in p.PALETTES.items()]" |
  while read -r id nom; do
    printf '\n[Desktop Action %s]\nName=%s\nExec=%s/.local/bin/miaos-theme %s\n' "$id" "$nom" "$HOME" "$id"
  done
} > ~/.local/share/applications/miaos-theme.desktop
update-desktop-database -q ~/.local/share/applications 2>/dev/null || true

[ -n "${1:-}" ] && outils/miaos-theme "$1"
echo "Fini. Menu Démarrer → Tous les programmes → Thème MiaOS, ou : miaos-theme <couleur>"
