#include "reglages.h"

#include <stddef.h>
#include <string.h>

#include "config.h"

namespace robot {

void reglagesParDefaut(Reglages& r) {
  r.version = REGLAGES_VERSION;
  r.panCentreUs = cfg::SERVO_CENTRE_US;
  r.panUsParDeg = cfg::SERVO_US_PAR_DEG;
  r.tiltCentreUs = cfg::SERVO_CENTRE_US;
  r.tiltUsParDeg = cfg::SERVO_US_PAR_DEG;
  r.panDecalage = 0.0f;
  r.tiltDecalage = 0.0f;
  r.panMin = cfg::PAN_MIN;
  r.panMax = cfg::PAN_MAX;
  r.tiltMin = cfg::TILT_MIN;
  r.tiltMax = cfg::TILT_MAX;
  r.tension = cfg::TENSION_V;
  r.rendement = cfg::RENDEMENT_DEFAUT;
  r.vitesseFacteur = 1.0f;
  r.gainLateral = cfg::GAIN_LATERAL;
  r.vitesseMax = cfg::VITESSE_MAX_MS;
  r.vitesseCourt = cfg::VITESSE_PROF[0];
  r.vitesseMi = cfg::VITESSE_PROF[1];
  r.vitesseLong = cfg::VITESSE_PROF[2];
  r.tiltCourt = cfg::TILT_PROF[0];
  r.tiltMi = cfg::TILT_PROF[1];
  r.tiltLong = cfg::TILT_PROF[2];
  for (float& s : r.sensM) s = 1.0f;
  r.modeCapteur = (float)cfg::MODE_CAPTEUR_DEFAUT;
  r.delaiTirMax = (float)cfg::DELAI_TIR_MAX_MS;
  r.recul = (float)cfg::RECUL_MS;
  r.tentatives = (float)cfg::TENTATIVES_MAX;
  r.antiRebond = (float)cfg::ANTI_REBOND_MS;
  r.postTir = 0.0f;
  r.roue4Puissance = cfg::ROUE4_PUISSANCE;
  r.plateauNeutreUs = cfg::PLATEAU_NEUTRE_US;
  r.plateauDeltaUs = cfg::PLATEAU_DELTA_US;
  r.plateauPas = (float)cfg::PLATEAU_PAS_MS;
  r.plateauAttente = (float)cfg::PLATEAU_ATTENTE_MS;
  r.plateauIntervalle = (float)cfg::PLATEAU_INTERVALLE_MIN_MS;
  r.plateauInversion = (float)cfg::PLATEAU_PAS_AVANT_INVERSION;
  r.plateauTousLesN = (float)cfg::PLATEAU_TOUS_LES_N_TIRS;
  r.goulotteLibre = (float)cfg::GOULOTTE_LIBRE_MS;
  r.plateauMax = (float)cfg::PLATEAU_MAX_MS;
  r.plateauReculDeg = cfg::PLATEAU_RECUL_DEG;
  r.plateauDegParS = cfg::PLATEAU_DEG_PAR_S;
  r.sortieDelaiMax = (float)cfg::SORTIE_DELAI_MAX_MS;
  r.sortieBloquee = (float)cfg::SORTIE_BLOQUEE_MS;
  r.cadence = 0.0f;
  r.niveau = 2.0f;
  r.lat = 0.0f;
  r.demarrage = (float)cfg::DEMARRAGE_MS;
  r.avanceAlim = (float)cfg::AVANCE_ALIM_MS;
  r.pauseMax = (float)cfg::PAUSE_MAX_MS;
  r.bleArret = cfg::BLE_ARRET_SI_PERTE ? 1.0f : 0.0f;
}

#define R(nom, champ, mn, mx, aide) {nom, offsetof(Reglages, champ), mn, mx, aide}
static const EntreeReglage TABLE[] = {
  R("pan_centre", panCentreUs, 1000, 2000, "µs du servo d'orientation à 0°"),
  R("pan_us_deg", panUsParDeg, -20, 20, "µs par degré (signe = sens)"),
  R("tilt_centre", tiltCentreUs, 1000, 2000, "µs du servo d'inclinaison à 0°"),
  R("tilt_us_deg", tiltUsParDeg, -20, 20, "µs par degré (signe = sens)"),
  R("pan_decal", panDecalage, -10, 10, "correction d'orientation (°)"),
  R("tilt_decal", tiltDecalage, -10, 10, "correction d'inclinaison (°)"),
  R("pan_min", panMin, cfg::PAN_MIN, 0, "butée d'orientation côté revers (°)"),
  R("pan_max", panMax, 0, cfg::PAN_MAX, "butée d'orientation côté coup droit (°)"),
  R("tilt_min", tiltMin, cfg::TILT_MIN, 0, "butée d'inclinaison basse (°)"),
  R("tilt_max", tiltMax, 0, cfg::TILT_MAX, "butée d'inclinaison haute (°)"),
  R("tension", tension, 10.0f, 20.0f, "tension du bus moteurs (V : 12 pour S-120-12, 15 pour PD)"),
  R("rendement", rendement, 0.3f, 1.0f, "étalonnage vitesse : régime réel / KV×V"),
  R("vitesse", vitesseFacteur, 0.3f, 2.0f, "facteur global des vitesses"),
  R("gain_lat", gainLateral, 0, 0.6f, "écart des roues du bas pour lat = ±1"),
  R("vmax", vitesseMax, 5, 40, "plafond de vitesse de surface (m/s)"),
  R("v_court", vitesseCourt, 2, 30, "vitesse de base, balle courte (m/s)"),
  R("v_mi", vitesseMi, 2, 30, "vitesse de base, mi-longue (m/s)"),
  R("v_long", vitesseLong, 2, 30, "vitesse de base, longue (m/s)"),
  R("tilt_court", tiltCourt, -15, 20, "inclinaison, balle courte (°)"),
  R("tilt_mi", tiltMi, -15, 20, "inclinaison, mi-longue (°)"),
  R("tilt_long", tiltLong, -15, 20, "inclinaison, longue (°)"),
  R("capteur", modeCapteur, 0, 1, "TCRT5000 : 0 avant les roues, 1 sortie de la tête"),
  R("delai_tir", delaiTirMax, 300, 5000, "ms d'alimentation sans tir avant nouvel essai"),
  R("recul", recul, 0, 2000, "ms de marche arrière après un essai raté"),
  R("tentatives", tentatives, 1, 10, "essais ratés d'affilée avant « bourrage »"),
  R("anti_rebond", antiRebond, 0, 50, "ms d'absence de balle pour valider un tir"),
  R("post_tir", postTir, 0, 1000, "ms de roue à 4 bras après le tir"),
  R("roue4", roue4Puissance, 0.2f, 1.0f, "rapport cyclique du moteur de la roue à 4 bras"),
  R("plat_neutre", plateauNeutreUs, 1300, 1700, "µs d'arrêt du servo treuil"),
  R("plat_delta", plateauDeltaUs, -500, 500, "écart µs pendant un pas (signe = sens)"),
  R("plat_pas", plateauPas, 50, 3000, "durée d'un pas du plateau (ms)"),
  R("plat_attente", plateauAttente, 0, 5000, "attente après un pas (ms)"),
  R("plat_interv", plateauIntervalle, 200, 60000, "intervalle minimum entre 2 pas (ms)"),
  R("plat_inv", plateauInversion, 0, 10, "pas sans balle avant inversion (0 = jamais)"),
  R("plat_n_tirs", plateauTousLesN, 0, 100, "pas préventif tous les N tirs (0 = jamais)"),
  R("goul_libre", goulotteLibre, 100, 5000, "goulotte libre depuis (ms) avant de tourner le plateau"),
  R("plat_max", plateauMax, 500, 20000, "rotation max du plateau sans balle (ms)"),
  R("plat_recul", plateauReculDeg, 0, 30, "recul du plateau après une balle (°)"),
  R("plat_deg_s", plateauDegParS, 20, 1000, "vitesse du treuil (°/s, pour le recul)"),
  R("sortie_max", sortieDelaiMax, 50, 2000, "balle partie, pas vue à la sortie après (ms) → bourrage"),
  R("sortie_bloq", sortieBloquee, 100, 5000, "capteur de sortie masqué (ms) → bourrage"),
  R("cadence", cadence, 0, 90, "balles/min forcée (0 = celle de l'exercice)"),
  R("niveau", niveau, 1, 3, "niveau du joueur : 1 doux, 2 normal, 3 fort"),
  R("lat", lat, -1, 1, "effet latéral ajouté à tous les pas"),
  R("demarrage", demarrage, 500, 10000, "montée en vitesse avant la 1re balle (ms)"),
  R("avance_alim", avanceAlim, 0, 1500, "avance de l'alimentation sur le temps (ms)"),
  R("pause_max", pauseMax, 5000, 600000, "pause plus longue → arrêt (ms)"),
  R("ble_arret", bleArret, 0, 1, "1 : arrêt si la connexion Bluetooth est perdue en séance"),
  R("sens_m1", sensM[0], -1, 1, "mémo du sens moteur 1"),
  R("sens_m2", sensM[1], -1, 1, "mémo du sens moteur 2"),
  R("sens_m3", sensM[2], -1, 1, "mémo du sens moteur 3"),
};
#undef R

const EntreeReglage* tableReglages(size_t& n) {
  n = sizeof TABLE / sizeof TABLE[0];
  return TABLE;
}

const EntreeReglage* chercherReglage(const char* nom) {
  for (const EntreeReglage& e : TABLE)
    if (!strcmp(e.nom, nom)) return &e;
  return nullptr;
}

static float* champ(Reglages& r, const EntreeReglage& e) {
  return reinterpret_cast<float*>(reinterpret_cast<uint8_t*>(&r) + e.decalage);
}

bool ecrireReglage(Reglages& r, const char* nom, float v) {
  const EntreeReglage* e = chercherReglage(nom);
  if (!e || !(v >= e->min && v <= e->max)) return false;
  *champ(r, *e) = v;
  return true;
}

bool lireReglage(const Reglages& r, const char* nom, float& v) {
  const EntreeReglage* e = chercherReglage(nom);
  if (!e) return false;
  v = *champ(const_cast<Reglages&>(r), *e);
  return true;
}

bool validerReglages(Reglages& r) {
  if (r.version != REGLAGES_VERSION) {
    reglagesParDefaut(r);
    return false;
  }
  Reglages d;
  reglagesParDefaut(d);
  bool ok = true;
  for (const EntreeReglage& e : TABLE) {
    float* v = champ(r, e);
    if (!(*v >= e.min && *v <= e.max)) {
      *v = *champ(d, e);
      ok = false;
    }
  }
  return ok;
}

void construireParams(const Reglages& r, ParamsLanceur& pl, ParamsAlim& pa, ModeleMoteur& mm) {
  mm.kv = cfg::MOTEUR_KV;
  mm.tension = r.tension;
  mm.rendement = r.rendement;
  mm.diametreMm = cfg::DIAMETRE_ROUE_MM;

  pl = ParamsLanceur{};
  pl.vitesse.vitesseProf[0] = r.vitesseCourt;
  pl.vitesse.vitesseProf[1] = r.vitesseMi;
  pl.vitesse.vitesseProf[2] = r.vitesseLong;
  pl.vitesse.tiltProf[0] = r.tiltCourt;
  pl.vitesse.tiltProf[1] = r.tiltMi;
  pl.vitesse.tiltProf[2] = r.tiltLong;
  pl.vitesse.vMin = cfg::VITESSE_MIN_MS;
  pl.vitesse.vMax = r.vitesseMax;
  pl.vitesse.gainLateral = r.gainLateral;
  pl.vitesse.facteur = r.vitesseFacteur;
  pl.visee.panMin = r.panMin;
  pl.visee.panMax = r.panMax;
  pl.visee.tiltMin = r.tiltMin;
  pl.visee.tiltMax = r.tiltMax;
  pl.visee.panGrand = cfg::PAN_GRAND;
  pl.visee.tiltMinGrandPan = cfg::TILT_MIN_GRAND_PAN;
  pl.visee.degParS = cfg::VISEE_DEG_PAR_S;
  pl.rampeMontee = cfg::RAMPE_MONTEE_MS_PAR_S;
  pl.rampeMinS = cfg::RAMPE_MONTEE_MIN_S;
  pl.panDecalage = r.panDecalage;
  pl.tiltDecalage = r.tiltDecalage;
  pl.servoMsParDeg = cfg::SERVO_MS_PAR_DEG;
  pl.servoMsMin = cfg::SERVO_MS_MIN;
  pl.demarrageMs = (uint32_t)r.demarrage;
  pl.avanceAlimMs = (uint32_t)r.avanceAlim;
  pl.delaiApresTirMs = cfg::DELAI_APRES_TIR_MS;
  pl.msParMsVitesse = cfg::MS_PAR_MS_VITESSE;
  pl.cadenceMin = cfg::CADENCE_MIN;
  pl.cadenceMax = cfg::CADENCE_MAX;
  pl.pauseMaxMs = (uint32_t)r.pauseMax;
  pl.nbDecalages = 0;
  for (const cfg::DecalageEffet& d : cfg::DECALAGES_EFFET) {
    if (pl.nbDecalages >= sizeof pl.decalages / sizeof pl.decalages[0]) break;
    DecalageEffetP& x = pl.decalages[pl.nbDecalages++];
    strncpy(x.nom, d.nom, sizeof x.nom - 1);
    x.nom[sizeof x.nom - 1] = 0;
    x.tilt = d.tilt;
    x.vitesse = d.vitesse;
  }

  pa = ParamsAlim{};
  pa.mode = r.modeCapteur >= 0.5f ? ModeCapteur::SORTIE : ModeCapteur::AVANT_ROUES;
  pa.delaiTirMaxMs = (uint32_t)r.delaiTirMax;
  pa.reculMs = (uint32_t)r.recul;
  pa.tentativesMax = (uint8_t)r.tentatives;
  pa.antiRebondMs = (uint32_t)r.antiRebond;
  pa.postTirMs = (uint32_t)r.postTir;
  pa.plateauPasMs = (uint32_t)r.plateauPas;
  pa.plateauAttenteMs = (uint32_t)r.plateauAttente;
  pa.plateauIntervalleMinMs = (uint32_t)r.plateauIntervalle;
  pa.plateauPasAvantInversion = (uint8_t)r.plateauInversion;
  pa.plateauTousLesNTirs = (uint16_t)r.plateauTousLesN;
  pa.capteurGoulotte = CAPTEUR_GOULOTTE_ACTIF != 0;
  pa.capteurNiveau = CAPTEUR_NIVEAU_ACTIF != 0;
  pa.goulotteLibreMs = (uint32_t)r.goulotteLibre;
  pa.plateauMaxMs = (uint32_t)r.plateauMax;
  pa.plateauReculMs = (uint32_t)(r.plateauReculDeg / r.plateauDegParS * 1000.0f + 0.5f);
  pa.capteurTir = CAPTEUR_TIR_ACTIF != 0;
  pa.delaiSortieMaxMs = (uint32_t)r.sortieDelaiMax;
  pa.sortieBloqueeMs = (uint32_t)r.sortieBloquee;
}

}  // namespace robot
