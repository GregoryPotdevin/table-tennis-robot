// Séquenceur : donne le pas suivant d'un exercice (ordre ou hasard).
#pragma once
#include <stdint.h>

#include "programme.h"

namespace robot {

class Sequenceur {
 public:
  void demarrer(const Exercice* ex, uint32_t graine);
  const Exercice* exercice() const { return ex_; }
  // Pas à jouer. "aleatoire": "position" → la position d'un pas tiré au sort
  // (le reste suit la séquence) ; "effet" → l'effet d'un pas tiré au sort ;
  // "tout" → un pas entier tiré au sort.
  Pas suivant();
  uint32_t numero() const { return compte_; }   // nombre de pas déjà donnés
  uint8_t dernierIndex() const { return dernier_; }   // indice dans la séquence du dernier pas donné

 private:
  uint32_t aleatoire(uint32_t n);
  const Exercice* ex_ = nullptr;
  uint32_t index_ = 0, compte_ = 0, etat_ = 1;
  uint8_t dernier_ = 0;
};

// Période entre deux balles (ms) pour une cadence en balles/min.
uint32_t periodeMs(uint16_t cadence);

// Cadence effective : cadence forcée (si > 0) sinon celle de l'exercice,
// multipliée par le facteur de niveau, bornée à [cmin, cmax].
uint16_t cadenceEffective(uint16_t cadenceExercice, uint16_t cadenceForcee, float facteurNiveau,
                          uint16_t cmin, uint16_t cmax);

// Facteur de niveau du joueur : 1 = 0,85 ; 2 = 1,0 ; 3 = 1,15 (cadence et vitesse).
float facteurNiveau(int niveau);

}  // namespace robot
