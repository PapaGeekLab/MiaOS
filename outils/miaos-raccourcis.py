#!/usr/bin/env python3
"""MiaOS — raccourcis globaux (recommandation n°12), appliqués à chaud via kglobalaccel. Rejouable.
  Meta+J      → MiaOS (Konsole + Claude dans ~/miaos)
  Meta+Espace → « Rechercher dans MiaOS » (KRunner), en plus d'Alt+Espace / Alt+F2
  Meta+U      → Mises à jour
  Meta+H      → Parler à MiaOS (« Hey MiaOS ») (recommandation 11, si install-voix.sh a été lancé)
Bouton du haut du stylet Surface (une fois appairé en Bluetooth, il envoie Meta+F20 / F19 / F18) :
  1 appui → Xournal++ (notes manuscrites) · 2 appuis → capture de zone à annoter · appui long → MiaOS
"""
import dbus
META, ESPACE = 0x10000000, 0x20
i = dbus.Interface(dbus.SessionBus().get_object("org.kde.kglobalaccel", "/kglobalaccel"), "org.kde.KGlobalAccel")

def touche(code):
    return dbus.Struct([dbus.Array([code, 0, 0, 0], signature="i")])

def libre_ou_a_nous(code, composant):
    pris = i.globalShortcutsByKey(touche(code), dbus.Struct([dbus.Int32(0)]))
    return all(str(p[1]) == composant for p in pris)

F18, F19, F20 = 0x01000041, 0x01000042, 0x01000043

def definir(composant, nom, ajout, action_id="_launch"):
    action = [composant, action_id, nom, nom]
    i.doRegister(action)
    actuelles = [list(map(int, k[0])) for k in i.shortcutKeys(action)]
    codes = [k[0] for k in actuelles if k[0]]
    for code in ajout:
        if code in codes:
            continue
        if not libre_ou_a_nous(code, composant):
            print(f"  ! touche déjà prise, ignorée pour {nom}"); continue
        codes.append(code)
    i.setForeignShortcutKeys(action, dbus.Array([touche(c) for c in codes], signature="(ai)"))
    print(f"  ✔ {nom}")

definir("miaos-claude.desktop", "MiaOS", [META | ord("J")])
definir("org.kde.krunner.desktop", "KRunner", [META | ESPACE])
definir("miaos-mises-a-jour.desktop", "Mises à jour", [META | ord("U")])
import os.path
if os.path.exists(os.path.expanduser("~/.local/share/applications/miaos-voix.desktop")):
    definir("miaos-voix.desktop", "Parler à MiaOS", [META | ord("H")])

import os
if os.path.exists("/usr/share/applications/com.github.xournalpp.xournalpp.desktop"):
    definir("com.github.xournalpp.xournalpp.desktop", "Xournal++", [META | F20])
definir("org.kde.spectacle.desktop", "Capture de zone", [META | F19], "RectangularRegionScreenShot")
definir("miaos-claude.desktop", "MiaOS", [META | F18])
