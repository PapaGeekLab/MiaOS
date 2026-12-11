#!/usr/bin/env bash
# MiaOS — médias du serveur de la maison sur le Surface (liste « 28 idées », 13/11/2026). Rejouable, sans sudo.
# Tout se passe sur le Surface : le serveur n'est jamais modifié (il est géré depuis un autre ordinateur).
#  - clients natifs : « Musique » (Supersonic → Navidrome) et « Films et séries » (Jellyfin Desktop)
#  - applis web : Demandes (Jellyseerr), Music Assistant, Mangas (Suwayomi), Jeux (RomM),
#  - « Envoyer à MeTube » : commande miaos-metube + action du presse-papiers sur les liens vidéo
#  - mode cinéma : Ne pas déranger pendant une vidéo (miaos-cinema.service)
#  - carte « En cours de lecture » dans la colonne de cartes du bureau
#  - le Surface comme enceinte Music Assistant (squeezelite, après sudo system/install-medias-root.sh)
# Lot 2 (identifiants dans ~/.config/miaos/secrets.env : JELLYFIN_USER/PASSWORD, NAVIDROME_USER/PASSWORD) :
#  - miaos-medias : notification « Prêt à regarder » (minuteur 15 min), carte « Médias » (reprendre +
#    nouveautés), « Emporter » hors ligne (~/Vidéos/Emportés), « joue » (Navidrome → Vidéos/Haruna)
#  - module KRunner « Médias » (Meta+Espace), commandes vocales médias dans miaos-voix, ligne du briefing
set -euo pipefail
cd "$(dirname "$0")"
IP={{SERVEUR_IP}}
outils/sauvegarde.sh medias ~/.config/klipperrc

echo "→ Clients natifs + icônes MiaOS (via install-applis.sh)"
./install-applis.sh >/dev/null
echo "  ✓ Musique (Supersonic), Films et séries (Jellyfin Desktop)"

echo "→ Applis web"
#   nom            | titre            | description                          | url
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
  echo "  ✓ $titre"
done <<LISTE
demandes|Demandes|Jellyseerr — demander un film ou une série|http://$IP:5055
enceintes|Music Assistant|Musique dans toute la maison|http://$IP:8099
jeux|Jeux|RomM — rétrogaming|http://$IP:8095
LISTE

echo "→ MeTube et Suwayomi retirés (20/11/2026 : n'existent plus sur le serveur)"
rm -f ~/.local/share/applications/miaos-{envoyer-metube,mangas}.desktop ~/.local/bin/miaos-metube
kwriteconfig6 --file klipperrc --group General --key "Number of Actions" 0
kwriteconfig6 --file klipperrc --group Action_0 --key Description --delete 2>/dev/null || true

echo "→ miaos-medias, recherche « Médias », voix et briefing"
for f in miaos_medias.py miaos-medias miaos-krunner-medias miaos-voix miaos-briefing; do
  install -Dm755 outils/$f ~/.local/bin/$f
done
install -Dm644 config/krunner/miaos-medias.desktop ~/.local/share/krunner/dbusplugins/miaos-medias.desktop
install -d ~/.local/share/dbus-1/services
printf '[D-BUS Service]\nName=org.miaos.KRunnerMedias\nExec=%s\n' "$HOME/.local/bin/miaos-krunner-medias" \
  > ~/.local/share/dbus-1/services/org.miaos.KRunnerMedias.service
dbus-send --session --type=method_call --dest=org.freedesktop.DBus / org.freedesktop.DBus.ReloadConfig
kquitapp6 krunner >/dev/null 2>&1 || true     # KRunner relit ses modules au prochain appel
install -d ~/Vidéos/Emportés
for u in miaos-medias-veille.service miaos-medias-veille.timer; do
  install -Dm644 config/medias/$u ~/.config/systemd/user/$u
done
grep -q '^JELLYFIN_USER=' ~/.config/miaos/secrets.env 2>/dev/null \
  || echo "  ⚠ identifiants Jellyfin absents : outils/enregistre-secret.sh JELLYFIN_USER (et JELLYFIN_PASSWORD)"

echo "→ Mode cinéma"
install -Dm755 outils/miaos-cinema ~/.local/bin/miaos-cinema
install -Dm644 config/medias/miaos-cinema.service ~/.config/systemd/user/miaos-cinema.service

echo "→ Enceinte Music Assistant (squeezelite)"
install -Dm644 config/medias/miaos-squeezelite.service ~/.config/systemd/user/miaos-squeezelite.service

systemctl --user daemon-reload
systemctl --user enable --now miaos-cinema.service >/dev/null
systemctl --user restart miaos-cinema.service
systemctl --user enable --now miaos-medias-veille.timer >/dev/null
if command -v squeezelite >/dev/null; then
  systemctl --user enable --now miaos-squeezelite.service >/dev/null
  systemctl --user restart miaos-squeezelite.service
  echo "  ✓ « Surface MiaOS » annoncé à Music Assistant"
else
  echo "  ⚠ squeezelite absent : lance  sudo system/install-medias-root.sh  puis rejoue ce script"
fi

update-desktop-database -q ~/.local/share/applications 2>/dev/null || true
kbuildsycoca6 >/dev/null 2>&1 || true

echo "→ Widgets (carte « En cours de lecture », menu Démarrer)"
kpackagetool6 -t Plasma/Applet -u widgets/org.miaos.cartes >/dev/null
kpackagetool6 -t Plasma/Applet -u widgets/org.miaos.demarrer >/dev/null
outils/miaos-theme --reapplique   # garde la couleur choisie avec miaos-theme (recommandation 18)
echo "Mode cinéma : $(systemctl --user is-active miaos-cinema.service)"
echo "Fini. Pour recharger le bureau et le presse-papiers : systemctl --user restart plasma-plasmashell"
