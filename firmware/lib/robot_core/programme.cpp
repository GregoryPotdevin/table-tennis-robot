#include "programme.h"

#include <ArduinoJson.h>
#include <stdio.h>
#include <string.h>

namespace robot {

namespace {

void copier(char* dst, size_t n, const char* src) {
  if (!src) src = "";
  size_t l = strlen(src);
  if (l >= n) {
    l = n - 1;
    // ne pas couper un caractère UTF-8 en deux
    while (l > 0 && ((unsigned char)src[l] & 0xC0) == 0x80) l--;
  }
  memcpy(dst, src, l);
  dst[l] = 0;
}

bool erreur(char* err, size_t errLen, const char* fmt, const char* a = "", int b = 0) {
  if (err && errLen) snprintf(err, errLen, fmt, a, b);
  return false;
}

Aleatoire lireAleatoire(JsonVariantConst v, bool& ok) {
  ok = true;
  if (v.isNull()) return ALEA_AUCUN;
  if (v.is<bool>()) return v.as<bool>() ? ALEA_TOUT : ALEA_AUCUN;
  const char* s = v.as<const char*>();
  if (!s) { ok = false; return ALEA_AUCUN; }
  if (!strcmp(s, "position")) return ALEA_POSITION;
  if (!strcmp(s, "effet")) return ALEA_EFFET;
  if (!strcmp(s, "tout") || !strcmp(s, "oui")) return ALEA_TOUT;
  if (!strcmp(s, "") || !strcmp(s, "non")) return ALEA_AUCUN;
  ok = false;
  return ALEA_AUCUN;
}

}  // namespace

int profondeurDepuisNom(const char* nom) {
  if (!nom) return -1;
  if (!strcmp(nom, "court")) return PROF_COURT;
  if (!strcmp(nom, "mi")) return PROF_MI;
  if (!strcmp(nom, "long")) return PROF_LONG;
  return -1;
}

const char* nomProfondeur(uint8_t prof) {
  static const char* noms[] = {"court", "mi", "long"};
  return prof < NB_PROF ? noms[prof] : "?";
}

int Programme::chercherPosition(const char* nom) const {
  for (int i = 0; i < nbPositions; i++)
    if (!strcmp(positions[i].nom, nom)) return i;
  return -1;
}

int Programme::chercherEffet(const char* nom) const {
  for (int i = 0; i < nbEffets; i++)
    if (!strcmp(effets[i].nom, nom)) return i;
  return -1;
}

const Exercice* Programme::parNumero(int n) const {
  for (int i = 0; i < nbExercices; i++)
    if (exercices[i].n == n) return &exercices[i];
  return nullptr;
}

const Exercice* Programme::parCode(const char* code) const {
  for (int i = 0; i < nbExercices; i++)
    if (!strcmp(exercices[i].code, code)) return &exercices[i];
  return nullptr;
}

bool chargerProgramme(const char* json, size_t longueur, Programme& p, char* err, size_t errLen) {
  JsonDocument doc;
  DeserializationError e = deserializeJson(doc, json, longueur);
  if (e) return erreur(err, errLen, "JSON invalide : %s", e.c_str());

  p.nbPositions = p.nbEffets = p.nbExercices = 0;

  for (JsonPairConst kv : doc["positions"].as<JsonObjectConst>()) {
    const char* k = kv.key().c_str();
    if (k[0] == '_') continue;
    if (!kv.value().is<float>()) return erreur(err, errLen, "position %s : angle manquant", k);
    if (p.nbPositions >= MAX_POSITIONS) return erreur(err, errLen, "trop de positions%s", "");
    Position& pos = p.positions[p.nbPositions++];
    copier(pos.nom, sizeof pos.nom, k);
    pos.deg = kv.value().as<float>();
  }

  for (JsonPairConst kv : doc["effets"].as<JsonObjectConst>()) {
    const char* k = kv.key().c_str();
    if (k[0] == '_') continue;
    JsonArrayConst a = kv.value().as<JsonArrayConst>();
    if (a.size() != 3) return erreur(err, errLen, "effet %s : il faut 3 ratios", k);
    if (p.nbEffets >= MAX_EFFETS) return erreur(err, errLen, "trop d'effets%s", "");
    Effet& ef = p.effets[p.nbEffets++];
    copier(ef.nom, sizeof ef.nom, k);
    for (int i = 0; i < 3; i++) {
      ef.r[i] = a[i].as<float>();
      if (!(ef.r[i] > 0.0f && ef.r[i] < 3.0f)) return erreur(err, errLen, "effet %s : ratio hors 0..3", k);
    }
  }
  if (p.nbEffets == 0) return erreur(err, errLen, "aucun effet%s", "");

  for (JsonObjectConst ex : doc["exercices"].as<JsonArrayConst>()) {
    if (p.nbExercices >= MAX_EXERCICES) return erreur(err, errLen, "trop d'exercices%s", "");
    Exercice& x = p.exercices[p.nbExercices];
    memset(&x, 0, sizeof x);
    int n = ex["n"] | -1;
    if (n < 0 || n > 255) return erreur(err, errLen, "exercice sans numéro%s", "");
    x.n = (uint8_t)n;
    char codeDefaut[12];
    snprintf(codeDefaut, sizeof codeDefaut, "PP:EX%02d", n);
    copier(x.code, sizeof x.code, ex["code"] | (const char*)codeDefaut);
    copier(x.nom, sizeof x.nom, ex["nom"] | "");
    x.niveau = (uint8_t)(ex["niveau"] | 1);
    int cad = ex["cadence"] | 0;
    if (cad <= 0 || cad > 200) return erreur(err, errLen, "exercice %s%d : cadence invalide", "", n);
    x.cadence = (uint16_t)cad;
    bool ok;
    x.alea = lireAleatoire(ex["aleatoire"], ok);
    if (!ok) return erreur(err, errLen, "exercice %s%d : « aleatoire » inconnu", "", n);

    for (JsonObjectConst s : ex["sequence"].as<JsonArrayConst>()) {
      if (x.nbPas >= MAX_PAS) return erreur(err, errLen, "exercice %s%d : séquence trop longue", "", n);
      Pas& pas = x.pas[x.nbPas++];
      JsonVariantConst vpos = s["pos"];
      if (vpos.is<const char*>()) {
        int ip = p.chercherPosition(vpos.as<const char*>());
        if (ip < 0) return erreur(err, errLen, "position inconnue : %s (exercice %d)", vpos.as<const char*>(), n);
        pas.position = (int8_t)ip;
        pas.panDeg = p.positions[ip].deg;
      } else if (vpos.is<float>()) {
        pas.position = -1;
        pas.panDeg = vpos.as<float>();
      } else {
        return erreur(err, errLen, "exercice %s%d : « pos » manquant", "", n);
      }
      const char* ef = s["effet"] | "plat";
      int ie = p.chercherEffet(ef);
      if (ie < 0) return erreur(err, errLen, "effet inconnu : %s (exercice %d)", ef, n);
      pas.effet = (uint8_t)ie;
      const char* pr = s["prof"] | "long";
      int ipr = profondeurDepuisNom(pr);
      if (ipr < 0) return erreur(err, errLen, "profondeur inconnue : %s (exercice %d)", pr, n);
      pas.prof = (uint8_t)ipr;
      float lat = s["lat"] | 0.0f;
      pas.lat = lat < -1.0f ? -1.0f : (lat > 1.0f ? 1.0f : lat);
    }
    if (x.nbPas == 0) return erreur(err, errLen, "exercice %s%d : séquence vide", "", n);
    if (p.parNumero(n)) return erreur(err, errLen, "exercice %s%d en double", "", n);
    p.nbExercices++;
  }
  if (p.nbExercices == 0) return erreur(err, errLen, "aucun exercice%s", "");
  if (err && errLen) err[0] = 0;
  return true;
}

}  // namespace robot
