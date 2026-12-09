// État global de l'application (partagé entre main, console et page web).
#pragma once
#include <Print.h>

#include <string>

#include "alimentation.h"
#include "lanceur.h"
#include "materiel.h"
#include "nfc.h"
#include "programme.h"
#include "reglages.h"
#include "telemetrie.h"

namespace app {

struct Etat {
  robot::Lanceur lanceur;
  robot::Reglages reg;
  robot::ModeleMoteur modele;
  hw::Roues roues;
  hw::Visee visee;
  hw::AlimMateriel alim;
  hw::LecteurNfc nfc;
  bool programmeOk = false;
  bool urgence = false;
  // commandes manuelles (robot à l'arrêt seulement)
  bool rouesManuel = false;
  uint32_t tRouesManuel = 0;
  float vManuel[3] = {0, 0, 0};
  bool viseeManuelle = false;
  float panManuel = 0, tiltManuel = 0;
  robot::Roue4 roue4Manuel = robot::Roue4::ARRET;
  uint32_t finRoue4Manuel = 0;
  bool suivreCapteur = false;   // affiche les changements du TCRT5000
};

extern Etat g;
extern robot::Programme programme;

void appliquerReglages();      // reg → paramètres des machines
void chargerReglages();        // NVS → reg
bool sauverReglages();         // reg → NVS
bool demarrer(Print& out);     // départ, ou reprise après une pause
void pause(Print& out);
void arreter(Print& out);
bool choisirExercice(int n, Print& out);
void executer(const char* ligne, Print& out);   // une commande console
void etat(Print& out);
Print& journal();              // console série + journal de l'appli Bluetooth
bool enMouvement();            // séance (ou pause), test manuel des roues ou de la roue à 4 bras
void instantane(robot::Instantane& e);   // état pour l'appli
std::string documentInfos();   // version, options, réglages, exercices (JSON)

}  // namespace app
