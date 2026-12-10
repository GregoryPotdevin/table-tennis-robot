// Tests de la logique pure (sans matériel).
//   PlatformIO : pio test -e native
//   g++ seul   : test/gxx/lancer.sh
#include <unity.h>

#include <ArduinoJson.h>

#include <math.h>
#include <stdio.h>
#include <string.h>

#include "alimentation.h"
#include "config.h"
#include "dshot.h"
#include "exercices_json.h"
#include "lanceur.h"
#include "ndef.h"
#include "programme.h"
#include "reglages.h"
#include "sequenceur.h"
#include "telemetrie.h"
#include "visee.h"
#include "vitesses.h"

using namespace robot;

static Programme prog;
static char err[160];

static bool chargerReel() { return chargerProgramme(EXERCICES_JSON, strlen(EXERCICES_JSON), prog, err, sizeof err); }

void setUp() {}
void tearDown() {}

// ---------------------------------------------------------------- DShot
void test_dshot_trame() {
  TEST_ASSERT_EQUAL(0x82C6, dshotTrame(1046, false));   // exemple classique de la spécification
  TEST_ASSERT_EQUAL(0, dshotTrame(0, false) >> 4);
  uint16_t t = dshotTrame(DSHOT_SENS_2, true);
  TEST_ASSERT_EQUAL(DSHOT_SENS_2, t >> 5);
  TEST_ASSERT_EQUAL(1, (t >> 4) & 1);
  TEST_ASSERT_EQUAL(0, dshotGaz(0.0f));
  TEST_ASSERT_EQUAL(0, dshotGaz(-1.0f));
  TEST_ASSERT_EQUAL(48, dshotGaz(0.00001f));
  TEST_ASSERT_EQUAL(2047, dshotGaz(1.0f));
  TEST_ASSERT_EQUAL(2047, dshotGaz(3.0f));
  TimingDShot d3 = dshotTiming(300), d6 = dshotTiming(600);
  TEST_ASSERT_EQUAL(266, d3.periode);
  TEST_ASSERT_EQUAL(199, d3.haut1);
  TEST_ASSERT_EQUAL(133, d6.periode);
  TEST_ASSERT_EQUAL(49, d6.haut0);
}

// ---------------------------------------------------------------- exercices.json
void test_programme_reel() {
  TEST_ASSERT_TRUE_MESSAGE(chargerReel(), err);
  TEST_ASSERT_EQUAL(12, prog.nbExercices);
  TEST_ASSERT_EQUAL(5, prog.nbPositions);
  TEST_ASSERT_FLOAT_WITHIN(1e-6, -16.0f, prog.positions[prog.chercherPosition("RVL")].deg);
  TEST_ASSERT_FLOAT_WITHIN(1e-6, 10.0f, prog.positions[prog.chercherPosition("CD")].deg);
  TEST_ASSERT_TRUE(prog.chercherEffet("lift") >= 0);
  TEST_ASSERT_TRUE(prog.chercherEffet("coupe") >= 0);
  TEST_ASSERT_TRUE(prog.chercherEffet("haute") >= 0);
  const Effet& lift = prog.effets[prog.chercherEffet("lift")];
  TEST_ASSERT_FLOAT_WITHIN(1e-6, 1.35f, lift.r[0]);
  const Exercice* e8 = prog.parNumero(8);
  TEST_ASSERT_NOT_NULL(e8);
  TEST_ASSERT_EQUAL_STRING("FALKENBERG", e8->nom);
  TEST_ASSERT_EQUAL(3, e8->nbPas);
  TEST_ASSERT_EQUAL(45, e8->cadence);
  TEST_ASSERT_FLOAT_WITHIN(1e-6, 16.0f, e8->pas[2].panDeg);
  TEST_ASSERT_EQUAL(PROF_MI, e8->pas[1].prof);
  TEST_ASSERT_EQUAL(ALEA_POSITION, prog.parNumero(10)->alea);
  TEST_ASSERT_EQUAL(ALEA_EFFET, prog.parNumero(11)->alea);
  TEST_ASSERT_EQUAL(ALEA_AUCUN, prog.parNumero(1)->alea);
  TEST_ASSERT_TRUE(prog.parCode("PP:EX12") == prog.parNumero(12));
  TEST_ASSERT_NULL(prog.parNumero(13));
  // chaque code correspond à son numéro (ce que lit le NFC)
  for (int i = 0; i < prog.nbExercices; i++)
    TEST_ASSERT_EQUAL(prog.exercices[i].n, numeroDepuisCode(prog.exercices[i].code));
}

void test_programme_erreurs() {
  static Programme p;
  const char* base = R"({"positions":{"C":0},"effets":{"plat":[1,1,1]},"exercices":[%s]})";
  char j[400];
  snprintf(j, sizeof j, base, R"({"n":1,"cadence":30,"sequence":[{"pos":"X"}]})");
  TEST_ASSERT_FALSE(chargerProgramme(j, strlen(j), p, err, sizeof err));
  TEST_ASSERT_TRUE(strstr(err, "position inconnue") != nullptr);
  snprintf(j, sizeof j, base, R"({"n":1,"cadence":30,"sequence":[{"pos":"C","effet":"zut"}]})");
  TEST_ASSERT_FALSE(chargerProgramme(j, strlen(j), p, err, sizeof err));
  snprintf(j, sizeof j, base, R"({"n":1,"sequence":[{"pos":"C"}]})");
  TEST_ASSERT_FALSE(chargerProgramme(j, strlen(j), p, err, sizeof err));
  snprintf(j, sizeof j, base, R"({"n":1,"cadence":30,"aleatoire":"bof","sequence":[{"pos":"C"}]})");
  TEST_ASSERT_FALSE(chargerProgramme(j, strlen(j), p, err, sizeof err));
  TEST_ASSERT_FALSE(chargerProgramme("{pas du json", 12, p, err, sizeof err));
  // angle numérique, profondeur et lat optionnels
  snprintf(j, sizeof j, base, R"({"n":7,"cadence":30,"sequence":[{"pos":-5.5,"lat":3}]})");
  TEST_ASSERT_TRUE_MESSAGE(chargerProgramme(j, strlen(j), p, err, sizeof err), err);
  TEST_ASSERT_FLOAT_WITHIN(1e-6, -5.5f, p.exercices[0].pas[0].panDeg);
  TEST_ASSERT_EQUAL(-1, p.exercices[0].pas[0].position);
  TEST_ASSERT_EQUAL(PROF_LONG, p.exercices[0].pas[0].prof);
  TEST_ASSERT_FLOAT_WITHIN(1e-6, 1.0f, p.exercices[0].pas[0].lat);
  TEST_ASSERT_EQUAL_STRING("PP:EX07", p.exercices[0].code);
}

