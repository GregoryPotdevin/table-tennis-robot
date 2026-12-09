#include "alimentation.h"

namespace robot {

const char* nomDefaut(DefautAlim d) {
  switch (d) {
    case DefautAlim::BOURRAGE: return "bourrage";
    case DefautAlim::VIDE: return "plus de balles";
    default: return "aucun";
  }
}

void Alimentation::activer(bool actif) {
  actif_ = actif;
  if (!actif) annuler();
}

void Alimentation::annuler() {
  if (etat_ != Etat::DEFAUT) etat_ = Etat::REPOS;
  enPas_ = false;
  pasDemande_ = false;
  absentEnCours_ = false;
}

void Alimentation::reinitialiser() {
  defaut_ = DefautAlim::AUCUN;
  etat_ = Etat::REPOS;
  tentatives_ = 0;
  pasSansBalle_ = 0;
  enPas_ = false;
  pasDemande_ = false;
  absentEnCours_ = false;
}

bool Alimentation::demanderTir(uint32_t now) {
  if (etat_ != Etat::REPOS) return false;
  absentEnCours_ = false;
  changer(Etat::ALIMENTE, now);
  return true;
}

bool Alimentation::pasPlateauManuel(int8_t sens, uint32_t now) {
  if (enPas_ || etat_ == Etat::DEFAUT) return false;
  sens_ = sens >= 0 ? 1 : -1;
  enPas_ = true;
  tPas_ = now;
  return true;
}

void Alimentation::lancerPas(uint32_t now, bool manque) {
  if (manque) {
    // Plusieurs pas sans balle : le plateau est sans doute bloqué → on inverse.
    if (p_.plateauPasAvantInversion > 0 && pasSansBalle_ > 0 && pasSansBalle_ % p_.plateauPasAvantInversion == 0)
      sens_ = (int8_t)-sens_;
    if (pasSansBalle_ < 255) pasSansBalle_++;
  }
  enPas_ = true;
  unPasFait_ = true;
  tPas_ = now;
  tirsDepuisPas_ = 0;
  nbPas_++;
}

void Alimentation::tir(SortiesAlim& s, uint32_t now) {
  s.tir = true;
  tirs_++;
  tentatives_ = 0;
  pasSansBalle_ = 0;
  absentEnCours_ = false;
  if (tirsDepuisPas_ < 65535) tirsDepuisPas_++;
  if (p_.plateauTousLesNTirs > 0 && tirsDepuisPas_ >= p_.plateauTousLesNTirs) pasDemande_ = true;
  changer(p_.postTirMs > 0 ? Etat::POST_TIR : Etat::REPOS, now);
}

void Alimentation::echec(uint32_t now, const EntreesAlim& e) {
  tentatives_++;
  if (tentatives_ >= p_.tentativesMax) {
    defaut_ = (p_.capteurNiveau && e.niveauBas) ? DefautAlim::VIDE : DefautAlim::BOURRAGE;
    enPas_ = false;
    pasDemande_ = false;
    changer(Etat::DEFAUT, now);
    return;
  }
  if (p_.reculMs > 0) {
    changer(Etat::RECUL, now);
  } else {
    lancerPas(now, true);
    changer(Etat::ATTENTE_PLATEAU, now);
  }
}

SortiesAlim Alimentation::maj(uint32_t now, const EntreesAlim& e) {
  SortiesAlim s;
  bool descente = e.descendants > 0 || (balleAvant_ && !e.balle);
  bool montee = e.montants > 0 || (!balleAvant_ && e.balle);
  balleAvant_ = e.balle;

  // --- plateau : fin du pas en cours, puis pas automatiques
  if (enPas_ && now - tPas_ >= p_.plateauPasMs) enPas_ = false;
  if (p_.capteurGoulotte && e.goulottePleine == 1) pasSansBalle_ = 0;
  if (actif_ && etat_ != Etat::DEFAUT && !enPas_) {
    bool veut = pasDemande_ || (p_.capteurGoulotte && e.goulottePleine == 0);
    if (veut && (!unPasFait_ || now - tPas_ >= p_.plateauIntervalleMinMs)) {
      lancerPas(now, p_.capteurGoulotte && e.goulottePleine == 0);
      pasDemande_ = false;
    }
  }

  // --- roue à 4 bras
  switch (etat_) {
    case Etat::REPOS:
      break;
    case Etat::ALIMENTE: {
      s.roue = Roue4::AVANT;
      bool tire = false;
      if (p_.mode == ModeCapteur::AVANT_ROUES) {
        if (descente) { absentEnCours_ = true; tAbsent_ = now; }
        if (e.balle) absentEnCours_ = false;   // rebond : la balle est encore là
        if (absentEnCours_ && now - tAbsent_ >= p_.antiRebondMs) tire = true;
      } else {
        tire = montee;
      }
      if (tire) {
        tir(s, now);
        if (etat_ == Etat::REPOS) s.roue = Roue4::ARRET;
      } else if (now - t0_ >= p_.delaiTirMaxMs) {
        echec(now, e);
        s.roue = Roue4::ARRET;
      }
      break;
    }
    case Etat::POST_TIR:
      s.roue = Roue4::AVANT;
      if (now - t0_ >= p_.postTirMs) { changer(Etat::REPOS, now); s.roue = Roue4::ARRET; }
      break;
    case Etat::RECUL:
      s.roue = Roue4::ARRIERE;
      if (now - t0_ >= p_.reculMs) {
        s.roue = Roue4::ARRET;
        // il manque peut-être des balles : un pas de plateau avant de réessayer
        if (!enPas_) lancerPas(now, true);
        changer(Etat::ATTENTE_PLATEAU, now);
      }
      break;
    case Etat::ATTENTE_PLATEAU:
      if (!enPas_ && now - tPas_ >= p_.plateauPasMs + p_.plateauAttenteMs) {
        absentEnCours_ = false;
        changer(Etat::ALIMENTE, now);
        s.roue = Roue4::AVANT;
      }
      break;
    case Etat::DEFAUT:
      enPas_ = false;
      break;
  }

  s.plateau = enPas_ ? sens_ : 0;
  s.defaut = defaut_;
  return s;
}

}  // namespace robot
