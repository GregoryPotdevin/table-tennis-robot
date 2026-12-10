// Robot lance-balles de tennis de table : programme principal (ESP32-S3).
// Voir firmware/README.md pour le câblage, le flashage et les réglages.
#include <Arduino.h>
#include <Preferences.h>
#include <esp_idf_version.h>
#include <esp_system.h>
#include <esp_task_wdt.h>

#include "app.h"
#include "ble.h"
#include "config.h"
#include "exercices_json.h"
#include "wifi_ui.h"

namespace app {

Etat g;
robot::Programme programme;

void appliquerReglages() {
  robot::ParamsLanceur pl;
  robot::ParamsAlim pa;
  robot::construireParams(g.reg, pl, pa, g.modele);
  // configurer() garde l'état en cours (exercice, séance)
  g.lanceur.configurer(pl, pa);
  g.lanceur.cadenceForcee = (uint16_t)g.reg.cadence;
  g.lanceur.niveau = (int)g.reg.niveau;
  g.lanceur.latGlobal = g.reg.lat;
  g.roues.modele(g.modele);
  g.roues.vitesseMax(g.reg.vitesseMax);
  g.visee.limites(pl.visee);
  ble::actualiserInfos();
}

void chargerReglages() {
  robot::reglagesParDefaut(g.reg);
  Preferences p;
  if (p.begin("robot", true)) {
    robot::Reglages lu;
    if (p.getBytes("reglages", &lu, sizeof lu) == sizeof lu) {
      if (robot::validerReglages(lu)) g.reg = lu;
      else Serial.println("Réglages enregistrés invalides ou d'une autre version : valeurs par défaut");
    }
    p.end();
  }
}

// Journal : tout ce qui est écrit va sur la console série et vers l'appli.
class Journal : public Print {
 public:
  size_t write(uint8_t c) override {
    Serial.write(c);
    ble::journal(&c, 1);
    return 1;
  }
  size_t write(const uint8_t* b, size_t n) override {
    Serial.write(b, n);
    ble::journal(b, n);
    return n;
  }
};
static Journal sJournal;
Print& journal() { return sJournal; }

bool enMouvement() {
  return g.lanceur.enSeance() || g.rouesManuel || (int32_t)(g.finRoue4Manuel - millis()) > 0;
}

void instantane(robot::Instantane& e) {
  const robot::Exercice* ex = g.lanceur.exercice();
  const robot::Alimentation& a = g.lanceur.alimentation();
  uint32_t now = millis();
  e.etat = robot::nomEtat(g.lanceur.etat());
  e.urgence = g.urgence;
  if (ex) {
    e.ex = ex->n;
    e.nomEx = ex->nom;
    e.nbPas = ex->nbPas;
  }
  if (ex && g.lanceur.enSeance()) {
    const robot::Pas& p = g.lanceur.pasCourant();
    e.indexPas = g.lanceur.indexPas();
    e.pos = (p.position >= 0 && p.position < programme.nbPositions) ? programme.positions[p.position].nom : "";
    e.effet = p.effet < programme.nbEffets ? programme.effets[p.effet].nom : "";
    e.prof = robot::nomProfondeur(p.prof);
  }
  e.tirs = g.lanceur.tirs();
  e.sorties = a.sorties();
  e.cadence = g.lanceur.cadence();
  e.niveau = g.lanceur.niveau;
  e.lat = g.reg.lat;
  e.vitesse = g.reg.vitesseFacteur;
  e.defaut = a.defaut() != robot::DefautAlim::AUCUN ? robot::nomDefaut(a.defaut()) : (g.urgence ? "urgence" : "aucun");
  e.tentatives = a.tentatives();
  e.pan = g.visee.pan();
  e.tilt = g.visee.tilt();
  for (int i = 0; i < 3; i++) e.v[i] = g.roues.vitesse(i);
  e.armees = g.roues.armees();
  e.balle = g.alim.balle() ? 1 : 0;
  e.goulotte = g.alim.goulotte();
  e.sortie = g.alim.sortie();
  e.niveauBas = g.alim.niveauBas();
  e.fronts = g.alim.fronts();
  e.plateau = g.alim.sensPlateau();
  e.roue4 = g.alim.etatRoue4();
  e.tension = -1;   // pas de mesure de tension sur cette carte
  e.nfc = g.nfc.present();
  e.manuel = g.rouesManuel || (int32_t)(g.finRoue4Manuel - now) > 0 || g.viseeManuelle;
  e.ms = now;
}

std::string documentInfos() {
  robot::InfoRobot i;
  i.nom = cfg::BLE_NOM;
  i.version = cfg::FW_VERSION;
  i.build = FW_BUILD;
  i.goulotte = CAPTEUR_GOULOTTE_ACTIF != 0;
  i.tir = CAPTEUR_TIR_ACTIF != 0;
  i.niveau = CAPTEUR_NIVEAU_ACTIF != 0;
  i.nfc = NFC_ACTIF != 0;
  i.wifi = WIFI_ACTIF != 0;
  i.panMin = cfg::PAN_MIN;
  i.panMax = cfg::PAN_MAX;
  i.tiltMin = cfg::TILT_MIN;
  i.tiltMax = cfg::TILT_MAX;
  return robot::infoJson(i, g.reg, EXERCICES_JSON);
}

bool sauverReglages() {
  Preferences p;
  if (!p.begin("robot", false)) return false;
  bool ok = p.putBytes("reglages", &g.reg, sizeof g.reg) == sizeof g.reg;
  p.end();
  return ok;
}

}  // namespace app