// ---------------------------------------------------------------- séquenceur
void test_sequence_ordre() {
  chargerReel();
  Sequenceur s;
  s.demarrer(prog.parNumero(6), 1);   // CD C RV C
  float attendu[] = {10, 0, -10, 0, 10, 0};
  for (float a : attendu) TEST_ASSERT_FLOAT_WITHIN(1e-6, a, s.suivant().panDeg);
  TEST_ASSERT_EQUAL(6, s.numero());
}

void test_sequence_aleatoire() {
  chargerReel();
  Sequenceur s;
  s.demarrer(prog.parNumero(10), 42);   // CD ou RV au hasard
  int cd = 0, rv = 0;
  for (int i = 0; i < 200; i++) {
    float p = s.suivant().panDeg;
    if (p == 10.0f) cd++;
    else if (p == -10.0f) rv++;
    else TEST_ASSERT_TRUE(false);
  }
  TEST_ASSERT_TRUE(cd > 60 && rv > 60);
  // effet au hasard, position fixe (CD)
  s.demarrer(prog.parNumero(11), 7);
  int lift = prog.chercherEffet("lift"), coupe = prog.chercherEffet("coupe"), nl = 0, nc = 0;
  for (int i = 0; i < 200; i++) {
    Pas p = s.suivant();
    TEST_ASSERT_FLOAT_WITHIN(1e-6, 10.0f, p.panDeg);
    if (p.effet == lift) nl++;
    if (p.effet == coupe) nc++;
  }
  TEST_ASSERT_EQUAL(200, nl + nc);
  TEST_ASSERT_TRUE(nl > 60 && nc > 60);
  // même graine → même suite
  Sequenceur a, b;
  a.demarrer(prog.parNumero(10), 99);
  b.demarrer(prog.parNumero(10), 99);
  for (int i = 0; i < 50; i++) TEST_ASSERT_FLOAT_WITHIN(1e-6, a.suivant().panDeg, b.suivant().panDeg);
}

void test_cadence() {
  TEST_ASSERT_EQUAL(1500, periodeMs(40));
  TEST_ASSERT_EQUAL(3000, periodeMs(20));
  TEST_ASSERT_EQUAL(40, cadenceEffective(40, 0, 1.0f, 5, 90));
  TEST_ASSERT_EQUAL(34, cadenceEffective(40, 0, facteurNiveau(1), 5, 90));
  TEST_ASSERT_EQUAL(46, cadenceEffective(40, 0, facteurNiveau(3), 5, 90));
  TEST_ASSERT_EQUAL(60, cadenceEffective(40, 60, 0.85f, 5, 90));
  TEST_ASSERT_EQUAL(90, cadenceEffective(40, 200, 1.0f, 5, 90));
}

// ---------------------------------------------------------------- vitesses / effets
void test_vitesses() {
  ModeleMoteur m;   // 1000 KV, 15 V, 0,85, Ø56
  TEST_ASSERT_FLOAT_WITHIN(0.05, 37.38f, m.vitesseMax());
  TEST_ASSERT_FLOAT_WITHIN(1e-4, 10.0f, vitessePourGaz(gazPourVitesse(10.0f, m), m));
  TEST_ASSERT_FLOAT_WITHIN(1e-6, 0.0f, gazPourVitesse(-3.0f, m));
  TEST_ASSERT_FLOAT_WITHIN(1e-6, 1.0f, gazPourVitesse(99.0f, m));
  ModeleMoteur m12 = m;
  m12.tension = 12.0f;   // alimentation secteur 12 V : il faut plus de gaz pour la même vitesse
  TEST_ASSERT_TRUE(gazPourVitesse(10.0f, m12) > gazPourVitesse(10.0f, m));

  ParamsVitesse p;
  float lift[3] = {1.35f, 0.8f, 0.8f}, coupe[3] = {0.6f, 1.15f, 1.15f}, v[3];
  calculerVitesses(lift, 10.0f, 0.0f, p, v);
  TEST_ASSERT_FLOAT_WITHIN(1e-4, 13.5f, v[0]);
  TEST_ASSERT_FLOAT_WITHIN(1e-4, 8.0f, v[1]);
  TEST_ASSERT_FLOAT_WITHIN(1e-4, v[1], v[2]);
  calculerVitesses(coupe, 10.0f, 0.0f, p, v);
  TEST_ASSERT_TRUE(v[0] < v[1]);
  // effet latéral : écart entre les deux roues du bas
  calculerVitesses(lift, 10.0f, 1.0f, p, v);
  TEST_ASSERT_FLOAT_WITHIN(1e-4, 10.0f, v[1]);
  TEST_ASSERT_FLOAT_WITHIN(1e-4, 6.0f, v[2]);
  // plafond : les 3 roues réduites ensemble, ratio gardé
  p.vMax = 20.0f;
  calculerVitesses(lift, 20.0f, 0.0f, p, v);
  TEST_ASSERT_FLOAT_WITHIN(1e-4, 20.0f, v[0]);
  TEST_ASSERT_FLOAT_WITHIN(1e-3, 1.35f / 0.8f, v[0] / v[1]);
  // plancher
  calculerVitesses(lift, 0.5f, 0.0f, p, v);
  TEST_ASSERT_FLOAT_WITHIN(1e-6, p.vMin, v[1]);
}

void test_rampe() {
  TEST_ASSERT_FLOAT_WITHIN(1e-6, 0.4f, rampe(0.0f, 10.0f, 0.1f, 4.0f, 3.0f));
  TEST_ASSERT_FLOAT_WITHIN(1e-6, 10.0f, rampe(9.9f, 10.0f, 0.1f, 4.0f, 3.0f));
  TEST_ASSERT_FLOAT_WITHIN(1e-6, 9.7f, rampe(10.0f, 0.0f, 0.1f, 4.0f, 3.0f));
  // de 0 à 11 m/s à 4 m/s² : au moins 2 s
  float v = 0;
  int n = 0;
  while (v < 11.0f) { v = rampe(v, 11.0f, 0.001f, cfg::RAMPE_MONTEE_MS_PAR_S, cfg::RAMPE_DESCENTE_MS_PAR_S); n++; }
  TEST_ASSERT_TRUE(n >= 2000);
}

