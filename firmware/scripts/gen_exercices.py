"""Embarque programmes/exercices.json dans include/exercices_json.h.

Lancé automatiquement avant chaque compilation PlatformIO (extra_scripts),
ou à la main : python3 scripts/gen_exercices.py
"""
import os

try:  # dans PlatformIO
    Import("env")  # noqa: F821
    FIRMWARE = env.subst("$PROJECT_DIR")  # noqa: F821
except NameError:
    FIRMWARE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

SOURCE = os.path.join(FIRMWARE, "..", "programmes", "exercices.json")
CIBLE = os.path.join(FIRMWARE, "include", "exercices_json.h")


def generer():
    if not os.path.exists(SOURCE):
        print("gen_exercices : %s absent, en-tête existant conservé" % SOURCE)
        return
    with open(SOURCE, encoding="utf-8") as f:
        texte = f.read()
    if ')exo"' in texte:
        raise SystemExit("exercices.json contient la séquence )exo\" : change le délimiteur")
    contenu = (
        "// GÉNÉRÉ par scripts/gen_exercices.py depuis programmes/exercices.json : ne pas modifier.\n"
        "#pragma once\n"
        "static const char EXERCICES_JSON[] = R\"exo(" + texte + ")exo\";\n"
    )
    ancien = None
    if os.path.exists(CIBLE):
        with open(CIBLE, encoding="utf-8") as f:
            ancien = f.read()
    if ancien != contenu:
        with open(CIBLE, "w", encoding="utf-8") as f:
            f.write(contenu)
        print("gen_exercices : include/exercices_json.h mis à jour")


generer()
