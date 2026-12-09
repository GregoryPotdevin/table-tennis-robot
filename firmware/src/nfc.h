// Lecteur NFC PN532 (I2C, G16/G17) : lit le code « PP:EXnn » de la pastille
// NTAG215 de la face déco. Tourne dans sa propre tâche FreeRTOS (cœur 0) :
// les attentes I2C ne bloquent jamais la boucle principale.
#pragma once
#include <stdint.h>

namespace hw {

class LecteurNfc {
 public:
  bool begin();
  // Numéro d'exercice lu depuis le dernier appel (nouvelle pastille posée),
  // -1 sinon, -2 si une pastille illisible / sans code a été posée.
  int nouveauCode();
  bool present() const { return ok_; }
  uint32_t version() const { return version_; }

 private:
  static void tache(void* arg);
  void boucle();
  volatile bool ok_ = false;
  volatile int code_ = -1;
  uint32_t version_ = 0;
};

}  // namespace hw
