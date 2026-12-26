# Robot de tennis de table

[![Vérification](https://github.com/GregoryPotdevin/table-tennis-robot/actions/workflows/verification.yml/badge.svg)](https://github.com/GregoryPotdevin/table-tennis-robot/actions/workflows/verification.yml)

Un lanceur de balles à 3 roues, fait maison. Il donne de l'effet (lift, coupé, latéral), oriente la tête à gauche et à droite, et l'incline. Il est piloté par un ESP32-S3. Le budget est d'environ 300 €, et les pièces sont imprimées en 3D (Bambu P2S).

**Vue 3D interactive** : https://gregorypotdevin.github.io/table-tennis-robot/
**Notice de montage** (achats, impression, visserie, montage, câblage ; STL en téléchargement direct) : https://gregorypotdevin.github.io/table-tennis-robot/notice/
**Appli du robot** (Bluetooth : exercices, calibration, console, mise à jour du firmware ; mode démo sans robot) : https://gregorypotdevin.github.io/table-tennis-robot/app/ — sur iPhone, ouvre-la dans le navigateur gratuit **Bluefy** (Safari ne gère pas le Bluetooth web).
**Flasher le firmware** depuis Chrome/Edge sur ordinateur, câble USB : https://gregorypotdevin.github.io/table-tennis-robot/app/#maj
(publiés par GitHub Actions depuis `site/`, `notice/`, `app/` et `firmware/`)

![v0.9 – pièces](docs/img/v09_pieces.png)

## La version actuelle : v0.9 « Cardan »

Le coude et la colonne sont fixes. Seule la tête bouge, sur un petit étrier :
- **orientation** : l'étrier tourne de ±20° sur le palonnier d'un servo 20 kg, vissé sous lui ;
- **inclinaison** : un 2e servo 20 kg est embarqué sur la tête, coaxial à l'axe, dans un berceau du manchon collé au dos de la tête ; sa sortie est le pivot droit (palonnier alu vissé sur l'étrier), un pivot Ø8 (bloqué dans l'étrier par une vis sans tête M3) fait le côté gauche. Prise directe, sans tringlerie ;
- **alimentation en balles** : un seau et un plateau à 3 alvéoles tourné par un servo treuil, puis une goulotte jusqu'au pied-colonne (coudes remontés pour que la balle du trou, file pleine, soit soulevée par le plateau au lieu d'être coincée ; capteur « goulotte pleine » en option). Une roue à 4 bras en crochet (JGA25, 30 tr/min) monte les balles une par une jusqu'à la tête. Roue et pied-colonne ont été **redessinés le 26/12** : avec les anciens, la balle se coinçait à l'entrée du pied (simulation de contact, `outils/ctrl_montee.py`). Pas encore essayé avec de vraies pièces : la notice donne un essai avec 5 balles à faire en premier ;
- **tête** : 3 moteurs A2212 1000 KV à 120°, des moyeux imprimés et une bande TPU (ou une chambre à air). Un ESC 4-en-1 les commande en DShot, Un capteur TCRT5000 sur le manchon voit la balle prête, un 2e, caché devant les roues, la voit sortir (comptage, ratés, bourrage).

### Variante gouttière (v0.9g)

> **Ne pas imprimer sa roue à 4 bras ni son pied-colonne pour l'instant** : ils ne montent pas les balles dans la simulation, et la nouvelle roue de la v0.9 ne convient pas à sa goulotte. Même chose pour la v0.10 et ses socles 10g et 10b (`cad/assemblage/ex10*.scad`). Les STL de `stl/v0.9/` ne valent que pour la v0.9 avec seau.

La même tête, le même étrier et le même coude, au même endroit, mais le robot se pince au bout de la table : deux gouttières plaquées sous le plateau ramassent les balles et les amènent à une jonction centrale ; une étoile (servo 360°) les fait tomber dans le pied, sous la table, et une rehausse les remonte jusqu'au coude. Plus de seau à vider. Modèle : `cad/assemblage/ex9g.scad`, trajet de la balle : `outils/ramp9g.py`. C'est, avec la v0.9, la seule variante gardée (la variante filet v0.9f est abandonnée).

| Fonctionnement | Câblage |
|---|---|
| ![fonctionnement](docs/img/v09_fonctionnement.png) | ![câblage](docs/img/v09_cablage.png) |

| Tête | Roue | Étrier v0.9 |
|---|---|---|
| ![tête](docs/img/tete.jpg) | ![roue](docs/img/roue.jpg) | ![étrier](docs/img/v9-etrier.jpg) |

## Programme (firmware)

Le programme de l'ESP32-S3 est dans [`firmware/`](firmware/) (PlatformIO, Arduino) : DShot vers l'ESC, visée, alimentation en balles, exercices de `programmes/exercices.json` lancés par les pastilles NFC des faces déco, l'appli Bluetooth (`app/`) ou la console série. Compilé et publié par GitHub Actions à chaque push. Câblage, flashage et réglages du premier essai : [`firmware/README.md`](firmware/README.md).

## Contenu du dépôt

| Dossier | Contenu |
|---|---|
| `stl/tete/` | pièces de la tête (cadre, plaque avant, manchon avec le berceau du servo d'inclinaison, plaques moteur, cales, bague neutre) |
| `stl/roues/` | moyeux, bandes TPU, bagues de serrage, variante chambre à air, guide de coupe |
| `stl/v0.9/` | pièces de la v0.9 (pied-colonne, coude, étrier, roue à 4 bras, support de l'ESC, goulotte, équerre, tiroir batterie) |
| `cad/` | sources OpenSCAD paramétriques : `tete/` (tête et assemblages v0.4 à v0.9), `roues/`, `assemblage/` (exports par pièce) |
| `outils/` | scripts Python d'export et de **vérification** (voir plus bas) et le générateur de la page 3D |
| `site/` | la page 3D publiée sur GitHub Pages |
| `firmware/` | programme de l'ESP32-S3 (voir `firmware/README.md`) |
| `app/` | appli web (PWA, Web Bluetooth, vanilla JS) publiée sous `/app/` avec le firmware compilé |
| `notice/` | la notice de montage, identique à l'artefact claude.ai ; `outils/notice_statique.py` en fait la version GitHub Pages (`site/notice/`, STL servis depuis `stl/`, progression gardée dans le navigateur) |
| `docs/img/` | captures et rendus |

Les réglages d'impression sont dans les `LISEZMOI.txt` de chaque dossier `stl/`.

## Vérifications automatiques

À chaque push, le workflow **Vérification** (`.github/workflows/verification.yml`) lance toute la chaîne et affiche un tableau ✅/❌ dans l'onglet *Actions* (captures de la page 3D jointes). En local, une seule commande, depuis `outils/` :

```sh
python3 verifier.py      # tout ce qui suit + STL du dépôt = modèle + site/ = modèle + page 3D dans Chromium
```

Il faut OpenSCAD, Python 3 (trimesh, manifold3d, rtree, shapely), et Node + Playwright pour la page. Détail des étapes :

```sh
python3 export.py 9      # régénère l'assemblage v0.9 pièce par pièce dans outils/parts9/
python3 interf9.py       # chaque paire de pièces : aucune ne doit en pénétrer une autre
python3 sweep9.py        # balayage orientation ±20° × inclinaison −15..+20° : jeux minimum
python3 ballpath9.py     # trajet de la balle (Ø40) à travers coude et tête, à chaque position
python3 ctrl_montee.py                              # la roue à 4 bras monte les balles sans coincer (~35 s ; --temoin : l'ancienne roue est refusée)
python3 cables.py && ONLY=v9 python3 check_cables.py   # câbles et boucles de service
python3 ctrl_colliers.py                             # colliers et bouts des boucles sur toute la course
python3 sim.py           # masses, couples des servos, trajectoires
python3 build.py && python3 gen.py                    # reconstruit site/
python3 stl_check.py     # chaque STL de stl/ régénéré depuis le modèle : volumes identiques
python3 site_check.py    # site/ régénéré = site/ enregistré (pièces, volumes, chiffres)
node test_page.mjs       # la page 3D s'ouvre sans erreur, les 5 versions s'affichent
```

État au 7/12/2026 : aucun recouvrement, aucune collision en mouvement, la balle passe partout et les câbles sont libres.

## Historique des versions

v0.5 bol et colonne · v0.6 gravité · v0.7 récup (caisse et seau) · v0.8 roue à 4 bras et orientation par servo · **v0.9 cardan** et sa variante **gouttière** (v0.9g). Elles sont toutes visibles dans la vue 3D.

![v0.8](docs/img/v08.png)
