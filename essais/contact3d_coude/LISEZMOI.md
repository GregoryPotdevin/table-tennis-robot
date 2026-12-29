# Contact 3D v0.9 : la file de balles se bloquait (26/12, correction NON VALIDÉE au 27/12)

Le premier constat (« 15 blocages dans le coude ») était en partie faux. Les 15 cas rejoués donnent deux défauts, et le coude n'est la cause d'aucun :

- **Pied, 9 cas** : une balle prise en route par le bout d'un bras (y -16) monte et se coince sous le bord de l'entrée, de côté (x ±17).
  `ctrl_montee.py` calcule dans le plan x = 0 et ne peut pas le voir. Repris dans le pied, la goulotte et la planche (voir l'état ci-dessous).
- **Entrée du manchon, 6 cas, surtout à 20° d'inclinaison** : cône court et marche de 1,6 mm devant la bague neutre. Corrigé par l'entonnoir long du manchon.
  Deux coudes au canal resserré (Ø41,6 et 42,2) ne corrigent rien : 6 et 5 blocages sur 135, contre 5 avec le coude actuel.

Ce n'est pas un artefact du calcul : pièces du 26/12 bloquées avec un pas de temps divisé par 2 et une raideur ×3 ou ÷3.
Un tuyau idéal lisse Ø43 au-dessus du pied se bloque lui aussi à 0,6 (6 sur 16) : la limite est alors le poids et le frottement de la file.

Contrôle permanent : `outils/ctrl_file3d.py` (solveur `outils/file3d.py`). Ici : `d9f.py`, `lot2.py`, `rejeu.py`, `contact.py` = premier solveur, lent ;
`coeur.py`, `d10.py`, `lot.py`, `e7.py` (jeu de réserve), `art.py` (artefacts), `e9.py` (tuyau idéal) = brouillons du 27/12, chemins de travail non nettoyés.
Le frottement réel balle / PETG n'est toujours pas mesuré.

## État au 27/12 : ne pas fusionner, ne pas imprimer ces STL

La forme de cette branche (rampe Ø46 jusqu'à z 126) passe presque en 3D mais échoue au contrôle plan `ctrl_montee.py`, qui passait avec l'ancien pied :

- 3D, deux jeux de réserve de 405 essais (10 s, frottement 0,1 à 0,5) : 0 blocage sur 405, puis 1 sur 405 (graine 951, frottement 0,1 :
  deux reculs de suite sans tir, la file repart ensuite). Raideur ×3 : 0 sur 135, puis 1 sur 135 (frottement 0,5).
- `ctrl_montee.py` : cale dans 35 cas sur 150, balle non montée dans 16, couple > 0,3 N·m dans 2. La rampe profonde laisse la file zigzaguer
  entre elle et le fond du pied (y 22) ; l'effet dépend de la charge de tête supposée (12 cas en échec au lieu de 52 avec 0,3 N).

Rampes plus courtes, jugées par les deux contrôles (échecs plan / blocages 3D sur 135) : aucune ne passe les deux.

| Rampe | Plan : cale, couple | 3D |
|---|---|---|
| Ø46 h 104 | 0, 8 | 61 |
| Ø46 h 104 + fenêtre droite 32 × 98 | 2, 6 | 1 |
| Ø45 h 104 + fenêtre 34 × 98 | 1, 4 | 2 |
| Ø43,5 h 104 + fenêtre 32 × 98 | 4, 5 | 3 |
| Ø43 h 104 + fenêtre 32 × 98 | 0, 2 | 10 |

(Ce tableau date de l'ancienne charge supposée. Suite au 29/12 ci-dessous.) La question restait : la charge réelle de la file en haut de la colonne, supposée de 0,2 à 1,2 N par `ctrl_montee.py`.
Ces variantes avaient été exportées sans vérifier leur impression.

## État au 29/12 : la charge est mesurée, aucune forme ne passe les deux contrôles. Ne pas imprimer ces STL

**Charge mesurée** (`mesure_charge.py`, 3 × 405 essais 3D de 8 s, frottement 0,1 à 0,5, tête -15 à 20° et ±20°, tir compris ; moyennes sur 50 ms) :
0,05 N en marche, 0,45 N au plus ; au démarrage, une bosse de 0,16 s au plus et de 1,44 N au plus à travers le haut de la colonne droite.
Seuls 13 à 15 % des essais dépassent 0,2 N. L'ancienne hypothèse (0,2 à 1,2 N permanents) était fausse par sa durée, pas par son maximum.
`ctrl_montee.py` prend maintenant 0 à 0,6 N permanents + un frein de 0,2 s à chaque démarrage (0,5 à 1,6 N, 2,2 N un cas sur dix).
Le frein avait d'abord été mis à 4,5 N d'après un essai à 3,9 N ; ce pic est resté DANS le coude (1,22 N dans la colonne) : ramené à 2,2 N.
L'ancienne roue de main reste refusée (115 cales et 35 balles non montées sur 150).

**Causes, vues dans le déroulé** (`chronologie.py`) : avec 4 bras, le bras qui monte barre l'entrée jusque vers 45° et le suivant arrive déjà sous la balle :
elle est prise à y -8, puis poussée à y -14 contre le bord haut de l'entrée. Plus la rampe laisse de place à cette balle, plus la file zigzague au-dessus.

**Formes essayées** (échecs plan sur 150 : cale / non montée / couple ; blocages 3D sur 135, graine 1, essais de réglage de 8 s) :

| Forme | Plan | 3D |
|---|---|---|
| 27/12 (rampe Ø46 h 126) | 3 / 15 / 24 | 1 sur 810 (jeux du 27/12) |
| Ø43 h 104, fenêtre 32 × 98 | 0 / 0 / 2 | 10 |
| idem, élargie de côté (× 1,12, fenêtre 40) | 0 / 0 / 5 | 2, puis 6 (*) |
| idem sans fenêtre | 0 / 0 / 2 | 76 |
| idem élargie, fond en pente 17° | 0 / 0 / 3 | 9 |
| Ø46 h 104, fenêtre 32 × 98, fond en pente 17° | 1 / 0 / 8 | 1 |
| Ø46 h 126, fond en pente 17° | 0 / 5 / 22 | 1 |
| élargie, fond relevé à z 30 | 13 / 1 / 14 | 2 |
| Ø46 h 104, fenêtre, fond z 30 | 4 / 0 / 18 | 2 |
| Ø44 h 106 reculée (y -19), fenêtre 40 × 100 | 19 / 0 / 24 | 1 |
| 3 bras, rampe élargie | 26 / 3 / 19 | 1 |
| 3 bras, rampe élargie, fond z 30 | 13 / 2 / 18 | 1 |
| 3 bras, sans rampe (fond z 25, z 30, goulotte relevée) | 61 à 94 cales | 39 à 135 |

(*) Même rampe, deux exports : 2 blocages puis 6 après une retouche sans effet voulu sur la forme. À 135 essais, un écart de ce genre ne classe pas deux formes.
Essayés en plan seulement, sans gain : rampe Ø42,5, h 100 / 108 / 110, y -14, alésage Ø43 et 42,5, bras de 36,5 à 40,4 mm, crochet plus ou moins haut.
Le fond relevé à z 30 est la seule idée qui améliore nettement le débit (1 850 balles tirées au lieu de 1 590, 5 à 7 reculs au lieu de 18).

**Contrôle croisé** (`croise.py` : tirages du modèle plan rejoués dans le solveur 3D, forme du 27/12, 50 cas à frottement 0,5) :

| Charge ajoutée à la vraie file | Couple > 0,3 N·m à 0,5 | à 0,35 | à 0,1 et 0,2 |
|---|---|---|---|
| aucune | 0 / 50 | 0 / 50 | 0 / 50 |
| × 0,25 | 1 / 50 | 0 / 50 | 0 / 50 |
| × 0,5 | 13 / 50 | 0 / 50 | 0 / 50 |
| celle de `ctrl_montee.py` | 21 / 50 (24 si les balles sont tenues dans le plan) | 2 / 50 | 0 / 50 |

Donc le modèle plan ne se trompe PAS de géométrie : à charge égale, le 3D se coince autant. Mais sa charge s'ajoute à celle de tous les démarrages, alors que
les bosses mesurées sont rares : la forme du 27/12 tient la vraie file, avec peu de marge à frottement 0,5. Le contrôle reste inchangé et cette forme reste refusée.

**Ce qui limite** : le frottement 0,5. À décider avant de redessiner encore : mesurer le frottement réel balle / PETG imprimé (balle bloquée, posée sur une chute imprimée
qu'on incline : tangente de l'angle où elle glisse). En dessous de 0,35, les échecs de couple disparaissent presque ; les balles non montées à 0,1 et 0,2 restent.
Rien de ce tableau n'a été jugé sur des graines neuves, ni vérifié pour l'impression, puisqu'aucune forme n'est retenue.
