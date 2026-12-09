#include "visee.h"

#include <math.h>

namespace robot {

namespace {
inline float borner(float x, float a, float b) { return x < a ? a : (x > b ? b : x); }
inline float approcher(float cur, float cible, float pas) {
  if (cible > cur) return cur + pas > cible ? cible : cur + pas;
  return cur - pas < cible ? cible : cur - pas;
}
}  // namespace

void contraindreVisee(float& pan, float& tilt, const LimitesVisee& l) {
  pan = borner(pan, l.panMin, l.panMax);
  tilt = borner(tilt, l.tiltMin, l.tiltMax);
  if (fabsf(pan) > l.panGrand && tilt < l.tiltMinGrandPan) tilt = l.tiltMinGrandPan;
}

bool viseeAutorisee(float pan, float tilt, const LimitesVisee& l) {
  if (pan < l.panMin || pan > l.panMax || tilt < l.tiltMin || tilt > l.tiltMax) return false;
  return !(fabsf(pan) > l.panGrand + 1e-4f && tilt < l.tiltMinGrandPan - 1e-4f);
}

void avancerVisee(float& pan, float& tilt, float panCible, float tiltCible, float dtS, const LimitesVisee& l) {
  contraindreVisee(panCible, tiltCible, l);
  float pas = l.degParS * dtS;
  // inclinaison : ne descend pas sous la butée tant que l'orientation est grande
  float tMin = fabsf(pan) > l.panGrand ? l.tiltMinGrandPan : l.tiltMin;
  float tCible = tiltCible < tMin ? tMin : tiltCible;
  tilt = approcher(tilt, tCible, pas);
  // orientation : ne sort de ±panGrand que si l'inclinaison est déjà assez haute
  float pCible = panCible;
  if (tilt < l.tiltMinGrandPan) pCible = borner(pCible, -l.panGrand, l.panGrand);
  pan = approcher(pan, pCible, pas);
}

}  // namespace robot
