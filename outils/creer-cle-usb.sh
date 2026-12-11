#!/usr/bin/env bash
# MiaOS — recommandation 24 (Claude, 20/11/2026) : clé USB d'installation « Fedora KDE + MiaOS ».
# Prend une image officielle Fedora KDE (que TU télécharges sur fedoraproject.org), y ajoute :
#   - un kickstart qui pré-remplit langue (pt/fr), clavier, fuseau, nom de machine — le disque et ton compte
#     restent choisis par toi dans l'installeur (rien n'est effacé sans que tu valides) ;
#   - une copie du dépôt ~/miaos ;
#   - au premier démarrage : Konsole s'ouvre et propose « ./installer.sh --restaurer ».
# Usage : sudo outils/creer-cle-usb.sh <Fedora-KDE.iso> [/dev/sdX]
#   sans /dev/sdX : crée seulement l'image miaos-installation.iso (à graver avec Fedora Media Writer).
#   avec /dev/sdX : écrit aussi l'image sur la clé — TOUT LE CONTENU DE LA CLÉ SERA EFFACÉ (confirmation demandée).
set -euo pipefail
[ "$(id -u)" = 0 ] || { echo "À lancer avec sudo"; exit 1; }
ISO=${1:?chemin vers le fichier ISO Fedora KDE}; CLE=${2:-}
U=${SUDO_USER:-{{UTILISATEUR}}}; R=$(cd "$(dirname "$0")/.." && pwd)
command -v mkksiso >/dev/null || dnf -y -q install lorax
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
git -C "$R" bundle create "$T/miaos.bundle" --all >/dev/null
cat > "$T/miaos.ks" <<'KS'
# MiaOS — pré-réponses de l'installeur Fedora (le reste reste interactif)
lang pt_PT.UTF-8 --addsupport=fr_FR.UTF-8
keyboard pt
timezone Europe/Lisbon --utc
network --hostname=miaos-pc
%post --nochroot
mkdir -p /mnt/sysroot/opt/miaos
cp /run/install/repo/miaos.bundle /mnt/sysroot/opt/miaos/ 2>/dev/null || cp /run/install/sources/mount-0000-cdrom/miaos.bundle /mnt/sysroot/opt/miaos/ 2>/dev/null || true
%end
%post
cat > /etc/xdg/autostart/miaos-premier-demarrage.desktop <<'DESK'
[Desktop Entry]
Type=Application
Name=Installer MiaOS
Exec=konsole --hold -e sh -c 'test -d ~/miaos || git clone /opt/miaos/miaos.bundle ~/miaos; cd ~/miaos && echo "MiaOS : lancer ./installer.sh --restaurer ? (Entrée = oui, Ctrl+C = plus tard)"; read r; ./installer.sh --restaurer && sudo rm -f /etc/xdg/autostart/miaos-premier-demarrage.desktop'
X-KDE-autostart-phase=2
DESK
%end
KS
SORTIE="$(sudo -u "$U" xdg-user-dir DOWNLOAD 2>/dev/null || echo /home/$U)/miaos-installation.iso"
mkksiso --ks "$T/miaos.ks" --add "$T/miaos.bundle" "$ISO" "$SORTIE"
chown "$U": "$SORTIE"; echo "✓ Image créée : $SORTIE"
if [ -n "$CLE" ]; then
  lsblk -o NAME,SIZE,MODEL "$CLE"
  read -rp "Effacer ENTIÈREMENT $CLE et y écrire MiaOS ? Tape OUI : " ok
  [ "$ok" = OUI ] || { echo "Annulé."; exit 0; }
  dd if="$SORTIE" of="$CLE" bs=4M status=progress oflag=sync && echo "✓ Clé prête."
fi
