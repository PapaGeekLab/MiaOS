#!/usr/bin/env python3
"""MiaOS — génère le thème Plymouth « miaos » (module two-step, aucun paquet en plus).

Usage : genere-plymouth.py <dossier de sortie>
  watermark.png        : logo cyan hologramme au centre
  throbber-NNNN.png    : anneau segmenté HUD qui tourne autour du logo (boucle pendant le démarrage)
  miaos.plymouth      : configuration (fond bleu nuit #0B2A4A → #010308)
Les images de la boîte de mot de passe (entry, bullet, lock) sont copiées du thème « spinner ».
"""
import math, os, subprocess, sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter

RACINE = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(RACINE / "themes"))
import palette  # noqa: E402
VARIANTE = os.environ.get("MIAOS_THEME", palette.REFERENCE)   # variante choisie par miaos-theme
CYAN = palette.transforme((92, 242, 255), VARIANTE)
BLEU = palette.transforme((30, 123, 255), VARIANTE)
TAILLE = 400          # pixels de l'image d'anneau (Plymouth met à l'échelle 2× sur l'écran HiDPI)
SUR = 3               # sur-échantillonnage pour l'anticrénelage
IMAGES = 48           # images par tour


def anneau(i):
    n = TAILLE * SUR
    im = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    c = n / 2
    rot = 360 * i / IMAGES

    def arc(r, a0, a1, couleur, ep):
        d.arc([c - r, c - r, c + r, c + r], a0, a1, fill=couleur, width=int(ep * SUR))

    # anneau segmenté (24 segments) : une « vague » lumineuse en fait le tour
    R = n * 0.44
    for k in range(24):
        a = k * 15 + rot
        dist = ((k * 15 - 2 * rot) % 360) / 360          # la vague tourne 2× plus vite que l'anneau
        lum = max(0.18, 1 - dist * 2.2)
        col = tuple(int(BLEU[j] + (CYAN[j] - BLEU[j]) * lum) for j in range(3)) + (int(255 * lum),)
        arc(R, a + 2, a + 12, col, 7)
    # arcs fins extérieurs qui tournent en sens inverse
    R2 = n * 0.485
    for a0, long in ((0, 70), (140, 40), (230, 90)):
        arc(R2, a0 - rot * 1.5, a0 - rot * 1.5 + long, CYAN + (200,), 2)
    # graduations intérieures fixes
    R3 = n * 0.395
    for k in range(72):
        a = math.radians(k * 5)
        l = 10 if k % 6 == 0 else 5
        x1, y1 = c + R3 * math.cos(a), c + R3 * math.sin(a)
        x2, y2 = c + (R3 - l * SUR) * math.cos(a), c + (R3 - l * SUR) * math.sin(a)
        d.line([x1, y1, x2, y2], fill=CYAN + (90,), width=SUR)

    halo = im.filter(ImageFilter.GaussianBlur(6 * SUR))
    im = Image.alpha_composite(halo, im)
    return im.resize((TAILLE, TAILLE), Image.LANCZOS)


CONF = """[Plymouth Theme]
Name=MiaOS
Description=MiaOS — logo cyan hologramme et anneau HUD
ModuleName=two-step

[two-step]
Font=Inter 12
TitleFont=Inter Light 30
ImageDir={dir}
DialogHorizontalAlignment=.5
DialogVerticalAlignment=.80
TitleHorizontalAlignment=.5
TitleVerticalAlignment=.382
HorizontalAlignment=.5
VerticalAlignment=.5
WatermarkHorizontalAlignment=.5
WatermarkVerticalAlignment=.5
Transition=none
TransitionDuration=0.0
BackgroundStartColor=0x0B2A4A
BackgroundEndColor=0x010308
ProgressBarBackgroundColor=0x0B2A4A
ProgressBarForegroundColor=0x5CF2FF
MessageBelowAnimation=true

[boot-up]
UseEndAnimation=false

[shutdown]
UseEndAnimation=false

[reboot]
UseEndAnimation=false

[updates]
SuppressMessages=true
ProgressBarShowPercentComplete=true
UseProgressBar=true
Title=Mise à jour en cours…
SubTitle=N'éteins pas l'ordinateur

[system-upgrade]
SuppressMessages=true
ProgressBarShowPercentComplete=true
UseProgressBar=true
Title=Mise à niveau du système…
SubTitle=N'éteins pas l'ordinateur
"""


def main(sortie):
    out = Path(sortie); out.mkdir(parents=True, exist_ok=True)
    subprocess.run(["magick", "-background", "none", "-density", "300",
                    str(RACINE / f"assets/logo/miaos-logo-{VARIANTE}.svg"),
                    "-resize", "230x230", str(out / "watermark.png")], check=True)
    for i in range(IMAGES):
        anneau(i).save(out / f"throbber-{i + 1:04d}.png", optimize=True)
    (out / "miaos.plymouth").write_text(palette.recolore_texte(CONF.format(dir="/usr/share/plymouth/themes/miaos"), VARIANTE))
    print(out)


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else str(RACINE / "build/plymouth/miaos"))
