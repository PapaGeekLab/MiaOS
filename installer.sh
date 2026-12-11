#!/usr/bin/env bash
# MiaOS — installation complète en UNE commande, sur la Surface ou sur n'importe quel PC Fedora KDE.
# (Claude, 20/11/2026 — recommandations 21, 22 et 23)
#
#   ./installer.sh              tout installer (demande le mot de passe sudo une fois au début)
#   ./installer.sh --restaurer  idem + remet les documents depuis la dernière sauvegarde du serveur
#   ./installer.sh --liste      affiche ce qui serait fait, sans rien toucher
#
# Prérequis sur un PC neuf : Fedora KDE installé, utilisateur créé, réseau. Le dépôt se récupère avec :
#   git clone https://github.com/{{DEPOT_GITHUB}}.git ~/miaos   puis  ./configurer.sh
set -euo pipefail
cd "$(dirname "$0")"
if grep -rIlq --exclude-dir=.git --exclude="reglages.env*" --exclude=configurer.sh --exclude=README.md '{{[A-Z_]*}}' .; then
  echo "Réglages pas encore appliqués : copie reglages.env.exemple en reglages.env, remplis-le, puis lance ./configurer.sh"; exit 1
fi
LISTE=0; RESTAURER=0
for a in "$@"; do case "$a" in --liste) LISTE=1 ;; --restaurer) RESTAURER=1 ;; *) echo "Option inconnue : $a"; exit 2 ;; esac; done

# --- 22. matériel : ce qui est propre à la Surface est détecté, le reste s'installe partout
VENDOR=$(cat /sys/class/dmi/id/sys_vendor 2>/dev/null || true); PRODUIT=$(cat /sys/class/dmi/id/product_name 2>/dev/null || true)
TACTILE=0; cat /sys/class/input/*/device/name 2>/dev/null | grep -qi -E "touch|ipts" && TACTILE=1
if [[ "$VENDOR" == "Microsoft Corporation" && "$PRODUIT" == Surface* ]]; then PROFIL=surface; else PROFIL=pc; fi
echo "MiaOS — machine : ${PRODUIT:-inconnue} → profil « $PROFIL » (écran tactile : $([ $TACTILE = 1 ] && echo oui || echo non))"

# --- étapes : « r » = racine (sudo), « u » = utilisateur ; colonne 3 = profil requis (tous / surface / tactile)
ETAPES=(
  "u install-paquets.sh tous"
  "r system/install-instantanes-root.sh tous"
  "r system/install-mises-a-jour-root.sh tous"
  "r system/install-allegement-root.sh tous"
  "r system/install-tailscale-root.sh tous"
  "r system/install-dehors-root.sh tous"
  "u install-wifi.sh surface"
  "u install-theme.sh tous"
  "u install-coins-arrondis.sh tous"
  "u install-barre.sh tous"
  "u install-bureau.sh tous"
  "u install-identite.sh tous"
  "r system/install-identite-root.sh tous"
  "u install-maison.sh tous"
  "u install-serveur.sh tous"
  "u install-depot-distant.sh tous"
  "u install-raccourcis.sh tous"
  "u install-raccourcis-maison.sh tous"
  "u install-gestes.sh tactile"
  "u install-applis.sh tous"
  "u install-medias.sh tous"
  "r system/install-medias-root.sh tous"
  "r system/install-maison-plus-root.sh tous"
  "u install-sauvegarde.sh tous"
  "u install-docteur.sh tous"
  "u install-alerte-rouge.sh tous"
  "u install-briefing.sh tous"
  "u install-mises-a-jour.sh tous"
  "u install-verrouillage.sh tous"
  "u install-selecteur-theme.sh tous"
  "u install-voix.sh tous"
  "u install-allegement.sh tous"
)
garde() { case "$1" in tous) return 0 ;; surface) [ "$PROFIL" = surface ] ;; tactile) [ $TACTILE = 1 ] ;; esac; }

if [ $LISTE = 1 ]; then
  for e in "${ETAPES[@]}"; do set -- $e; garde "$3" && echo "  [$1] $2" || echo "  (sauté : $2, profil $3)"; done; exit 0
fi

# --- secrets d'abord (18) : sans eux, Home Assistant, la sauvegarde et les médias ne marchent pas
if [ ! -s ~/.config/miaos/secrets.env ]; then
  echo "→ Secrets absents : récupération du coffre chiffré sur le serveur (ta phrase de passe du coffre)"
  outils/coffre.sh recuperer || echo "  ⚠ coffre non récupéré : certaines parties seront à compléter (outils/enregistre-secret.sh)"
fi

sudo -v                                   # une seule demande de mot de passe pour toute l'installation
while true; do sudo -n true; sleep 50; kill -0 "$$" 2>/dev/null || exit; done 2>/dev/null &
JOURNAL=~/.local/share/miaos/installation-$(date +%Y%m%d-%H%M).log; mkdir -p "$(dirname "$JOURNAL")"
echecs=()
for e in "${ETAPES[@]}"; do
  set -- $e
  garde "$3" || { echo "  (sauté : $2)"; continue; }
  [ -f "$2" ] || { echo "  (absent : $2)"; continue; }
  echo "━━ $2"
  if [ "$1" = r ]; then sudo bash "$2" >>"$JOURNAL" 2>&1 || echecs+=("$2"); else bash "$2" >>"$JOURNAL" 2>&1 || echecs+=("$2"); fi
done

# --- 23. restauration des documents depuis la sauvegarde du serveur
if [ $RESTAURER = 1 ]; then
  echo "━━ Restauration de /home depuis la dernière sauvegarde du serveur (dans ~/Restauration, sans rien écraser)"
  ~/.local/bin/miaos-sauvegarde restaure "$HOME" latest >>"$JOURNAL" 2>&1 && echo "  ✓ fichiers dans ~/Restauration — vérifie puis déplace ce que tu veux garder" || echecs+=("restauration")
fi

echo
if [ ${#echecs[@]} = 0 ]; then echo "✅ MiaOS installé. Redémarre la machine pour finir."; else
  echo "⚠ Terminé avec ${#echecs[@]} étape(s) en erreur : ${echecs[*]}"; echo "  Détails : $JOURNAL"; fi
