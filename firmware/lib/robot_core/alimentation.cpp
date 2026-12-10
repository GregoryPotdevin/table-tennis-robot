#include "alimentation.h"

namespace robot {

const char* nomDefaut(DefautAlim d) {
  switch (d) {
    case DefautAlim::BOURRAGE: return "bourrage";
    case DefautAlim::VIDE: return "plus de balles";
    case DefautAlim::BOURRAGE_SORTIE: return "bourrage a la sortie";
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
  if (plat_ == Plateau::AVANCE || plat_ == Plateau::PAUSE) plat_ = Plateau::ARRET;   // un recul en cours se termine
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
  plat_ = Plateau::ARRET;
  sortieMasquee_ = false;
}

bool Alimentation::demanderTir(uint32_t now) {
  if (etat_ != Etat::REPOS) return false;
  absentEnCours_ = false;
  sortieVue_ = false;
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
  sortieVue_ = false;
  if (tirsDepuisPas_ < 65535) tirsDepuisPas_++;
  if (p_.plateauTousLesNTirs > 0 && tirsDepuisPas_ >= p_.plateauTousLesNTirs) pasDemande_ = true;
  changer(p_.postTirMs > 0 ? Etat::POST_TIR : Etat::REPOS, now);
}

void Alimentation::mettreEnDefaut(DefautAlim d, uint32_t now) {
  defaut_ = d;
  enPas_ = false;
  pasDemande_ = false;
  if (plat_ != Plateau::RECUL) plat_ = Plateau::ARRET;
  changer(Etat::DEFAUT, now);
}

void Alimentation::echec(uint32_t now, const EntreesAlim& e) {
  tentatives_++;
  if (tentatives_ >= p_.tentativesMax) {
    mettreEnDefaut((p_.capteurNiveau && e.niveauBas) ? DefautAlim::VIDE : DefautAlim::BOURRAGE, now);
    return;
  }
  if (p_.reculMs > 0) {
    changer(Etat::RECUL, now);
  } else {
    if (!p_.capteurGoulotte) lancerPas(now, true);   // avec le capteur de goulotte, le plateau se gère seul
    changer(Etat::ATTENTE_PLATEAU, now);
  }
}

// Plateau piloté par le capteur de goulotte : renvoie le sens du treuil.
int8_t Alimentation::majPlateauGoulotte(uint32_t now, const EntreesAlim& e, bool roueArretee) {
  bool pleine = e.goulottePleine == 1, libre = e.goulottePleine == 0;
  if (libre) {
    if (!libreVu_) { libreVu_ = true; tLibre_ = now; }
  } else {
    libreVu_ = false;
  }
  bool permis = actif_ && etat_ != Etat::DEFAUT && roueArretee && !enPas_;
  switch (plat_) {
    case Plateau::ARRET:
      if (permis && libreVu_ && now - tLibre_ >= p_.goulotteLibreMs) {
        plat_ = Plateau::AVANCE;
        tPlat_ = now;
        nbPas_++;
        return sens_;
      }
      return 0;
    case Plateau::AVANCE:
      if (pleine) {
        // une balle arrive dans la goulotte : arrêt, puis petit recul (5-10°)
        pasSansBalle_ = 0;
        if (p_.plateauReculMs > 0) { plat_ = Plateau::RECUL; tPlat_ = now; return (int8_t)-sens_; }
        plat_ = Plateau::ARRET;
        return 0;
      }
      if (!permis) { plat_ = Plateau::ARRET; return 0; }   // la roue à 4 bras repart, fin de séance…
      if (now - tPlat_ >= p_.plateauMaxMs) {
        // pas de balle depuis longtemps : pause, et inversion après quelques essais (blocage ?)
        if (pasSansBalle_ < 255) pasSansBalle_++;
        if (p_.plateauPasAvantInversion > 0 && pasSansBalle_ % p_.plateauPasAvantInversion == 0) sens_ = (int8_t)-sens_;
        plat_ = Plateau::PAUSE;
        tPlat_ = now;
        return 0;
      }
      return sens_;
    case Plateau::RECUL:
      if (now - tPlat_ >= p_.plateauReculMs) { plat_ = Plateau::ARRET; return 0; }
      return (int8_t)-sens_;
    case Plateau::PAUSE:
      if (now - tPlat_ >= p_.plateauIntervalleMinMs) plat_ = Plateau::ARRET;
      return 0;
  }
  return 0;
}

SortiesAlim Alimentation::maj(uint32_t now, const EntreesAlim& e) {
  SortiesAlim s;
  bool descente = e.descendants > 0 || (balleAvant_ && !e.balle);
  bool montee = e.montants > 0 || (!balleAvant_ && e.balle);
  balleAvant_ = e.balle;
  bool avecSortie = p_.capteurTir && p_.mode == ModeCapteur::AVANT_ROUES && e.sortie >= 0;
  if (avecSortie) {
    sorties_ += e.sortieMontants;
    if (e.sortieMontants > 0) sortieVue_ = true;
    // capteur de sortie masqué en continu : une balle est coincée dans la tête
    if (e.sortie == 1) {
      if (!sortieMasquee_) { sortieMasquee_ = true; tSortieMasquee_ = now; }
    } else {
      sortieMasquee_ = false;
    }
    if (actif_ && sortieMasquee_ && etat_ != Etat::DEFAUT && now - tSortieMasquee_ >= p_.sortieBloqueeMs)
      mettreEnDefaut(DefautAlim::BOURRAGE_SORTIE, now);
  }

  // --- plateau (sans capteur de goulotte) : fin du pas en cours, puis pas automatiques
  if (enPas_ && now - tPas_ >= p_.plateauPasMs) enPas_ = false;
  if (!p_.capteurGoulotte && actif_ && etat_ != Etat::DEFAUT && !enPas_) {
    if (pasDemande_ && (!unPasFait_ || now - tPas_ >= p_.plateauIntervalleMinMs)) {
      lancerPas(now, false);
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
        if (descente && !sortieVue_) sortieVue_ = e.sortieMontants > 0;   // la balle quitte le manchon : on guette la sortie (ne pas effacer une sortie déjà vue sur rebond)
      } else {
        tire = montee;
      }
      if (tire && avecSortie && !sortieVue_) {
        // la balle a quitté le manchon : le tir n'est compté qu'à son passage à la sortie
        changer(Etat::ATTENTE_SORTIE, now);
      } else if (tire) {
        tir(s, now);
        if (etat_ == Etat::REPOS) s.roue = Roue4::ARRET;
      } else if (now - t0_ >= p_.delaiTirMaxMs) {
        echec(now, e);
        s.roue = Roue4::ARRET;
      }
      break;
    }
    case Etat::ATTENTE_SORTIE:
      s.roue = Roue4::AVANT;   // garde la poussée tant que la balle n'est pas sortie
      if (sortieVue_) {
        tir(s, now);
        if (etat_ == Etat::REPOS) s.roue = Roue4::ARRET;
      } else if (now - t0_ >= p_.delaiSortieMaxMs) {
        mettreEnDefaut(DefautAlim::BOURRAGE_SORTIE, now);   // balle coincée entre les roues : pas de nouvel essai
        s.roue = Roue4::ARRET;
      }
      break;
    case Etat::POST_TIR:
      s.roue = Roue4::AVANT;
      if (now - t0_ >= p_.postTirMs) { changer(Etat::REPOS, now); s.roue = Roue4::ARRET; }
      break;
    case Etat::RECUL:
      s.roue = Roue4::ARRIERE;
      if (now - t0_ >= p_.reculMs) {
        s.roue = Roue4::ARRET;
        // il manque peut-être des balles : un pas de plateau avant de réessayer
        // (avec le capteur de goulotte, le plateau se gère seul)
        if (!enPas_ && !p_.capteurGoulotte) lancerPas(now, true);
        changer(Etat::ATTENTE_PLATEAU, now);
      }
      break;
    case Etat::ATTENTE_PLATEAU:
      if (p_.capteurGoulotte ? now - t0_ >= p_.plateauAttenteMs
                             : (!enPas_ && now - tPas_ >= p_.plateauPasMs + p_.plateauAttenteMs)) {
        absentEnCours_ = false;
        changer(Etat::ALIMENTE, now);
        s.roue = Roue4::AVANT;
      }
      break;
    case Etat::DEFAUT:
      enPas_ = false;
      break;
  }

  int8_t pg = p_.capteurGoulotte ? majPlateauGoulotte(now, e, s.roue == Roue4::ARRET) : 0;
  s.plateau = enPas_ ? sens_ : pg;
  s.defaut = defaut_;
  return s;
}

}  // namespace robot
