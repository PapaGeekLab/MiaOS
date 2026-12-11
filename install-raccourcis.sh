#!/usr/bin/env bash
# MiaOS — recommandation n°12 : raccourcis globaux + KRunner enrichi. Rejouable.
#  - Meta+J MiaOS · Meta+Espace Rechercher dans MiaOS · Meta+U Mises à jour
#  - module KRunner « Maison » : lumières / prises / scènes Home Assistant (lancé à la demande par D-Bus)
#  (les 12 applis web du serveur sont déjà trouvées par KRunner via leurs fichiers .desktop)
set -euo pipefail
cd "$(dirname "$0")"
echo "→ Module KRunner « Maison »"
install -Dm755 outils/miaos-krunner-maison ~/.local/bin/miaos-krunner-maison
install -Dm644 config/krunner/maison-exclusions.txt ~/.config/miaos/krunner-maison-exclusions.txt
install -Dm644 config/krunner/miaos-maison.desktop ~/.local/share/krunner/dbusplugins/miaos-maison.desktop
install -d ~/.local/share/dbus-1/services
printf '[D-BUS Service]\nName=org.miaos.KRunnerMaison\nExec=%s\n' "$HOME/.local/bin/miaos-krunner-maison" \
  > ~/.local/share/dbus-1/services/org.miaos.KRunnerMaison.service
dbus-send --session --type=method_call --dest=org.freedesktop.DBus / org.freedesktop.DBus.ReloadConfig
kquitapp6 krunner >/dev/null 2>&1 || true     # KRunner relit ses modules au prochain appel
echo "→ Raccourcis globaux"
python3 outils/miaos-raccourcis.py
