#include "materiel.h"

#include <Arduino.h>
#include <ESP32Servo.h>
#include <driver/gpio.h>
#include <driver/rmt.h>

#include "config.h"

namespace hw {

// ============================================================== roues
bool Roues::begin() {
  const int broches[3] = {cfg::PIN_ESC_M1, cfg::PIN_ESC_M2, cfg::PIN_ESC_M3};
  tDebut_ = millis();
  return dshot_.begin(broches, cfg::DSHOT_DEBIT);   // envoie 0 dès maintenant : armement
}

bool Roues::armees() const {
  if (!armees_ && millis() - tDebut_ >= cfg::ESC_ARMEMENT_MS) armees_ = true;
  return armees_;
}

void Roues::cibles(const float v[3]) {
  for (int i = 0; i < 3; i++) cible_[i] = v[i] < 0 ? 0 : (v[i] > vMax_ ? vMax_ : v[i]);
}

void Roues::arret() {
  for (float& c : cible_) c = 0;
}

bool Roues::tournent() const { return cur_[0] > 0 || cur_[1] > 0 || cur_[2] > 0; }

float Roues::gaz(int roue) const {
  // sous 1 m/s (fin de rampe de descente) : 0, l'ESC laisse le moteur ralentir seul
  return cur_[roue] < 1.0f ? 0.0f : robot::gazPourVitesse(cur_[roue], modele_);
}

void Roues::maj(float dtS) {
  bool ok = armees();
  for (int i = 0; i < 3; i++) {
    float c = ok ? cible_[i] : 0.0f;
    cur_[i] = robot::rampe(cur_[i], c, dtS, cfg::RAMPE_MONTEE_MS_PAR_S, cfg::RAMPE_DESCENTE_MS_PAR_S);
    dshot_.gaz(cfg::MOTEUR_DE_ROUE[i], gaz(i));
  }
  dshot_.rafraichir();
}

// ============================================================== visée
static Servo sPan, sTilt;

static int versUs(float deg, float centre, float usParDeg) {
  float us = centre + deg * usParDeg;
  if (us < cfg::SERVO_US_MIN) us = cfg::SERVO_US_MIN;
  if (us > cfg::SERVO_US_MAX) us = cfg::SERVO_US_MAX;
  return (int)(us + 0.5f);
}

void Visee::begin(const robot::LimitesVisee& l, const robot::Reglages& r) {
  lim_ = l;
  sPan.setPeriodHertz(50);
  sTilt.setPeriodHertz(50);
  int usPan = versUs(pan_, r.panCentreUs, r.panUsParDeg);
  int usTilt = versUs(tilt_, r.tiltCentreUs, r.tiltUsParDeg);
  // Pré-positionner au centre calibré avant et juste après attach() (ESP32Servo ignore write avant attach).
  sPan.writeMicroseconds(usPan);
  sTilt.writeMicroseconds(usTilt);
  sPan.attach(cfg::PIN_SERVO_PAN, (int)cfg::SERVO_US_MIN, (int)cfg::SERVO_US_MAX);
  sTilt.attach(cfg::PIN_SERVO_TILT, (int)cfg::SERVO_US_MIN, (int)cfg::SERVO_US_MAX);
  sPan.writeMicroseconds(usPan);
  sTilt.writeMicroseconds(usTilt);
}

void Visee::maj(float dtS, const robot::Reglages& r) {
  robot::avancerVisee(pan_, tilt_, panC_, tiltC_, dtS, lim_);
  sPan.writeMicroseconds(versUs(pan_, r.panCentreUs, r.panUsParDeg));
  sTilt.writeMicroseconds(versUs(tilt_, r.tiltCentreUs, r.tiltUsParDeg));
}

// ============================================================== alimentation
static ESP32PWM sIn1, sIn2;
static Servo sPlateau;
static portMUX_TYPE sVerrouCapteur = portMUX_INITIALIZER_UNLOCKED;
static volatile uint16_t sMontants = 0, sDescendants = 0;
static volatile bool sBalle = false;
static volatile uint32_t sFronts = 0;

static inline bool balleVue(int niveau) { return cfg::TCRT_BALLE_NIVEAU_BAS ? niveau == 0 : niveau != 0; }

static void IRAM_ATTR isrTcrt() {
  bool b = balleVue(gpio_get_level((gpio_num_t)cfg::PIN_TCRT_PASSAGE));
  portENTER_CRITICAL_ISR(&sVerrouCapteur);
  if (b && !sBalle) sMontants++;
  if (!b && sBalle) sDescendants++;
  sBalle = b;
  sFronts++;
  portEXIT_CRITICAL_ISR(&sVerrouCapteur);
}

#if CAPTEUR_TIR_ACTIF
static volatile uint16_t sSortieMontants = 0;
static inline bool sortieVue(int niveau) { return cfg::TCRT_TIR_NIVEAU_BAS ? niveau == 0 : niveau != 0; }
static void IRAM_ATTR isrTir() {
  static bool prec = false;
  bool b = sortieVue(gpio_get_level((gpio_num_t)cfg::PIN_TCRT_TIR));
  portENTER_CRITICAL_ISR(&sVerrouCapteur);
  if (b && !prec) sSortieMontants++;
  prec = b;
  portEXIT_CRITICAL_ISR(&sVerrouCapteur);
}
#endif

void AlimMateriel::begin() {
  // DRV8871 : les deux entrées à 0 = roue libre ; PWM 20 kHz hors audible
  sIn1.attachPin(cfg::PIN_DRV_IN1, cfg::ROUE4_PWM_HZ, 10);
  sIn2.attachPin(cfg::PIN_DRV_IN2, cfg::ROUE4_PWM_HZ, 10);
  sIn1.writeScaled(0.0);
  sIn2.writeScaled(0.0);
  sPlateau.setPeriodHertz(50);
  pinMode(cfg::PIN_SERVO_PLATEAU, OUTPUT);   // pas d'impulsion = treuil immobile
  digitalWrite(cfg::PIN_SERVO_PLATEAU, LOW);

  // INPUT_PULLUP : évite une broche flottante (avalanches d'ISR) si le module LM393 est débranché ou collecteur ouvert.
  pinMode(cfg::PIN_TCRT_PASSAGE, INPUT_PULLUP);
  sBalle = balleVue(digitalRead(cfg::PIN_TCRT_PASSAGE));
  attachInterrupt(digitalPinToInterrupt(cfg::PIN_TCRT_PASSAGE), isrTcrt, CHANGE);
#if CAPTEUR_GOULOTTE_ACTIF
  pinMode(cfg::PIN_TCRT_GOULOTTE, INPUT_PULLUP);
#endif
#if CAPTEUR_TIR_ACTIF
  pinMode(cfg::PIN_TCRT_TIR, INPUT_PULLUP);
  attachInterrupt(digitalPinToInterrupt(cfg::PIN_TCRT_TIR), isrTir, CHANGE);
#endif
#if CAPTEUR_NIVEAU_ACTIF
  pinMode(cfg::PIN_NIVEAU_BAS, INPUT_PULLUP);
#endif
}

void AlimMateriel::roue4(robot::Roue4 r, float p, float tensionBus) {
  float pMax = (tensionBus > 12.0f) ? (12.0f / tensionBus) : 1.0f;
  if (p < 0) p = 0;
  if (p > pMax) p = pMax;   // JGA25 12 V : jamais plus que 12 V moyens (100 % sous 12 V, 80 % sous 15 V)
  roue4_ = r == robot::Roue4::AVANT ? 1 : r == robot::Roue4::ARRIERE ? -1 : 0;
  switch (r) {
    case robot::Roue4::AVANT: sIn2.writeScaled(0.0); sIn1.writeScaled(p); break;
    case robot::Roue4::ARRIERE: sIn1.writeScaled(0.0); sIn2.writeScaled(p); break;
    default: sIn1.writeScaled(0.0); sIn2.writeScaled(0.0); break;   // roue libre, pas de frein
  }
}

void AlimMateriel::plateau(int8_t sens, const robot::Reglages& r) {
  if (sens == sensPlateau_) return;
  sensPlateau_ = sens;
  if (sens == 0) {
    // Détaché : plus d'impulsions, un servo 360° ne flue pas autour du neutre.
    if (sPlateau.attached()) sPlateau.detach();
    pinMode(cfg::PIN_SERVO_PLATEAU, OUTPUT);
    digitalWrite(cfg::PIN_SERVO_PLATEAU, LOW);
    return;
  }
  if (!sPlateau.attached()) sPlateau.attach(cfg::PIN_SERVO_PLATEAU, 500, 2500);
  sPlateau.writeMicroseconds((int)(r.plateauNeutreUs + sens * r.plateauDeltaUs));
}

robot::EntreesAlim AlimMateriel::lire() {
  robot::EntreesAlim e;
  portENTER_CRITICAL(&sVerrouCapteur);
  e.montants = sMontants;
  e.descendants = sDescendants;
  sMontants = sDescendants = 0;
  portEXIT_CRITICAL(&sVerrouCapteur);
  e.balle = balleVue(digitalRead(cfg::PIN_TCRT_PASSAGE));
  e.goulottePleine = goulotte();
#if CAPTEUR_TIR_ACTIF
  portENTER_CRITICAL(&sVerrouCapteur);
  e.sortieMontants = sSortieMontants;
  sSortieMontants = 0;
  portEXIT_CRITICAL(&sVerrouCapteur);
  e.sortie = sortie();
#endif
#if CAPTEUR_NIVEAU_ACTIF
  e.niveauBas = digitalRead(cfg::PIN_NIVEAU_BAS) == (cfg::NIVEAU_BAS_NIVEAU_BAS ? LOW : HIGH);
#endif
  return e;
}

bool AlimMateriel::balle() const { return balleVue(digitalRead(cfg::PIN_TCRT_PASSAGE)); }

int8_t AlimMateriel::goulotte() const {
#if CAPTEUR_GOULOTTE_ACTIF
  return digitalRead(cfg::PIN_TCRT_GOULOTTE) == (cfg::CAPTEUR_GOULOTTE_PLEINE_NIVEAU_BAS ? LOW : HIGH) ? 1 : 0;
#else
  return -1;
#endif
}

int8_t AlimMateriel::sortie() const {
#if CAPTEUR_TIR_ACTIF
  return sortieVue(digitalRead(cfg::PIN_TCRT_TIR)) ? 1 : 0;
#else
  return -1;
#endif
}

int8_t AlimMateriel::niveauBas() const {
#if CAPTEUR_NIVEAU_ACTIF
  return digitalRead(cfg::PIN_NIVEAU_BAS) == (cfg::NIVEAU_BAS_NIVEAU_BAS ? LOW : HIGH) ? 1 : 0;
#else
  return -1;
#endif
}
uint32_t AlimMateriel::fronts() const { return sFronts; }

// ============================================================== sécurité, bouton, LED
bool arretUrgence() {
#if ARRET_URGENCE_ACTIF
  static bool init = false;
  if (!init) { pinMode(cfg::PIN_ARRET_URGENCE, INPUT_PULLUP); init = true; }
  return digitalRead(cfg::PIN_ARRET_URGENCE) == HIGH;   // contact NF ouvert (ou fil coupé)
#else
  return false;
#endif
}

bool boutonAppuye() {
#if BOUTON_ACTIF
  static bool init = false, prec = false;
  static uint32_t tChange = 0;
  if (!init) { pinMode(cfg::PIN_BOUTON, INPUT_PULLUP); init = true; }
  bool b = digitalRead(cfg::PIN_BOUTON) == LOW;
  uint32_t now = millis();
  if (b != prec && now - tChange > 40) {
    prec = b;
    tChange = now;
    return b;
  }
#endif
  return false;
}

void led(uint8_t r, uint8_t g, uint8_t b) {
#if LED_ACTIF
  static bool init = false;
  static rmt_item32_t it[24];
  const rmt_channel_t canal = RMT_CHANNEL_3;   // 0..2 = DShot
  if (!init) {
    rmt_config_t c = RMT_DEFAULT_CONFIG_TX((gpio_num_t)cfg::PIN_LED, canal);
    c.clk_div = 2;   // 25 ns
    if (rmt_config(&c) != ESP_OK || rmt_driver_install(canal, 0, 0) != ESP_OK) return;
    init = true;
  }
  uint32_t grb = ((uint32_t)g << 16) | ((uint32_t)r << 8) | b;
  for (int i = 0; i < 24; i++) {
    bool un = grb & (1u << (23 - i));
    it[i].level0 = 1;
    it[i].duration0 = un ? 32 : 16;
    it[i].level1 = 0;
    it[i].duration1 = un ? 18 : 34;
  }
  rmt_write_items(canal, it, 24, true);
#else
  (void)r; (void)g; (void)b;
#endif
}

}  // namespace hw
