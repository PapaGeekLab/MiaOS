#!/usr/bin/env bash
# MiaOS — fondations visuelles (phase 2). Rejouable, sans sudo.
# Couleurs, Kvantum (verre), flou KWin, icônes, polices, curseur, échelle, tactile.
set -euo pipefail
cd "$(dirname "$0")"
C=~/.config
outils/sauvegarde.sh theme $C/kdeglobals $C/kwinrc $C/kcminputrc $C/plasmarc $C/breezerc \
  $C/Kvantum/kvantum.kvconfig $C/kwinoutputconfig.json $C/fontconfig
kw(){ kwriteconfig6 --file "$1" --group "$2" --key "$3" "$4"; }

echo "→ Schéma de couleurs"
install -Dm644 themes/couleurs/MiaosHologramme.colors ~/.local/share/color-schemes/MiaosHologramme.colors
plasma-apply-colorscheme MiaosHologramme >/dev/null || true

echo "→ Thème Kvantum (verre sombre)"
python3 themes/kvantum/genere-kvantum.py $C/Kvantum >/dev/null
kw Kvantum/kvantum.kvconfig General theme MiaosHologramme
kw kdeglobals KDE widgetStyle kvantum

echo "→ Flou et transparence KWin"
kw kwinrc Plugins blurEnabled true
kw kwinrc Plugins contrastEnabled true
kw kwinrc Effect-blur BlurStrength 5
kw kwinrc Effect-blur NoiseStrength 3

echo "→ Décoration des fenêtres (Aurorae MiaosHologramme : barre de titre en verre, boutons tactiles)"
python3 themes/aurorae/genere-aurorae.py ~/.local/share/aurorae/themes >/dev/null
rm -rf ~/.cache/ksvg-elements   # sinon KWin garde les anciens éléments SVG en cache
kw kwinrc org.kde.kdecoration2 library org.kde.kwin.aurorae
kw kwinrc org.kde.kdecoration2 theme __aurorae__svg__MiaosHologramme
kw breezerc Common OutlineIntensity OutlineMedium
kw breezerc Windeco ButtonSize ButtonLarge
kw breezerc Windeco DrawBackgroundGradient false

echo "→ Icônes"
if [ -d /usr/share/icons/Papirus-Dark ]; then
  /usr/libexec/plasma-changeicons Papirus-Dark 2>/dev/null || kw kdeglobals Icons Theme Papirus-Dark
else echo "  (Papirus absent — lance install-paquets.sh)"; fi

echo "→ Polices"
if fc-list : family | grep -i '^Inter' >/dev/null; then
  for k in font menuFont toolBarFont; do kw kdeglobals General $k "Inter,10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"; done
  kw kdeglobals General smallestReadableFont "Inter,8,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
  kw kdeglobals WM activeFont "Inter,10,-1,5,600,0,0,0,0,0,0,0,0,0,0,1"
else echo "  (Inter absente — lance install-paquets.sh)"; fi
fc-list : family | grep -i 'JetBrains Mono' >/dev/null && kw kdeglobals General fixed "JetBrains Mono,10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
kw kdeglobals General XftAntialias true
kw kdeglobals General XftHintStyle hintslight
kw kdeglobals General XftSubPixel none

echo "→ Curseur"
kw kcminputrc Mouse cursorTheme breeze_cursors
kw kcminputrc Mouse cursorSize 24

echo "→ Mise à l'échelle 200 % et tactile"
kscreen-doctor output.eDP-1.scale.2 >/dev/null 2>&1 || true
kw kwinrc Input TabletMode auto
kw kwinrc Wayland InputMethod /usr/share/applications/org.kde.plasma.keyboard.desktop
kw kdeglobals KDE AnimationDurationFactor 0.7

echo "→ Rechargement"
qdbus-qt6 org.kde.KWin /KWin reconfigure 2>/dev/null || true
dbus-send --session --type=signal /KGlobalSettings org.kde.KGlobalSettings.notifyChange int32:0 int32:0 2>/dev/null || true
outils/miaos-theme --reapplique   # garde la couleur choisie avec miaos-theme (recommandation 18)
echo "Fini. Les applis déjà ouvertes doivent être relancées pour prendre le nouveau style."
