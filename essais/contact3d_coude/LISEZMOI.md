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

Piste : Ø46 h 104 + fenêtre droite. À trancher d'abord : la charge réelle de la file en haut de la colonne, supposée de 0,2 à 1,2 N par `ctrl_montee.py`.
Ces variantes avaient été exportées sans vérifier leur impression.
