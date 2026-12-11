#!/usr/bin/env bash
# MiaOS — paquets nécessaires (rejouable). Ne supprime rien.
set -euo pipefail
PAQUETS=(
  # Apparence
  kvantum papirus-icon-theme rsms-inter-fonts jetbrains-mono-fonts
  # Compilation du plugin KWin « coins arrondis » (KDE-Rounded-Corners)
  git cmake gcc-c++ extra-cmake-modules kwin-devel libepoxy-devel wayland-devel libdrm-devel
  kf6-kconfigwidgets-devel kf6-kcmutils-devel kf6-ki18n-devel kf6-kwindowsystem-devel qt6-qtbase-private-devel
  # Fiabilité (recommandations 1, 3, 4)
  snapper btrfs-assistant libdnf5-plugin-actions restic dnf5-plugin-automatic
  # Stylet (recommandation 8)
  xournalpp
  # Agenda et contacts de la famille (Nextcloud) — recommandation 12 (20/11/2026)
  merkuro
)
sudo dnf install -y "${PAQUETS[@]}"
