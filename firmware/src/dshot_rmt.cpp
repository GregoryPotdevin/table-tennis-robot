#include "dshot_rmt.h"

#include <Arduino.h>
#include <driver/rmt.h>

#include "config.h"
#include "dshot.h"

namespace hw {

static portMUX_TYPE sVerrou = portMUX_INITIALIZER_UNLOCKED;
static rmt_item32_t sItems[3][16];

bool DShotRMT::begin(const int broches[3], int debit) {
  robot::TimingDShot t = robot::dshotTiming(debit);
  periode_ = t.periode;
  haut1_ = t.haut1;
  haut0_ = t.haut0;
  for (int i = 0; i < 3; i++) {
    rmt_config_t c = RMT_DEFAULT_CONFIG_TX((gpio_num_t)broches[i], (rmt_channel_t)i);
    c.clk_div = 1;   // 80 MHz : 12,5 ns par tick
    c.mem_block_num = 1;
    c.tx_config.idle_output_en = true;
    c.tx_config.idle_level = RMT_IDLE_LEVEL_LOW;
    c.tx_config.carrier_en = false;
    c.tx_config.loop_en = false;
    if (rmt_config(&c) != ESP_OK) return false;
    if (rmt_driver_install(c.channel, 0, 0) != ESP_OK) return false;
  }
  dernierRafraichi_ = millis();
  ok_ = true;
  // Cœur 0, priorité haute : le flux de trames ne dépend pas de la boucle.
  xTaskCreatePinnedToCore(tache, "dshot", 3072, this, configMAX_PRIORITIES - 2, nullptr, 0);
  return true;
}

void DShotRMT::gaz(int moteur, float g) {
  if (moteur < 0 || moteur > 2) return;
  uint16_t val = robot::dshotGaz(g);
  portENTER_CRITICAL(&sVerrou);
  valeur_[moteur] = val;
  portEXIT_CRITICAL(&sVerrou);
}

void DShotRMT::rafraichir() {
  uint32_t now = millis();
  portENTER_CRITICAL(&sVerrou);
  dernierRafraichi_ = now;
  portEXIT_CRITICAL(&sVerrou);
}

void DShotRMT::commande(int moteur, uint16_t cmd, uint8_t repetitions) {
  portENTER_CRITICAL(&sVerrou);
  cmd_ = cmd;
  cmdMoteur_ = (int8_t)moteur;
  repetitions_ = repetitions;
  portEXIT_CRITICAL(&sVerrou);
}

void DShotRMT::envoyer(int canal, uint16_t trame) {
  rmt_item32_t* it = sItems[canal];
  for (int b = 0; b < 16; b++) {
    bool un = trame & (0x8000 >> b);
    uint16_t h = un ? haut1_ : haut0_;
    it[b].level0 = 1;
    it[b].duration0 = h;
    it[b].level1 = 0;
    it[b].duration1 = periode_ - h;
  }
  rmt_write_items((rmt_channel_t)canal, it, 16, false);
}

void DShotRMT::cycle() {
  uint16_t v[3];
  uint16_t cmd = 0;
  int8_t cmdMoteur = -1;
  bool enCommande = false;
  uint32_t dernier = 0;
  portENTER_CRITICAL(&sVerrou);
  for (int i = 0; i < 3; i++) v[i] = valeur_[i];
  dernier = dernierRafraichi_;
  if (repetitions_ > 0) {
    enCommande = true;
    cmd = cmd_;
    cmdMoteur = cmdMoteur_;
    repetitions_--;
  }
  portEXIT_CRITICAL(&sVerrou);

  // Chien de garde : boucle principale bloquée → gaz à zéro.
  // Comparaison signée + lecture de dernier avant millis() pour éviter tout underflow inter-cœurs.
  if ((int32_t)(millis() - dernier) > (int32_t)cfg::DSHOT_CHIEN_GARDE_MS)
    for (uint16_t& x : v) x = 0;

  for (int i = 0; i < 3; i++) {
    uint16_t trame;
    if (enCommande && (cmdMoteur < 0 || cmdMoteur == i))
      trame = robot::dshotTrame(cmd, true);   // commandes : bit télémétrie à 1
    else if (enCommande)
      trame = robot::dshotTrame(0, false);
    else
      trame = robot::dshotTrame(v[i], false);
    envoyer(i, trame);
  }
  trames_++;
}

void DShotRMT::tache(void* arg) {
  DShotRMT* d = static_cast<DShotRMT*>(arg);
  TickType_t dernier = xTaskGetTickCount();
  const TickType_t periode = pdMS_TO_TICKS(cfg::DSHOT_PERIODE_US / 1000) ? pdMS_TO_TICKS(cfg::DSHOT_PERIODE_US / 1000) : 1;
  for (;;) {
    d->cycle();
    vTaskDelayUntil(&dernier, periode);
  }
}

}  // namespace hw