// ---------------------------------------------------------------- visée
void test_visee_butee() {
  LimitesVisee l;
  float pan = 25, tilt = -20;
  contraindreVisee(pan, tilt, l);
  TEST_ASSERT_FLOAT_WITHIN(1e-6, 20.0f, pan);
  TEST_ASSERT_FLOAT_WITHIN(1e-6, -12.0f, tilt);
  pan = 10; tilt = -15;
  contraindreVisee(pan, tilt, l);
  TEST_ASSERT_FLOAT_WITHIN(1e-6, -15.0f, tilt);
  TEST_ASSERT_FALSE(viseeAutorisee(-20, -15, l));
  TEST_ASSERT_TRUE(viseeAutorisee(-15, -15, l));

  // trajets : la butée est respectée à chaque pas
  struct { float p0, t0, p1, t1; } cas[] = {{0, -15, 20, -15}, {-20, -12, 0, -15}, {20, 20, -20, -15}, {-16, -12, 16, -12}};
  for (auto& c : cas) {
    float p = c.p0, t = c.t0;
    for (int i = 0; i < 2000; i++) {
      avancerVisee(p, t, c.p1, c.t1, 0.001f, l);
      TEST_ASSERT_TRUE(viseeAutorisee(p, t, l));
    }
    float pc = c.p1, tc = c.t1;
    contraindreVisee(pc, tc, l);
    TEST_ASSERT_FLOAT_WITHIN(1e-4, pc, p);
    TEST_ASSERT_FLOAT_WITHIN(1e-4, tc, t);
  }
}

// ---------------------------------------------------------------- alimentation
static ParamsAlim paramsTest() {
  ParamsAlim p;
  p.delaiTirMaxMs = 1000;
  p.reculMs = 200;
  p.tentativesMax = 3;
  p.antiRebondMs = 5;
  p.plateauPasMs = 300;
  p.plateauAttenteMs = 500;
  p.plateauIntervalleMinMs = 1000;
  p.plateauPasAvantInversion = 2;
  return p;
}

void test_alim_tir_avant_roues() {
  Alimentation a;
  a.configurer(paramsTest());
  a.activer(true);
  EntreesAlim e;
  e.balle = true;
  a.maj(0, e);
  TEST_ASSERT_TRUE(a.demanderTir(10));
  TEST_ASSERT_FALSE(a.demanderTir(11));   // occupé
  SortiesAlim s = a.maj(20, e);
  TEST_ASSERT_TRUE(s.roue == Roue4::AVANT);
  // rebond : absente 2 ms puis revient → pas de tir
  e.balle = false; e.descendants = 1;
  s = a.maj(100, e);
  TEST_ASSERT_FALSE(s.tir);
  e.balle = true; e.descendants = 0; e.montants = 1;
  s = a.maj(102, e);
  TEST_ASSERT_FALSE(s.tir);
  s = a.maj(110, e);
  TEST_ASSERT_FALSE(s.tir);
  // vraie disparition
  e.balle = false; e.montants = 0; e.descendants = 1;
  s = a.maj(200, e);
  TEST_ASSERT_FALSE(s.tir);
  e.descendants = 0;
  s = a.maj(206, e);
  TEST_ASSERT_TRUE(s.tir);
  TEST_ASSERT_TRUE(s.roue == Roue4::ARRET);
  TEST_ASSERT_EQUAL(1, a.tirs());
  TEST_ASSERT_TRUE(a.etat() == Alimentation::Etat::REPOS);
}

void test_alim_tir_sortie() {
  Alimentation a;
  ParamsAlim p = paramsTest();
  p.mode = ModeCapteur::SORTIE;
  a.configurer(p);
  a.activer(true);
  EntreesAlim e;
  a.maj(0, e);
  a.demanderTir(0);
  TEST_ASSERT_FALSE(a.maj(50, e).tir);
  // passage très court vu seulement par l'interruption (niveau déjà revenu)
  e.montants = 1; e.descendants = 1;
  TEST_ASSERT_TRUE(a.maj(60, e).tir);
}

void test_alim_bourrage_et_plateau() {
  Alimentation a;
  a.configurer(paramsTest());
  a.activer(true);
  EntreesAlim e;   // capteur ne voit jamais rien
  a.demanderTir(0);
  int pasVus = 0, sensPrec = 0, inversions = 0;
  bool reculVu = false;
  SortiesAlim s;
  uint32_t t;
  for (t = 0; t < 20000; t += 5) {
    s = a.maj(t, e);
    if (s.roue == Roue4::ARRIERE) reculVu = true;
    if (s.plateau != 0 && s.plateau != sensPrec) {
      if (sensPrec != 0) inversions++;
      pasVus++;
    }
    if (s.plateau != 0) sensPrec = s.plateau;
    if (s.defaut != DefautAlim::AUCUN) break;
  }
  TEST_ASSERT_TRUE(reculVu);
  TEST_ASSERT_TRUE(s.defaut == DefautAlim::BOURRAGE);
  TEST_ASSERT_EQUAL(3, a.tentatives());
  TEST_ASSERT_EQUAL(2, a.nbPasPlateau());   // 1 pas après chacun des 2 premiers échecs
  TEST_ASSERT_TRUE(s.roue == Roue4::ARRET && s.plateau == 0);
  // en défaut : plus rien ne bouge, demande refusée
  TEST_ASSERT_FALSE(a.demanderTir(t + 10));
  a.reinitialiser();
  TEST_ASSERT_TRUE(a.demanderTir(t + 20));
}

void test_alim_inversion_plateau() {
  Alimentation a;
  ParamsAlim p = paramsTest();
  p.tentativesMax = 10;
  a.configurer(p);
  a.activer(true);
  EntreesAlim e;
  a.demanderTir(0);
  int sens[8], n = 0, prec = 0;
  for (uint32_t t = 0; t < 40000 && n < 6; t += 5) {
    SortiesAlim s = a.maj(t, e);
    if (s.plateau != 0 && prec == 0) sens[n++] = s.plateau;
    prec = s.plateau;
  }
  TEST_ASSERT_EQUAL(6, n);
  // 2 pas dans un sens, puis inversion, etc.
  TEST_ASSERT_EQUAL(sens[0], sens[1]);
  TEST_ASSERT_EQUAL(-sens[1], sens[2]);
  TEST_ASSERT_EQUAL(sens[2], sens[3]);
  TEST_ASSERT_EQUAL(-sens[3], sens[4]);
}

