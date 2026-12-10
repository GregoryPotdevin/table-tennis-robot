// Réglages modifiables à chaud (console `regle nom valeur`) et gardés en NVS.
// Valeurs par défaut : include/config.h.
#pragma once
#include <stddef.h>
#include <stdint.h>

#include "alimentation.h"
#include "lanceur.h"
#include "vitesses.h"

namespace robot {

constexpr uint32_t REGLAGES_VERSION = 5;

struct Reglages {
  uint32_t version = REGLAGES_VERSION;
  // visée
  float panCentreUs, panUsParDeg, tiltCentreUs, tiltUsParDeg;
  float panDecalage, tiltDecalage;
  float panMin, panMax, tiltMin, tiltMax;   // butées (dans les butées mécaniques de config.h)
  // roues
  float tension, rendement, vitesseFacteur, gainLateral, vitesseMax;
  float vitesseCourt, vitesseMi, vitesseLong;
  float tiltCourt, tiltMi, tiltLong;
  float sensM[3];            // 1 ou -1 : rappel du sens choisi (le sens réel se règle dans l'ESC)
  // alimentation
  float modeCapteur;         // 0 avant les roues, 1 sortie
  float delaiTirMax, recul, tentatives, antiRebond, postTir;
  float roue4Puissance;
  float plateauNeutreUs, plateauDeltaUs, plateauPas, plateauAttente, plateauIntervalle, plateauInversion, plateauTousLesN;
  float goulotteLibre, plateauMax, plateauReculDeg, plateauDegParS;   // capteur de goulotte (option)
  float sortieDelaiMax, sortieBloquee;                                // capteur de tir (option)
  // séance
  float cadence, niveau, lat;
  float demarrage, avanceAlim, pauseMax;
  // Bluetooth
  float bleArret;            // 1 : connexion perdue en séance → arrêt
};

void reglagesParDefaut(Reglages& r);

struct EntreeReglage {
  const char* nom;
  size_t decalage;   // offsetof dans Reglages
  float min, max;
  const char* aide;
};

const EntreeReglage* tableReglages(size_t& n);
const EntreeReglage* chercherReglage(const char* nom);
// Modifie un réglage ; false si nom inconnu ou valeur hors bornes.
bool ecrireReglage(Reglages& r, const char* nom, float valeur);
bool lireReglage(const Reglages& r, const char* nom, float& valeur);
// Vérifie toutes les bornes (après lecture en NVS) ; corrige vers le défaut.
bool validerReglages(Reglages& r);

// Construit les paramètres des machines pures.
void construireParams(const Reglages& r, ParamsLanceur& pl, ParamsAlim& pa, ModeleMoteur& mm);

}  // namespace robot
