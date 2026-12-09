// Visée : bornes et butée logicielle orientation/inclinaison, mouvement en rampe (pur).
#pragma once

namespace robot {

struct LimitesVisee {
  float panMin = -20.0f, panMax = 20.0f;
  float tiltMin = -15.0f, tiltMax = 20.0f;
  float panGrand = 15.0f;          // au-delà de ±panGrand…
  float tiltMinGrandPan = -12.0f;  // …l'inclinaison reste ≥ cette valeur
  float degParS = 200.0f;          // vitesse des consignes servo
};

// Borne une consigne et applique la butée (l'inclinaison est relevée si besoin).
void contraindreVisee(float& pan, float& tilt, const LimitesVisee& l);

// Vrai si la position respecte bornes et butée.
bool viseeAutorisee(float pan, float tilt, const LimitesVisee& l);

// Avance la consigne courante vers la cible, au plus degParS × dt par axe.
// L'inclinaison passe d'abord : l'orientation ne dépasse ±panGrand que si
// l'inclinaison courante est déjà ≥ tiltMinGrandPan, et l'inclinaison ne
// descend sous tiltMinGrandPan que si l'orientation est revenue dans ±panGrand.
void avancerVisee(float& pan, float& tilt, float panCible, float tiltCible, float dtS, const LimitesVisee& l);

}  // namespace robot