void test_alim_plateau_goulotte() {
  // capteur de goulotte : le plateau tourne seulement si la goulotte est libre
  // depuis 500 ms ET la roue à 4 bras arrêtée ; il s'arrête dès qu'une balle
  // arrive, puis recule un peu.
  Alimentation a;
  ParamsAlim p = paramsTest();
  p.capteurGoulotte = true;
  p.goulotteLibreMs = 500;
  p.plateauMaxMs = 3000;
  p.plateauReculMs = 40;
  a.configurer(p);
  EntreesAlim e;
  e.goulottePleine = 0;
  for (uint32_t t = 0; t < 2000; t += 5) TEST_ASSERT_EQUAL(0, a.maj(t, e).plateau);   // hors séance : rien
  a.activer(true);
  // la goulotte se vide à 2005 ms : le plateau attend 500 ms
  e.goulottePleine = 1;
  a.maj(2000, e);
  e.goulottePleine = 0;
  uint32_t t = 2005;
  for (; t < 2500; t += 5) TEST_ASSERT_EQUAL(0, a.maj(t, e).plateau);   // < 500 ms : attend
  int8_t sens = 0;
  for (; t < 2520; t += 5) sens = a.maj(t, e).plateau;
  TEST_ASSERT_TRUE(sens != 0);                       // tourne
  TEST_ASSERT_EQUAL(1u, a.nbPasPlateau());
  // une balle arrive devant le capteur : arrêt et recul (sens opposé) pendant 40 ms
  e.goulottePleine = 1;
  int recul = 0;
  for (uint32_t k = 0; k < 100; k += 5, t += 5) {
    int8_t pl = a.maj(t, e).plateau;
    if (pl == -sens) recul += 5;
    else TEST_ASSERT_EQUAL(0, pl);
  }
  TEST_ASSERT_TRUE(recul >= 35 && recul <= 45);
  // goulotte pleine : immobile
  for (uint32_t k = 0; k < 3000; k += 5, t += 5) TEST_ASSERT_EQUAL(0, a.maj(t, e).plateau);
  // la roue à 4 bras tourne (alimentation) : le plateau ne bouge pas même si la goulotte se vide
  e.goulottePleine = 0;
  e.balle = true;
  a.maj(t, e);
  TEST_ASSERT_TRUE(a.demanderTir(t));
  for (uint32_t k = 0; k < 800; k += 5, t += 5) {
    SortiesAlim s = a.maj(t, e);
    TEST_ASSERT_TRUE(s.roue == Roue4::AVANT);
    TEST_ASSERT_EQUAL(0, s.plateau);
  }
  // tir : la roue s'arrête, la goulotte est libre depuis > 500 ms → le plateau repart
  e.balle = false; e.descendants = 1;
  a.maj(t, e); t += 5;
  e.descendants = 0;
  bool tir = false;
  for (uint32_t k = 0; k < 30; k += 5, t += 5) tir |= a.maj(t, e).tir;
  TEST_ASSERT_TRUE(tir);
  TEST_ASSERT_TRUE(a.maj(t, e).plateau != 0);
  // jamais plus de plateauMaxMs d'affilée sans balle : pause, puis inversion
  int continu = 0, maxContinu = 0, pauses = 0;
  int8_t prec = 1;
  for (uint32_t k = 0; k < 12000; k += 5, t += 5) {
    int8_t pl = a.maj(t, e).plateau;
    continu = pl ? continu + 5 : 0;
    if (continu > maxContinu) maxContinu = continu;
    if (!pl && prec) pauses++;
    prec = pl;
  }
  TEST_ASSERT_TRUE(maxContinu <= 3005);
  TEST_ASSERT_TRUE(pauses >= 2);
}

void test_alim_capteur_sortie() {
  ParamsAlim p = paramsTest();
  p.capteurTir = true;
  p.delaiSortieMaxMs = 300;
  p.sortieBloqueeMs = 400;
  // 1) la balle quitte le manchon puis passe la sortie : tir confirmé et compté
  {
    Alimentation a;
    a.configurer(p);
    a.activer(true);
    EntreesAlim e;
    e.balle = true; e.sortie = 0;
    a.maj(0, e);
    a.demanderTir(0);
    e.balle = false; e.descendants = 1;
    TEST_ASSERT_FALSE(a.maj(100, e).tir);
    e.descendants = 0;
    SortiesAlim s = a.maj(110, e);
    TEST_ASSERT_FALSE(s.tir);                        // pas encore vue à la sortie
    TEST_ASSERT_TRUE(s.roue == Roue4::AVANT);
    e.sortieMontants = 1;                            // passage bref vu par l'interruption
    s = a.maj(120, e);
    TEST_ASSERT_TRUE(s.tir);
    TEST_ASSERT_EQUAL(1u, a.tirs());
    TEST_ASSERT_EQUAL(1u, a.sorties());
  }
  // 2) passage à la sortie vu dans la même mise à jour que la disparition : tir aussi
  {
    Alimentation a;
    a.configurer(p);
    a.activer(true);
    EntreesAlim e;
    e.balle = true; e.sortie = 0;
    a.maj(0, e);
    a.demanderTir(0);
    e.balle = false; e.descendants = 1; e.sortieMontants = 1;
    a.maj(100, e);
    e.descendants = 0; e.sortieMontants = 0;
    TEST_ASSERT_TRUE(a.maj(110, e).tir);
  }
  // 3) la balle quitte le manchon mais ne sort pas : bourrage à la sortie, sans nouvel essai
  {
    Alimentation a;
    a.configurer(p);
    a.activer(true);
    EntreesAlim e;
    e.balle = true; e.sortie = 0;
    a.maj(0, e);
    a.demanderTir(0);
    e.balle = false; e.descendants = 1;
    a.maj(100, e);
    e.descendants = 0;
    SortiesAlim s;
    for (uint32_t t = 110; t < 500; t += 5) s = a.maj(t, e);
    TEST_ASSERT_TRUE(a.defaut() == DefautAlim::BOURRAGE_SORTIE);
    TEST_ASSERT_TRUE(s.roue == Roue4::ARRET);
    TEST_ASSERT_EQUAL(0u, a.tirs());
    TEST_ASSERT_FALSE(a.demanderTir(600));
    TEST_ASSERT_EQUAL_STRING("bourrage a la sortie", nomDefaut(a.defaut()));
  }
  // 4) capteur de sortie masqué en continu en séance : bourrage
  {
    Alimentation a;
    a.configurer(p);
    a.activer(true);
    EntreesAlim e;
    e.sortie = 1;
    for (uint32_t t = 0; t < 300; t += 5) a.maj(t, e);
    TEST_ASSERT_TRUE(a.defaut() == DefautAlim::AUCUN);
    for (uint32_t t = 300; t < 500; t += 5) a.maj(t, e);
    TEST_ASSERT_TRUE(a.defaut() == DefautAlim::BOURRAGE_SORTIE);
  }
  // 5) capteur absent (-1) : comportement d'origine
  {
    Alimentation a;
    a.configurer(p);
    a.activer(true);
    EntreesAlim e;
    e.balle = true;
    a.maj(0, e);
    a.demanderTir(0);
    e.balle = false; e.descendants = 1;
    a.maj(100, e);
    e.descendants = 0;
    TEST_ASSERT_TRUE(a.maj(110, e).tir);
  }
  // 6) rebond manchon après détection sortie : sortieVue_ conservé jusqu'à confirmation
  {
    Alimentation a;
    a.configurer(p);
    a.activer(true);
    EntreesAlim e;
    e.balle = true; e.sortie = 0;
    a.maj(0, e);
    a.demanderTir(0);
    e.balle = false; e.descendants = 1; e.sortieMontants = 1;
    a.maj(100, e);
    // rebond bref sur le manchon (2 ms)
    e.balle = true; e.descendants = 0; e.sortieMontants = 0;
    a.maj(102, e);
    // disparition définitive du manchon
    e.balle = false; e.descendants = 1;
    a.maj(104, e);
    e.descendants = 0;
    TEST_ASSERT_TRUE(a.maj(112, e).tir);
    TEST_ASSERT_EQUAL(1u, a.tirs());
  }
}

