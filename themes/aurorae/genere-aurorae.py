#!/usr/bin/env python3
"""MiaOS — génère la décoration de fenêtre Aurorae « MiaosHologramme » (barre de titre en verre).

Usage : genere-aurorae.py <dossier aurorae/themes>   (ex. ~/.local/share/aurorae/themes)
Breeze ignore la transparence des barres de titre : Aurorae lit un SVG, on peut donc faire du verre.
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "plasma"))
from importlib import import_module
gp = import_module("genere-plasma")
ACCENT, ROUGE = gp.ACCENT, "#FF4D5E"

W, H = 36, 28   # boutons larges pour le tactile (pixels logiques)


def aplat(gid, couleur, alpha):
    return gp.vgrad(gid, 1, [(0, couleur, alpha), (1, couleur, alpha)])


def decoration():
    b, c = 8, 16
    defs = aplat("a", "#0B2A4A", 0.30) + aplat("i", "#06121F", 0.22)
    return gp.svg((2 * b + c, 2 * b + c), defs,
        gp.frame("decoration-", b, c, b, "url(#a)", {"all": (ACCENT, 0.35), "top": (ACCENT, 0.90)}),
        gp.frame("decoration-inactive-", b, c, b, "url(#i)", {"all": (ACCENT, 0.15), "top": (ACCENT, 0.35)}),
        gp.frame("decoration-maximized-", b, c, 0, "url(#a)", {"top": (ACCENT, 0.0)}),
        gp.frame("decoration-maximized-inactive-", b, c, 0, "url(#i)", {"top": (ACCENT, 0.0)}))


def bouton(glyphe, teinte):
    """Un SVG par bouton : états active / hover / pressed / inactive / deactivated."""
    fond = f'<rect width="{W}" height="{H}" fill="#000" fill-opacity="0.001"/>'
    def etat(eid, trait, op, halo):
        cercle = ""
        if halo:
            cercle = (f'<circle cx="{W/2}" cy="{H/2}" r="11" fill="{teinte}" fill-opacity="{halo}" '
                      f'stroke="{teinte}" stroke-opacity="0.9"/>')
        g = glyphe.format(c=trait)
        # Aurorae lit les boutons comme des cadres : seul l'élément « <état>-center » est requis
        return f'<g id="{eid}-center" opacity="{op}">{fond}{cercle}{g}</g>'
    parts = [etat("active", "#DFF7FF", 1, 0), etat("hover", "#FFFFFF", 1, 0.35),
             etat("pressed", "#FFFFFF", 1, 0.6), etat("inactive", "#8FB3C8", 0.8, 0),
             etat("hover-inactive", "#FFFFFF", 1, 0.35), etat("pressed-inactive", "#FFFFFF", 1, 0.6),
             etat("deactivated", "#8FB3C8", 0.35, 0)]
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}">\n' + "\n".join(parts) + "\n</svg>\n"


S = 'fill="none" stroke="{c}" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round"'
cx, cy = W / 2, H / 2
GLYPHES = {
    "close": (f'<path d="M{cx-5},{cy-5} L{cx+5},{cy+5} M{cx+5},{cy-5} L{cx-5},{cy+5}" {S}/>', ROUGE),
    "minimize": (f'<path d="M{cx-5},{cy+3} L{cx+5},{cy+3}" {S}/>', ACCENT),
    "maximize": (f'<path d="M{cx},{cy-6} L{cx+6},{cy} L{cx},{cy+6} L{cx-6},{cy} Z" {S}/>', ACCENT),
    "restore": (f'<path d="M{cx},{cy-6} L{cx+6},{cy} L{cx},{cy+6} L{cx-6},{cy} Z M{cx},{cy-2.5} L{cx+2.5},{cy} L{cx},{cy+2.5} L{cx-2.5},{cy} Z" {S}/>', ACCENT),
    "alldesktops": (f'<circle cx="{cx}" cy="{cy}" r="4" {S}/>', ACCENT),
    "keepabove": (f'<path d="M{cx-5},{cy+3} L{cx},{cy-3} L{cx+5},{cy+3}" {S}/>', ACCENT),
    "keepbelow": (f'<path d="M{cx-5},{cy-3} L{cx},{cy+3} L{cx+5},{cy-3}" {S}/>', ACCENT),
    "help": (f'<path d="M{cx-3},{cy-3} A3,3 0 1 1 {cx},{cy} L{cx},{cy+2} M{cx},{cy+5} L{cx},{cy+5.2}" {S}/>', ACCENT),
}

RC = f"""[General]
ActiveTextColor=223,247,255
InactiveTextColor=143,179,200
UseTextShadow=true
ActiveTextShadowColor=0,0,0,220
InactiveTextShadowColor=0,0,0,160
TextShadowOffsetX=0
TextShadowOffsetY=1
HaloActive=true
HaloInactive=false
TitleAlignment=Center
TitleVerticalAlignment=Center
Animation=150

[Layout]
BorderLeft=1
BorderRight=1
BorderBottom=1
TitleEdgeTop=4
TitleEdgeBottom=4
TitleEdgeLeft=8
TitleEdgeRight=8
TitleEdgeTopMaximized=2
TitleEdgeBottomMaximized=2
TitleEdgeLeftMaximized=4
TitleEdgeRightMaximized=4
TitleBorderLeft=8
TitleBorderRight=8
TitleHeight={H}
ButtonWidth={W}
ButtonHeight={H}
ButtonSpacing=4
ButtonMarginTop=0
ExplicitButtonSpacer=8
PaddingTop=0
PaddingBottom=0
PaddingLeft=0
PaddingRight=0
"""

META = """[Desktop Entry]
Name=MiaOS Hologramme
Comment=Barre de titre en verre clair — MiaOS
X-KDE-PluginInfo-Name=MiaosHologramme
X-KDE-PluginInfo-Author=MiaOS
X-KDE-PluginInfo-License=GPL-3.0-or-later
X-KDE-PluginInfo-Version=1.0
"""


def main(dest):
    t = Path(dest).expanduser() / "MiaosHologramme"
    t.mkdir(parents=True, exist_ok=True)
    (t / "decoration.svg").write_text(decoration())
    for nom, (g, teinte) in GLYPHES.items():
        (t / f"{nom}.svg").write_text(bouton(g, teinte))
    (t / "MiaosHologrammerc").write_text(RC)
    (t / "metadata.desktop").write_text(META)
    print(t)


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "~/.local/share/aurorae/themes")
