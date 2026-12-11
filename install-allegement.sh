#!/usr/bin/env bash
# MiaOS — allègement mémoire (rejouable, sans sudo, réversible).
# Désactive le démarrage automatique de services lourds peu utiles ici.
# Pour annuler : supprimer les fichiers ~/.config/autostart/<nom>.desktop listés ci-dessous.
set -euo pipefail
cd "$(dirname "$0")"
INUTILES=(
  org.kde.kalendarac          # rappels d'agenda → démarre Akonadi (~1 Go avec MySQL)
  org.kde.discover.notifier   # notifications de mises à jour → réveille PackageKit
  org.kde.xwaylandvideobridge # partage d'écran pour vieilles applis X11
  org.kde.kdeconnect.daemon   # KDE Connect (lien téléphone) — ~85 Mo
  org.freedesktop.problems.applet  # applet ABRT (rapports de plantage)
  geoclue-demo-agent          # géolocalisation (la météo utilise la ville configurée)
)
mkdir -p ~/.config/autostart
for app in "${INUTILES[@]}"; do
  printf '[Desktop Entry]\nType=Application\nName=%s (désactivé par MiaOS)\nHidden=true\n' "$app" \
    > ~/.config/autostart/"$app".desktop
  echo "Démarrage auto désactivé : $app"
done
# Arrêt immédiat (sans attendre le redémarrage)
pkill -x kalendarac 2>/dev/null || true
pkill -x DiscoverNotifier 2>/dev/null || true
pkill -x xwaylandvideobridge 2>/dev/null || true
# KDE Connect est aussi réveillé via D-Bus par l'applet de la zone de notification :
# on masque son service D-Bus côté utilisateur (annuler : supprimer ce fichier).
mkdir -p ~/.local/share/dbus-1/services
printf '[D-BUS Service]\nName=org.kde.kdeconnect\nExec=/bin/false\n' \
  > ~/.local/share/dbus-1/services/org.kde.kdeconnect.service
systemctl --user stop 'dbus-*org.kde.kdeconnect*' 2>/dev/null || true
pkill -x kdeconnectd 2>/dev/null || true
pkill -x abrt-applet 2>/dev/null || true
pkill -f '^/usr/libexec/geoclue-2[.]0/demos/agent' 2>/dev/null || true
# kaccess (accessibilité : touches rémanentes…) — ~80 Mo ; annuler : systemctl --user unmask plasma-kaccess.service
systemctl --user mask --now plasma-kaccess.service >/dev/null 2>&1 || true
akonadictl stop >/dev/null 2>&1 || true
# Indexation Baloo : noms de fichiers seulement (pas le contenu) — plus léger
balooctl6 config set contentIndexing no >/dev/null 2>&1 || kwriteconfig6 --file baloofilerc --group 'General' --key 'only basic indexing' true
# Mesure de la RAM au repos à chaque session → ~/.local/share/miaos/ram-repos.log
install -Dm755 outils/mesure-ram.sh ~/.local/bin/miaos-mesure-ram
printf '[Desktop Entry]\nType=Application\nName=Mesure RAM au repos (MiaOS)\nExec=%s\nNoDisplay=true\n' "$HOME/.local/bin/miaos-mesure-ram" \
  > ~/.config/autostart/miaos-mesure-ram.desktop
echo "Mémoire : $(free -h | awk 'NR==2{print $3 " utilisés / " $2}')"
