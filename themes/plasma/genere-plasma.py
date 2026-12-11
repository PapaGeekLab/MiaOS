#!/usr/bin/env python3
"""MiaOS — génère le style Plasma « MiaosHologramme » (barre des tâches + popups en verre).

Usage : genere-plasma.py <dossier desktoptheme>   (ex. ~/.local/share/plasma/desktoptheme)
Chaque cadre est un SVG « 9 tranches » (topleft, top, …, center) lu par Plasma FrameSvg,
avec ses éléments « mask-* » pour que le flou KWin épouse les coins arrondis.
"""
import json, sys
from pathlib import Path

ACCENT, BLEU, NUIT, NOIR = "#5CF2FF", "#1E7BFF", "#0B2A4A", "#010308"


def frame(prefix, b, c, r, fill, edges=None, mask=False, scan=None):
    """Cadre de bord b, centre c, rayon r ; edges = {côté: (couleur, opacité)} pour le liseré."""
    x = [0, b, b + c]; w = [b, c, b]
    names = [["topleft", "top", "topright"], ["left", "center", "right"], ["bottomleft", "bottom", "bottomright"]]
    f = 'fill="#000"' if mask else f'fill="{fill}"'
    out = []
    for j in range(3):
        for i in range(3):
            n = names[j][i]; X, Y, W, H = x[i], x[j], w[i], w[j]
            body = []
            if n in ("topleft", "topright", "bottomleft", "bottomright") and r > 0:
                # quart de disque de rayon b, dans la case b×b
                cx = X + (b if "left" in n else 0); cy = Y + (b if "top" in n else 0)
                sx = X + (0 if "left" in n else b); sy = Y + (0 if "top" in n else b)
                body.append(f'<path d="M{sx},{cy} A{b},{b} 0 0 {1 if n in ("topleft","bottomright") else 0} {cx},{sy} L{cx},{cy} Z" {f}/>')
                if edges and not mask and "all" in edges:
                    col, op = edges["all"]; k = b - 0.5
                    ex = X + (0.5 if "left" in n else b - 0.5); ey = Y + (0.5 if "top" in n else b - 0.5)
                    body.append(f'<path d="M{ex},{cy} A{k},{k} 0 0 {1 if n in ("topleft","bottomright") else 0} {cx},{ey}" '
                                f'fill="none" stroke="{col}" stroke-opacity="{op}" stroke-width="1"/>')
            else:
                body.append(f'<rect x="{X}" y="{Y}" width="{W}" height="{H}" {f}/>')
                if edges and not mask:
                    for side in ("top", "bottom", "left", "right"):
                        e = edges.get(side) or edges.get("all")
                        if not e or side not in n:
                            continue
                        col, op = e
                        if side == "top": geo = (X, Y, W, 1)
                        elif side == "bottom": geo = (X, Y + H - 1, W, 1)
                        elif side == "left": geo = (X, Y, 1, H)
                        else: geo = (X + W - 1, Y, 1, H)
                        body.append(f'<rect x="{geo[0]}" y="{geo[1]}" width="{geo[2]}" height="{geo[3]}" fill="{col}" fill-opacity="{op}"/>')
            if scan and not mask and j == 1:
                # lignes de balayage holographiques : 1 px toutes les 4 px
                col, op = scan
                body += [f'<rect x="{X}" y="{yy}" width="{W}" height="1" fill="{col}" fill-opacity="{op}"/>'
                         for yy in range(Y + 1, Y + H, 4)]
            out.append(f'<g id="{prefix}{n}">{"".join(body)}</g>')
    return "\n".join(out)


def svg(size, defs, *parts):
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{size[0]}" height="{size[1]}">'
            f'<defs>{defs}</defs>\n' + "\n".join(parts) + "\n</svg>\n")


def vgrad(gid, h, stops):
    s = "".join(f'<stop offset="{o}" stop-color="{c}" stop-opacity="{a}"/>' for o, c, a in stops)
    return f'<linearGradient id="{gid}" gradientUnits="userSpaceOnUse" x1="0" y1="0" x2="0" y2="{h}">{s}</linearGradient>'


def main(dest):
    t = Path(dest).expanduser() / "MiaosHologramme"
    (t / "widgets").mkdir(parents=True, exist_ok=True)
    (t / "dialogs").mkdir(parents=True, exist_ok=True)

    # Barre des tâches : bleu profond dégradé + liseré cyan en haut (bord, 4 px ; centre 40 px → 48 px)
    b, c = 4, 40; H = 2 * b + c
    g = vgrad("p", H, [(0, BLEU, 0.05), (0.5, NUIT, 0.09), (1, NOIR, 0.14)])
    (t / "widgets/panel-background.svg").write_text(svg((H, H), g,
        frame("", b, c, 0, "url(#p)", {"top": (ACCENT, 0.95)}, scan=(ACCENT, 0.12)),
        frame("mask-", b, c, 0, "", mask=True)))

    # Popups (menu Démarrer, calendrier, Wi-Fi…) : verre sombre, coins arrondis 12 px, liseré cyan
    b, c = 12, 24; H = 2 * b + c
    g = vgrad("d", H, [(0, "#0E3358", 0.18), (1, "#03101F", 0.28)])
    (t / "dialogs/background.svg").write_text(svg((H, H), g,
        frame("", b, c, b, "url(#d)", {"all": (ACCENT, 0.65)}),
        frame("mask-", b, c, b, "", mask=True)))

    # Infobulles
    b, c = 6, 12; H = 2 * b + c
    g = vgrad("t", H, [(0, "#0E3358", 0.60), (1, "#03101F", 0.70)])
    (t / "widgets/tooltip.svg").write_text(svg((H, H), g,
        frame("", b, c, b, "url(#t)", {"all": (ACCENT, 0.45)}),
        frame("mask-", b, c, b, "", mask=True)))

    (t / "metadata.json").write_text(json.dumps({
        "KPackageStructure": "Plasma/Theme",
        "X-Plasma-API": "5.0",
        "KPlugin": {"Id": "MiaosHologramme", "Name": "MiaOS Hologramme",
                    "Description": "Verre sombre et cyan hologramme — MiaOS",
                    "Authors": [{"Name": "MiaOS"}], "License": "GPL-3.0-or-later",
                    "Version": "1.0", "Website": ""},
    }, indent=2, ensure_ascii=False))
    # Verre clair : pas de flou ni de contraste derrière la barre et les popups.
    # Pas de fichier « colors » : le style suit le schéma de couleurs MiaosHologramme.
    (t / "plasmarc").write_text(
        "[ContrastEffect]\nenabled=false\n\n"
        "[BlurBehindEffect]\nenabled=false\n\n[AdaptiveTransparency]\nenabled=false\n")
    print(t)


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "~/.local/share/plasma/desktoptheme")
