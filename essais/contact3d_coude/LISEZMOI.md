# Contact 3D v0.9 : blocage dans le coude (26/12)

BRANCHE À NE PAS FUSIONNER en l'état. La roue à crochets et le pied en rampe passent `ctrl_montee`
(150/150), mais ce contrôle s'arrête avant le coude. La simulation 3D complète trouve un défaut plus haut.

- Où : file de balles coincée par frottement entre le coude et l'entrée du manchon (y 50 à 60, z 224).
  Ce sont des pièces déjà existantes, pas la roue ni le pied.
- Frottement 0,1 et 0,2 : 0 blocage sur 42 essais (inclinaison -15 à 20°).
- Frottement 0,35 à 0,5, tête de 0 à 20°, moteur limité à 0,4 N·m : 15 essais bloqués sur 30
  (0 sur 6 à plat, 15 sur 24 à partir de 5°). Un cas rejoué à plat (frottement 0,45) s'est aussi bloqué.
- Les 15 cas bloqués, rejoués avec 1,5 N·m : 6 encore bloqués.
- Recul 0,6 s au lieu de 0,3 s : autant de blocages. RECUL_MS reste à 300.
- Le frottement réel balle / PETG n'est pas mesuré : c'est lui qui décide.

Scripts : `d9f.py` (solveur ; attend les STL assemblés dans `stl9/`), `lot2.py`, `rejeu.py`, `contact.py`.
