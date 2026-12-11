#!/usr/bin/env bash
# MiaOS — phase 5 : identité, partie système (à lancer avec sudo, après install-identite.sh).
#  - thème Plymouth « miaos » + reconstruction de l'initramfs (touche au démarrage)
#  - fond animé « Accueil MiaOS » pour Plasma Login Manager (écran de connexion)
# Retour arrière : sudo plymouth-set-default-theme -R bgrt ; sudo rm /etc/plasmalogin.conf.d/miaos.conf
set -euo pipefail
[ "$(id -u)" = 0 ] || { echo "Lance-moi avec sudo."; exit 1; }
cd "$(dirname "$0")/.."
[ -f build/plymouth/miaos/miaos.plymouth ] && [ -d build/accueil ] || { echo "Lance d'abord ./install-identite.sh (sans sudo)."; exit 1; }

sauve="backups/identite-root-$(date +%Y%m%d-%H%M%S)"
mkdir -p "$sauve"
cp -a --parents /etc/plymouth /etc/plasmalogin.conf.d "$sauve/" 2>/dev/null || true
echo "theme-precedent=$(plymouth-set-default-theme)" > "$sauve/plymouth-theme.txt"
chown -R "${SUDO_USER:-root}": "$sauve"
echo "Sauvegarde : $sauve"

echo "→ Fond animé de l'écran de connexion"
kpackagetool6 -g -t Plasma/Wallpaper -u build/accueil >/dev/null 2>&1 \
  || kpackagetool6 -g -t Plasma/Wallpaper -i build/accueil >/dev/null
install -Dm644 /dev/stdin /etc/plasmalogin.conf.d/miaos.conf <<'EOF'
# MiaOS — écran de connexion (géré par ~/miaos/system/install-identite-root.sh)
[Greeter]
WallpaperPlugin=org.miaos.accueil

[Greeter][Wallpaper][org.miaos.accueil][General]
nom={{PRENOM}}
EOF

echo "→ Thème Plymouth"
d=/usr/share/plymouth/themes/miaos
rm -rf "$d"; install -d "$d"
cp build/plymouth/miaos/* "$d/"
for f in entry.png bullet.png lock.png capslock.png keyboard.png keymap-render.png; do
  [ -f /usr/share/plymouth/themes/spinner/$f ] && cp /usr/share/plymouth/themes/spinner/$f "$d/"
done
echo "  Reconstruction de l'initramfs (environ 1 minute)…"
plymouth-set-default-theme -R miaos

echo "Fini. Redémarre pour voir l'écran de démarrage et l'écran de connexion."
