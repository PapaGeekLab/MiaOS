#!/usr/bin/env python3
"""MiaOS — icônes originales des applis web (style hologramme cyan).
Usage : genere-icones.py <dossier>   → <dossier>/miaos-<nom>.svg"""
import sys
from pathlib import Path

# glyphes dessinés dans une zone ~ 34..94 (traits cyan, 6 px)
GLYPHES = {
    "serveur":   '<rect x="38" y="36" width="52" height="16" rx="4"/><rect x="38" y="58" width="52" height="16" rx="4"/><rect x="38" y="80" width="52" height="12" rx="4"/><circle cx="48" cy="44" r="1.5"/><circle cx="48" cy="66" r="1.5"/>',
    "bibliotheque": '<path d="M36 40 v48 M50 40 v48"/><rect x="36" y="40" width="14" height="48" rx="2"/><path d="M60 46 l12 -4 l12 44 l-12 4 z"/><path d="M36 92 h56"/>',
    "fichiers":  '<path d="M34 44 h20 l6 8 h34 v36 h-60 z"/><path d="M34 60 h60"/>',
    "metube":    '<path d="M64 34 v40 M48 60 l16 16 l16 -16"/><path d="M38 90 h52"/>',
    "statistiques": '<path d="M36 92 h56"/><path d="M44 86 v-16 M58 86 v-30 M72 86 v-22 M86 86 v-40"/>',
    "etat-services": '<path d="M32 66 h16 l8 -20 l12 40 l8 -20 h20"/>',
    "jellyfin":  '<path d="M52 42 l30 22 l-30 22 z"/><circle cx="64" cy="64" r="30"/>',
    "photos":    '<rect x="34" y="40" width="60" height="46" rx="6"/><path d="M38 82 l18 -20 l12 12 l8 -8 l14 16"/><circle cx="78" cy="52" r="5"/>',
    "musique":   '<path d="M56 84 V44 l28 -6 v38"/><circle cx="50" cy="84" r="7"/><circle cx="78" cy="78" r="7"/>',
    "livres-audio": '<path d="M38 74 v-8 a26 26 0 0 1 52 0 v8"/><rect x="34" y="72" width="12" height="18" rx="4"/><rect x="82" y="72" width="12" height="18" rx="4"/>',
    "adguard":   '<path d="M64 34 l26 10 v18 c0 16 -11 26 -26 32 c-15 -6 -26 -16 -26 -32 v-18 z"/><path d="M52 64 l8 8 l16 -16"/>',
    "tableau-de-bord": '<rect x="34" y="34" width="26" height="26" rx="4"/><rect x="68" y="34" width="26" height="26" rx="4"/><rect x="34" y="68" width="26" height="26" rx="4"/><rect x="68" y="68" width="26" height="26" rx="4"/>',
    "cameras":   '<rect x="30" y="46" width="52" height="38" rx="6"/><path d="M82 58 l18 -10 v32 l-18 -10"/><circle cx="56" cy="65" r="8"/>',
    "nextcloud": '<circle cx="64" cy="64" r="11"/><circle cx="40" cy="64" r="7"/><circle cx="88" cy="64" r="7"/>',
    # Applis tactiles Flathub (recommandation 19)
    "dessin":    '<path d="M42 86 l6 -16 l30 -30 l10 10 l-30 30 z"/><path d="M72 46 l10 10"/><path d="M36 94 c12 -4 22 4 34 0 s18 -4 24 -2"/>',
    "horloge":   '<circle cx="64" cy="66" r="26"/><path d="M64 50 v16 l11 8"/><path d="M44 38 l-8 -6 M84 38 l8 -6"/>',
    "video":     '<rect x="34" y="42" width="60" height="44" rx="6"/><path d="M34 52 h60 M34 76 h60 M46 42 v10 M64 42 v10 M82 42 v10 M46 76 v10 M64 76 v10 M82 76 v10"/>',
    "liseuse":   '<path d="M64 46 c-8 -6 -20 -8 -30 -6 v46 c10 -2 22 0 30 6 c8 -6 20 -8 30 -6 v-46 c-10 -2 -22 0 -30 6 z"/><path d="M64 46 v46"/>',
    "calculatrice": '<rect x="40" y="34" width="48" height="60" rx="6"/><path d="M48 44 h32 v10 h-32 z"/><path d="M50 66 h0.1 M64 66 h0.1 M78 66 h0.1 M50 80 h0.1 M64 80 h0.1 M78 80 h0.1"/>',
    "micro":     '<rect x="54" y="32" width="20" height="38" rx="10"/><path d="M44 60 a20 20 0 0 0 40 0"/><path d="M64 80 v12 M52 94 h24"/>',
    "cartes":    '<path d="M64 92 c-14 -16 -22 -28 -22 -40 a22 22 0 0 1 44 0 c0 12 -8 24 -22 40 z"/><circle cx="64" cy="52" r="8"/>',
    # Médias du serveur (liste « 28 idées », 13/11/2026)
    "demandes":  '<rect x="36" y="40" width="44" height="50" rx="6"/><path d="M46 40 v-6 h24 v6"/><path d="M46 58 h24 M46 70 h16"/><path d="M88 62 v24 M76 74 h24"/>',
    "enceintes": '<rect x="36" y="34" width="34" height="58" rx="6"/><circle cx="53" cy="72" r="10"/><circle cx="53" cy="47" r="4"/><path d="M80 52 a16 16 0 0 1 0 24 M88 44 a28 28 0 0 1 0 40"/>',
    "mangas":    '<rect x="36" y="34" width="56" height="60" rx="5"/><path d="M36 60 h26 v34 M62 60 l30 -12"/><path d="M44 44 l8 8 M70 72 l14 10"/>',
    "jeux":      '<path d="M44 48 h40 c10 0 14 12 16 26 c2 12 -8 18 -14 10 l-6 -8 h-32 l-6 8 c-6 8 -16 2 -14 -10 c2 -14 6 -26 16 -26 z"/><path d="M48 60 v12 M42 66 h12"/><path d="M78 62 h0.1 M86 70 h0.1"/>',
    "archives-mail": '<rect x="34" y="44" width="60" height="42" rx="5"/><path d="M34 48 l30 22 l30 -22"/><path d="M42 36 h44"/>',
    "site":      '<circle cx="64" cy="64" r="28"/><path d="M36 64 h56 M64 36 c-12 14 -12 42 0 56 c12 -14 12 -42 0 -56"/>',
    "emporter":  '<path d="M64 34 v36 M50 58 l14 14 l14 -14"/><rect x="38" y="80" width="52" height="12" rx="4"/>',
}

