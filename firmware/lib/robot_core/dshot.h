// Trame DShot (pure, testée en natif). Le signal lui-même est produit par
// src/dshot_rmt.cpp avec le périphérique RMT de l'ESP32.
#pragma once
#include <stdint.h>

namespace robot {

// Commandes DShot (valeurs 0..47, envoyées moteur arrêté, bit télémétrie à 1).
enum CommandeDShot : uint16_t {
  DSHOT_ARRET = 0,
  DSHOT_BIP1 = 1,
  DSHOT_BIP2 = 2,
  DSHOT_BIP3 = 3,
  DSHOT_SENS_1 = 7,      // sens de rotation normal
  DSHOT_SENS_2 = 8,      // sens inversé
  DSHOT_SAUVE = 12,      // enregistre les réglages dans l'ESC
};

// Trame 16 bits : 11 bits de valeur, 1 bit télémétrie, 4 bits de CRC.
inline uint16_t dshotTrame(uint16_t valeur, bool telemetrie) {
  uint16_t p = (uint16_t)(((valeur & 0x7FF) << 1) | (telemetrie ? 1 : 0));
  uint16_t crc = (p ^ (p >> 4) ^ (p >> 8)) & 0x0F;
  return (uint16_t)((p << 4) | crc);
}

// Gaz 0..1 → valeur DShot : 0 = arrêt, 48..2047 = 0..100 %.
inline uint16_t dshotGaz(float x) {
  if (!(x > 0.0f)) return 0;
  if (x > 1.0f) x = 1.0f;
  return (uint16_t)(48 + (uint16_t)(x * 1999.0f + 0.5f));
}

// Durées d'un bit en ticks d'horloge 80 MHz : {période, haut pour 1, haut pour 0}.
struct TimingDShot { uint16_t periode, haut1, haut0; };
inline TimingDShot dshotTiming(int debit) {
  // DShot600 : bit 1,67 µs, « 1 » = 75 % haut, « 0 » = 37,5 % haut.
  uint32_t periode = 80000000UL / ((uint32_t)debit * 1000UL);
  return TimingDShot{(uint16_t)periode, (uint16_t)(periode * 3 / 4), (uint16_t)(periode * 3 / 8)};
}

}  // namespace robot
