// DShot300/600 vers l'ESC 4-en-1 (AM32) avec le périphérique RMT de l'ESP32-S3.
// Une tâche FreeRTOS envoie une trame par ms à chaque moteur. Si la boucle
// principale ne rafraîchit plus les consignes (blocage), la tâche envoie 0.
#pragma once
#include <stdint.h>

namespace hw {

class DShotRMT {
 public:
  bool begin(const int broches[3], int debit);
  void gaz(int moteur, float g);    // 0..1
  void rafraichir();                // à appeler à chaque tour de boucle
  // Commande DShot (0..47), répétée, moteurs arrêtés seulement. moteur -1 = tous.
  void commande(int moteur, uint16_t cmd, uint8_t repetitions = 10);
  bool commandeEnCours() const { return repetitions_ > 0; }
  uint32_t trames() const { return trames_; }

 private:
  static void tache(void* arg);
  void cycle();
  void envoyer(int canal, uint16_t trame);

  bool ok_ = false;
  uint16_t periode_ = 0, haut1_ = 0, haut0_ = 0;
  volatile uint16_t valeur_[3] = {0, 0, 0};
  volatile uint32_t dernierRafraichi_ = 0;
  volatile uint16_t cmd_ = 0;
  volatile int8_t cmdMoteur_ = -1;
  volatile uint8_t repetitions_ = 0;
  volatile uint32_t trames_ = 0;
};

}  // namespace hw
