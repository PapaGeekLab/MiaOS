#!/usr/bin/env bash
# MiaOS — phase 6 : Home Assistant. Rejouable, sans sudo.
#  - Claude Code ↔ Home Assistant (serveur MCP) : MiaOS peut piloter la maison
#  - widget « Maison » sur le bureau (températures, interrupteurs)
#  - appli « Maison » (tableau de bord HA en fenêtre d'appli) dans le menu Démarrer
# Prérequis : jeton dans ~/.config/miaos/secrets.env → outils/enregistre-secret.sh HA_TOKEN
set -euo pipefail
cd "$(dirname "$0")"
SECRETS=~/.config/miaos/secrets.env
[ -f "$SECRETS" ] && { set -a; . "$SECRETS"; set +a; }
HA_URL="${HA_URL:-http://{{SERVEUR_IP}}:8123}"
[ -n "${HA_TOKEN:-}" ] || { echo "Jeton absent : lance d'abord outils/enregistre-secret.sh HA_TOKEN"; exit 1; }
outils/sauvegarde.sh maison ~/.config/plasma-org.kde.plasma.desktop-appletsrc ~/.config/kwinrulesrc

echo "→ Claude Code ↔ Home Assistant (MCP)"
if command -v claude >/dev/null; then
  claude mcp remove -s user home-assistant >/dev/null 2>&1 || true
  claude mcp add -s user -t http home-assistant "$HA_URL/api/mcp" -H "Authorization: Bearer $HA_TOKEN" >/dev/null
fi

echo "→ Icône et appli « Maison »"
install -Dm644 assets/icones/miaos-maison.svg ~/.local/share/icons/hicolor/scalable/apps/miaos-maison.svg
install -Dm755 outils/miaos-webapp ~/.local/bin/miaos-webapp
install -Dm644 /dev/stdin ~/.local/share/applications/miaos-maison.desktop <<DESK
[Desktop Entry]
Type=Application
Name=Maison
GenericName=Home Assistant
Comment=Tableau de bord de la maison
Exec=$HOME/.local/bin/miaos-webapp maison $HA_URL
Icon=miaos-maison
StartupWMClass=miaos-maison
Categories=Utility;
DESK
# Règle KWin : les applis web MiaOS s'ouvrent agrandies
kwriteconfig6 --file kwinrulesrc --group miaos-webapps --key Description "Applis web MiaOS agrandies"
kwriteconfig6 --file kwinrulesrc --group miaos-webapps --key wmclass "^miaos-"
kwriteconfig6 --file kwinrulesrc --group miaos-webapps --key wmclassmatch 3
for k in maximizehoriz maximizevert; do
  kwriteconfig6 --file kwinrulesrc --group miaos-webapps --key $k true
  kwriteconfig6 --file kwinrulesrc --group miaos-webapps --key ${k}rule 3
done
regles=$(kreadconfig6 --file kwinrulesrc --group General --key rules)
case ",$regles," in *,miaos-webapps,*) ;; *) regles="${regles:+$regles,}miaos-webapps" ;; esac
kwriteconfig6 --file kwinrulesrc --group General --key rules "$regles"
kwriteconfig6 --file kwinrulesrc --group General --key count "$(tr ',' '\n' <<<"$regles" | grep -c .)"
qdbus-qt6 org.kde.KWin /KWin reconfigure >/dev/null 2>&1 || true
update-desktop-database ~/.local/share/applications 2>/dev/null || true

echo "→ Widget « Maison »"
kpackagetool6 -t Plasma/Applet -u widgets/org.miaos.maison >/dev/null 2>&1 || kpackagetool6 -t Plasma/Applet -i widgets/org.miaos.maison >/dev/null
# placé à gauche de l'écran, aligné sur la colonne de cartes de droite (même marge, même hauteur).
# Plasma ne permet pas de déplacer un widget par script : on lit sa config, on le retire, on le recrée.
conf=$(qdbus-qt6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript '
var c = null;
desktops().forEach(function (d) { d.widgets().forEach(function (w) {
  if (w.type === "org.miaos.maison") {
    w.currentConfigGroup = ["General"];
    if (!c) c = { pieces: w.readConfig("pieces"), interrupteurs: w.readConfig("interrupteurs") };
    w.remove();
  }
}); });
print(JSON.stringify(c));')
sleep 2   # la suppression est différée : sinon le nouveau widget serait décalé
qdbus-qt6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "
var c = ${conf:-null};
desktops().forEach(function (d) {
  var w = d.addWidget('org.miaos.maison', 40, 176, 320, 544);
  if (c && c.pieces) { w.currentConfigGroup = ['General']; w.writeConfig('pieces', c.pieces); w.writeConfig('interrupteurs', c.interrupteurs); }
});" >/dev/null

echo "→ Menu Démarrer"
kpackagetool6 -t Plasma/Applet -u widgets/org.miaos.demarrer >/dev/null
outils/miaos-theme --reapplique   # garde la couleur choisie avec miaos-theme (recommandation 18)
echo "Fini."

# Recommandation 6 (20/11/2026) : « Caméras » (toutes les caméras HA en direct), raccourci Meta+Alt+C
install -Dm755 outils/miaos-cameras ~/.local/bin/miaos-cameras
install -Dm644 assets/icones/miaos-cameras.svg ~/.local/share/icons/hicolor/scalable/apps/miaos-cameras.svg
install -Dm644 /dev/stdin ~/.local/share/applications/miaos-cameras.desktop <<DESK
[Desktop Entry]
Type=Application
Name=Caméras
GenericName=Caméras de la maison en direct
Exec=$HOME/.local/bin/miaos-cameras
Icon=miaos-cameras
StartupWMClass=miaos-cameras
Categories=Network;
X-KDE-Shortcuts=Meta+Alt+C
DESK
