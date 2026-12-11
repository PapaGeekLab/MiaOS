#!/usr/bin/env bash
# MiaOS — correctif Wi-Fi Surface (mwifiex). Rejouable.
set -euo pipefail
cd "$(dirname "$0")"
sudo install -m 644 system/networkmanager/99-miaos-wifi-powersave.conf /etc/NetworkManager/conf.d/
sudo systemctl reload NetworkManager
nmcli connection up "$(nmcli -t -f NAME,TYPE connection show --active | awk -F: '$2~/wireless/{print $1;exit}')" >/dev/null
echo "Économie d'énergie Wi-Fi : $(iw dev wlp1s0 get power_save)"
