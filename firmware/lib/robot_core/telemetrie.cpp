#include "telemetrie.h"

#include <math.h>
#include <stdarg.h>
#include <stdio.h>
#include <string.h>

namespace robot {

namespace {

// Écriture bornée dans un tampon : ok() devient faux au premier débordement.
struct Ecrivain {
  char* buf;
  size_t n, pos = 0;
  bool deborde = false;
  Ecrivain(char* b, size_t taille) : buf(b), n(taille) {}
  void f(const char* fmt, ...) {
    if (deborde) return;
    va_list ap;
    va_start(ap, fmt);
    int k = vsnprintf(buf + pos, n - pos, fmt, ap);
    va_end(ap);
    if (k < 0 || (size_t)k >= n - pos) { deborde = true; return; }
    pos += (size_t)k;
  }
  void chaine(const char* s) {
    std::string t;
    echapperJson(s ? s : "", t);
    f("\"%s\"", t.c_str());
  }
  // nombre à 1 décimale, sans "-0.0" ni NaN (JSON invalide)
  void nombre(float x) {
    if (!isfinite(x)) { f("null"); return; }
    float r = roundf(x * 10.0f) / 10.0f;
    if (r == 0.0f) r = 0.0f;
    if (r == (float)(long)r) f("%ld", (long)r);
    else f("%.1f", (double)r);
  }
};

void ajouterNombre(std::string& s, float x) {
  char b[24];
  if (!isfinite(x)) { s += "null"; return; }
  snprintf(b, sizeof b, "%g", (double)x);
  s += b;
}

}  // namespace

void echapperJson(const char* s, std::string& out) {
  for (const unsigned char* p = (const unsigned char*)s; *p; p++) {
    switch (*p) {
      case '"': out += "\\\""; break;
      case '\\': out += "\\\\"; break;
      case '\n': out += "\\n"; break;
      case '\r': out += "\\r"; break;
      case '\t': out += "\\t"; break;
      default:
        if (*p < 0x20) {
          char b[8];
          snprintf(b, sizeof b, "\\u%04x", *p);
          out += b;
        } else {
          out += (char)*p;
        }
    }
  }
}

size_t formaterEtat(const Instantane& e, char* buf, size_t n) {
  if (!buf || n == 0) return 0;
  Ecrivain w(buf, n);
  w.f("{\"m\":");
  w.chaine(e.etat);
  w.f(",\"urg\":%d,\"ex\":%d,\"nom\":", e.urgence ? 1 : 0, e.ex);
  w.chaine(e.nomEx);
  w.f(",\"pas\":%d,\"np\":%d,\"pos\":", e.indexPas, e.nbPas);
  w.chaine(e.pos);
  w.f(",\"eff\":");
  w.chaine(e.effet);
  w.f(",\"prof\":");
  w.chaine(e.prof);
  w.f(",\"t\":%lu,\"so\":%lu,\"cad\":%u,\"niv\":%d,\"lat\":", (unsigned long)e.tirs, (unsigned long)e.sorties,
      (unsigned)e.cadence, e.niveau);
  w.nombre(e.lat);
  w.f(",\"vf\":");
  w.nombre(e.vitesse);
  w.f(",\"def\":");
  w.chaine(e.defaut);
  w.f(",\"ten\":%u,\"pan\":", (unsigned)e.tentatives);
  w.nombre(e.pan);
  w.f(",\"tilt\":");
  w.nombre(e.tilt);
  w.f(",\"v\":[");
  for (int i = 0; i < 3; i++) {
    if (i) w.f(",");
    w.nombre(e.v[i]);
  }
  w.f("],\"arm\":%d,\"cap\":{\"b\":%d,\"g\":%d,\"s\":%d,\"n\":%d,\"f\":%lu},\"pl\":%d,\"r4\":%d,\"V\":",
      e.armees ? 1 : 0, e.balle, e.goulotte, e.sortie, e.niveauBas, (unsigned long)e.fronts, e.plateau, e.roue4);
  if (e.tension < 0) w.f("null");
  else w.nombre(e.tension);
  w.f(",\"nfc\":%d,\"man\":%d,\"ms\":%lu}\n", e.nfc ? 1 : 0, e.manuel ? 1 : 0, (unsigned long)e.ms);
  if (w.deborde) {
    buf[0] = 0;
    return 0;
  }
  return w.pos;
}

size_t coupeUtf8(const char* s, size_t len, size_t max) {
  if (len <= max) return len;
  if (max == 0) return 0;
  size_t k = max;
  // recule tant que s[k] est un octet de continuation (10xxxxxx) : la coupe tomberait dans un caractère
  while (k > 0 && ((unsigned char)s[k] & 0xC0) == 0x80) k--;
  if (k == 0) k = max;   // pas de début de caractère trouvé (texte invalide) : coupe brute
  return k;
}

int nbMorceaux(const char* doc, size_t len, size_t taille) {
  if (taille == 0) return 0;
  int n = 0;
  size_t pos = 0;
  do {
    pos += coupeUtf8(doc + pos, len - pos, taille);
    n++;
  } while (pos < len);
  return n;
}

std::string morceau(const char* doc, size_t len, size_t taille, int k) {
  int total = nbMorceaux(doc, len, taille);
  if (k < 0 || k >= total) return std::string();
  size_t pos = 0, l = 0;
  for (int i = 0; i <= k; i++) {
    pos += l;
    l = coupeUtf8(doc + pos, len - pos, taille);
  }
  char tete[24];
  snprintf(tete, sizeof tete, "%d/%d|", k, total);
  std::string s(tete);
  s.append(doc + pos, l);
  return s;
}

std::string reglagesJson(const Reglages& r) {
  size_t n;
  const EntreeReglage* t = tableReglages(n);
  std::string s = "[";
  for (size_t i = 0; i < n; i++) {
    float v = 0;
    lireReglage(r, t[i].nom, v);
    if (i) s += ",";
    s += "{\"n\":\"";
    echapperJson(t[i].nom, s);
    s += "\",\"v\":";
    ajouterNombre(s, v);
    s += ",\"min\":";
    ajouterNombre(s, t[i].min);
    s += ",\"max\":";
    ajouterNombre(s, t[i].max);
    s += ",\"a\":\"";
    echapperJson(t[i].aide, s);
    s += "\"}";
  }
  s += "]";
  return s;
}

std::string infoJson(const InfoRobot& i, const Reglages& r, const char* programmeJson) {
  std::string s = "{\"nom\":\"";
  echapperJson(i.nom, s);
  s += "\",\"fw\":\"";
  echapperJson(i.version, s);
  s += "\",\"build\":\"";
  echapperJson(i.build, s);
  char b[160];
  snprintf(b, sizeof b, "\",\"opt\":{\"goulotte\":%d,\"tir\":%d,\"niveau\":%d,\"nfc\":%d,\"wifi\":%d},\"butees\":{\"pan\":[",
           i.goulotte, i.tir, i.niveau, i.nfc, i.wifi);
  s += b;
  ajouterNombre(s, i.panMin);
  s += ",";
  ajouterNombre(s, i.panMax);
  s += "],\"tilt\":[";
  ajouterNombre(s, i.tiltMin);
  s += ",";
  ajouterNombre(s, i.tiltMax);
  s += "]},\"reglages\":";
  s += reglagesJson(r);
  s += ",\"programme\":";
  s += (programmeJson && *programmeJson) ? programmeJson : "null";
  s += "}";
  return s;
}

}  // namespace robot