void test_alim_pas_preventif_et_vide() {
  Alimentation a;
  ParamsAlim p = paramsTest();
  p.plateauTousLesNTirs = 2;
  p.capteurNiveau = true;
  a.configurer(p);
  a.activer(true);
  EntreesAlim e;
  uint32_t t = 0;
  for (int k = 0; k < 4; k++) {   // 4 tirs
    e.balle = true;
    a.maj(t, e);
    a.demanderTir(t);
    t += 50;
    e.balle = false;
    a.maj(t, e);
    t += 10;
    a.maj(t, e);
    t += 2000;
    a.maj(t, e);
  }
  TEST_ASSERT_EQUAL(4, a.tirs());
  TEST_ASSERT_EQUAL(2, a.nbPasPlateau());
  // plus de balle et niveau bas : défaut « vide »
  e.niveauBas = true;
  a.demanderTir(t);
  SortiesAlim s;
  for (uint32_t u = t; u < t + 20000; u += 5) {
    s = a.maj(u, e);
    if (s.defaut != DefautAlim::AUCUN) break;
  }
  TEST_ASSERT_TRUE(s.defaut == DefautAlim::VIDE);
}

// ---------------------------------------------------------------- lanceur (simulation)
struct Simu {
  // une balle attend devant le capteur ; quand la roue à 4 bras tourne
  // 150 ms, elle part (disparaît) puis la suivante arrive 120 ms plus tard.
  bool balle = true;
  bool bloque = false;
  uint32_t avance = 0, absenteDepuis = 0;
  bool absente = false;
  EntreesAlim entrees(uint32_t now) {
    EntreesAlim e;
    if (absente && now - absenteDepuis >= 120) { absente = false; balle = true; e.montants = 1; }
    e.balle = balle;
    return e;
  }
  void appliquer(const SortiesAlim& s, uint32_t now, uint32_t dt) {
    if (s.roue == Roue4::AVANT && !bloque) avance += dt; else if (s.roue != Roue4::AVANT) avance = 0;
    if (balle && avance >= 150) { balle = false; absente = true; absenteDepuis = now; avance = 0; }
  }
};

static Lanceur lanceur;
static void configurerLanceur() {
  chargerReel();
  Reglages r;
  reglagesParDefaut(r);
  ParamsLanceur pl;
  ParamsAlim pa;
  ModeleMoteur mm;
  construireParams(r, pl, pa, mm);
  lanceur = Lanceur();
  lanceur.configurer(pl, pa);
  lanceur.charger(&prog);
}

void test_lanceur_seance() {
  configurerLanceur();
  TEST_ASSERT_FALSE(lanceur.demarrer(0, 1));   // pas d'exercice choisi
  TEST_ASSERT_TRUE(lanceur.choisirExercice(5, 1));   // TIC-TAC : CD, RV, 40/min
  TEST_ASSERT_TRUE(lanceur.demarrer(0, 1));
  Simu sim;
  uint32_t tirs[8];
  float pans[8];
  int n = 0;
  for (uint32_t t = 0; t < 15000 && n < 8; t += 2) {
    SortiesLanceur s = lanceur.maj(t, sim.entrees(t));
    TEST_ASSERT_TRUE(s.moteurs);
    TEST_ASSERT_TRUE(viseeAutorisee(s.consigne.pan, s.consigne.tilt, LimitesVisee{}));
    if (s.alim.tir) { tirs[n] = t; pans[n] = lanceur.consigneCourante().pan; n++; }
    sim.appliquer(s.alim, t, 2);
  }
  TEST_ASSERT_EQUAL(8, n);
  TEST_ASSERT_TRUE(tirs[0] >= 2000);   // rampe de démarrage d'au moins 2 s
  for (int i = 1; i < n; i++) {
    // 40/min : la latence de l'alimentation est apprise en quelques tirs
    if (i >= 4) TEST_ASSERT_TRUE(tirs[i] - tirs[i - 1] >= 1480 && tirs[i] - tirs[i - 1] <= 1520);
    TEST_ASSERT_FLOAT_WITHIN(1e-4, -pans[i - 1], pans[i]);   // alternance CD / RV
  }
  // changement d'exercice en séance (NFC) puis arrêt
  TEST_ASSERT_TRUE(lanceur.choisirExercice(12, 3));
  SortiesLanceur s;
  for (uint32_t t = 15000; t < 22000; t += 2) {
    s = lanceur.maj(t, sim.entrees(t));
    sim.appliquer(s.alim, t, 2);
  }
  TEST_ASSERT_FLOAT_WITHIN(1e-4, 0.0f, s.consigne.pan);   // SMASH : centre
  TEST_ASSERT_TRUE(s.consigne.tilt > 10.0f);                // chandelle : tête relevée
  lanceur.arreter();
  s = lanceur.maj(22002, sim.entrees(22002));
  TEST_ASSERT_FALSE(s.moteurs);
  TEST_ASSERT_TRUE(s.alim.roue == Roue4::ARRET);
  TEST_ASSERT_FLOAT_WITHIN(1e-6, 0.0f, s.consigne.v[0]);
}

