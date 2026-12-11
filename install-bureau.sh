#!/usr/bin/env bash
# MiaOS — phase 4 : bureau. Rejouable, sans sudo.
#  - fond d'écran original (cyan hologramme)
#  - cartes en verre à droite (horloge + météo, stockage, état du système)
#  - barre « Rechercher dans MiaOS » en haut → KRunner
# Usage : ./install-bureau.sh [ville pour la météo]
set -euo pipefail
cd "$(dirname "$0")"
VILLE="${1:-}"
outils/sauvegarde.sh bureau ~/.config/plasma-org.kde.plasma.desktop-appletsrc

echo "→ Fond d'écran"
fond=~/.local/share/wallpapers/miaos/miaos-wallpaper-cyan-hologramme.png
install -Dm644 assets/wallpaper/miaos-wallpaper-cyan-hologramme.png "$fond"
plasma-apply-wallpaperimage "$fond" >/dev/null

echo "→ Widgets MiaOS"
for w in org.miaos.cartes org.miaos.recherche; do
  kpackagetool6 -t Plasma/Applet -u widgets/$w >/dev/null 2>&1 || kpackagetool6 -t Plasma/Applet -i widgets/$w >/dev/null
done

echo "→ Placement sur le bureau"
# 1) retirer les anciens (seulement recherche + cartes ; le widget Maison n'est pas touché),
#    en gardant la ville déjà configurée si aucune n'est donnée. La suppression est différée :
#    sans la pause, les nouveaux widgets seraient décalés.
ancienne=$(qdbus-qt6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript '
var v = "";
desktops().forEach(function (d) { d.widgets().forEach(function (w) {
  if (w.type === "org.miaos.cartes") { w.currentConfigGroup = ["General"]; v = v || w.readConfig("ville"); }
  if (w.type === "org.miaos.cartes" || w.type === "org.miaos.recherche") w.remove();
}); });
print(v);')
VILLE="${VILLE:-$ancienne}"
VILLE="${VILLE//\"/}"
sleep 2
# 2) les replacer
qdbus-qt6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$(cat <<JS
desktops().forEach(function (d) {
  var g = screenGeometry(d.screen);
  var r = d.addWidget("org.miaos.recherche", Math.round((g.width - 470) / 2), 20, 470, 50);
  var c = d.addWidget("org.miaos.cartes", g.width - 360, 176, 320, 640);
  if ("$VILLE") { c.currentConfigGroup = ["General"]; c.writeConfig("ville", "$VILLE"); }
});
JS
)"
outils/miaos-theme --reapplique   # garde la couleur choisie avec miaos-theme (recommandation 18)
echo "Fini."
