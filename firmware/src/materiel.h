// Couche matériel : roues (DShot + rampe), servos de visée, roue à 4 bras
// (DRV8871), plateau (servo treuil), capteurs, LED. Aucune décision ici :
// elle applique ce que calcule la logique pure (lib/robot_core).
#pragma once
#include <stdint.h>

#include "alimentation.h"
#include "dshot_rmt.h"
#include "reglages.h"
#include "visee.h"
#include "vitesses.h"

namespace hw {

class Roues {
 public:
  bool begin();
  void cibles(const float v[3]);    // m/s par roue (haut, bas gauche, bas droite)
  void arret();                     // cibles à 0, toujours en rampe
  void maj(float dtS);              // rampe + envoi des gaz
  void modele(const robot::ModeleMoteur& m) { modele_ = m; }
  void vitesseMax(float v) { vMax_ = v; }
  bool armees() const;              // fin de la période d'armement des ESC
  bool tournent() const;
  float vitesse(int roue) const { return cur_[roue]; }
  float gaz(int roue) const;
  DShotRMT& dshot() { return dshot_; }

 private:
  DShotRMT dshot_;
  robot::ModeleMoteur modele_;
  float cur_[3] = {0, 0, 0}, cible_[3] = {0, 0, 0};
  float vMax_ = 30.0f;
  uint32_t tDebut_ = 0;
  mutable bool armees_ = false;
};

class Visee {
 public:
  void begin(const robot::LimitesVisee& l, const robot::Reglages& r);
  void limites(const robot::LimitesVisee& l) { lim_ = l; }
  void cible(float pan, float tilt) { panC_ = pan; tiltC_ = tilt; }
  void maj(float dtS, const robot::Reglages& r);
  float pan() const { return pan_; }
  float tilt() const { return tilt_; }

 private:
  robot::LimitesVisee lim_;
  float pan_ = 0, tilt_ = 0, panC_ = 0, tiltC_ = 0;
};

class AlimMateriel {
 public:
  void begin();
  void roue4(robot::Roue4 r, float puissance, float tensionBus = 15.0f);
  void plateau(int8_t sens, const robot::Reglages& r);   // 0 = servo détaché (aucun fluage)
  robot::EntreesAlim lire();      // capteurs + fronts comptés par interruption
  bool balle() const;
  uint32_t fronts() const;
  int8_t goulotte() const;     // capteur « goulotte pleine » : -1 absent, 0 libre, 1 balle
  int8_t sortie() const;       // capteur de tir à la sortie : -1 absent, 0 libre, 1 balle
  int8_t niveauBas() const;    // seau presque vide : -1 absent
  int8_t sensPlateau() const { return sensPlateau_; }
  int8_t etatRoue4() const { return roue4_; }   // -1 arrière, 0 arrêt, 1 avant

 private:
  int8_t sensPlateau_ = 0;
  int8_t roue4_ = 0;
};

bool arretUrgence();     // entrée NF ouverte (si ARRET_URGENCE_ACTIF)
bool boutonAppuye();     // front d'appui du bouton (anti-rebond)
void led(uint8_t r, uint8_t g, uint8_t b);   // si LED_ACTIF

}  // namespace hw
