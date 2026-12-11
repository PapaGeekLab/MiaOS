#!/usr/bin/env bash
# MiaOS — diagnostic matériel rejouable (phase 1). Aucune modification, lecture seule.
ok(){ printf '  \e[32m✔\e[0m %s\n' "$*"; }
ko(){ printf '  \e[31m✘\e[0m %s\n' "$*"; }
info(){ printf '  • %s\n' "$*"; }
echo "== Noyau";      uname -r | grep -q surface && ok "noyau surface : $(uname -r)" || ko "noyau non-surface : $(uname -r)"
echo "== Tactile/stylet"
systemctl is-active -q 'iptsd@*' && ok "iptsd actif" || ko "iptsd inactif"
grep -q 'IPTSD Virtual Touchscreen' /proc/bus/input/devices && ok "écran tactile virtuel présent" || ko "écran tactile absent"
grep -q 'IPTSD Virtual Stylus' /proc/bus/input/devices && ok "stylet virtuel présent" || ko "stylet absent"
echo "== Wi-Fi"
dev=$(nmcli -t -f DEVICE,TYPE dev | awk -F: '$2=="wifi"{print $1;exit}')
nmcli -t -f DEVICE,STATE dev | grep -q "^$dev:connected" && ok "$dev connecté" || ko "$dev non connecté"
info "économie d'énergie Wi-Fi : $(iw dev "$dev" get power_save 2>/dev/null | awk '{print $3}')"
echo "== Son";  wpctl inspect @DEFAULT_AUDIO_SINK@ >/dev/null 2>&1 && ok "sortie : $(wpctl inspect @DEFAULT_AUDIO_SINK@ | awk -F'"' '/node.description/{print $2;exit}')" || ko "pas de sortie son"
echo "== Batterie"
bat=$(upower -e | grep -m1 BAT); cap=$(upower -i "$bat" | awk '/capacity:/{print $2}')
info "charge $(upower -i "$bat" | awk '/percentage/{print $2}'), santé $cap"
echo "== Luminosité"; for b in /sys/class/backlight/*; do ok "$(basename $b) $(cat $b/brightness)/$(cat $b/max_brightness)"; done
echo "== Veille";  info "mode : $(cat /sys/power/mem_sleep)"
echo "== Capteurs"; systemctl is-active -q iio-sensor-proxy && ok "iio-sensor-proxy actif" || ko "iio-sensor-proxy inactif"
echo "== Secure Boot"; info "$(mokutil --sb-state 2>/dev/null | head -1)"
echo "== Mémoire"; free -h | awk 'NR==2{print "  • utilisée " $3 " / " $2}'
echo "== Coins arrondis (plugin KWin compilé)"
if [ -f ~/.config/miaos-kwin-coins.version ]; then
  [ "$(rpm -q --qf '%{VERSION}-%{RELEASE}' kwin)" = "$(cat ~/.config/miaos-kwin-coins.version)" ] \
    && ok "à jour pour KWin $(cat ~/.config/miaos-kwin-coins.version)" \
    || ko "KWin a été mis à jour → relancer ./install-coins-arrondis.sh"
else info "pas encore installé"; fi