void test_lanceur_bourrage() {
  configurerLanceur();
  lanceur.choisirExercice(1, 1);
  lanceur.demarrer(0, 1);
  Simu sim;
  sim.bloque = true;
  SortiesLanceur s;
  uint32_t t;
  for (t = 0; t < 60000; t += 2) {
    s = lanceur.maj(t, sim.entrees(t));
    sim.appliquer(s.alim, t, 2);
    if (lanceur.defaut()) break;
  }
  TEST_ASSERT_TRUE(lanceur.defaut());
  TEST_ASSERT_TRUE(s.alim.defaut == DefautAlim::BOURRAGE);
  s = lanceur.maj(t + 2, sim.entrees(t + 2));
  TEST_ASSERT_FALSE(s.moteurs);
  TEST_ASSERT_FALSE(lanceur.demarrer(t + 4, 1));   // il faut effacer le défaut
  lanceur.reinitialiser();
  TEST_ASSERT_TRUE(lanceur.demarrer(t + 6, 1));
}

void test_lanceur_consignes() {
  configurerLanceur();
  const Exercice* e3 = prog.parNumero(3);   // coupé, CD, long
  Consigne c = lanceur.calculer(e3->pas[0]);
  TEST_ASSERT_FLOAT_WITHIN(1e-6, 10.0f, c.pan);
  TEST_ASSERT_TRUE(c.v[0] < c.v[1]);   // coupé : roue du haut plus lente
  TEST_ASSERT_FLOAT_WITHIN(1e-4, c.v[1], c.v[2]);
  Consigne l = lanceur.calculer(prog.parNumero(1)->pas[0]);   // lift
  TEST_ASSERT_TRUE(l.v[0] > l.v[1]);
  lanceur.latGlobal = 0.5f;
  l = lanceur.calculer(prog.parNumero(1)->pas[0]);
  TEST_ASSERT_TRUE(l.v[1] > l.v[2]);
}

// ---------------------------------------------------------------- NFC
void test_ndef() {
  // TLV NDEF : texte « PP:EX07 » en anglais, comme l'écrivent les applis (NFC Tools…)
  const uint8_t mem[] = {0x03, 0x0E, 0xD1, 0x01, 0x0A, 'T', 0x02, 'e', 'n', 'P', 'P', ':', 'E', 'X', '0', '7', 0xFE, 0x00};
  char txt[32];
  TEST_ASSERT_EQUAL(7, lireTexteNdef(mem, sizeof mem, txt, sizeof txt));
  TEST_ASSERT_EQUAL_STRING("PP:EX07", txt);
  TEST_ASSERT_EQUAL(7, lireCodeExercice(mem, sizeof mem));
  // TLV nuls avant, et un enregistrement URI avant le texte
  const uint8_t mem2[] = {0x00, 0x00, 0x03, 0x14, 0x91, 0x01, 0x03, 'U', 0x04, 'a', '.', 'b',
                          0x51, 0x01, 0x0A, 'T', 0x02, 'f', 'r', 'P', 'P', ':', 'E', 'X', '1', '2', 0xFE};
  TEST_ASSERT_EQUAL(12, lireCodeExercice(mem2, sizeof mem2));
  // code brut sans NDEF
  const uint8_t brut[] = {'x', 'P', 'P', ':', 'E', 'X', '3', 0, 0};
  TEST_ASSERT_EQUAL(3, lireCodeExercice(brut, sizeof brut));
  // pastille vide ou tronquée
  const uint8_t vide[] = {0x03, 0x00, 0xFE, 0, 0, 0};
  TEST_ASSERT_EQUAL(-1, lireCodeExercice(vide, sizeof vide));
  const uint8_t tronque[] = {0x03, 0x0E, 0xD1, 0x01, 0x0A, 'T', 0x02, 'e'};
  TEST_ASSERT_EQUAL(-1, lireCodeExercice(tronque, sizeof tronque));
  TEST_ASSERT_EQUAL(-1, numeroDepuisCode("PP:EX"));
  TEST_ASSERT_EQUAL(-1, numeroDepuisCode("PP:EX1234"));
  TEST_ASSERT_EQUAL(5, numeroDepuisCode("PP:EX5"));
}

// ---------------------------------------------------------------- réglages
void test_reglages() {
  Reglages r;
  reglagesParDefaut(r);
  TEST_ASSERT_TRUE(validerReglages(r));
  TEST_ASSERT_TRUE(ecrireReglage(r, "cadence", 50));
  TEST_ASSERT_FALSE(ecrireReglage(r, "cadence", 500));
  TEST_ASSERT_FALSE(ecrireReglage(r, "inconnu", 1));
  float v;
  TEST_ASSERT_TRUE(lireReglage(r, "cadence", v));
  TEST_ASSERT_FLOAT_WITHIN(1e-6, 50.0f, v);
  TEST_ASSERT_TRUE(ecrireReglage(r, "capteur", 1));
  ParamsLanceur pl;
  ParamsAlim pa;
  ModeleMoteur mm;
  construireParams(r, pl, pa, mm);
  TEST_ASSERT_TRUE(pa.mode == ModeCapteur::SORTIE);
  TEST_ASSERT_FLOAT_WITHIN(1e-6, cfg::TENSION_V, mm.tension);
  TEST_ASSERT_TRUE(ecrireReglage(r, "tension", 12));
  TEST_ASSERT_FALSE(ecrireReglage(r, "tension", 5));
  construireParams(r, pl, pa, mm);
  TEST_ASSERT_FLOAT_WITHIN(1e-6, 12.0f, mm.tension);
  TEST_ASSERT_FLOAT_WITHIN(1e-6, -12.0f, pl.visee.tiltMinGrandPan);
  TEST_ASSERT_TRUE(r.roue4Puissance <= 12.0f / cfg::TENSION_V + 1e-6f);
  // valeur corrompue en NVS → remise au défaut
  r.niveau = 42;
  TEST_ASSERT_FALSE(validerReglages(r));
  TEST_ASSERT_FLOAT_WITHIN(1e-6, 2.0f, r.niveau);
  r.version = 1;
  TEST_ASSERT_FALSE(validerReglages(r));
  // chaque défaut est dans ses bornes
  size_t n;
  const EntreeReglage* t = tableReglages(n);
  Reglages d;
  reglagesParDefaut(d);
  for (size_t i = 0; i < n; i++) {
    TEST_ASSERT_TRUE(lireReglage(d, t[i].nom, v));
    TEST_ASSERT_TRUE_MESSAGE(v >= t[i].min && v <= t[i].max, t[i].nom);
  }
}

