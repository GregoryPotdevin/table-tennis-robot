#include "lanceur.h"

#include <math.h>
#include <string.h>

namespace robot {

namespace {
inline bool atteint(uint32_t now, uint32_t t) { return (int32_t)(now - t) >= 0; }
}  // namespace

const char* nomEtat(EtatLanceur e) {
  switch (e) {
    case EtatLanceur::ARRET: return "arret";
    case EtatLanceur::DEMARRAGE: return "demarrage";
    case EtatLanceur::PREPARATION: return "preparation";
    case EtatLanceur::ALIMENTATION: return "alimentation";
    case EtatLanceur::APRES_TIR: return "tir";
    case EtatLanceur::DEFAUT: return "DEFAUT";
    case EtatLanceur::PAUSE: return "pause";
  }
  return "?";
}

void Lanceur::configurer(const ParamsLanceur& p, const ParamsAlim& a) {
  p_ = p;
  alim_.configurer(a);
}

bool Lanceur::choisirExercice(int n, uint32_t graine) {
  if (!prog_) return false;
  const Exercice* ex = prog_->parNumero(n);
  if (!ex) return false;
  ex_ = ex;
  seq_.demarrer(ex, graine);
  // En séance : le prochain pas vient du nouvel exercice.
  if (etat_ == EtatLanceur::DEMARRAGE || etat_ == EtatLanceur::PREPARATION || etat_ == EtatLanceur::PAUSE)
    changerExercice_ = true;
  return true;
}

uint16_t Lanceur::cadence() const {
  uint16_t c = ex_ ? ex_->cadence : 0;
  return cadenceEffective(c, cadenceForcee, facteurNiveau(niveau), p_.cadenceMin, p_.cadenceMax);
}

float Lanceur::decalageTilt(uint8_t effet) const {
  if (!prog_ || effet >= prog_->nbEffets) return 0.0f;
  for (int i = 0; i < p_.nbDecalages; i++)
    if (!strcmp(p_.decalages[i].nom, prog_->effets[effet].nom)) return p_.decalages[i].tilt;
  return 0.0f;
}

float Lanceur::facteurVitesse(uint8_t effet) const {
  if (!prog_ || effet >= prog_->nbEffets) return 1.0f;
  for (int i = 0; i < p_.nbDecalages; i++)
    if (!strcmp(p_.decalages[i].nom, prog_->effets[effet].nom)) return p_.decalages[i].vitesse;
  return 1.0f;
}

Consigne Lanceur::calculer(const Pas& pas) const {
  Consigne c;
  uint8_t prof = pas.prof < NB_PROF ? pas.prof : (uint8_t)PROF_LONG;
  c.pan = pas.panDeg + p_.panDecalage;
  c.tilt = p_.vitesse.tiltProf[prof] + decalageTilt(pas.effet) + p_.tiltDecalage;
  contraindreVisee(c.pan, c.tilt, p_.visee);
  if (!prog_ || pas.effet >= prog_->nbEffets) return c;   // vitesses à 0
  float fn = 1.0f + (facteurNiveau(niveau) - 1.0f) * 0.5f;
  float base = p_.vitesse.vitesseProf[prof] * fn * facteurVitesse(pas.effet);
  calculerVitesses(prog_->effets[pas.effet].r, base, pas.lat + latGlobal, p_.vitesse, c.v);
  return c;
}

void Lanceur::preparer(const Pas& pas, uint32_t now, uint32_t attenteMin) {
  Consigne nv = calculer(pas);
  float dAng = fmaxf(fabsf(nv.pan - cons_.pan), fabsf(nv.tilt - cons_.tilt));
  float dV = 0.0f;
  for (int i = 0; i < 3; i++) dV = fmaxf(dV, fabsf(nv.v[i] - cons_.v[i]));
  uint32_t attente = (uint32_t)(dAng * p_.servoMsParDeg);
  if (attente < p_.servoMsMin) attente = p_.servoMsMin;
  uint32_t av = (uint32_t)(dV * p_.msParMsVitesse);
  if (av > attente) attente = av;
  if (attenteMin > attente) attente = attenteMin;
  cons_ = nv;
  tPret_ = now + attente;
}

bool Lanceur::demarrer(uint32_t now, uint32_t graine) {
  if (!ex_ || !prog_ || etat_ == EtatLanceur::DEFAUT) return false;
  if (etat_ == EtatLanceur::PAUSE) {
    // reprise : les roues tournent encore, on revise et on repart
    alim_.activer(true);
    if (changerExercice_) pas_ = seq_.suivant();
    preparer(pas_, now, 300);
    tProchain_ = tPret_;
    changerExercice_ = false;
    etat_ = EtatLanceur::PREPARATION;
    return true;
  }
  if (etat_ != EtatLanceur::ARRET) return true;
  tirs_ = 0;   // balles tirées pendant cette séance
  seq_.demarrer(ex_, graine);
  alim_.activer(true);
  pas_ = seq_.suivant();
  cons_ = Consigne{};
  // démarrage : rampe lente depuis l'arrêt (au moins rampeMinS), + marge
  Consigne c0 = calculer(pas_);
  float vmax = fmaxf(c0.v[0], fmaxf(c0.v[1], c0.v[2]));
  float rampeS = p_.rampeMontee > 0.0f ? vmax / p_.rampeMontee : 0.0f;
  if (rampeS < p_.rampeMinS) rampeS = p_.rampeMinS;
  uint32_t attente = (uint32_t)(rampeS * 1000.0f) + 300;
  if (attente < p_.demarrageMs) attente = p_.demarrageMs;
  preparer(pas_, now, attente);
  tProchain_ = tPret_;
  changerExercice_ = false;
  latence_ = (float)p_.avanceAlimMs;
  etat_ = EtatLanceur::DEMARRAGE;
  return true;
}

void Lanceur::pause(uint32_t now) {
  if (etat_ == EtatLanceur::ARRET || etat_ == EtatLanceur::DEFAUT || etat_ == EtatLanceur::PAUSE) return;
  // balle déjà partie : la reprise commence par le pas suivant
  if (etat_ == EtatLanceur::APRES_TIR) pas_ = seq_.suivant();
  if (changerExercice_) { pas_ = seq_.suivant(); changerExercice_ = false; }
  alim_.activer(false);
  tPause_ = now;
  etat_ = EtatLanceur::PAUSE;
}

void Lanceur::arreter() {
  if (etat_ != EtatLanceur::DEFAUT) etat_ = EtatLanceur::ARRET;
  alim_.activer(false);
}

void Lanceur::defautExterne() {
  etat_ = EtatLanceur::DEFAUT;
  alim_.activer(false);
}

void Lanceur::reinitialiser() {
  alim_.reinitialiser();
  alim_.activer(false);
  etat_ = EtatLanceur::ARRET;
}

SortiesLanceur Lanceur::maj(uint32_t now, const EntreesAlim& e) {
  SortiesLanceur s;
  s.alim = alim_.maj(now, e);
  if (s.alim.defaut != DefautAlim::AUCUN && etat_ != EtatLanceur::DEFAUT && etat_ != EtatLanceur::ARRET) {
    etat_ = EtatLanceur::DEFAUT;
    alim_.activer(false);
  }

  switch (etat_) {
    case EtatLanceur::ARRET:
    case EtatLanceur::DEFAUT:
      s.moteurs = false;
      s.consigne = cons_;
      for (float& v : s.consigne.v) v = 0.0f;
      s.alim.roue = Roue4::ARRET;
      if (etat_ == EtatLanceur::DEFAUT) s.alim.plateau = 0;
      return s;

    case EtatLanceur::PAUSE:
      s.alim.roue = Roue4::ARRET;
      if (!atteint(now, tPause_ + p_.pauseMaxMs)) break;
      etat_ = EtatLanceur::ARRET;
      s.moteurs = false;
      s.consigne = cons_;
      for (float& v : s.consigne.v) v = 0.0f;
      return s;

    case EtatLanceur::DEMARRAGE:
    case EtatLanceur::PREPARATION:
      if (changerExercice_) {
        changerExercice_ = false;
        pas_ = seq_.suivant();
        preparer(pas_, now, 0);
      }
      if (atteint(now, tPret_) && atteint(now + (uint32_t)latence_, tProchain_)) {
        if (alim_.demanderTir(now)) {
          tDemande_ = now;
          etat_ = EtatLanceur::ALIMENTATION;
        }
      }
      break;

    case EtatLanceur::ALIMENTATION:
      if (s.alim.tir) {
        tirs_++;
        tTir_ = now;
        {
          // apprend le délai réel de l'alimentation (sans les essais ratés)
          float l = (float)(now - tDemande_);
          if (alim_.tentatives() == 0 && l < 1500.0f) latence_ = 0.5f * latence_ + 0.5f * l;
        }
        tProchain_ = now + periodeMs(cadence());
        etat_ = EtatLanceur::APRES_TIR;
      }
      break;

    case EtatLanceur::APRES_TIR:
      if (atteint(now, tTir_ + p_.delaiApresTirMs)) {
        changerExercice_ = false;
        pas_ = seq_.suivant();
        preparer(pas_, now, 0);
        etat_ = EtatLanceur::PREPARATION;
      }
      break;
  }
  s.moteurs = true;
  s.consigne = cons_;
  return s;
}

}  // namespace robot
