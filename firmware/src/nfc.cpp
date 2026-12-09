#include "nfc.h"

#include <Adafruit_PN532.h>
#include <Arduino.h>
#include <Wire.h>
#include <string.h>

#include "config.h"
#include "ndef.h"

namespace hw {

static Adafruit_PN532* sPn = nullptr;
static portMUX_TYPE sVerrou = portMUX_INITIALIZER_UNLOCKED;

bool LecteurNfc::begin() {
  Wire.begin(cfg::PIN_I2C_SDA, cfg::PIN_I2C_SCL, cfg::I2C_FREQ_HZ);
  // 255 = pas de broche IRQ ni RESET câblée : la lib interroge l'octet RDY en I2C.
  sPn = new Adafruit_PN532(255, 255, &Wire);
  if (!sPn->begin()) return false;
  version_ = sPn->getFirmwareVersion();
  if (!version_) return false;
  sPn->SAMConfig();
  sPn->setPassiveActivationRetries(0x02);   // réponse rapide s'il n'y a pas de pastille
  ok_ = true;
  xTaskCreatePinnedToCore(tache, "nfc", 4096, this, 1, nullptr, 0);
  return true;
}

int LecteurNfc::nouveauCode() {
  portENTER_CRITICAL(&sVerrou);
  int c = code_;
  code_ = -1;
  portEXIT_CRITICAL(&sVerrou);
  return c;
}

void LecteurNfc::tache(void* arg) { static_cast<LecteurNfc*>(arg)->boucle(); }

void LecteurNfc::boucle() {
  uint8_t dernierUid[7] = {0};
  uint8_t dernierLen = 0;
  int absences = 0;
  for (;;) {
    vTaskDelay(pdMS_TO_TICKS(cfg::NFC_PERIODE_MS));
    uint8_t uid[7] = {0}, len = 0;
    bool vu = sPn->readPassiveTargetID(PN532_MIFARE_ISO14443A, uid, &len, cfg::NFC_TIMEOUT_MS);
    if (!vu || len == 0 || len > 7) {
      // pastille retirée (2 lectures vides) : la même pourra relancer son exercice
      if (++absences >= 2) dernierLen = 0;
      continue;
    }
    absences = 0;
    if (len == dernierLen && memcmp(uid, dernierUid, len) == 0) continue;   // déjà traitée
    memcpy(dernierUid, uid, len);
    dernierLen = len;

    // NTAG215 : mémoire utilisateur à partir de la page 4 ; 16 pages suffisent
    uint8_t mem[64];
    bool lu = true;
    for (int p = 0; p < 16 && lu; p++) lu = sPn->ntag2xx_ReadPage(4 + p, mem + 4 * p) != 0;
    if (!lu) {   // lecture interrompue (pastille encore en approche) : on réessaie
      dernierLen = 0;
      continue;
    }
    int n = robot::lireCodeExercice(mem, sizeof mem);
    portENTER_CRITICAL(&sVerrou);
    code_ = n >= 0 ? n : -2;
    portEXIT_CRITICAL(&sVerrou);
  }
}

}  // namespace hw
