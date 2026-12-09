// Lanceur : enchaîne visée, vitesses des roues et alimentation au rythme de
// la cadence (pur, testé en natif ; le matériel est piloté par src/).
#pragma once
#include <stdint.h>

#include "alimentation.h"
#include "programme.h"
#include "sequenceur.h"
#include "visee.h"
#include "vitesses.h"

namespace robot {

struct DecalageEffetP { char nom[12]; float tilt; float vitesse; };

struct ParamsLanceur {
  ParamsVitesse vitesse;
  LimitesVisee visee;
  float panDecalage = 0.0f, tiltDecalage = 0.0f;   // correction de visée globale
  float servoMsParDeg = 3.0f;
  uint32_t servoMsMin = 60;
  uint32_t demarrageMs = 2500;
  float rampeMontee = 4.0f;       // m/s par s (montée des roues), pour l'attente au démarrage
  float rampeMinS = 2.0f;         // le démarrage dure au moins ça
  uint32_t avanceAlimMs = 250;   // avance initiale ; ensuite apprise (délai demande → tir mesuré)
  uint32_t delaiApresTirMs = 40;
  float msParMsVitesse = 60.0f;
  uint16_t cadenceMin = 5, cadenceMax = 90;
  uint32_t pauseMaxMs = 60000;   // pause plus longue → arrêt (les roues ne tournent pas indéfiniment)
  DecalageEffetP decalages[8] = {};
  uint8_t nbDecalages = 0;
};

enum class EtatLanceur : uint8_t { ARRET, DEMARRAGE, PREPARATION, ALIMENTATION, APRES_TIR, DEFAUT, PAUSE };

struct Consigne {
  float pan = 0.0f, tilt = 0.0f;
  float v[3] = {0, 0, 0};   // m/s (haut, bas gauche, bas droite) ; 0 = roues arrêtées (en rampe)
};

struct SortiesLanceur {
  Consigne consigne;
  bool moteurs = false;     // false : roues ramenées à 0 en rampe (jamais d'arrêt brutal)
  SortiesAlim alim;
};

class Lanceur {
 public:
  void configurer(const ParamsLanceur& p, const ParamsAlim& a);
  void charger(const Programme* prog) { prog_ = prog; }
  bool choisirExercice(int n, uint32_t graine);
  const Exercice* exercice() const { return ex_; }

  bool demarrer(uint32_t now, uint32_t graine);   // depuis l'arrêt, ou reprise après une pause
  void pause(uint32_t now);      // plus de balle, roues à vitesse ; arrêt auto après pauseMaxMs
  void arreter();
  void defautExterne();          // arrêt d'urgence, etc.
  void reinitialiser();          // efface un défaut
  SortiesLanceur maj(uint32_t now, const EntreesAlim& e);

  // Réglages de séance
  uint16_t cadenceForcee = 0;    // 0 = celle de l'exercice
  int niveau = 2;                // 1..3
  float latGlobal = 0.0f;        // ajouté au "lat" de chaque pas

  EtatLanceur etat() const { return etat_; }
  uint16_t cadence() const;
  uint32_t tirs() const { return tirs_; }
  uint32_t latenceAlim() const { return (uint32_t)latence_; }
  const Pas& pasCourant() const { return pas_; }
  uint8_t indexPas() const { return seq_.dernierIndex(); }   // pas courant dans la séquence
  bool enSeance() const { return etat_ != EtatLanceur::ARRET && etat_ != EtatLanceur::DEFAUT; }
  const Consigne& consigneCourante() const { return cons_; }
  Alimentation& alimentation() { return alim_; }
  const Alimentation& alimentation() const { return alim_; }
  Consigne calculer(const Pas& pas) const;   // public pour les tests et la console
  bool defaut() const { return etat_ == EtatLanceur::DEFAUT; }

 private:
  void preparer(const Pas& pas, uint32_t now, uint32_t attenteMin);
  float decalageTilt(uint8_t effet) const;
  float facteurVitesse(uint8_t effet) const;

  ParamsLanceur p_;
  const Programme* prog_ = nullptr;
  const Exercice* ex_ = nullptr;
  Sequenceur seq_;
  Alimentation alim_;
  EtatLanceur etat_ = EtatLanceur::ARRET;
  Pas pas_{};
  Consigne cons_;
  uint32_t tPret_ = 0, tProchain_ = 0, tTir_ = 0;
  uint32_t tirs_ = 0;
  uint32_t tPause_ = 0;
  uint32_t tDemande_ = 0;
  float latence_ = 250.0f;        // délai moyen demande d'alimentation → tir (ms)
  bool changerExercice_ = false;
};

const char* nomEtat(EtatLanceur e);

}  // namespace robot
