#!/usr/bin/env bash
# MiaOS — compile et installe l'effet KWin « Rounded Corners » (KDE-Rounded-Corners)
# puis le règle aux couleurs MiaOS (liseré cyan + halo sur la fenêtre active).
# À RELANCER après chaque mise à jour de KWin (le diagnostic le signale).
set -euo pipefail
cd "$(dirname "$0")"
VERSION=v0.11.0
SRC=build/coins-arrondis
[ -d $SRC/.git ] || git clone https://github.com/matinlotfali/KDE-Rounded-Corners.git $SRC
git -C $SRC fetch -q --tags && git -C $SRC checkout -q $VERSION
cmake -S $SRC -B $SRC/build -DCMAKE_INSTALL_PREFIX=/usr -DCMAKE_BUILD_TYPE=Release >/dev/null
cmake --build $SRC/build -j"$(nproc)"
sudo cmake --install $SRC/build
rpm -q --qf '%{VERSION}-%{RELEASE}\n' kwin > ~/.config/miaos-kwin-coins.version

kw(){ kwriteconfig6 --file kwinrc --group Round-Corners --key "$1" "$2"; }
outils/sauvegarde.sh coins ~/.config/kwinrc
kw Size 14;               kw InactiveCornerRadius 14
kw OutlineThickness 1.5;  kw OutlineColor 92,242,255;  kw ActiveOutlineAlpha 200
kw ActiveOutlineUseCustom true; kw ActiveOutlineUsePalette false
kw InactiveOutlineThickness 1; kw InactiveOutlineColor 30,74,122; kw InactiveOutlineAlpha 160
kw InactiveOutlineUseCustom true; kw InactiveOutlineUsePalette false
kw ShadowSize 28;         kw ShadowColor 92,242,255;  kw ActiveShadowAlpha 70
kw ActiveShadowUseCustom true; kw ActiveShadowUsePalette false
kw InactiveShadowSize 20; kw InactiveShadowColor 1,3,8; kw InactiveShadowAlpha 160
kw InactiveShadowUseCustom true; kw InactiveShadowUsePalette false
kwriteconfig6 --file kwinrc --group Plugins --key kwin4_effect_shapecornersEnabled true
qdbus-qt6 org.kde.KWin /Effects org.kde.kwin.Effects.unloadEffect kwin4_effect_shapecorners >/dev/null 2>&1 || true
qdbus-qt6 org.kde.KWin /Effects org.kde.kwin.Effects.loadEffect kwin4_effect_shapecorners >/dev/null
qdbus-qt6 org.kde.KWin /KWin reconfigure
echo "Coins arrondis installés (KWin $(cat ~/.config/miaos-kwin-coins.version))."