MODELE = '''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 128 128">
  <defs>
    <radialGradient id="fond" cx="50%" cy="40%" r="65%"><stop offset="0" stop-color="#0B2A4A"/><stop offset="1" stop-color="#010308"/></radialGradient>
    <linearGradient id="trait" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#5CF2FF"/><stop offset="1" stop-color="#1E7BFF"/></linearGradient>
    <filter id="halo" x="-30%" y="-30%" width="160%" height="160%"><feGaussianBlur stdDeviation="2.2" result="f"/><feMerge><feMergeNode in="f"/><feMergeNode in="SourceGraphic"/></feMerge></filter>
  </defs>
  <rect x="6" y="6" width="116" height="116" rx="26" fill="url(#fond)" stroke="#5CF2FF" stroke-opacity=".55" stroke-width="2"/>
  <circle cx="64" cy="64" r="46" fill="none" stroke="#5CF2FF" stroke-opacity=".3" stroke-width="2" stroke-dasharray="14 7"/>
  <g filter="url(#halo)" fill="none" stroke="url(#trait)" stroke-width="6" stroke-linecap="round" stroke-linejoin="round">{glyphe}</g>
</svg>
'''

dest = Path(sys.argv[1]); dest.mkdir(parents=True, exist_ok=True)
for nom, g in GLYPHES.items():
    (dest / f"miaos-{nom}.svg").write_text(MODELE.format(glyphe=g))
print(len(GLYPHES), "icônes →", dest)
