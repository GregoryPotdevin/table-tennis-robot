// Machine d'états de l'alimentation en balles (pure, testée en natif) :
// roue à 4 bras (JGA25 + DRV8871), plateau du seau (servo treuil 360°),
// capteur de passage TCRT5000.
//
// Principe : à chaque balle demandée, la roue à 4 bras tourne jusqu'à ce que
// le capteur voie le tir, puis s'arrête. Le plateau ne tourne jamais en
// continu : il fait un « pas » (quelques centaines de ms) quand il manque des
// balles (tentative ratée, capteur de goulotte vide, ou tous les N tirs), au
// plus un pas par intervalle minimum, et change de sens après quelques pas
// sans résultat (blocage probable). Après N tentatives ratées d'affilée :
// défaut « bourrage » (ou « vide » si le capteur de niveau bas le confirme).
//
// Options (capteurs à venir, désactivés par défaut dans config.h) :
// - capteur « goulotte pleine » (TCRT5000 sur la goulotte) : le plateau ne
//   tourne que si ce capteur est libre depuis goulotteLibreMs ET la roue à
//   4 bras arrêtée ; il s'arrête dès que le capteur voit une balle puis
//   recule un peu (plateauReculMs, 5-10°) pour ne pas coincer la balle.
//   Rotation limitée à plateauMaxMs sans balle (pause, puis inversion).
// - capteur de tir à la sortie de la tête, en plus du capteur du manchon
//   (« balle prête ») : un tir n'est compté que si la balle passe la sortie ;
//   balle partie du manchon sans passer la sortie, ou sortie masquée en
//   continu → défaut « bourrage à la sortie » (arrêt, pas de nouvel essai).
#pragma once
#include <stdint.h>

namespace robot {

enum class ModeCapteur : uint8_t {
  AVANT_ROUES = 0,  // le capteur voit la balle qui attend avant les roues : tir = la balle disparaît
  SORTIE = 1,       // le capteur est à la sortie de la tête : tir = la balle passe devant
};

enum class Roue4 : uint8_t { ARRET, AVANT, ARRIERE };
enum class DefautAlim : uint8_t { AUCUN, BOURRAGE, VIDE, BOURRAGE_SORTIE };

struct ParamsAlim {
  ModeCapteur mode = ModeCapteur::AVANT_ROUES;
  uint32_t delaiTirMaxMs = 1500;
  uint32_t reculMs = 300;
  uint8_t tentativesMax = 4;
  uint32_t antiRebondMs = 4;
  uint32_t postTirMs = 0;           // la roue continue un peu après le tir (0 = arrêt immédiat)
  uint32_t plateauPasMs = 350;
  uint32_t plateauAttenteMs = 700;
  uint32_t plateauIntervalleMinMs = 1500;
  uint8_t plateauPasAvantInversion = 2;
  uint16_t plateauTousLesNTirs = 0;
  bool capteurGoulotte = false;
  bool capteurNiveau = false;
  // capteur de goulotte
  uint32_t goulotteLibreMs = 500;
  uint32_t plateauMaxMs = 4000;
  uint32_t plateauReculMs = 25;
  // capteur de tir à la sortie (mode AVANT_ROUES seulement)
  bool capteurTir = false;
  uint32_t delaiSortieMaxMs = 300;
  uint32_t sortieBloqueeMs = 400;
};

struct EntreesAlim {
  bool balle = false;           // le capteur de passage voit une balle
  uint16_t montants = 0;        // fronts « balle apparaît » depuis la dernière mise à jour (interruption)
  uint16_t descendants = 0;     // fronts « balle disparaît »
  int8_t goulottePleine = -1;   // -1 inconnu / pas de capteur, 0 vide, 1 pleine
  bool niveauBas = false;
  int8_t sortie = -1;           // capteur de tir à la sortie : -1 absent, 0 libre, 1 balle
  uint16_t sortieMontants = 0;  // passages à la sortie depuis la dernière mise à jour (interruption)
};

struct SortiesAlim {
  Roue4 roue = Roue4::ARRET;
  int8_t plateau = 0;           // -1, 0, +1 : sens du treuil
  bool tir = false;             // une balle vient de partir
  DefautAlim defaut = DefautAlim::AUCUN;
};

class Alimentation {
 public:
  enum class Etat : uint8_t { REPOS, ALIMENTE, ATTENTE_SORTIE, POST_TIR, RECUL, ATTENTE_PLATEAU, DEFAUT };
  enum class Plateau : uint8_t { ARRET, AVANCE, RECUL, PAUSE };   // mode capteur de goulotte

  void configurer(const ParamsAlim& p) { p_ = p; }
  const ParamsAlim& params() const { return p_; }
  void activer(bool actif);              // séance en cours (le plateau ne bouge qu'en séance)
  bool demanderTir(uint32_t now);        // false si occupé ou en défaut
  void annuler();
  void reinitialiser();                  // efface le défaut
  bool pasPlateauManuel(int8_t sens, uint32_t now);
  SortiesAlim maj(uint32_t now, const EntreesAlim& e);

  Etat etat() const { return etat_; }
  DefautAlim defaut() const { return defaut_; }
  uint8_t tentatives() const { return tentatives_; }
  uint32_t tirs() const { return tirs_; }
  uint32_t nbPasPlateau() const { return nbPas_; }
  int8_t sensPlateau() const { return sens_; }
  bool occupe() const { return etat_ != Etat::REPOS; }
  uint32_t sorties() const { return sorties_; }       // passages comptés à la sortie de la tête
  Plateau etatPlateau() const { return plat_; }

 private:
  void lancerPas(uint32_t now, bool manque);
  void echec(uint32_t now, const EntreesAlim& e);
  void tir(SortiesAlim& s, uint32_t now);
  void changer(Etat e, uint32_t now) { etat_ = e; t0_ = now; }
  void mettreEnDefaut(DefautAlim d, uint32_t now);
  int8_t majPlateauGoulotte(uint32_t now, const EntreesAlim& e, bool roueArretee);

  ParamsAlim p_;
  Etat etat_ = Etat::REPOS;
  DefautAlim defaut_ = DefautAlim::AUCUN;
  uint32_t t0_ = 0;
  bool actif_ = false;
  bool balleAvant_ = false;
  bool absentEnCours_ = false;
  uint32_t tAbsent_ = 0;
  uint8_t tentatives_ = 0;
  uint32_t tirs_ = 0;
  // plateau
  bool enPas_ = false;
  bool unPasFait_ = false;
  uint32_t tPas_ = 0;
  int8_t sens_ = 1;
  uint8_t pasSansBalle_ = 0;
  uint16_t tirsDepuisPas_ = 0;
  bool pasDemande_ = false;
  uint32_t nbPas_ = 0;
  // capteur de goulotte
  Plateau plat_ = Plateau::ARRET;
  uint32_t tPlat_ = 0;
  bool libreVu_ = false;
  uint32_t tLibre_ = 0;
  // capteur de sortie
  bool sortieVue_ = false;
  bool sortieMasquee_ = false;
  uint32_t tSortieMasquee_ = 0;
  uint32_t sorties_ = 0;
};

const char* nomDefaut(DefautAlim d);

}  // namespace robot
