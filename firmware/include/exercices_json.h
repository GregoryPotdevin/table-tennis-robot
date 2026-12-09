// GÉNÉRÉ par scripts/gen_exercices.py depuis programmes/exercices.json : ne pas modifier.
#pragma once
static const char EXERCICES_JSON[] = R"exo({
  "_lisezmoi": "Programmes d'entraînement du robot, un par face déco. La puce NFC (NTAG215) de la déco contient un texte NDEF « PP:EXnn » ; le robot lit ce code et lance l'exercice nn. Les décos 1 à 12 (fantaisie) peuvent recevoir n'importe quel code. Tout est vu par un joueur DROITIER : pour un gaucher, l'appli inverse les côtés (CD <-> RV).",
  "positions": {
    "_note": "Angle d'orientation de la tête, en degrés, vu du joueur ; + = côté coup droit (CD) d'un droitier. À ajuster sur la vraie table.",
    "RVL": -16, "RV": -10, "C": 0, "CD": 10, "CDL": 16
  },
  "profondeurs": { "_note": "Où la balle rebondit chez le joueur.", "court": "près du filet", "mi": "milieu", "long": "près de la ligne de fond" },
  "effets": {
    "_note": "Vitesses relatives des 3 roues (haut, bas gauche, bas droite) ; à étalonner.",
    "lift":  [1.35, 0.80, 0.80],
    "coupe": [0.60, 1.15, 1.15],
    "plat":  [1.00, 1.00, 1.00],
    "haute": [0.70, 0.85, 0.85]
  },
  "exercices": [
    { "n": 1,  "code": "PP:EX01", "nom": "TOUT DROIT",   "niveau": 1, "cadence": 40, "but": "Régularité en coup droit : même balle, même endroit.",
      "sequence": [ { "pos": "CD", "effet": "lift", "prof": "long" } ] },
    { "n": 2,  "code": "PP:EX02", "nom": "REVERS ZEN",   "niveau": 1, "cadence": 40, "but": "Régularité en revers.",
      "sequence": [ { "pos": "RV", "effet": "lift", "prof": "long" } ] },
    { "n": 3,  "code": "PP:EX03", "nom": "ÇA COUPE !",   "niveau": 1, "cadence": 30, "but": "Balles coupées en coup droit : les remonter en topspin (ouverture).",
      "sequence": [ { "pos": "CD", "effet": "coupe", "prof": "long" } ] },
    { "n": 4,  "code": "PP:EX04", "nom": "POUSSETTE",    "niveau": 1, "cadence": 30, "but": "Coupé court/mi-long en revers : poussette, garder la balle basse.",
      "sequence": [ { "pos": "RV", "effet": "coupe", "prof": "mi" } ] },
    { "n": 5,  "code": "PP:EX05", "nom": "TIC-TAC",      "niveau": 2, "cadence": 40, "but": "Coup droit, revers, en alternance : déplacement et changement de prise.",
      "sequence": [ { "pos": "CD", "effet": "lift", "prof": "long" }, { "pos": "RV", "effet": "lift", "prof": "long" } ] },
    { "n": 6,  "code": "PP:EX06", "nom": "ESSUIE-GLACE", "niveau": 2, "cadence": 40, "but": "Coup droit, centre, revers, centre : le jeu de jambes en continu.",
      "sequence": [ { "pos": "CD", "effet": "lift", "prof": "long" }, { "pos": "C", "effet": "lift", "prof": "mi" }, { "pos": "RV", "effet": "lift", "prof": "long" }, { "pos": "C", "effet": "lift", "prof": "mi" } ] },
    { "n": 7,  "code": "PP:EX07", "nom": "DEUX-UN",      "niveau": 2, "cadence": 40, "but": "2 revers, 1 coup droit.",
      "sequence": [ { "pos": "RV", "effet": "lift", "prof": "long" }, { "pos": "RV", "effet": "lift", "prof": "mi" }, { "pos": "CD", "effet": "lift", "prof": "long" } ] },
    { "n": 8,  "code": "PP:EX08", "nom": "FALKENBERG",   "niveau": 3, "cadence": 45, "but": "Revers, coup droit en pivot depuis le revers, coup droit plein : l'exercice classique des clubs.",
      "sequence": [ { "pos": "RV", "effet": "lift", "prof": "long" }, { "pos": "RV", "effet": "lift", "prof": "mi", "coup": "CD pivot" }, { "pos": "CDL", "effet": "lift", "prof": "long" } ] },
    { "n": 9,  "code": "PP:EX09", "nom": "OUVERTURE",    "niveau": 2, "cadence": 30, "but": "1 balle coupée à ouvrir en topspin, puis 2 balles liftées à enchaîner.",
      "sequence": [ { "pos": "CD", "effet": "coupe", "prof": "long" }, { "pos": "RV", "effet": "lift", "prof": "long" }, { "pos": "C", "effet": "lift", "prof": "court" } ] },
    { "n": 10, "code": "PP:EX10", "nom": "SURPRISE",     "niveau": 3, "cadence": 40, "but": "Coup droit ou revers au hasard : lire la balle et se placer.",
      "aleatoire": "position",
      "sequence": [ { "pos": "CD", "effet": "lift", "prof": "long" }, { "pos": "RV", "effet": "lift", "prof": "long" } ] },
    { "n": 11, "code": "PP:EX11", "nom": "DEVINE !",     "niveau": 3, "cadence": 30, "but": "Toujours en coup droit, mais liftée ou coupée au hasard : lire l'effet.",
      "aleatoire": "effet",
      "sequence": [ { "pos": "CD", "effet": "lift", "prof": "long" }, { "pos": "CD", "effet": "coupe", "prof": "long" } ] },
    { "n": 12, "code": "PP:EX12", "nom": "SMASH",        "niveau": 2, "cadence": 20, "but": "Balles hautes (chandelles) à smasher.",
      "sequence": [ { "pos": "C", "effet": "haute", "prof": "mi" } ] }
  ]
}
)exo";
