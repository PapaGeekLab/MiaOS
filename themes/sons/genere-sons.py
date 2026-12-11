#!/usr/bin/env python3
"""MiaOS — synthétise le son de démarrage original (aucun échantillon externe).

Usage : genere-sons.py <dossier de sortie>  → demarrage.wav
Arpège montant lumineux (do–mi–sol–si–ré) sur une nappe grave, avec un léger scintillement.
"""
import math, random, struct, sys, wave
from pathlib import Path

TAUX = 48000
DUREE = 2.6


def note(f, t, debut, attaque=0.02, chute=1.4):
    if t < debut:
        return 0.0
    x = t - debut
    env = min(1.0, x / attaque) * math.exp(-x / chute * 3)
    return env * (math.sin(2 * math.pi * f * x) + 0.3 * math.sin(2 * math.pi * 2 * f * x) + 0.1 * math.sin(2 * math.pi * 3 * f * x))


def main(sortie):
    out = Path(sortie); out.mkdir(parents=True, exist_ok=True)
    random.seed(7)
    arpege = [(523.25, 0.00), (659.25, 0.12), (783.99, 0.24), (987.77, 0.36), (1174.66, 0.50)]
    etincelles = [(random.uniform(2400, 4200), random.uniform(0.55, 1.4)) for _ in range(14)]
    n = int(TAUX * DUREE)
    echantillons = []
    for i in range(n):
        t = i / TAUX
        v = sum(note(f, t, d) for f, d in arpege) * 0.16
        # nappe grave qui monte doucement puis s'éteint
        nappe = math.sin(math.pi * min(1, t / DUREE)) ** 2
        v += 0.10 * nappe * (math.sin(2 * math.pi * 130.81 * t) + 0.5 * math.sin(2 * math.pi * 196.0 * t + 0.3 * math.sin(2 * math.pi * 0.7 * t)))
        v += sum(note(f, t, d, 0.005, 0.25) for f, d in etincelles) * 0.025
        fondu = min(1.0, (DUREE - t) / 0.4)
        echantillons.append(max(-1.0, min(1.0, v * fondu)))
    with wave.open(str(out / "demarrage.wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(TAUX)
        w.writeframes(b"".join(struct.pack("<h", int(s * 30000)) for s in echantillons))
    print(out / "demarrage.wav")


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "build/sons")
