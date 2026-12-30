# Essai « pied du bas » : est-ce que ça coince ?

On tourne à la main le vrai bas de la colonne v0.9 avec des balles. Le calcul ne peut pas trancher seul : il dépend du frottement réel balle / PETG.

Le **pied**, la **goulotte** et la **roue** sont ceux du robot (mêmes modules, même sens d'impression, écart 0,000 mm). La roue a en plus un trou de goupille Ø2,8 dans le moyeu, loin des balles. **Forme pas encore validée** : c'est justement ce qu'on teste.

![Banc monté](img/pied_bas_1_vue_assemblee.png)

![Coupe avec balles](img/pied_bas_2_coupe_balles.png)

## Imprimer
Bambu P2S, buse 0,4, couche 0,20. Deux plateaux dans `stl/essais/pied_bas/` ; les STL sont déjà posés dans le bon sens. Poids estimés, supports non compris (le trancheur donnera le vrai chiffre).

| Plateau 1, **PETG** | g | Murs / remplissage | |
|---|---|---|---|
| pied_colonne | 132 | 4 / 30 % | sans support |
| goulotte | 37 | 3 / 20 % | **supports arborescents depuis le plateau, aucun dans le passage** ; bordure 5 mm |
| roue_4bras | 11 | 4 / 60 % | sans support |
| rallonge | 49 | 4 / 15 % | bordure 3 mm |
| arbre | 8 | 4 / 40 % | bordure 5 mm |
| godet | 5 | 2 murs | |

| Plateau 2, **PLA** (ou PETG) | g | Murs / remplissage |
|---|---|---|
| socle | 65 | 3 / 15 % |
| reserve | 55 | 3 / 15 % |
| tour | 30 | 3 / 15 %, bordure 3 mm |
| palier | 17 | 3 / 20 % |
| bras | 9 | 3 / 25 % |
| poignee (celle de l'essai « roue en vague ») | 4 | 3 / 15 % |

Total : environ 240 g de PETG et 180 g de PLA. Avant de lancer, vérifie dans Bambu Studio que les réglages ci-dessus ont bien été repris et que les supports n'entrent pas dans la goulotte.
Ne ponce pas l'intérieur du pied. Dans la goulotte, enlève seulement les bavures, comme pour la vraie.

## Visserie (rien de nouveau)
3 M3×14 fraisées (pied), 9 M3×10 cylindriques (palier 4, tour 3, réserve 2), 2 M3×12 cylindriques (manivelle), 2 M3×5 sans tête (goupilles ; une seule suffit pour commencer). Clés de 2, 2,5 et 1,5. Une balance de cuisine, des pièces de monnaie.

## Monter
![Vue éclatée](img/pied_bas_3_vue_eclatee.png)

1. Pied sur le socle : 3 M3×14 fraisées.
2. Goulotte posée contre le pied, sa béquille sur le bossage du socle.
3. Tour glissée par l'arrière sous le haut de la goulotte : 3 M3×10. Réserve dessus : 2 M3×10.
4. Arbre dans le palier **par l'intérieur**, jusqu'à l'épaulement. Bras sur le six-pans, 1 M3×12. Poignée, 1 M3×12.
5. Roue poussée dans la fente du pied, moyeu vers la manivelle, crochets vers le haut du côté de la goulotte.
6. Palier et arbre poussés sur le moyeu : 4 M3×10. Aligne les trous, visse les M3×5 à ras. Amorce d'abord les trous de l'arbre avec une M3×10.
7. Rallonge sur le pied, rainure sur la languette.
8. À vide, un tour complet : rien ne doit frotter.

## Protocole
**Sens** : aiguilles d'une montre, vu du côté de la manivelle. **Vitesse** : un demi-tour par seconde. Une main tient la colonne, l'autre tourne du bout des doigts. Doigts hors de la fente de la roue. Balles neuves et usagées.
La manivelle doit rester légère. **Bloqué** = il faudrait forcer (plus de 400 g environ au bout du bras) ou le banc se soulève. Ne force pas : arrête, photographie, note.

**Remplir** : 4 balles dans la réserve, tourne, recharge au fur et à mesure. **Vider** : ôte les balles de la réserve, sors celles du haut (pince-les par les fenêtres), puis soulève la rallonge.

| N° | À faire | Combien |
|---|---|---|
| 1 | Sans charge, colonne pleine, la balle sort en haut | 20 balles |
| 2 | Pareil, avec arrêt et départ franc en pleine montée, à des angles variés | 20 balles |
| 3 | Pareil, avec un recul d'un douzième de tour en pleine montée | 10 balles |
| 4 | Godet vide (environ 5 g) | 5 montées |
| 5 | Godet à 45 g (5 pièces de 2 €) | 5 montées |
| 6 | **Godet à 140 g** (16 pièces de 2 €) : l'essai qui compte | 10 montées |
| 7 | Godet à 140 g, arrêts et départs francs | 5 montées |

**Une montée avec godet** : colonne avec 2 ou 3 balles seulement, godet posé dessus, trois quarts de tour. Arrête quand le godet arrive en haut. Enlève-le, sors les 3 balles du haut, recommence. Pèse le godet rempli.

**À noter à chaque blocage** : n° d'essai, charge, position de la roue, et où est la balle :
A sous le trou du seau · B dans la goulotte · **C à l'entrée du pied, contre son bord haut** (regarde par-dessus la goulotte) · D dans la colonne ou la rallonge. Repart-elle après un petit recul ?

**Critères, fixés d'avance**
- **Réussi** : aucun blocage en C ou D sur les essais 1 à 7.
- **Échec** : 2 blocages ou plus en C ou D, ou un seul qu'un petit recul ne libère pas.
- **À refaire** : un seul blocage, libéré par un recul. Refais l'essai concerné deux fois ; un nouveau blocage = échec.
- Un blocage en A ou au bout de la réserve vient surtout du banc : note-le, il ne juge pas le pied.

## Ce que l'essai ne teste pas
La tête inclinée, le coude, le manchon et les roues de tir ; le moteur, son couple et ses reculs automatiques ; le seau et son plateau ; l'usure. Une réussite ici ne valide donc pas le robot entier. La vraie charge arrive par à-coups (1,44 N au plus, une fraction de seconde) : 140 g posés en permanence sont plus sévères.

## Ce que dit le calcul (jamais comparé au réel)
Même solveur 3D que le robot, 30 tr/min, frottement 0,1 à 0,5, Ø40 et 40,5, moteur plafonné à 0,4 N·m.

| Pièces | Essai | Bloqués |
|---|---|---|
| Actuelles | sans charge | 0 sur 90 (1 essai avec plus de 2 s sans sortie) |
| Actuelles | arrêts et départs ; petits reculs | 0 sur 45 ; 0 sur 45 |
| Actuelles | godet 5, 45, 140 g | 0 sur 45 chacun |
| Actuelles | 140 g, arrêts et départs | **2 sur 45**, à 0,5 |
| Pied et goulotte du 26/12 | sans charge, frottement 0,45 et 0,5 | **0 sur 40**, alors que le robot complet en bloque 12 sur 40 |
| Pied et goulotte du 26/12 | godet 140 g, mêmes frottements | 7 sur 40, au même endroit que dans le robot (actuelles, mêmes tirages : 0 sur 40) |
| Pied, goulotte et roue de `main` | sans charge | 45 sur 45 (robot complet : 41 sur 45) |

- **Sans charge, le banc ne voit pas le défaut du 26/12.** Seul le godet à 140 g le montre, et pas à chaque fois : une montée sur six. Dix montées le verraient environ 5 fois sur 6. Ne saute pas l'essai 6.
- Couple attendu : 0,03 à 0,06 N·m sans charge (environ 100 g au bout du bras), jusqu'à 0,33 N·m par moments à 140 g et frottement élevé.
- Le banc (420 g) se soulève vers 0,10 N·m si on ne tient pas la colonne : assez pour tourner sans charge, pas avec 140 g.

**Hauteur** : la rallonge monte à z 285. Il reste ainsi 4 balles au-dessus de la rampe (z 126), et celles qui dépassent z 182 pèsent environ 0,07 N, proche des 0,05 N mesurés en marche. Elle reprend l'emboîture et le passage Ø43 du coude.
**Planche** : non reproduite, une balle n'en approche jamais à moins de 4 mm.
**Moteur** : l'équerre et le JGA25 du robot se montent à la place du palier sans chevauchement (tenon à glisser sous le pied avant de le visser). Pas nécessaire ici.

## Refaire les contrôles
Le modèle `pied_bas.scad`, les scripts et la forme de pied testée sont sur la branche `coude-fix` : la v0.9 de `main` garde l'ancien pied tant que l'essai n'est pas concluant.
Dans `controle/` : `pied_bas_export.py A`, `pied_bas_formes.py A`, `pied_bas_jeux.py A`, `pied_bas_plateaux.py`, `pied_bas_sim.py A [anciennes pièces]` ; `A` = dossier de travail.
