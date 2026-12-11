#!/usr/bin/env python3
"""MiaOS — pont léger entre le widget « Maison » et l'API REST de Home Assistant.
Le jeton n'est jamais dans le widget : il est lu dans ~/.config/miaos/secrets.env.
  ha.py etat ENTITÉ...   → JSON [{id, etat, unite}]
  ha.py bascule ENTITÉ   → bascule (homeassistant.toggle)
"""
import json, shlex, sys, urllib.request
from pathlib import Path

def secrets():
    s = {}
    try:
        for ligne in (Path.home() / ".config/miaos/secrets.env").read_text().splitlines():
            if "=" in ligne and not ligne.lstrip().startswith("#"):
                k, v = ligne.split("=", 1)
                s[k.strip()] = (shlex.split(v) or [""])[0]
    except OSError:
        pass
    return s

def appel(chemin, donnees):
    s = secrets()
    if not s.get("HA_TOKEN"):
        raise RuntimeError("jeton absent")
    req = urllib.request.Request(
        s.get("HA_URL", "http://{{SERVEUR_IP}}:8123").rstrip("/") + chemin,
        data=json.dumps(donnees).encode(), method="POST",
        headers={"Authorization": "Bearer " + s["HA_TOKEN"], "Content-Type": "application/json"})
    with urllib.request.urlopen(req, timeout=8) as r:
        return r.read().decode()

def main():
    try:
        cmd, ids = sys.argv[1], sys.argv[2:]
        if cmd == "etat":
            # un seul appel : un modèle Jinja renvoie l'état de toutes les entités demandées
            modele = ("{% set ids = " + json.dumps(ids) + " %}[{% for e in ids %}"
                      '{"id":{{e|tojson}},"etat":{{states(e)|tojson}},'
                      '"unite":{{(state_attr(e,"unit_of_measurement") or "")|tojson}}}'
                      "{{ ',' if not loop.last }}{% endfor %}]")
            print(json.dumps({"ok": True, "entites": json.loads(appel("/api/template", {"template": modele}))}))
        elif cmd == "bascule":
            appel("/api/services/homeassistant/toggle", {"entity_id": ids[0]})
            print(json.dumps({"ok": True}))
    except Exception as e:
        print(json.dumps({"ok": False, "erreur": str(e)}))

main()
