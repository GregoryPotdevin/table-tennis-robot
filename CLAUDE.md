# Robot de tennis de table : consignes pour Claude

- Réponds en **français**, de façon compacte : l'utilisateur lit souvent sur mobile.
- Il a une imprimante Bambu P2S (PETG, ASA, TPU 95A), un ESP32-S3, 3 moteurs A2212 1000 KV avec adaptateur à pince M5 (face crantée à 12,5 mm du moteur) et des servos 20 kg (ZHITING). Il a aussi un servo treuil 35 kg, un TCRT5000, une alimentation S-120-12, une caisse (intérieur 305 × 240 × 90) et un seau (Ø200 intérieur, 17 cm de haut).
- Contraintes du projet : niveau de jeu d'environ 1050 points, **effet latéral obligatoire**, budget d'environ 250 à 300 €.

## Règle n°1 : rien ne sort sans vérification
Après TOUTE modification d'un `.scad` :
1. `cd outils && python3 export.py 9` (et les autres versions si elles sont touchées) ;
2. `python3 interf9.py` doit n'afficher **aucune ligne**. Un axe, une vis ou une pièce qui passe dans du plein est un défaut, pas un « contact attendu » ;
3. `python3 sweep9.py` : aucune collision, et le jeu minimum signalé doit rester supérieur ou égal à 1,5 mm ;
4. `python3 ballpath9.py` : la balle passe à toutes les positions ;
   `python3 ctrl_montee.py` : la roue à 4 bras monte vraiment les balles sans coincer (simulation de contact). La v0.9 doit passer, et `--temoin` doit refuser l'ancienne roue à bras droits. **v0.9g et v0.10 (g, b) ont encore cette ancienne roue : échec connu, ne pas imprimer leur roue ni leur pied, ne jamais relever la limite de couple (0,30 N·m) pour faire passer le contrôle** ;
   `python3 ctrl_file3d.py` (v0.9, ~1 min 15) : la file entière en 3D, du trou du seau aux roues de tir, tête inclinée. Il voit ce que `ctrl_montee` ne voit pas (balle coincée de côté, entrée du manchon) et doit refuser les pièces du 26/12 (témoin intégré). Zéro blocage exigé jusqu'à un frottement de 0,5 ; un essai de 90 cas qui passe ne suffit pas, `ctrl_montee` doit passer aussi ; ne jamais relever le couple (0,4 N·m) ni baisser le frottement pour passer. Un tuyau idéal se bloque lui aussi vers 0,6. Après une retouche, lance aussi `--long graine,135,10` avec une graine jamais utilisée : les blocages rares ne se voient qu'au-delà de 400 essais ;
5. `python3 cables.py && ONLY=v9 python3 check_cables.py && python3 ctrl_colliers.py` ;
6. régénère les STL **depuis le même modèle** (`cad/assemblage/v09_impression.scad`, ou `rotate([-90,0,0]) manchon_v4()` pour le manchon) et compare les volumes avec ceux de `stl/`. Un écart signifie un fichier périmé ;
7. `python3 build.py && python3 gen.py` pour la vue 3D (`site/`).

Raccourci : `python3 verifier.py` enchaîne tout (étapes 1 à 7, plus `stl_check.py`, `site_check.py` et le test de la page) et donne un verdict par contrôle ; le même script tourne sur GitHub à chaque push (workflow *Vérification*).

Toute nouvelle vis ou tout nouvel axe se modélise comme une pièce factice dans `cad/assemblage/ex9.scad` : c'est ce qui permet au contrôle d'interférences de détecter un trou manquant.

## Pièges OpenSCAD connus
- Une variable redéfinie dans un fichier inclus est évaluée à la position de sa **première** affectation. Les valeurs dérivées sont donc écrites en dur, voir `systeme_v7.scad`.
- La chaîne d'inclusion est v4 → v5 → v6/v7 → v8 → v9 : modifier `systeme_v4.scad` change toutes les versions.

## Repères v0.9
- Roue d'alimentation : `roue9` (bras à crochets) va avec `pied9(crochet = true)`, `goulotte9(bouche = true)` et `dessus9(bouche = true)`, en v0.9 seulement ; `roue8` et `pied9()` = ancienne géométrie, gardée pour v0.9g et v0.10.
- Axe de la tête à z = 232 (`col_top` = 162). Axe d'orientation vertical en x = 0, y = 40. Pivot d'inclinaison en (y = 62, z = 232).
- Orientation ±20°, inclinaison de −15° à +20°.
