#!/usr/bin/env bash
# MiaOS — applique vos réglages (reglages.env) à tous les fichiers du dépôt. À lancer une fois, avant ./installer.sh.
#   1re fois : crée reglages.env à partir de l'exemple et s'arrête pour que vous le remplissiez.
#   Ensuite  : remplace chaque repère {{CLE}} par votre valeur, puis fabrique les fonds d'écran PNG.
set -euo pipefail
cd "$(dirname "$0")"
if [ ! -f reglages.env ]; then
  cp reglages.env.exemple reglages.env
  echo "reglages.env créé : remplissez-le (nano reglages.env), puis relancez ./configurer.sh"; exit 1
fi
set -a; . ./reglages.env; set +a
CLES=(PRENOM UTILISATEUR VILLE SERVEUR_IP SERVEUR_TAILSCALE WIFI_MAISON DOSSIER_SAUVEGARDE DOSSIER_DISQUES PERSONNE_HA BOUTON_PC_WOL CONTENEUR_HA)
manque=(); for c in "${CLES[@]}"; do [ -n "${!c:-}" ] || manque+=("$c"); done
[ ${#manque[@]} = 0 ] || { echo "À remplir dans reglages.env : ${manque[*]}"; exit 1; }
export DEPOT_GITHUB="${DEPOT_GITHUB:-PapaGeekLab/MiaOS}"

echo "→ Réglages appliqués aux fichiers"
mapfile -t fichiers < <(grep -rIl --exclude-dir=.git --exclude='reglages.env*' --exclude=configurer.sh \
                         --exclude=README.md '{{[A-Z_]*}}' . || true)
for f in "${fichiers[@]}"; do
  python3 - "$f" <<'PY'
import os, re, sys
p = sys.argv[1]
t = open(p, encoding="utf-8").read()
t = re.sub(r"\{\{([A-Z_]+)\}\}", lambda m: os.environ.get(m.group(1), m.group(0)), t)
open(p, "w", encoding="utf-8").write(t)
PY
  echo "  ✓ $f"
done

echo "→ Fonds d'écran (SVG → PNG)"
if command -v magick >/dev/null; then
  for s in assets/wallpaper/*.svg; do magick -background none -density 96 "$s" "${s%.svg}.png"; done
  echo "  ✓ $(ls assets/wallpaper/*.png | wc -l) fonds d'écran"
else
  echo "  ⚠ ImageMagick absent : sudo dnf install ImageMagick  puis relancez ./configurer.sh"; exit 1
fi

reste=$(grep -rIl --exclude-dir=.git --exclude='reglages.env*' --exclude=configurer.sh --exclude=README.md '{{[A-Z_]*}}' . || true)
[ -z "$reste" ] || { echo "⚠ Repères non remplis dans : $reste"; exit 1; }
echo "✅ Prêt. Lancez maintenant ./installer.sh"
