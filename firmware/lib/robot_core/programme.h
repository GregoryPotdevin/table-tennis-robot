// Programmes d'entraînement : lecture de programmes/exercices.json (embarqué).
#pragma once
#include <stddef.h>
#include <stdint.h>

namespace robot {

constexpr int MAX_POSITIONS = 12;
constexpr int MAX_EFFETS = 10;
constexpr int MAX_EXERCICES = 40;
constexpr int MAX_PAS = 12;

enum Profondeur : uint8_t { PROF_COURT = 0, PROF_MI = 1, PROF_LONG = 2, NB_PROF = 3 };
enum Aleatoire : uint8_t { ALEA_AUCUN = 0, ALEA_POSITION, ALEA_EFFET, ALEA_TOUT };

struct Position { char nom[8]; float deg; };
struct Effet { char nom[12]; float r[3]; };   // haut, bas gauche, bas droite

struct Pas {
  float panDeg;       // orientation (°), + = côté coup droit
  int8_t position;    // indice dans Programme::positions, -1 si angle donné en nombre
  uint8_t effet;      // indice dans Programme::effets
  uint8_t prof;       // Profondeur
  float lat;          // effet latéral -1..+1 (champ optionnel "lat")
};

struct Exercice {
  uint8_t n;
  char code[12];
  char nom[28];
  uint8_t niveau;
  uint16_t cadence;   // balles par minute
  Aleatoire alea;
  uint8_t nbPas;
  Pas pas[MAX_PAS];
};

struct Programme {
  Position positions[MAX_POSITIONS];
  uint8_t nbPositions = 0;
  Effet effets[MAX_EFFETS];
  uint8_t nbEffets = 0;
  Exercice exercices[MAX_EXERCICES];
  uint8_t nbExercices = 0;

  int chercherPosition(const char* nom) const;
  int chercherEffet(const char* nom) const;
  const Exercice* parNumero(int n) const;
  const Exercice* parCode(const char* code) const;
};

// Lit le JSON. Renvoie false et un message dans err en cas d'erreur
// (position ou effet inconnu, cadence absente…) : le fichier est refusé en entier.
bool chargerProgramme(const char* json, size_t longueur, Programme& p, char* err, size_t errLen);

int profondeurDepuisNom(const char* nom);   // "court" / "mi" / "long", -1 sinon
const char* nomProfondeur(uint8_t prof);

}  // namespace robot
