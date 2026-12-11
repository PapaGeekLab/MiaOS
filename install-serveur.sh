#!/usr/bin/env bash
# MiaOS — phase 7 : serveur de la maison ({{SERVEUR_IP}}). Rejouable, sans sudo.
#  - accès SSH par clé, alias « ssh serveur »
#  - « Serveur de la maison » dans Dolphin (SFTP via la clé, aucun mot de passe stocké)
#  - applis web du serveur (icônes MiaOS) dans le menu Démarrer
#  - carte « Serveur de la maison » (Glances) + état Uptime Kuma : voir widgets/org.miaos.cartes
# Clé SSH : créée si absente ; la copier une fois sur le serveur avec  ssh-copy-id {{UTILISATEUR}}@{{SERVEUR_IP}}
set -euo pipefail
cd "$(dirname "$0")"
IP={{SERVEUR_IP}}
outils/sauvegarde.sh serveur ~/.ssh/config ~/.local/share/user-places.xbel

echo "→ SSH"
install -d -m 700 ~/.ssh
[ -f ~/.ssh/id_ed25519 ] || ssh-keygen -q -t ed25519 -N "" -C "miaos-surface" -f ~/.ssh/id_ed25519
install -m 600 config/ssh-config ~/.ssh/config
if ssh -o BatchMode=yes -o ConnectTimeout=5 -o StrictHostKeyChecking=accept-new serveur true 2>/dev/null; then
  echo "  connexion par clé OK"
else
  echo "  ⚠ clé pas encore autorisée : lance  ssh-copy-id {{UTILISATEUR}}@$IP"
fi

echo "→ Icônes"
python3 themes/icones/genere-icones.py assets/icones >/dev/null
for f in assets/icones/miaos-*.svg; do install -Dm644 "$f" ~/.local/share/icons/hicolor/scalable/apps/"$(basename "$f")"; done
gtk-update-icon-cache -q ~/.local/share/icons/hicolor 2>/dev/null || true

echo "→ Applis web du serveur"
install -Dm755 outils/miaos-webapp ~/.local/bin/miaos-webapp
#   nom            | titre                 | description                    | url
while IFS='|' read -r nom titre desc url; do
  install -Dm644 /dev/stdin ~/.local/share/applications/miaos-$nom.desktop <<DESK
[Desktop Entry]
Type=Application
Name=$titre
GenericName=$desc
Comment=$desc — serveur de la maison
Exec=$HOME/.local/bin/miaos-webapp $nom $url
Icon=miaos-$nom
StartupWMClass=miaos-$nom
Categories=Network;
DESK
done <<LISTE
serveur|Serveur|CasaOS|http://$IP:81
bibliotheque|Bibliothèque|Kavita — livres et BD|http://$IP:5000
tableau-de-bord|Tableau de bord|Homepage — tous les services|http://$IP:3005
etat-services|État des services|Uptime Kuma|http://$IP:3001/status/default
photos|Photos|Immich|http://$IP:2283
livres-audio|Livres audio|Audiobookshelf|http://$IP:1337
adguard|AdGuard|Bloqueur de pubs et DNS|http://$IP:8083
nextcloud|Nextcloud|Cloud personnel|http://$IP:10081
LISTE
# Retirées le 13/11/2026 : MeTube (→ « Envoyer à MeTube »), Jellystat, et les versions web de
# Jellyfin/Navidrome (→ clients natifs « Films et séries » / « Musique », voir install-medias.sh)
# Retirées le 20/11/2026 : File Browser (remplacé par le partage réseau « Jeux »)
rm -f ~/.local/share/applications/miaos-{metube,statistiques,jellyfin,musique,fichiers}.desktop
update-desktop-database ~/.local/share/applications 2>/dev/null || true

echo "→ Dolphin : « Serveur de la maison »"
python3 - <<'PY'
from pathlib import Path
p = Path.home() / ".local/share/user-places.xbel"
lien = "sftp://serveur{{DOSSIER_DISQUES}}"
s = p.read_text() if p.exists() else '<?xml version="1.0" encoding="UTF-8"?>\n<!DOCTYPE xbel>\n<xbel>\n</xbel>\n'
if lien not in s:
    signet = (f' <bookmark href="{lien}">\n  <title>Serveur de la maison</title>\n'
              '  <info>\n   <metadata owner="http://freedesktop.org">\n'
              '    <bookmark:icon xmlns:bookmark="http://www.freedesktop.org/standards/desktop-bookmarks" name="miaos-serveur"/>\n'
              '   </metadata>\n  </info>\n </bookmark>\n')
    s = s.replace("</xbel>", signet + "</xbel>")
    p.parent.mkdir(parents=True, exist_ok=True)
    p.write_text(s)
PY

echo "→ Widgets (cartes du bureau, menu Démarrer)"
kpackagetool6 -t Plasma/Applet -u widgets/org.miaos.cartes >/dev/null
kpackagetool6 -t Plasma/Applet -u widgets/org.miaos.demarrer >/dev/null
outils/miaos-theme --reapplique   # garde la couleur choisie avec miaos-theme (recommandation 18)
echo "Fini. Pour recharger les widgets : systemctl --user restart plasma-plasmashell"
