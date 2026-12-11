#!/usr/bin/env python3
"""MiaOS — palettes des 6 variantes et recoloration (recommandation 18).

Tout le thème est dessiné en « cyan hologramme » (référence). Pour une autre variante, on
recolore les fichiers générés : chaque couleur de la famille cyan/bleu est ramenée à la couleur
de référence la plus proche (accent, secondaire ou fond nuit) puis transposée vers la variante,
en gardant ses nuances relatives. Les couleurs d'état (vert OK, orange, rouge), les gris et le
noir ne bougent pas.

Usage : palette.py liste
        palette.py <variante> <fichier|dossier>...     (recolore sur place : .svg .qml .colors .kvconfig .plymouth)
"""
import colorsys, re, sys
from pathlib import Path

REFERENCE = "cyan-hologramme"
# accent, secondaire, fond nuit (mêmes valeurs que les logos et fonds d'écran de assets/)
PALETTES = {
    "cyan-hologramme": ("#5CF2FF", "#1E7BFF", "#0B2A4A", "Cyan hologramme"),
    "or-reacteur":     ("#FFD36B", "#E2442F", "#3A1A0C", "Or réacteur"),
    "bleu-vert-xp":    ("#4FD1FF", "#3CB043", "#0A2E3A", "Bleu-vert XP"),
    "violet-cosmique": ("#C38BFF", "#5B2DFF", "#1E0F45", "Violet cosmique"),
    "rouge-alerte":    ("#FF6B6B", "#B3001B", "#3A0710", "Rouge alerte"),
    "argent-titane":   ("#F2F6FA", "#7C8C9E", "#1C2530", "Argent titane"),
}


def _hls(h):
    return colorsys.rgb_to_hls(*(int(h[i:i + 2], 16) / 255 for i in (1, 3, 5)))


def _lum(L, ref, cible):
    """Transpose une luminosité : ref → cible exactement, nuances conservées de part et d'autre."""
    if L <= ref:
        return L * cible / ref if ref else L
    # plus clair que la référence : décalage qui s'estompe (les textes gardent leur hiérarchie)
    w = max(0.0, 1 - (L - ref) / 0.15)
    return max(0.0, min(0.98, L + (cible - ref) * w))


def transforme(rgb, variante):
    """rgb = (r, g, b) en 0..255 → nouvelle couleur (0..255) pour la variante."""
    if variante == REFERENCE:
        return tuple(rgb)
    H, L, S = colorsys.rgb_to_hls(*(c / 255 for c in rgb))
    deg = H * 360
    if S < 0.12 or not (175 <= deg <= 235) or L < 0.03:
        return tuple(rgb)            # gris, noir, vert/orange/rouge d'état, violet des liens…
    acc, sec, nuit = (_hls(c) for c in PALETTES[REFERENCE][:3])
    cacc, csec, cnuit = (_hls(c) for c in PALETTES[variante][:3])
    if deg < 200 or L > 0.6:
        ref, cib = acc, cacc         # famille cyan et teintes claires (textes) → accent
    elif L < 0.25:
        ref, cib = nuit, cnuit       # bleus très sombres → fond nuit
    else:
        ref, cib = sec, csec         # bleus → secondaire
    nS = max(0.0, min(1.0, S * cib[2] / ref[2])) if ref[2] else cib[2]
    nL = _lum(L, ref[1], cib[1])
    return tuple(max(0, min(255, round(c * 255))) for c in colorsys.hls_to_rgb(cib[0], nL, nS))


def _hex(m, variante):
    s = m.group(0)
    r, g, b = (int(s[i:i + 2], 16) for i in (1, 3, 5))
    out = "#%02x%02x%02x" % transforme((r, g, b), variante)
    return out.upper() if s[1:].isupper() else out


def recolore_texte(texte, variante):
    texte = re.sub(r"(?<!&)#[0-9A-Fa-f]{6}", lambda m: _hex(m, variante), texte)
    # Qt.rgba(r, g, b, …) en 0..1 (widgets QML)
    def qt(m):
        rgb = tuple(round(float(m.group(i)) * 255) for i in (1, 2, 3))
        n = transforme(rgb, variante)
        return "Qt.rgba(%s, %s, %s," % tuple(("%.3f" % (c / 255)).rstrip("0").rstrip(".") or "0" for c in n)
    texte = re.sub(r"Qt\.rgba\(\s*([\d.]+)\s*,\s*([\d.]+)\s*,\s*([\d.]+)\s*,", qt, texte)
    # schémas de couleurs KDE : Cle=R,G,B[,A]
    def kde(m):
        n = transforme(tuple(int(m.group(i)) for i in (2, 3, 4)), variante)
        return "%s%d,%d,%d%s" % (m.group(1), *n, m.group(5) or "")
    texte = re.sub(r"^(\w+=)(\d{1,3}),(\d{1,3}),(\d{1,3})(,\d{1,3})?$", kde, texte, flags=re.M)
    # Plymouth : 0xRRGGBB
    def ply(m):
        n = transforme(tuple(int(m.group(1)[i:i + 2], 16) for i in (0, 2, 4)), variante)
        return "0x%02X%02X%02X" % n
    return re.sub(r"0x([0-9A-Fa-f]{6})\b", ply, texte)


EXTENSIONS = {".svg", ".qml", ".colors", ".kvconfig", ".plymouth", ".js"}


def recolore_chemin(chemin, variante):
    p = Path(chemin)
    fichiers = [p] if p.is_file() else [f for f in p.rglob("*") if f.is_file() and f.suffix in EXTENSIONS]
    for f in fichiers:
        t = f.read_text(encoding="utf-8")
        n = recolore_texte(t, variante)
        if n != t:
            f.write_text(n, encoding="utf-8")
    return len(fichiers)


if __name__ == "__main__":
    if len(sys.argv) < 2 or sys.argv[1] == "liste":
        for k, (a, s, n, nom) in PALETTES.items():
            print(f"{k:16} {nom:18} accent {a}  secondaire {s}  nuit {n}")
        sys.exit(0)
    v = sys.argv[1]
    if v not in PALETTES:
        sys.exit(f"Variante inconnue : {v} (voir : palette.py liste)")
    for c in sys.argv[2:]:
        recolore_chemin(c, v)