void test_lanceur_pause() {
  configurerLanceur();
  lanceur.choisirExercice(5, 1);   // TIC-TAC
  lanceur.demarrer(0, 1);
  Simu sim;
  SortiesLanceur s;
  uint32_t t = 0;
  int n = 0;
  for (; t < 15000 && n < 3; t += 2) {
    s = lanceur.maj(t, sim.entrees(t));
    if (s.alim.tir) n++;
    sim.appliquer(s.alim, t, 2);
  }
  TEST_ASSERT_EQUAL(3, n);
  lanceur.pause(t);
  TEST_ASSERT_TRUE(lanceur.etat() == EtatLanceur::PAUSE);
  TEST_ASSERT_TRUE(lanceur.enSeance());
  // en pause : roues à vitesse, plus aucune balle
  for (uint32_t k = 0; k < 5000; k += 2, t += 2) {
    s = lanceur.maj(t, sim.entrees(t));
    TEST_ASSERT_TRUE(s.moteurs);
    TEST_ASSERT_TRUE(s.consigne.v[0] > 0);
    TEST_ASSERT_FALSE(s.alim.tir);
    TEST_ASSERT_TRUE(s.alim.roue == Roue4::ARRET);
    sim.appliquer(s.alim, t, 2);
  }
  // reprise : la balle suivante part vite (pas de nouvelle rampe de 2,5 s)
  TEST_ASSERT_TRUE(lanceur.demarrer(t, 1));
  uint32_t t0 = t;
  bool tir = false;
  for (; t < t0 + 2000 && !tir; t += 2) {
    s = lanceur.maj(t, sim.entrees(t));
    tir = s.alim.tir;
    sim.appliquer(s.alim, t, 2);
  }
  TEST_ASSERT_TRUE(tir);
  TEST_ASSERT_EQUAL(4u, lanceur.tirs());
  // pause trop longue : arrêt complet
  lanceur.pause(t);
  for (uint32_t k = 0; k < 61000; k += 10, t += 10) s = lanceur.maj(t, sim.entrees(t));
  TEST_ASSERT_TRUE(lanceur.etat() == EtatLanceur::ARRET);
  TEST_ASSERT_FALSE(s.moteurs);
  TEST_ASSERT_EQUAL_STRING("arret", nomEtat(lanceur.etat()));
  TEST_ASSERT_EQUAL_STRING("pause", nomEtat(EtatLanceur::PAUSE));
}

// ---------------------------------------------------------------- télémétrie (Bluetooth)
void test_etat_json() {
  Instantane e;
  e.etat = "alimentation";
  e.ex = 8;
  e.nomEx = "FALK \"ENB\" ÉRG";   // guillemets et accents
  e.indexPas = 2; e.nbPas = 3;
  e.pos = "CDL"; e.effet = "lift"; e.prof = "long";
  e.tirs = 123; e.cadence = 45; e.niveau = 3; e.lat = -0.25f; e.vitesse = 1.0f;
  e.defaut = "bourrage"; e.tentatives = 2;
  e.pan = 16.04f; e.tilt = -0.04f;
  e.v[0] = 12.34f; e.v[1] = 7.0f; e.v[2] = 6.96f;
  e.armees = true; e.balle = 1; e.goulotte = -1; e.sortie = 0;
  e.ms = 4000000000u;
  char buf[512];
  size_t n = formaterEtat(e, buf, sizeof buf);
  TEST_ASSERT_TRUE(n > 0 && n < 400);            // tient dans quelques notifications
  TEST_ASSERT_EQUAL(n, strlen(buf));
  TEST_ASSERT_TRUE(buf[n - 1] == '\n');          // une ligne par état (réassemblage côté appli)
  TEST_ASSERT_TRUE(strchr(buf, '\n') == buf + n - 1);
  JsonDocument d;
  TEST_ASSERT_TRUE(deserializeJson(d, buf) == DeserializationError::Ok);
  TEST_ASSERT_EQUAL_STRING("alimentation", d["m"].as<const char*>());
  TEST_ASSERT_EQUAL_STRING("FALK \"ENB\" ÉRG", d["nom"].as<const char*>());
  TEST_ASSERT_EQUAL(8, d["ex"].as<int>());
  TEST_ASSERT_EQUAL(2, d["pas"].as<int>());
  TEST_ASSERT_EQUAL(123, d["t"].as<int>());
  TEST_ASSERT_EQUAL(45, d["cad"].as<int>());
  TEST_ASSERT_FLOAT_WITHIN(1e-6, -0.3f, d["lat"].as<float>());   // 1 décimale
  TEST_ASSERT_FLOAT_WITHIN(1e-6, 16.0f, d["pan"].as<float>());
  TEST_ASSERT_FLOAT_WITHIN(1e-6, 12.3f, d["v"][0].as<float>());
  TEST_ASSERT_FLOAT_WITHIN(1e-6, 7.0f, d["v"][2].as<float>());
  TEST_ASSERT_TRUE(d["V"].isNull());              // tension inconnue
  TEST_ASSERT_EQUAL(1, d["cap"]["b"].as<int>());
  TEST_ASSERT_EQUAL(-1, d["cap"]["g"].as<int>());
  TEST_ASSERT_EQUAL_STRING("bourrage", d["def"].as<const char*>());
  TEST_ASSERT_EQUAL(4000000000u, d["ms"].as<uint32_t>());
  TEST_ASSERT_NOT_NULL(strstr(buf, "\"tilt\":0,"));   // pas de « -0 » pour -0,04°
  // tension connue, NaN → null (JSON valide)
  e.tension = 14.86f;
  e.v[1] = NAN;
  n = formaterEtat(e, buf, sizeof buf);
  JsonDocument d2;
  TEST_ASSERT_TRUE(deserializeJson(d2, buf) == DeserializationError::Ok);
  TEST_ASSERT_FLOAT_WITHIN(1e-6, 14.9f, d2["V"].as<float>());
  TEST_ASSERT_TRUE(d2["v"][1].isNull());
  // tampon trop petit : rien (jamais de JSON tronqué)
  TEST_ASSERT_EQUAL(0u, formaterEtat(e, buf, 40));
  TEST_ASSERT_EQUAL(0, buf[0]);
}

