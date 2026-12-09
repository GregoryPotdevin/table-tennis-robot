// Conversions vitesse ↔ gaz et calcul des vitesses des 3 roues selon l'effet.
#pragma once
#include <stdint.h>

namespace robot {

struct ModeleMoteur {
  float kv = 1000.0f;          // tr/min par volt
  float tension = 15.0f;       // V
  float rendement = 0.85f;     // régime en charge / régime à vide
  float diametreMm = 56.0f;    // roue
  // Vitesse de surface de la roue à plein gaz (m/s).
  float vitesseMax() const;
};

float gazPourVitesse(float vitesseMs, const ModeleMoteur& m);   // 0..1
float vitessePourGaz(float gaz, const ModeleMoteur& m);         // m/s
float tourMinPourGaz(float gaz, const ModeleMoteur& m);

struct ParamsVitesse {
  float vitesseProf[3] = {7.0f, 9.0f, 11.0f};  // m/s (court, mi, long)
  float tiltProf[3] = {0.0f, 3.0f, 6.0f};      // degrés
  float vMin = 2.5f, vMax = 30.0f;             // m/s par roue
  float gainLateral = 0.25f;
  float facteur = 1.0f;                        // réglage global « vitesse »
};

// Vitesses des 3 roues (m/s ; haut, bas gauche, bas droite).
// ratio : ratios de l'effet ; base : vitesse de base (m/s) ; lat : -1..+1,
// + = bas gauche plus rapide que bas droite (sens réel de l'effet à valider).
// Si une roue dépasse vMax, les 3 sont réduites ensemble (l'effet est gardé).
void calculerVitesses(const float ratio[3], float base, float lat, const ParamsVitesse& p, float out[3]);

// Rampe : rapproche cur de cible d'au plus montee*dt (ou descente*dt).
float rampe(float cur, float cible, float dtS, float montee, float descente);

}  // namespace robot
