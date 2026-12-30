# Essai « roue en vague »

(Autre banc de ce dossier : le bas du pied v0.9 à la manivelle, voir [PIED_BAS.md](PIED_BAS.md).)

Banc d'essai : une roue à plat, à 3 creux, pousse des balles de ping-pong Ø40 dans un tube horizontal, puis dans un coude et une colonne d'environ 10 balles. Il doit dire si cette alimentation marche, avant de toucher à la v0.10 ou à la v0.10g. Tourne à la manivelle ; le servo STS3215 peut venir après.

Vue 3D, montage pas à pas : https://claude.ai/artifact/Y7pNfZPEkmS1Ss8e494TWy

## Imprimer
Bambu P2S, buse 0,4, couche 0,2, sans support. Les `plateau-*.3mf` de `stl/essais/` portent déjà les réglages ; les STL sont posés à plat.

| Pièce | Nb | Matière | g par pièce | Murs / remplissage |
|---|---|---|---|---|
| corps | 1 | PLA | 104 | 3 / 12 % |
| toit | 1 | PLA | 61 | 3 / 12 % |
| tube | 2 | PLA | 34 | 4 / 15 % |
| sortie | 1 | PLA | 16 | 4 / 15 % |
| paroi_fermee | 1 | PLA | 15 | 3 / 12 % |
| couvercle | 1 | PLA | 14 | 3 / 15 % |
| puits | 1 | PLA | 12 | 3 / 15 % |
| pied | 4 | PLA | 7 | 3 / 15 % |
| bras_manivelle | 1 | PLA | 8 | 3 / 25 % |
| poignee | 1 | PLA | 4 | 3 / 15 % |
| arbre_manivelle | 1 | PETG ou PLA | 22 | 4 / 40 % |
| moyeu | 1 | PETG ou PLA | 12 | 4 / 40 % |
| palier | 1 | PETG ou PLA | 9 | 4 / 30 % |
| roue_tpu | 1 | TPU 95A | 44 | 4 / 100 % |
| languette_souple | 1 | TPU 95A | 4 | 4 / 100 % |
| **Essais suivants** | | | | |
| paroi_gouttiere | 1 | PLA | 31 | 3 / 10 % |
| languette_ferme | 1 | TPU 95A | 4 | 4 / 100 % |
| berceau_servo (servo) | 1 | PETG ou PLA | 20 | 3 / 20 % |
| chapeau (servo) | 1 | PETG ou PLA | 7 | 4 / 40 % |

## Visserie
- Manivelle : 12 M3×12 cylindriques (toit 7, pieds 4, poignée 1), 5 M3×10 cylindriques (couvercle 3, languette 2), 4 M3×10 fraisées (palier).
- Servo en plus : STS3215 et sa vis, disque alu Ø24, 4 M3×6, 1 M3×12.
- 2 serre-joints, ou 8 vis à bois Ø3,5.

## Protocole
Remplir la colonne d'abord. Balles neuves et usagées mélangées. À la main, viser 40 tr/min : 2 tours en 3 s. Ne jamais mettre les doigts dans la poche, le tube ou la bouche latérale quand la roue tourne. Charger les balles manivelle arrêtée : son bras passe à 47 mm au-dessus du puits.

La languette entre inclinée, pointe d'abord : l'essayer à vide avant de fermer le toit.

| N° | Montage | À faire | À noter |
|---|---|---|---|
| 1 | paroi fermée, languette souple | 200 balles par le dessus | balles par tour (3 attendues), blocages, où |
| 2 | sans languette | 200 balles | pareil, et si la pile redescend à l'arrêt |
| 3 | paroi_gouttiere, languette souple | 200 balles par la gouttière | balles bloquées ou rejetées |
| 4 | paroi fermée, avec puis sans languette | roue arrêtée, bec retiré, poser 100 g, 300 g puis 1 kg sur la balle du haut (1, 3, 10 N) | la pile recule de combien ? la roue repart-elle ? |

Languette ferme seulement si la souple laisse la pile reculer. Réussi si l'essai 1 passe 200 balles sans blocage qui oblige à démonter.

## Ce que dit le calcul (estimation, jamais comparée au réel)
Solveur de contact sur les STL exacts, 3 positions de départ, balles Ø40 et 40,5, 2 balles/s demandées.
- Par le dessus, frottement 0,1 à 0,42 : 1,5 à 2 balles/s ; à 0,35, la roue cale par moments puis repart (2 essais sur 9).
- Frottement 0,5 : bloque, la balle se coince à l'entrée du tube.
- Bras de roue plus raides que prévu (5 N/mm) à 0,35 : 1,0 à 1,7 balle/s, avec des calages dans les 3 essais.
- Sans languette : à peu près autant. Elle n'est peut-être pas utile.
- Résistance en tête de 1, 3 et 10 N : passe, mais 10 N demande environ 1 N·m.
- Bouche de gouttière : 0,7 balle/s au mieux à 0,1, presque rien au-delà. Elle devrait mal marcher ; l'essai 3 tranche.
- À 1 ou 1,5 balle/s demandée, le débit est irrégulier.
- Passage libre d'au moins Ø41 ; roue à 3,9 mm ou plus du corps sur 360°.

Non prouvés : frottement réel, raideur du TPU, joint entre les deux tubes, bec de sortie.

## Refaire les contrôles
`controle/` : `exporter.py` (pièces assemblées), `chevauchements.py`, `mk.py` (grilles), `verif.py` (passages et jeux), `t.py A|B|C` (contact), `imprimables.py` (STL à plat vers `stl/essais/`). Lancer dans cet ordre, depuis ce dossier.