using namespace app;

static uint32_t tPrec = 0;
static robot::EtatLanceur etatPrec = robot::EtatLanceur::ARRET;
static bool ballePrec = false;

static void majLed(uint32_t now) {
  using E = robot::EtatLanceur;
  E e = g.lanceur.etat();
  bool clign = (now / 250) % 2;
  if (g.urgence || e == E::DEFAUT) hw::led(clign ? 60 : 0, 0, 0);
  else if (!g.roues.armees()) hw::led(20, 10, 0);
  else if (e == E::ARRET) hw::led(0, 0, 15);
  else hw::led(0, 30, 0);
}

void setup() {
  Serial.begin(115200);
  delay(200);
  Serial.println();
  Serial.printf("=== Robot ping-pong : démarrage (firmware %s, %s) ===\n", cfg::FW_VERSION, FW_BUILD);

  // Sorties sûres d'abord : roue à 4 bras et plateau arrêtés, ESC à 0 (armement).
  g.alim.begin();
  if (!g.roues.begin()) Serial.println("ERREUR : DShot (RMT) non initialisé");

  chargerReglages();
  char err[120];
  g.programmeOk = robot::chargerProgramme(EXERCICES_JSON, strlen(EXERCICES_JSON), programme, err, sizeof err);
  if (!g.programmeOk) Serial.printf("ERREUR exercices.json : %s\n", err);
  g.lanceur.charger(&programme);
  appliquerReglages();
  robot::ParamsLanceur pl;
  robot::ParamsAlim pa;
  robot::construireParams(g.reg, pl, pa, g.modele);
  g.visee.begin(pl.visee, g.reg);
  if (g.programmeOk && programme.nbExercices > 0) g.lanceur.choisirExercice(programme.exercices[0].n, esp_random());

#if NFC_ACTIF
  if (g.nfc.begin()) Serial.printf("NFC : PN532 v%lu.%lu\n", (unsigned long)((g.nfc.version() >> 16) & 0xFF),
                                  (unsigned long)((g.nfc.version() >> 8) & 0xFF));
  else Serial.println("NFC : PN532 absent (vérifie SDA G16, SCL G17, 3,3 V, SW1 ON / SW2 OFF)");
#endif
#if WIFI_ACTIF
  wifiDemarrer(Serial);
#endif
#if BLE_ACTIF
  ble::demarrer();
#endif

  // Chien de garde : boucle bloquée → redémarrage (les ESC ne reçoivent plus rien → arrêt)
#if ESP_IDF_VERSION_MAJOR >= 5
  esp_task_wdt_config_t wdt = {cfg::WATCHDOG_S * 1000, 0, true};
  esp_task_wdt_reconfigure(&wdt);
#else
  esp_task_wdt_init(cfg::WATCHDOG_S, true);
#endif
  esp_task_wdt_add(nullptr);

  Serial.printf("%d exercices chargés. Armement des ESC (%lu ms)… Tape « aide ».\n",
                programme.nbExercices, (unsigned long)cfg::ESC_ARMEMENT_MS);
  tPrec = millis();
}

