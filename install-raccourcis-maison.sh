#!/usr/bin/env bash
# MiaOS — recommandation 4 (Claude, 20/11/2026) : raccourcis clavier de la maison. Rejouable, sans sudo.
#   Meta+Alt+B  lumière du bureau (Office)          Meta+Alt+C  caméras (install-maison.sh)
#   Meta+Alt+W  allumer le PC de jeu (Wake on LAN)  Meta+Alt+N  « Boa noite » (scène du soir)
#   Meta+Alt+H  Home Assistant (appli Maison)
# Meta+L reste « verrouiller l'écran » (réglage KDE par défaut). Pour en ajouter : une ligne dans LISTE.
set -euo pipefail
cd "$(dirname "$0")"
install -Dm755 outils/miaos-ha ~/.local/bin/miaos-ha
A=~/.local/share/applications
while IFS='|' read -r id titre raccourci commande icone; do
  install -Dm644 /dev/stdin "$A/miaos-raccourci-$id.desktop" <<DESK
[Desktop Entry]
Type=Application
Name=$titre
Exec=$commande
Icon=$icone
NoDisplay=true
X-KDE-Shortcuts=$raccourci
DESK
  grep -q "^\[services\]\[miaos-raccourci-$id.desktop\]" ~/.config/kglobalshortcutsrc 2>/dev/null || \
    printf '\n[services][miaos-raccourci-%s.desktop]\n_launch=%s\n' "$id" "$raccourci" >> ~/.config/kglobalshortcutsrc
done <<LISTE
bureau|Lumière du bureau|Meta+Alt+B|$HOME/.local/bin/miaos-ha switch.toggle switch.lumiere_bureau "Lumière du bureau"|miaos-maison
pc|Allumer le PC de jeu|Meta+Alt+W|$HOME/.local/bin/miaos-ha button.press {{BOUTON_PC_WOL}} "PC de jeu"|computer
boanoite|Boa noite|Meta+Alt+N|$HOME/.local/bin/miaos-ha script.turn_on script.boa_noite "Boa noite"|weather-clear-night
maison|Maison (Home Assistant)|Meta+Alt+H|$HOME/.local/bin/miaos-webapp maison http://{{SERVEUR_IP}}:8123|miaos-maison
LISTE
kbuildsycoca6 >/dev/null 2>&1 || true
echo "✓ Raccourcis maison : Meta+Alt+B bureau · W PC de jeu · N Boa noite · H Maison · C caméras (actifs après reconnexion)"
