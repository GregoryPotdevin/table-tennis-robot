#include "sequenceur.h"

namespace robot {

void Sequenceur::demarrer(const Exercice* ex, uint32_t graine) {
  ex_ = ex;
  index_ = 0;
  compte_ = 0;
  dernier_ = 0;
  etat_ = graine ? graine : 0x9E3779B9u;
}

uint32_t Sequenceur::aleatoire(uint32_t n) {
  // xorshift32 : reproductible avec la même graine (tests)
  etat_ ^= etat_ << 13;
  etat_ ^= etat_ >> 17;
  etat_ ^= etat_ << 5;
  return n ? etat_ % n : 0;
}

Pas Sequenceur::suivant() {
  Pas p{};
  if (!ex_ || ex_->nbPas == 0) return p;
  p = ex_->pas[index_ % ex_->nbPas];
  dernier_ = (uint8_t)(index_ % ex_->nbPas);
  if (ex_->alea != ALEA_AUCUN) {
    uint32_t k = aleatoire(ex_->nbPas);
    const Pas& tire = ex_->pas[k];
    if (ex_->alea == ALEA_TOUT) dernier_ = (uint8_t)k;
    switch (ex_->alea) {
      case ALEA_POSITION:
        p.position = tire.position;
        p.panDeg = tire.panDeg;
        break;
      case ALEA_EFFET:
        p.effet = tire.effet;
        break;
      case ALEA_TOUT:
        p = tire;
        break;
      default:
        break;
    }
  }
  index_ = (index_ + 1) % ex_->nbPas;
  compte_++;
  return p;
}

uint32_t periodeMs(uint16_t cadence) {
  if (cadence == 0) cadence = 1;
  return 60000u / cadence;
}

float facteurNiveau(int niveau) {
  if (niveau <= 1) return 0.85f;
  if (niveau >= 3) return 1.15f;
  return 1.0f;
}

uint16_t cadenceEffective(uint16_t cadenceExercice, uint16_t cadenceForcee, float facteur, uint16_t cmin,
                          uint16_t cmax) {
  float c = cadenceForcee > 0 ? (float)cadenceForcee : (float)cadenceExercice * facteur;
  if (c < cmin) c = cmin;
  if (c > cmax) c = cmax;
  return (uint16_t)(c + 0.5f);
}

}  // namespace robot
