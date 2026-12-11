"""MiaOS — crée/met à jour l'assistant Assist « MiaOS » (portugais) dans Home Assistant.
Exécuté DANS le conteneur Home Assistant (aiohttp y est présent) par install-voix.sh.
Entrée standard : 1re ligne = jeton (jamais en argument), lignes suivantes = exclusions
(expressions régulières sur l'identifiant, mêmes règles que KRunner « Maison ») : ces entités
ne sont PAS exposées à l'assistant vocal (cuisinière, congélateur, PC…)."""
import asyncio, json, re, sys
import aiohttp

JETON = sys.stdin.readline().strip()
EXCLUSIONS = [re.compile(l.strip()) for l in sys.stdin if l.strip() and not l.lstrip().startswith("#")]
ASSISTANT = {
    "name": "MiaOS", "language": "pt",
    "conversation_engine": "conversation.home_assistant", "conversation_language": "pt",
    "stt_engine": "stt.faster_whisper", "stt_language": "pt",
    "tts_engine": "tts.piper", "tts_language": "pt_PT", "tts_voice": "pt_PT-tugão-medium",
    "wake_word_entity": None, "wake_word_id": None, "prefer_local_intents": True,
}

async def main():
    async with aiohttp.ClientSession() as s, s.ws_connect("http://127.0.0.1:8123/api/websocket") as ws:
        await ws.receive_json()
        await ws.send_json({"type": "auth", "access_token": JETON})
        assert (await ws.receive_json())["type"] == "auth_ok", "jeton refusé"
        n = 0
        async def appel(**msg):
            nonlocal n; n += 1
            await ws.send_json({"id": n, **msg})
            while True:
                r = await ws.receive_json()
                if r.get("id") == n:
                    if not r.get("success"): raise SystemExit(f"échec {msg['type']} : {r.get('error')}")
                    return r.get("result")
        liste = await appel(type="assist_pipeline/pipeline/list")
        existant = next((p for p in liste["pipelines"] if p["name"] == "MiaOS"), None)
        if existant:
            await appel(type="assist_pipeline/pipeline/update", pipeline_id=existant["id"], **ASSISTANT)
            pid = existant["id"]
        else:
            pid = (await appel(type="assist_pipeline/pipeline/create", **ASSISTANT))["id"]
        await appel(type="assist_pipeline/pipeline/set_preferred", pipeline_id=pid)
        etats = await appel(type="get_states")
        caches = sorted(e["entity_id"] for e in etats if any(m.search(e["entity_id"]) for m in EXCLUSIONS))
        if caches:
            await appel(type="homeassistant/expose_entity", assistants=["conversation"],
                        entity_ids=caches, should_expose=False)
        print(json.dumps({"assistant": "MiaOS", "id": pid, "non_exposees": caches}, ensure_ascii=False))

asyncio.run(main())