void test_decoupe_utf8() {
  // « é » = 2 octets, « € » = 3 octets
  const char* s = "aé€b";
  size_t len = strlen(s);
  TEST_ASSERT_EQUAL(7u, len);
  TEST_ASSERT_EQUAL(1u, coupeUtf8(s, len, 1));
  TEST_ASSERT_EQUAL(1u, coupeUtf8(s, len, 2));   // ne coupe pas « é »
  TEST_ASSERT_EQUAL(3u, coupeUtf8(s, len, 3));
  TEST_ASSERT_EQUAL(3u, coupeUtf8(s, len, 4));   // ni « € »
  TEST_ASSERT_EQUAL(3u, coupeUtf8(s, len, 5));
  TEST_ASSERT_EQUAL(6u, coupeUtf8(s, len, 6));
  TEST_ASSERT_EQUAL(7u, coupeUtf8(s, len, 7));
  TEST_ASSERT_EQUAL(7u, coupeUtf8(s, len, 100));
  // découpage d'un vrai document : morceaux ≤ taille, recollés = original
  Reglages r;
  reglagesParDefaut(r);
  InfoRobot inf;
  std::string doc = infoJson(inf, r, EXERCICES_JSON);
  for (size_t taille : {20u, 61u, 180u, 480u}) {
    int nb = nbMorceaux(doc.data(), doc.size(), taille);
    TEST_ASSERT_TRUE((size_t)nb >= doc.size() / taille);
    std::string recolle;
    for (int k = 0; k < nb; k++) {
      std::string m = morceau(doc.data(), doc.size(), taille, k);
      char tete[24];
      snprintf(tete, sizeof tete, "%d/%d|", k, nb);
      TEST_ASSERT_TRUE(m.compare(0, strlen(tete), tete) == 0);
      std::string data = m.substr(strlen(tete));
      TEST_ASSERT_TRUE(data.size() <= taille && data.size() > 0);
      TEST_ASSERT_TRUE(((unsigned char)data[0] & 0xC0) != 0x80);   // commence sur un caractère
      recolle += data;
    }
    TEST_ASSERT_TRUE(recolle == doc);
    TEST_ASSERT_TRUE(morceau(doc.data(), doc.size(), taille, nb).empty());
    TEST_ASSERT_TRUE(morceau(doc.data(), doc.size(), taille, -1).empty());
  }
  TEST_ASSERT_EQUAL(1, nbMorceaux("", 0, 10));   // document vide : 1 morceau vide
  TEST_ASSERT_TRUE(morceau("", 0, 10, 0) == "0/1|");
}

void test_info_json() {
  Reglages r;
  reglagesParDefaut(r);
  r.panCentreUs = 1523.5f;
  InfoRobot inf;
  inf.version = "0.3";
  inf.build = "abc1234";
  inf.nfc = true;
  std::string doc = infoJson(inf, r, EXERCICES_JSON);
  JsonDocument d;
  DeserializationError err = deserializeJson(d, doc);
  TEST_ASSERT_TRUE_MESSAGE(err == DeserializationError::Ok, err.c_str());
  TEST_ASSERT_EQUAL_STRING("PingPongBot", d["nom"].as<const char*>());
  TEST_ASSERT_EQUAL_STRING("abc1234", d["build"].as<const char*>());
  TEST_ASSERT_EQUAL(1, d["opt"]["nfc"].as<int>());
  TEST_ASSERT_EQUAL(0, d["opt"]["tir"].as<int>());
  TEST_ASSERT_FLOAT_WITHIN(1e-6, -15.0f, d["butees"]["tilt"][0].as<float>());
  size_t n;
  tableReglages(n);
  TEST_ASSERT_EQUAL(n, d["reglages"].size());
  bool trouve = false;
  for (JsonObject o : d["reglages"].as<JsonArray>()) {
    if (!strcmp(o["n"], "pan_centre")) {
      trouve = true;
      TEST_ASSERT_FLOAT_WITHIN(1e-3, 1523.5f, o["v"].as<float>());
      TEST_ASSERT_FLOAT_WITHIN(1e-3, 1000.0f, o["min"].as<float>());
      TEST_ASSERT_TRUE(strlen(o["a"].as<const char*>()) > 5);
    }
  }
  TEST_ASSERT_TRUE(trouve);
  TEST_ASSERT_EQUAL(12, d["programme"]["exercices"].size());
  TEST_ASSERT_EQUAL_STRING("FALKENBERG", d["programme"]["exercices"][7]["nom"].as<const char*>());
}

int main(int, char**) {
  UNITY_BEGIN();
  RUN_TEST(test_dshot_trame);
  RUN_TEST(test_programme_reel);
  RUN_TEST(test_programme_erreurs);
  RUN_TEST(test_sequence_ordre);
  RUN_TEST(test_sequence_aleatoire);
  RUN_TEST(test_cadence);
  RUN_TEST(test_vitesses);
  RUN_TEST(test_rampe);
  RUN_TEST(test_visee_butee);
  RUN_TEST(test_alim_tir_avant_roues);
  RUN_TEST(test_alim_tir_sortie);
  RUN_TEST(test_alim_bourrage_et_plateau);
  RUN_TEST(test_alim_inversion_plateau);
  RUN_TEST(test_alim_plateau_goulotte);
  RUN_TEST(test_alim_capteur_sortie);
  RUN_TEST(test_alim_pas_preventif_et_vide);
  RUN_TEST(test_lanceur_seance);
  RUN_TEST(test_lanceur_bourrage);
  RUN_TEST(test_lanceur_consignes);
  RUN_TEST(test_lanceur_pause);
  RUN_TEST(test_ndef);
  RUN_TEST(test_reglages);
  RUN_TEST(test_etat_json);
  RUN_TEST(test_decoupe_utf8);
  RUN_TEST(test_info_json);
  return UNITY_END();
}
