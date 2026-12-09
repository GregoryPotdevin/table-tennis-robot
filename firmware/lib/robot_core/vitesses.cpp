#include "vitesses.h"

namespace robot {

static constexpr float PI_F = 3.14159265f;

float ModeleMoteur::vitesseMax() const {
  float trs = kv * tension * rendement / 60.0f;       // tours par seconde
  return trs * PI_F * diametreMm / 1000.0f;
}

float gazPourVitesse(float v, const ModeleMoteur& m) {
  float vmax = m.vitesseMax();
  if (!(v > 0.0f) || !(vmax > 0.0f)) return 0.0f;
  float g = v / vmax;
  return g > 1.0f ? 1.0f : g;
}

float vitessePourGaz(float g, const ModeleMoteur& m) {
  if (!(g > 0.0f)) return 0.0f;
  return (g > 1.0f ? 1.0f : g) * m.vitesseMax();
}

float tourMinPourGaz(float g, const ModeleMoteur& m) {
  if (!(g > 0.0f)) return 0.0f;
  return (g > 1.0f ? 1.0f : g) * m.kv * m.tension * m.rendement;
}

void calculerVitesses(const float ratio[3], float base, float lat, const ParamsVitesse& p, float out[3]) {
  if (lat < -1.0f) lat = -1.0f;
  if (lat > 1.0f) lat = 1.0f;
  float b = base * p.facteur;
  out[0] = b * ratio[0];
  out[1] = b * ratio[1] * (1.0f + lat * p.gainLateral);
  out[2] = b * ratio[2] * (1.0f - lat * p.gainLateral);
  float mx = out[0];
  for (int i = 1; i < 3; i++) if (out[i] > mx) mx = out[i];
  if (mx > p.vMax && mx > 0.0f) {
    float k = p.vMax / mx;
    for (int i = 0; i < 3; i++) out[i] *= k;
  }
  for (int i = 0; i < 3; i++) {
    if (out[i] < p.vMin) out[i] = p.vMin;
    if (out[i] > p.vMax) out[i] = p.vMax;
  }
}

float rampe(float cur, float cible, float dtS, float montee, float descente) {
  if (cible > cur) {
    float n = cur + montee * dtS;
    return n > cible ? cible : n;
  }
  float n = cur - descente * dtS;
  return n < cible ? cible : n;
}

}  // namespace robot
