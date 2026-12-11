#!/usr/bin/env bash
# MiaOS — recommandation n°2 : copie du dépôt ~/miaos sur le serveur de la maison. Rejouable.
#  - dépôt git nu sur le serveur : ~/depots/miaos.git (via la clé « ssh serveur »)
#  - remote « serveur » + poussée automatique après chaque commit (hook post-commit, en arrière-plan)
set -euo pipefail
cd "$(dirname "$0")"

echo "→ Dépôt nu sur le serveur"
ssh serveur 'mkdir -p ~/depots && { [ -d ~/depots/miaos.git ] || git init -q --bare -b master ~/depots/miaos.git; }'

echo "→ Remote « serveur »"
if git remote get-url serveur >/dev/null 2>&1; then
  git remote set-url serveur serveur:depots/miaos.git
else
  git remote add serveur serveur:depots/miaos.git
fi

echo "→ Poussée automatique après chaque commit"
cat > .git/hooks/post-commit <<'HOOK'
#!/bin/sh
# MiaOS — pousse vers le serveur sans bloquer le commit (journal : .git/poussee-serveur.log)
( git push -q serveur --all >"$(git rev-parse --git-dir)/poussee-serveur.log" 2>&1 \
  || echo "$(date '+%F %T') échec de la poussée (serveur injoignable ?)" >>"$(git rev-parse --git-dir)/poussee-serveur.log" ) &
HOOK
chmod +x .git/hooks/post-commit

echo "→ Première poussée"
git push -q serveur --all
echo "Dépôt copié : serveur:~/depots/miaos.git ($(git rev-list --count HEAD) commits)"
