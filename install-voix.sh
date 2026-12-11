#!/usr/bin/env bash
# MiaOS — recommandation 11 : parler à MiaOS (portugais). Rejouable, sans sudo.
#  Serveur : Whisper (écoute) + Piper (voix pt_PT) en conteneurs Wyoming (serveur/voix/docker-compose.yml),
#            branchés dans Home Assistant ; assistant Assist « MiaOS » (pt) par défaut ;
#            appareils sensibles retirés de la voix (mêmes exclusions que KRunner Maison).
#  Surface : commande miaos-voix, bouton micro dans la barre, raccourci Meta+H.
# Retour arrière serveur : ssh serveur 'cd /DATA/AppData/miaos-voix && docker compose down'
set -euo pipefail
cd "$(dirname "$0")"
DIR=/DATA/AppData/miaos-voix
set -a; . ~/.config/miaos/secrets.env; set +a
H=http://{{SERVEUR_IP}}:8123; A="Authorization: Bearer $HA_TOKEN"

echo "→ Serveur : Whisper + Piper"
ssh serveur "mkdir -p $DIR"
scp -q serveur/voix/docker-compose.yml serveur/voix/cree-assistant.py serveur:$DIR/
ssh serveur "cd $DIR && docker compose up -d --quiet-pull 2>&1 | tail -2"
timeout 600 bash -c "until ssh serveur 'docker logs miaos-whisper 2>&1 | grep -q Ready && docker logs miaos-piper 2>&1 | grep -q Ready'; do sleep 5; done"

echo "→ Home Assistant : intégrations Wyoming"
deja=$(curl -s -H "$A" "$H/api/config/config_entries/entry?domain=wyoming")
for s in faster-whisper:10300 piper:10200; do
  port=${s#*:}
  echo "$deja" | grep -q "\"title\":\"${s%:*}\"" && { echo "   ${s%:*} déjà branché"; continue; }
  id=$(curl -s -X POST -H "$A" -H "Content-Type: application/json" $H/api/config/config_entries/flow \
        -d '{"handler":"wyoming","show_advanced_options":false}' | python3 -c "import json,sys; print(json.load(sys.stdin)['flow_id'])")
  curl -s -X POST -H "$A" -H "Content-Type: application/json" $H/api/config/config_entries/flow/$id \
       -d "{\"host\":\"127.0.0.1\",\"port\":$port}" | python3 -c "import json,sys; d=json.load(sys.stdin); print('  ', d.get('title') or d.get('reason'))"
done

echo "→ Home Assistant : assistant « MiaOS » (pt) + exclusions de sécurité"
{ echo "$HA_TOKEN"; cat config/krunner/maison-exclusions.txt; } \
  | ssh serveur "cat > /tmp/.jt; chmod 600 /tmp/.jt"
ssh serveur "docker cp $DIR/cree-assistant.py {{CONTENEUR_HA}}:/tmp/cree-assistant.py \
  && docker exec -i {{CONTENEUR_HA}} python3 /tmp/cree-assistant.py < /tmp/.jt; rm -f /tmp/.jt; \
  docker exec {{CONTENEUR_HA}} rm -f /tmp/cree-assistant.py" | python3 -c "import json,sys; d=json.load(sys.stdin); print('   assistant', d['assistant'], '·', len(d['non_exposees']), 'entités non exposées à la voix')"

echo "→ Surface : micro interne (amplification à 0, volume 75 %), miaos-voix, icône, lanceur"
amixer -q -c 0 sset 'Internal Mic Boost' 0 2>/dev/null || true   # au maximum, le micro sature
pactl set-source-volume @DEFAULT_SOURCE@ 75% 2>/dev/null || true
install -Dm755 outils/miaos-voix ~/.local/bin/miaos-voix
python3 themes/icones/genere-icones.py assets/icones >/dev/null
install -Dm644 assets/icones/miaos-micro.svg ~/.local/share/icons/hicolor/scalable/apps/miaos-micro.svg
gtk-update-icon-cache -q ~/.local/share/icons/hicolor 2>/dev/null || true
install -Dm644 /dev/stdin ~/.local/share/applications/miaos-voix.desktop <<DESK
[Desktop Entry]
Type=Application
Name=Parler à MiaOS
GenericName=Assistant vocal (Meta+H)
Comment=Commander la maison à la voix, en portugais
Exec=$HOME/.local/bin/miaos-voix
Icon=miaos-micro
Categories=Utility;
Keywords=voix;micro;assistant;parler;miaos;
DESK
update-desktop-database -q ~/.local/share/applications 2>/dev/null || true

echo "→ Bouton micro dans la barre (après le bouton MiaOS)"
qdbus-qt6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript '
panels().forEach(function (p) { p.widgets("org.kde.plasma.icontasks").forEach(function (t) {
  t.currentConfigGroup = ["General"];
  var l = String(t.readConfig("launchers")).split(",").filter(function (x) { return x; });
  if (l.indexOf("applications:miaos-voix.desktop") < 0) {
    var i = l.indexOf("applications:miaos-claude.desktop");
    l.splice(i < 0 ? l.length : i + 1, 0, "applications:miaos-voix.desktop");
    t.writeConfig("launchers", l);
  }
}); });' >/dev/null

echo "→ Raccourci Meta+H"
python3 outils/miaos-raccourcis.py | grep -i "parler\|prise" || true
outils/miaos-theme --reapplique   # garde la couleur choisie avec miaos-theme (recommandation 18)
echo "Fini. Meta+H ou le bouton micro, puis parlez en portugais. Test du micro : miaos-voix micro"
