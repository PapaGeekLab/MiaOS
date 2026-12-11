"""MiaOS — accès aux médias du serveur de la maison, en LECTURE seule (lot 2 « médias », 13/11/2026).

Jellyfin (films, séries, animés) et Navidrome (musique, API Subsonic). Kavita, Audiobookshelf et Sonarr
s'ajouteront quand leurs jetons seront enregistrés (KAVITA_API_KEY, ABS_TOKEN, SONARR_API_KEY).
Utilisé par : miaos-medias (veille, carte, emporter, joue), miaos-krunner-medias, miaos-voix, miaos-briefing.
Identifiants : ~/.config/miaos/secrets.env (JELLYFIN_USER/PASSWORD, NAVIDROME_USER/PASSWORD).
Le jeton de session Jellyfin est gardé dans ~/.local/share/miaos/medias/jellyfin.json (chmod 600).
"""
import hashlib, json, os, random, secrets as aleatoire, shlex, urllib.error, urllib.parse, urllib.request
from pathlib import Path

JELLYFIN = os.environ.get("JELLYFIN_URL", "http://{{SERVEUR_IP}}:8097")
NAVIDROME = os.environ.get("NAVIDROME_URL", "http://{{SERVEUR_IP}}:4533")
ETAT = Path.home() / ".local/share/miaos/medias"
CACHE = Path.home() / ".cache/miaos"
APPAREIL = 'MediaBrowser Client="MiaOS", Device="miaos-surface", DeviceId="miaos-surface-medias", Version="1.0"'
# bibliothèque « Découvrir » : fichiers d'attente (pas encore téléchargés) → jamais proposés
EXCLUS = ("/Découvrir", "/.attente/")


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


def _json(url, entetes=None, donnees=None, delai=10):
    req = urllib.request.Request(url, data=donnees, headers=entetes or {})
    with urllib.request.urlopen(req, timeout=delai) as r:
        return json.loads(r.read().decode() or "null")


def _prive(chemin, contenu):
    chemin.parent.mkdir(parents=True, exist_ok=True)
    chemin.touch(mode=0o600, exist_ok=True)
    os.chmod(chemin, 0o600)
    chemin.write_text(contenu)


# ── Jellyfin ─────────────────────────────────────────────────────────────
class Jellyfin:
    def __init__(self):
        self.f = ETAT / "jellyfin.json"
        try:
            self.session = json.loads(self.f.read_text())
        except (OSError, ValueError):
            self.session = None

    def _connexion(self):
        s = secrets()
        if not s.get("JELLYFIN_USER"):
            raise RuntimeError("identifiants Jellyfin absents (outils/enregistre-secret.sh JELLYFIN_USER)")
        d = _json(JELLYFIN + "/Users/AuthenticateByName",
                  {"Content-Type": "application/json", "Authorization": APPAREIL},
                  json.dumps({"Username": s["JELLYFIN_USER"], "Pw": s.get("JELLYFIN_PASSWORD", "")}).encode())
        self.session = {"token": d["AccessToken"], "uid": d["User"]["Id"], "serveur": d["ServerId"]}
        _prive(self.f, json.dumps(self.session))

    def entetes(self):
        if not self.session:
            self._connexion()
        return {"Authorization": APPAREIL + f', Token="{self.session["token"]}"'}

    def get(self, chemin, **params):
        if not self.session:
            self._connexion()
        chemin = chemin.replace("{uid}", self.session["uid"])
        url = JELLYFIN + chemin + ("?" + urllib.parse.urlencode(params) if params else "")
        try:
            return _json(url, self.entetes())
        except urllib.error.HTTPError as e:
            if e.code != 401:
                raise
            self._connexion()       # jeton révoqué : on se reconnecte une fois
            return _json(url, self.entetes())

    # liens et images (les images Jellyfin sont publiques sur le réseau local)
    def page(self, iid):
        if not self.session:
            self._connexion()
        return f"{JELLYFIN}/web/#/details?id={iid}&serverId={self.session['serveur']}"

    @staticmethod
    def image(iid, hauteur=300):
        return f"{JELLYFIN}/Items/{iid}/Images/Primary?fillHeight={hauteur}&quality=85"

    def decrit(self, i):
        t = i.get("Type")
        if t == "Episode":
            titre = i.get("SeriesName", "")
            detail = f"S{i.get('ParentIndexNumber', 0):02d}E{i.get('IndexNumber', 0):02d} · {i.get('Name', '')}"
            img = i.get("SeriesId") or i["Id"]
        elif t == "Series":
            titre, img = i.get("Name", ""), i["Id"]
            n = i.get("ChildCount") or i.get("UserData", {}).get("UnplayedItemCount")
            detail = f"Série · {n} épisode(s) non vu(s)" if n else "Série"
        else:
            titre, img = i.get("Name", ""), i["Id"]
            detail = {"Movie": "Film", "Season": "Saison"}.get(t, t or "")
            if i.get("ProductionYear"):
                detail += f" · {i['ProductionYear']}"
        pc = i.get("UserData", {}).get("PlayedPercentage")
        return {"id": i["Id"], "type": t, "titre": titre, "detail": detail, "image": self.image(img),
                "page": self.page(i["Id"]), "pourcent": round(pc) if pc else 0,
                "ajoute": (i.get("DateCreated") or "")[:19]}

    @staticmethod
    def reel(i):
        """Faux : élément « à découvrir » (fichier d'attente de la bibliothèque Découvrir, pas encore téléchargé)."""
        p = i.get("Path") or ""
        return not any(m in p for m in EXCLUS)

    def nouveautes(self, n=8, groupe=True):
        """Derniers vrais ajouts (films, épisodes), regroupés par série si groupe=True."""
        l = self.get("/Users/{uid}/Items", Recursive="true", SortBy="DateCreated", SortOrder="Descending",
                     IncludeItemTypes="Movie,Episode", Fields="Path,DateCreated,ProductionYear",
                     IsMissing="false", Limit=n * 8)["Items"]
        l = [i for i in l if self.reel(i)]
        if groupe:
            series, res = {}, []
            for i in l:
                if i.get("Type") == "Episode" and i.get("SeriesId"):
                    if i["SeriesId"] in series:
                        series[i["SeriesId"]]["n"] += 1; continue
                    series[i["SeriesId"]] = d = self.decrit(i)
                    d["n"] = 1
                    res.append(d)
                else:
                    res.append(self.decrit(i))
            for d in series.values():
                if d["n"] > 1:
                    d["detail"] = f"{d['n']} nouveaux épisodes"
            return res[:n]
        return [self.decrit(i) for i in l[:n]]

    def reprendre(self, n=3):
        l = self.get("/Users/{uid}/Items/Resume", Limit=n * 2, MediaTypes="Video", Fields="Path,ProductionYear")["Items"]
        return [self.decrit(i) for i in l if self.reel(i)][:n]

    def cherche(self, q, n=6):
        l = self.get("/Users/{uid}/Items", SearchTerm=q, Recursive="true", Limit=n * 2,
                     IncludeItemTypes="Movie,Series", Fields="Path,ProductionYear")["Items"]
        return [self.decrit(i) for i in l if self.reel(i)][:n]

    def element(self, iid):
        return self.get("/Users/{uid}/Items/" + iid, Fields="MediaSources,Path")

    def episodes(self, iid):
        """Épisodes d'une saison ou d'une série (pour « Emporter »)."""
        return self.get("/Users/{uid}/Items", ParentId=iid, Recursive="true", IncludeItemTypes="Episode",
                        Fields="MediaSources,Path", SortBy="ParentIndexNumber,IndexNumber")["Items"]


