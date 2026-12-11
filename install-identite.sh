#!/usr/bin/env bash
# MiaOS — phase 5 : identité, partie utilisateur (sans sudo). Rejouable.
#  - écran « À propos » (kcm-about-distro) au nom de MiaOS
#  - son de démarrage original, joué à l'ouverture de session
#  - prépare les fichiers système (Plymouth, fond de connexion) pour system/install-identite-root.sh
set -euo pipefail
cd "$(dirname "$0")"
outils/sauvegarde.sh identite ~/.config/kcm-about-distrorc

echo "→ Écran « À propos »"
install -d ~/.local/share/miaos
v=$(outils/miaos-theme courant)   # variante choisie (recommandation 18), cyan par défaut
magick -background none -density 300 assets/logo/miaos-logo-$v.svg -resize 256x256 ~/.local/share/miaos/logo.png
cat > ~/.config/kcm-about-distrorc <<EOF
[General]
Name=MiaOS
Variant=Édition Surface · basé sur Fedora $(rpm -E %fedora)
LogoPath=$HOME/.local/share/miaos/logo.png
UseOSReleaseVersion=false
EOF

echo "→ Son de démarrage"
python3 themes/sons/genere-sons.py build/sons >/dev/null
install -d ~/.local/share/sounds/miaos
ffmpeg -loglevel error -y -i build/sons/demarrage.wav -c:a libopus -b:a 96k ~/.local/share/sounds/miaos/demarrage.ogg
install -Dm644 /dev/stdin ~/.config/autostart/miaos-son-demarrage.desktop <<EOF
[Desktop Entry]
Type=Application
Name=Son de démarrage MiaOS
Exec=pw-play $HOME/.local/share/sounds/miaos/demarrage.ogg
X-KDE-autostart-phase=2
NoDisplay=true
EOF

echo "→ Préparation des fichiers système (Plymouth, fond de connexion)"
MIAOS_THEME=$v python3 themes/plymouth/genere-plymouth.py build/plymouth/miaos >/dev/null
rm -rf build/accueil; cp -a widgets/org.miaos.accueil build/accueil
install -Dm644 assets/wallpaper/miaos-wallpaper-$v.png build/accueil/contents/images/fond.png
install -Dm644 assets/logo/miaos-logo-$v.svg build/accueil/contents/images/logo.svg
python3 themes/palette.py "$v" build/accueil

echo "Fini. Partie système : sudo ./system/install-identite-root.sh"