static void lireConsole() {
  static char ligne[96];
  static size_t n = 0;
  while (Serial.available()) {
    char c = (char)Serial.read();
    if (c == '\r') continue;
    if (c == '\n') {
      ligne[n] = 0;
      if (n) executer(ligne, journal());
      n = 0;
    } else if (n < sizeof ligne - 1) {
      ligne[n++] = c;
    }
  }
}

void loop() {
  esp_task_wdt_reset();
  uint32_t now = millis();
  float dt = (now - tPrec) / 1000.0f;
  if (dt > 0.1f) dt = 0.1f;
  tPrec = now;

  ble::boucle(now);   // d'abord : « stop » reçu par Bluetooth passe avant tout
  lireConsole();
#if WIFI_ACTIF
  wifiBoucle();
#endif

  // --- sécurité : arrêt d'urgence (option)
  if (hw::arretUrgence()) {
    if (!g.urgence) {
      g.urgence = true;
      g.lanceur.defautExterne();
      g.rouesManuel = false;
      g.roue4Manuel = robot::Roue4::ARRET;
      journal().println("ARRÊT D'URGENCE : moteurs ramenés à zéro. Relâche le bouton puis « reset ».");
    }
  }

  // --- bouton de la carte : marche / arrêt
  if (hw::boutonAppuye()) {
    if (g.lanceur.etat() == robot::EtatLanceur::ARRET) demarrer(journal());
    else arreter(journal());
  }

  // --- NFC : une face déco posée = un exercice
  int code = g.nfc.nouveauCode();
  if (code >= 0) {
    journal().printf("NFC : PP:EX%02d\n", code);
    choisirExercice(code, journal());
  } else if (code == -2) {
    journal().println("NFC : pastille sans code « PP:EXnn »");
  }

  // --- logique
  robot::EntreesAlim e = g.alim.lire();
  if (g.suivreCapteur && e.balle != ballePrec) journal().printf("capteur : %s\n", e.balle ? "balle" : "vide");
  ballePrec = e.balle;
  robot::SortiesLanceur s = g.lanceur.maj(now, e);
  robot::EtatLanceur et = g.lanceur.etat();
  if (s.alim.tir)
    journal().printf("tir %lu  pan %+.1f°  tilt %+.1f°  v %.1f/%.1f/%.1f m/s\n", (unsigned long)g.lanceur.tirs(),
                  s.consigne.pan, s.consigne.tilt, s.consigne.v[0], s.consigne.v[1], s.consigne.v[2]);
  if (et == robot::EtatLanceur::DEFAUT && etatPrec != robot::EtatLanceur::DEFAUT && !g.urgence)
    journal().printf("DÉFAUT : %s. Arrêt. Dégage puis « reset ».\n", robot::nomDefaut(g.lanceur.alimentation().defaut()));
  etatPrec = et;

  // --- roues : séance, ou test manuel limité dans le temps, sinon arrêt en rampe
  if (s.moteurs) {
    g.rouesManuel = false;
    g.roues.cibles(s.consigne.v);
  } else if (g.rouesManuel && !g.urgence && et != robot::EtatLanceur::DEFAUT &&
             now - g.tRouesManuel < cfg::TEST_ROUES_MAX_MS) {
    g.roues.cibles(g.vManuel);
  } else {
    if (g.rouesManuel) journal().println("test des roues terminé");
    g.rouesManuel = false;
    g.roues.arret();
  }

  // --- visée
  if (!s.moteurs && g.viseeManuelle) g.visee.cible(g.panManuel, g.tiltManuel);
  else g.visee.cible(s.consigne.pan, s.consigne.tilt);

  // --- roue à 4 bras et plateau
  robot::Roue4 r4 = s.alim.roue;
  if (!s.moteurs && !g.urgence && (int32_t)(g.finRoue4Manuel - now) > 0) r4 = g.roue4Manuel;
  g.alim.roue4(r4, g.reg.roue4Puissance, g.reg.tension);
  g.alim.plateau(g.urgence ? 0 : s.alim.plateau, g.reg);

  g.roues.maj(dt);
  g.visee.maj(dt, g.reg);
  majLed(now);
  delay(1);
}