# ── Navidrome (API Subsonic) ────────────────────────────────────────────
class Navidrome:
    def __init__(self):
        s = secrets()
        if not s.get("NAVIDROME_USER"):
            raise RuntimeError("identifiants Navidrome absents (outils/enregistre-secret.sh NAVIDROME_USER)")
        self.u, self.p = s["NAVIDROME_USER"], s.get("NAVIDROME_PASSWORD", "")

    def _params(self, **p):
        sel = aleatoire.token_hex(6)
        p.update(u=self.u, t=hashlib.md5((self.p + sel).encode()).hexdigest(), s=sel, v="1.16.1", c="miaos", f="json")
        return urllib.parse.urlencode(p)

    def get(self, methode, **p):
        d = _json(f"{NAVIDROME}/rest/{methode}?" + self._params(**p))["subsonic-response"]
        if d.get("status") != "ok":
            raise RuntimeError(d.get("error", {}).get("message", "erreur Navidrome"))
        return d

    def flux(self, sid):
        return f"{NAVIDROME}/rest/stream?" + self._params(id=sid)

    def pochette(self, cid, taille=300):
        return f"{NAVIDROME}/rest/getCoverArt?" + self._params(id=cid, size=taille)

    def cherche(self, q, n=4):
        r = self.get("search3", query=q, artistCount=n, albumCount=n, songCount=n).get("searchResult3", {})
        return r.get("artist", []), r.get("album", []), r.get("song", [])

    def morceaux_pour(self, q, maxi=60):
        """Ce qu'il faut jouer pour « q » : un artiste (tous ses albums mélangés), un album, ou des morceaux."""
        artistes, albums, chansons = self.cherche(q, 5)
        qs = q.lower()
        if artistes and (not albums or artistes[0]["name"].lower() in qs or qs in artistes[0]["name"].lower()):
            a = artistes[0]
            l = []
            for al in self.get("getArtist", id=a["id"])["artist"].get("album", []):
                l += self.get("getAlbum", id=al["id"])["album"].get("song", [])
            random.shuffle(l)
            return a["name"], l[:maxi]
        if albums:
            al = albums[0]
            return f"{al['name']} — {al.get('artist', '')}", self.get("getAlbum", id=al["id"])["album"].get("song", [])
        if chansons:
            return chansons[0]["title"], chansons
        return q, []

    def m3u(self, morceaux):
        lignes = ["#EXTM3U"]
        for m in morceaux:
            lignes.append(f"#EXTINF:{m.get('duration', -1)},{m.get('artist', '')} - {m.get('title', '')}")
            lignes.append(self.flux(m["id"]))
        f = CACHE / "musique.m3u"          # contient un jeton de lecture : lisible par toi seul
        _prive(f, "\n".join(lignes) + "\n")
        return f


# ── commandes du lecteur actif (MPRIS) ───────────────────────────────────
def lecteur_actif():
    import dbus
    bus = dbus.SessionBus()
    noms = [n for n in bus.list_names() if n.startswith("org.mpris.MediaPlayer2.") and "plasma-browser" not in n]
    meilleur = None
    for n in noms:
        try:
            p = dbus.Interface(bus.get_object(n, "/org/mpris/MediaPlayer2"), "org.freedesktop.DBus.Properties")
            etat = str(p.Get("org.mpris.MediaPlayer2.Player", "PlaybackStatus"))
        except dbus.DBusException:
            continue
        if etat == "Playing":
            meilleur = n
            break
        if etat == "Paused" and meilleur is None:
            meilleur = n
    if not meilleur:
        return None
    return dbus.Interface(bus.get_object(meilleur, "/org/mpris/MediaPlayer2"), "org.mpris.MediaPlayer2.Player")
