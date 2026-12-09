// Télémétrie pour l'appli (Bluetooth LE) : état en JSON compact, réglages et
// document d'informations en JSON, découpage en morceaux (MTU) sans couper
// un caractère UTF-8. Pur (testé en natif).
#pragma once
#include <stddef.h>
#include <stdint.h>

#include <string>

#include "reglages.h"

namespace robot {

// Photo de l'état du robot, remplie par src/main.cpp.
struct Instantane {
  const char* etat = "arret";   // nomEtat()
  bool urgence = false;
  int ex = 0;                   // numéro d'exercice (0 = aucun)
  const char* nomEx = "";
  int indexPas = -1;            // pas courant dans la séquence (-1 = aucun)
  int nbPas = 0;
  const char* pos = "";         // nom de la position ("" si angle numérique)
  const char* effet = "";
  const char* prof = "";
  uint32_t tirs = 0;            // balles tirées pendant la séance
  uint32_t sorties = 0;         // passages comptés par le capteur de sortie
  uint16_t cadence = 0;         // balles/min effective
  int niveau = 2;
  float lat = 0, vitesse = 1;   // réglages de séance
  const char* defaut = "aucun"; // défaut de l'alimentation (bourrage…)
  uint8_t tentatives = 0;
  float pan = 0, tilt = 0;      // visée actuelle (°)
  float v[3] = {0, 0, 0};       // vitesses des roues (m/s)
  bool armees = false;          // ESC armés
  int8_t balle = -1;            // capteur du manchon (« balle prête ») ; -1 absent
  int8_t goulotte = -1;         // capteur « goulotte pleine »
  int8_t sortie = -1;           // capteur de tir à la sortie
  int8_t niveauBas = -1;        // seau presque vide
  uint32_t fronts = 0;
  int8_t plateau = 0;           // sens du plateau en ce moment
  int8_t roue4 = 0;             // roue à 4 bras : -1 arrière, 0 arrêt, 1 avant
  float tension = -1;           // V ; < 0 = inconnue (null)
  bool nfc = false;
  bool manuel = false;          // test manuel en cours (roues, roue à 4 bras)
  uint32_t ms = 0;              // millis()
};

// JSON sur une ligne, terminé par '\n'. Renvoie la longueur, 0 si buf trop petit.
size_t formaterEtat(const Instantane& e, char* buf, size_t n);

// Ajoute s à out en échappant les caractères spéciaux JSON.
void echapperJson(const char* s, std::string& out);

// Plus long préfixe de s (longueur len) de taille ≤ max qui ne coupe pas un
// caractère UTF-8 (au moins 1 octet si max ≥ 1 et len ≥ 1).
size_t coupeUtf8(const char* s, size_t len, size_t max);

// Découpage en morceaux de ≤ taille octets (frontières UTF-8 respectées).
int nbMorceaux(const char* doc, size_t len, size_t taille);
// Morceau k : "k/N|" suivi des données. Chaîne vide si k hors limites.
std::string morceau(const char* doc, size_t len, size_t taille, int k);

// [{"n":"pan_centre","v":1500,"min":1000,"max":2000,"a":"…"}, …]
std::string reglagesJson(const Reglages& r);

struct InfoRobot {
  const char* nom = "PingPongBot";
  const char* version = "";
  const char* build = "";
  bool goulotte = false, tir = false, niveau = false, nfc = false, wifi = false;
  float panMin = -20, panMax = 20, tiltMin = -15, tiltMax = 20;   // butées mécaniques
};
// Document lu par l'appli : version, options, butées, réglages, programme (exercices.json brut).
std::string infoJson(const InfoRobot& i, const Reglages& r, const char* programmeJson);

}  // namespace robot
