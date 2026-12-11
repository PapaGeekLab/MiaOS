#!/usr/bin/env bash
# MiaOS — recommandation 19 : Flathub + applis tactiles, avec icônes au style MiaOS (rejouable).
# Flathub est ajouté pour l'utilisateur seulement (--user) : pas de sudo, rien ne touche au système.
# Les applis apparaissent dans « Tous les programmes » du menu Démarrer et dans Discover.
# Pour ajouter/retirer une appli : modifier la liste APPLIS ci-dessous puis relancer.
set -euo pipefail
cd "$(dirname "$0")"

#   identifiant Flathub      | icône MiaOS  | nom affiché    | description
APPLIS="
com.github.flxzt.rnote       | dessin        | Dessin         | Notes et croquis au stylet
org.kde.kclock               | horloge       | Horloge        | Alarmes, minuteurs, chronomètre
org.kde.haruna               | video         | Vidéos         | Lecteur vidéo
org.kde.arianna              | liseuse       | Liseuse        | Livres EPUB
org.kde.kalk                 | calculatrice  | Calculatrice   | Calculatrice tactile
app.organicmaps.desktop      | cartes        | Cartes         | Cartes hors ligne
io.github.dweymouth.supersonic | musique     | Musique        | Musique du serveur (Navidrome)
org.jellyfin.JellyfinDesktop | jellyfin      | Films et séries | Jellyfin — films, séries, animés
"

echo "→ Dépôt Flathub (utilisateur)"
flatpak remote-add --user --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo

ids=$(echo "$APPLIS" | awk -F'|' 'NF>1{gsub(/ /,"",$1); print $1}')
echo "→ Installation des applis"
# shellcheck disable=SC2086
flatpak install --user -y --noninteractive flathub $ids

echo "→ Icônes MiaOS"
python3 themes/icones/genere-icones.py assets/icones >/dev/null
for f in assets/icones/miaos-*.svg; do install -Dm644 "$f" ~/.local/share/icons/hicolor/scalable/apps/"$(basename "$f")"; done
gtk-update-icon-cache -q ~/.local/share/icons/hicolor 2>/dev/null || true

echo "→ Raccourcis renommés en français avec icône MiaOS"
# Copie du lanceur exporté par Flatpak dans ~/.local/share/applications (prioritaire),
# en remplaçant seulement le nom, la description et l'icône. Rejouer le script après une mise à jour.
exports=~/.local/share/flatpak/exports/share/applications
echo "$APPLIS" | while IFS='|' read -r id icone nom desc; do
  id=$(echo "$id" | xargs); [ -n "$id" ] || continue
  icone=$(echo "$icone" | xargs); nom=$(echo "$nom" | xargs); desc=$(echo "$desc" | xargs)
  src="$exports/$id.desktop"
  [ -f "$src" ] || { echo "  ⚠ lanceur introuvable pour $id"; continue; }
  # Ne garde que la section principale, retire les traductions de Name/Comment/GenericName
  awk -v nom="$nom" -v desc="$desc" -v icone="miaos-$icone" '
    /^\[/ { principal = ($0 == "[Desktop Entry]") }
    principal && /^(Name|GenericName|Comment|Icon)(\[[^]]*\])?=/ { next }
    { print }
    principal && $0 == "[Desktop Entry]" { print "Name=" nom; print "GenericName=" desc; print "Comment=" desc; print "Icon=" icone }
  ' "$src" > ~/.local/share/applications/"$id.desktop"
  echo "  ✓ $nom ($id)"
done
update-desktop-database -q ~/.local/share/applications 2>/dev/null || true
kbuildsycoca6 >/dev/null 2>&1 || true

outils/miaos-theme --reapplique   # garde la couleur choisie avec miaos-theme (recommandation 18)
echo "Terminé. Menu Démarrer → Tous les programmes. Autres applis : Discover (source Flathub)."
