#!/usr/bin/env python3
"""MiaOS — génère le thème Kvantum « MiaosHologramme » à partir de KvArcDark
(fourni par le paquet kvantum-data) en le recolorant : gris → bleu nuit,
bleu Arc → bleu MiaOS (remplissages) / cyan hologramme (contours).
Usage : genere-kvantum.py <dossier_sortie>"""
import colorsys, re, sys, pathlib

SRC = pathlib.Path('/usr/share/Kvantum/KvArcDark')
OUT = pathlib.Path(sys.argv[1]) / 'MiaosHologramme'
CYAN, BLEU = (0x5C, 0xF2, 0xFF), (0x1E, 0x7B, 0xFF)

def hx(rgb): return '#%02x%02x%02x' % tuple(max(0, min(255, round(c))) for c in rgb)

def recolore(h, contour=False):
    r, g, b = (int(h[i:i+2], 16) / 255 for i in (1, 3, 5))
    H, L, S = colorsys.rgb_to_hls(r, g, b)
    if S > 0.4 and 0.52 < H < 0.64:          # famille du bleu Arc (#5294e2…)
        base = CYAN if contour else BLEU
        bh, bl, bs = colorsys.rgb_to_hls(*(c / 255 for c in base))
        nl = max(0.05, min(0.92, bl * L / 0.60))  # garde les nuances relatives
        return hx(c * 255 for c in colorsys.hls_to_rgb(bh, nl, bs))
    if S < 0.25 and 0.02 < L < 0.98:         # gris
        if L < 0.5:   # fonds → bleu nuit
            return hx(c * 255 for c in colorsys.hls_to_rgb(212 / 360, L * 0.55, 0.72))
        return hx(c * 255 for c in colorsys.hls_to_rgb(195 / 360, L, 0.55))  # clairs → bleu glacier
    return h

def svg(texte):
    # contours (stroke) → cyan, le reste (fill, stop-color…) → bleu
    texte = re.sub(r'(stroke:|stroke=")(#[0-9a-fA-F]{6})', lambda m: m[1] + recolore(m[2], True), texte)
    return re.sub(r'(?<![\w-])(fill:|fill="|stop-color:|stop-color="|color:)(#[0-9a-fA-F]{6})',
                  lambda m: m[1] + recolore(m[2]), texte)

REGLAGES = {
    'translucent_windows': 'true', 'blurring': 'true', 'popup_blurring': 'true',
    'reduce_window_opacity': '18', 'reduce_menu_opacity': '15', 'menu_blur_radius': '6',
    'tooltip_blur_radius': '6', 'animate_states': 'true', 'scroll_width': '10',
    'opaque': 'kaffeine,kmplayer,subtitlecomposer,kdenlive,vlc,avidemux,avidemux2_qt4,avidemux3_qt4,avidemux3_qt5,kamoso,QtCreator,VirtualBox,VirtualBoxVM,trojita,dragon,digikam,lyx,krita,okular,gwenview,haruna,mpv,org.kde.haruna',
}
COULEURS = {
    'window.color': '#0a1f38', 'base.color': '#06121f', 'alt.base.color': '#0a1a2b',
    'button.color': '#12345a', 'light.color': '#1e4a7a', 'mid.light.color': '#0d2642',
    'dark.color': '#010308', 'mid.color': '#04101d',
    'highlight.color': '#1e7bff', 'inactive.highlight.color': '#1e7bff99',
    'text.color': '#dff7ff', 'window.text.color': '#dff7ff', 'button.text.color': '#dff7ff',
    'disabled.text.color': '#dff7ff73', 'tooltip.text.color': '#dff7ff',
    'highlight.text.color': '#ffffff', 'link.color': '#5cb2ff', 'link.visited.color': '#a88bff',
    'progress.indicator.text.color': '#ffffff',
}

def kvconfig(texte):
    texte = texte.replace('author=Tsu Jan', 'author=Tsu Jan (KvArcDark) ; recoloration MiaOS')
    texte = re.sub(r'^comment=.*$', 'comment=MiaOS — verre sombre, cyan hologramme', texte, flags=re.M)
    section, sortie = None, []
    for ligne in texte.splitlines():
        if ligne.startswith('['): section = ligne
        cle = ligne.split('=', 1)[0]
        if section == '[%General]' and cle in REGLAGES: ligne = f'{cle}={REGLAGES.pop(cle)}'
        elif section == '[GeneralColors]' and cle in COULEURS: ligne = f'{cle}={COULEURS[cle]}'
        elif '=' in ligne: ligne = re.sub(r'#[0-9a-fA-F]{6}', lambda m: recolore(m[0], True), ligne)
        if ligne == '[GeneralColors]':  # réglages absents du thème d'origine
            sortie[-1:-1] = [f'{k}={v}' for k, v in REGLAGES.items()]
        sortie.append(ligne)
    return '\n'.join(sortie) + '\n'

OUT.mkdir(parents=True, exist_ok=True)
(OUT / 'MiaosHologramme.svg').write_text(svg((SRC / 'KvArcDark.svg').read_text()))
(OUT / 'MiaosHologramme.kvconfig').write_text(kvconfig((SRC / 'KvArcDark.kvconfig').read_text()))
print(f'Thème Kvantum généré dans {OUT}')
