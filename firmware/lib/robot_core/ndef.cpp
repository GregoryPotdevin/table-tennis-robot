#include "ndef.h"

#include <string.h>

namespace robot {

namespace {

// Premier enregistrement texte d'un message NDEF ; renvoie la longueur copiée.
size_t texteDuMessage(const uint8_t* m, size_t len, char* texte, size_t texteLen) {
  size_t i = 0;
  while (i < len) {
    uint8_t h = m[i++];
    bool sr = h & 0x10, il = h & 0x08, me = h & 0x40;
    uint8_t tnf = h & 0x07;
    if (i >= len) return 0;
    uint8_t typeLen = m[i++];
    uint32_t payLen;
    if (sr) {
      if (i >= len) return 0;
      payLen = m[i++];
    } else {
      if (i + 4 > len) return 0;
      payLen = ((uint32_t)m[i] << 24) | ((uint32_t)m[i + 1] << 16) | ((uint32_t)m[i + 2] << 8) | m[i + 3];
      i += 4;
    }
    uint8_t idLen = 0;
    if (il) {
      if (i >= len) return 0;
      idLen = m[i++];
    }
    if (i + typeLen + idLen > len) return 0;
    const uint8_t* type = m + i;
    i += typeLen + idLen;
    if (payLen > len - i) return 0;
    const uint8_t* pay = m + i;
    i += payLen;
    if (tnf == 0x01 && typeLen == 1 && type[0] == 'T' && payLen >= 1) {
      uint8_t langLen = pay[0] & 0x3F;
      if (1u + langLen > payLen) return 0;
      size_t n = payLen - 1 - langLen;
      if (n >= texteLen) n = texteLen - 1;
      memcpy(texte, pay + 1 + langLen, n);
      texte[n] = 0;
      return n;
    }
    if (me) break;
  }
  return 0;
}

}  // namespace

size_t lireTexteNdef(const uint8_t* mem, size_t len, char* texte, size_t texteLen) {
  if (!mem || !texte || texteLen == 0) return 0;
  texte[0] = 0;
  size_t i = 0;
  while (i < len) {
    uint8_t t = mem[i++];
    if (t == 0x00) continue;   // TLV nul
    if (t == 0xFE) break;      // fin
    if (i >= len) break;
    uint32_t l = mem[i++];
    if (l == 0xFF) {
      if (i + 2 > len) break;
      l = ((uint32_t)mem[i] << 8) | mem[i + 1];
      i += 2;
    }
    if (t == 0x03) {
      size_t dispo = len - i;
      return texteDuMessage(mem + i, l < dispo ? l : dispo, texte, texteLen);
    }
    i += l;
  }
  return 0;
}

int numeroDepuisCode(const char* s) {
  if (!s) return -1;
  const char* p = strstr(s, "PP:EX");
  if (!p) return -1;
  p += 5;
  int n = 0, chiffres = 0;
  while (*p >= '0' && *p <= '9' && chiffres < 4) {
    n = n * 10 + (*p - '0');
    p++;
    chiffres++;
  }
  if (chiffres == 0 || chiffres > 3) return -1;
  return n;
}

int lireCodeExercice(const uint8_t* mem, size_t len) {
  char texte[64];
  if (lireTexteNdef(mem, len, texte, sizeof texte) > 0) {
    int n = numeroDepuisCode(texte);
    if (n >= 0) return n;
  }
  // Repli : code écrit en brut (sans NDEF)
  for (size_t i = 0; i + 6 <= len; i++) {
    if (memcmp(mem + i, "PP:EX", 5) == 0) {
      size_t n = len - i < sizeof texte - 1 ? len - i : sizeof texte - 1;
      memcpy(texte, mem + i, n);
      texte[n] = 0;
      return numeroDepuisCode(texte);
    }
  }
  return -1;
}

}  // namespace robot
