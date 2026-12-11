#!/usr/bin/env bash
# MiaOS — phase 3 : barre des tâches + menu Démarrer façon XP 2026. Rejouable, sans sudo.
#  - style Plasma « MiaosHologramme » (barre bleue en verre, popups en verre sombre)
#  - plasmoïde « Démarrer » (org.miaos.demarrer)
#  - lanceur « MiaOS » (Konsole dans ~/miaos + claude)
#  - barre en bas, pleine largeur, non flottante : Démarrer | applis épinglées (centre) | zone de notif. | heure
set -euo pipefail
cd "$(dirname "$0")"
C=~/.config
outils/sauvegarde.sh barre $C/plasma-org.kde.plasma.desktop-appletsrc $C/plasmashellrc $C/plasmarc

echo "→ Style Plasma MiaosHologramme"
python3 themes/plasma/genere-plasma.py ~/.local/share/plasma/desktoptheme >/dev/null
plasma-apply-desktoptheme MiaosHologramme >/dev/null || true

echo "→ Icône et lanceur MiaOS"
install -Dm644 assets/logo/miaos-logo-cyan-hologramme.svg ~/.local/share/icons/hicolor/scalable/apps/miaos.svg
install -Dm644 /dev/stdin ~/.local/share/applications/miaos-claude.desktop <<EOF
[Desktop Entry]
Type=Application
Name=MiaOS
Comment=Assistant MiaOS (Claude Code) dans ~/miaos
Exec=konsole --workdir $HOME/miaos -e claude
Icon=miaos
Terminal=false
Categories=System;
EOF
gtk-update-icon-cache -q ~/.local/share/icons/hicolor 2>/dev/null || true

echo "→ Plasmoïde Démarrer"
pkg=widgets/org.miaos.demarrer
install -Dm644 assets/logo/miaos-logo-cyan-hologramme.svg $pkg/contents/images/logo.svg
kpackagetool6 -t Plasma/Applet -u $pkg >/dev/null 2>&1 || kpackagetool6 -t Plasma/Applet -i $pkg >/dev/null

echo "→ Disposition de la barre"
qdbus-qt6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$(cat <<'JS'
panels().forEach(function (p) { p.remove(); });
var p = new Panel("org.kde.panel");
p.location = "bottom";
p.height = 48;
p.lengthMode = "fill";
p.hiding = "none";
try { p.floating = false; } catch (e) {}
p.addWidget("org.miaos.demarrer");
p.addWidget("org.kde.plasma.panelspacer");
var t = p.addWidget("org.kde.plasma.icontasks");
t.currentConfigGroup = ["General"];
t.writeConfig("launchers", [
  "applications:org.mozilla.firefox.desktop",
  "applications:org.kde.dolphin.desktop",
  "applications:org.kde.kmail2.desktop",
  "applications:miaos-claude.desktop",
  "applications:miaos-voix.desktop"
]);
t.writeConfig("fill", false);
t.writeConfig("iconSpacing", 2);
p.addWidget("org.kde.plasma.panelspacer");
p.addWidget("org.kde.plasma.systemtray");
var h = p.addWidget("org.kde.plasma.digitalclock");
h.currentConfigGroup = ["Appearance"];
h.writeConfig("showDate", true);
h.writeConfig("dateFormat", "shortDate");
JS
)"

echo "→ Barre toujours translucide (verre), même avec une fenêtre agrandie"
id=$(qdbus-qt6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript 'print(panels()[0].id)')
kwriteconfig6 --file plasmashellrc --group PlasmaViews --group "Panel $id" --key panelOpacity 2
kwriteconfig6 --file plasmashellrc --group PlasmaViews --group "Panel $id" --key floating 0
systemctl --user restart plasma-plasmashell

outils/miaos-theme --reapplique   # garde la couleur choisie avec miaos-theme (recommandation 18)
echo "Fini. Clique sur « Démarrer » (ou touche Méta) pour tester le menu."
