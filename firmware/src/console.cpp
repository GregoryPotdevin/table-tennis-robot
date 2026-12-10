// Commandes texte (port série 115200 bauds, et page web si WIFI_ACTIF).
#include <Arduino.h>
#include <esp_system.h>
#include <stdlib.h>
#include <string.h>

#include "app.h"
#include "config.h"
#include "ble.h"
#include "dshot.h"

namespace app {

using robot::EtatLanceur;

static bool lireNombre(const char* s, float& v) {
  if (!s) return false;
  char* fin;
  v = strtof(s, &fin);
  return fin != s && *fin == 0;
}

static bool aLArret() { return g.lanceur.etat() == EtatLanceur::ARRET || g.lanceur.etat() == EtatLanceur::DEFAUT; }

bool choisirExercice(int n, Print& out) {
  if (!g.lanceur.choisirExercice(n, esp_random())) {
    out.printf("exercice %d inconnu\n", n);
    return false;
  }
  const robot::Exercice* e = g.lanceur.exercice();
  out.printf("exercice %d « %s » (niveau %d, %d balles/min)\n", e->n, e->nom, e->niveau, g.lanceur.cadence());
  return true;
}

bool demarrer(Print& out) {
  if (g.urgence) { out.println("arrêt d'urgence actif : relâche-le puis « reset »"); return false; }
  if (!g.roues.armees()) { out.println("ESC en cours d'armement, réessaie dans un instant"); return false; }
  if (!g.programmeOk) { out.println("exercices.json invalide : rien à lancer"); return false; }
  g.viseeManuelle = false;
  g.rouesManuel = false;
  g.finRoue4Manuel = millis();
  bool reprise = g.lanceur.etat() == EtatLanceur::PAUSE;
  if (!g.lanceur.demarrer(millis(), esp_random())) {
    out.println(g.lanceur.defaut() ? "en défaut : « reset » d'abord" : "aucun exercice choisi");
    return false;
  }
  if (reprise) {
    out.printf("reprise : exercice %d, %d balles/min\n", g.lanceur.exercice()->n, g.lanceur.cadence());
    return true;
  }
  out.printf("départ : exercice %d, %d balles/min (montée en vitesse)\n", g.lanceur.exercice()->n, g.lanceur.cadence());
  return true;
}

void pause(Print& out) {
  if (!g.lanceur.enSeance() || g.lanceur.etat() == EtatLanceur::PAUSE) {
    out.println("pas de séance en cours");
    return;
  }
  g.lanceur.pause(millis());
  out.printf("pause : plus de balle, les roues tournent encore (arrêt auto après %lu s) ; « start » pour reprendre\n",
             (unsigned long)(g.reg.pauseMax / 1000));
}

void arreter(Print& out) {
  g.lanceur.arreter();
  g.rouesManuel = false;
  g.roue4Manuel = robot::Roue4::ARRET;
  g.finRoue4Manuel = millis();
  out.println("arrêt (les roues ralentissent en rampe)");
}

void etat(Print& out) {
  const robot::Exercice* e = g.lanceur.exercice();
  const robot::Alimentation& a = g.lanceur.alimentation();
  out.printf("état : %s%s | exercice %d %s | cadence %d/min | tirs %lu\n", robot::nomEtat(g.lanceur.etat()),
             g.urgence ? " (URGENCE)" : "", e ? e->n : 0, e ? e->nom : "-", g.lanceur.cadence(),
             (unsigned long)g.lanceur.tirs());
  out.printf("visée : pan %+.1f° tilt %+.1f°\n", g.visee.pan(), g.visee.tilt());
  out.printf("roues : %.1f / %.1f / %.1f m/s (gaz %.0f/%.0f/%.0f %%)%s\n", g.roues.vitesse(0), g.roues.vitesse(1),
             g.roues.vitesse(2), g.roues.gaz(0) * 100, g.roues.gaz(1) * 100, g.roues.gaz(2) * 100,
             g.roues.armees() ? "" : " [armement]");
  out.printf("alimentation : défaut %s, essais ratés %d, pas de plateau %lu (sens %+d), latence %lu ms\n",
             robot::nomDefaut(a.defaut()), a.tentatives(), (unsigned long)a.nbPasPlateau(), a.sensPlateau(),
             (unsigned long)g.lanceur.latenceAlim());
  out.printf("capteur de passage (%s) : %s, %lu fronts | NFC : %s\n",
             g.reg.modeCapteur >= 0.5f ? "sortie" : "avant les roues", g.alim.balle() ? "balle" : "vide",
             (unsigned long)g.alim.fronts(), g.nfc.present() ? "ok" : "absent");
#if CAPTEUR_GOULOTTE_ACTIF || CAPTEUR_TIR_ACTIF
  out.printf("goulotte : %s | sortie de la tête : %s, %lu passages\n",
             g.alim.goulotte() < 0 ? "-" : g.alim.goulotte() ? "pleine" : "libre",
             g.alim.sortie() < 0 ? "-" : g.alim.sortie() ? "balle" : "libre", (unsigned long)a.sorties());
#endif
  out.printf("firmware %s (%s) | Bluetooth : %s\n", cfg::FW_VERSION, FW_BUILD,
             BLE_ACTIF ? (ble::connecte() ? "appli connectée" : "en attente") : "désactivé");
}

static void aide(Print& out) {
  out.println(
      "Commandes :\n"
      "  start | pause | stop | reset  marche (ou reprise), pause, arrêt (en rampe), effacer un défaut\n"
      "  etat | liste | ex <n>         état, exercices, choisir l'exercice n\n"
      "  cadence <n>                   balles/min (0 = celle de l'exercice)\n"
      "  niveau <1-3> | lat <-1..1> | vitesse <0.3-2>\n"
      "  vise <RVL|RV|C|CD|CDL|deg> [tilt] | vise off   visée manuelle (à l'arrêt)\n"
      "  roues <v> | roues <v1> <v2> <v3> | roues 0     test des roues en m/s (20 s max)\n"
      "  roue4 av|ar|stop [ms]         roue à 4 bras (à l'arrêt)\n"
      "  plateau + | plateau -         un pas du plateau\n"
      "  capteur [suivi]               TCRT5000 ; « suivi » affiche chaque changement\n"
      "  esc bip | esc sens <1-3> <1|2> | esc sauve     commandes DShot (roues arrêtées)\n"
      "  regles | regle <nom> <val> | sauve | usine      réglages (NVS)");
}

static void liste(Print& out) {
  for (int i = 0; i < programme.nbExercices; i++) {
    const robot::Exercice& e = programme.exercices[i];
    out.printf("  %2d  %-14s niveau %d  %2d/min  %d pas%s\n", e.n, e.nom, e.niveau, e.cadence, e.nbPas,
               e.alea == robot::ALEA_POSITION ? "  (position au hasard)"
               : e.alea == robot::ALEA_EFFET  ? "  (effet au hasard)"
               : e.alea == robot::ALEA_TOUT   ? "  (au hasard)"
                                              : "");
  }
}

static void regles(Print& out) {
  size_t n;
  const robot::EntreeReglage* t = robot::tableReglages(n);
  for (size_t i = 0; i < n; i++) {
    float v;
    robot::lireReglage(g.reg, t[i].nom, v);
    out.printf("  %-12s %9.3f   [%g..%g] %s\n", t[i].nom, v, t[i].min, t[i].max, t[i].aide);
  }
}

static void regle(const char* nom, const char* val, Print& out) {
  float v;
  if (!nom || !lireNombre(val, v)) { out.println("usage : regle <nom> <valeur>  (liste : regles)"); return; }
  if (!robot::ecrireReglage(g.reg, nom, v)) {
    const robot::EntreeReglage* e = robot::chercherReglage(nom);
    if (e) out.printf("%s : valeur hors [%g..%g]\n", nom, e->min, e->max);
    else out.printf("réglage inconnu : %s\n", nom);
    return;
  }
  appliquerReglages();
  out.printf("%s = %g (« sauve » pour le garder)\n", nom, v);
}

void executer(const char* ligneBrute, Print& out) {
  char ligne[96];
  strncpy(ligne, ligneBrute, sizeof ligne - 1);
  ligne[sizeof ligne - 1] = 0;
  char* mots[5] = {nullptr};
  int n = 0;
  char* reste = nullptr;
  for (char* m = strtok_r(ligne, " \t", &reste); m && n < 5; m = strtok_r(nullptr, " \t", &reste)) mots[n++] = m;
  if (n == 0) return;
  const char* c = mots[0];
  float v;

  if (!strcmp(c, "aide") || !strcmp(c, "?") || !strcmp(c, "help")) aide(out);
  else if (!strcmp(c, "start") || !strcmp(c, "go")) demarrer(out);
  else if (!strcmp(c, "stop")) arreter(out);
  else if (!strcmp(c, "pause")) pause(out);
  else if (!strcmp(c, "reset")) {
    if (hw::arretUrgence()) { out.println("arrêt d'urgence toujours enclenché"); return; }
    g.urgence = false;
    g.lanceur.reinitialiser();
    out.println("défaut effacé");
  } else if (!strcmp(c, "etat")) etat(out);
  else if (!strcmp(c, "liste")) liste(out);
  else if (!strcmp(c, "ex")) {
    if (lireNombre(mots[1], v)) choisirExercice((int)v, out);
    else out.println("usage : ex <n>  (liste : liste)");
  }
  else if (!strcmp(c, "cadence") || !strcmp(c, "niveau") || !strcmp(c, "lat") || !strcmp(c, "vitesse")) regle(c, mots[1], out);
  else if (!strcmp(c, "vise")) {
    if (!aLArret()) { out.println("à l'arrêt seulement"); return; }
    if (mots[1] && !strcmp(mots[1], "off")) { g.viseeManuelle = false; out.println("visée automatique"); return; }
    float pan;
    int ip = mots[1] ? programme.chercherPosition(mots[1]) : -1;
    if (ip >= 0) pan = programme.positions[ip].deg;
    else if (!lireNombre(mots[1], pan)) { out.println("usage : vise <position|degrés> [tilt]"); return; }
    float tilt = g.tiltManuel;
    if (mots[2] && !lireNombre(mots[2], tilt)) { out.println("tilt invalide"); return; }
    robot::ParamsLanceur pl; robot::ParamsAlim pa; robot::ModeleMoteur mm;
    robot::construireParams(g.reg, pl, pa, mm);
    robot::contraindreVisee(pan, tilt, pl.visee);
    g.panManuel = pan; g.tiltManuel = tilt; g.viseeManuelle = true;
    out.printf("visée pan %+.1f° tilt %+.1f° (bornes et butée appliquées)\n", pan, tilt);
  } else if (!strcmp(c, "roues")) {
    if (!aLArret() || g.lanceur.defaut() || g.urgence) { out.println("à l'arrêt, sans défaut, seulement"); return; }
    float a, b, d;
    if (n == 2 && lireNombre(mots[1], a)) { b = d = a; }
    else if (n == 4 && lireNombre(mots[1], a) && lireNombre(mots[2], b) && lireNombre(mots[3], d)) {}
    else { out.println("usage : roues <v> | roues <v1> <v2> <v3>  (m/s)"); return; }
    g.vManuel[0] = a; g.vManuel[1] = b; g.vManuel[2] = d;
    g.rouesManuel = a > 0 || b > 0 || d > 0;
    g.tRouesManuel = millis();
    out.printf("roues → %.1f / %.1f / %.1f m/s en rampe (gaz ≈ %.0f %%), arrêt auto après %lu s\n", a, b, d,
               robot::gazPourVitesse(a, g.modele) * 100, (unsigned long)(cfg::TEST_ROUES_MAX_MS / 1000));
  } else if (!strcmp(c, "roue4")) {
    if (!aLArret() || g.urgence) { out.println("à l'arrêt seulement"); return; }
    float ms = 1000;
    if (mots[2]) lireNombre(mots[2], ms);
    if (ms < 0) ms = 0;
    if (ms > 10000) ms = 10000;
    if (mots[1] && !strcmp(mots[1], "av")) g.roue4Manuel = robot::Roue4::AVANT;
    else if (mots[1] && !strcmp(mots[1], "ar")) g.roue4Manuel = robot::Roue4::ARRIERE;
    else { g.roue4Manuel = robot::Roue4::ARRET; ms = 0; }
    g.finRoue4Manuel = millis() + (uint32_t)ms;
    out.printf("roue à 4 bras : %s pendant %.0f ms\n", mots[1] ? mots[1] : "stop", ms);
  } else if (!strcmp(c, "plateau")) {
    int8_t sens = (mots[1] && mots[1][0] == '-') ? -1 : 1;
    if (g.urgence || !g.lanceur.alimentation().params().plateauPasMs) return;
    if (g.lanceur.alimentation().pasPlateauManuel(sens, millis())) out.printf("pas de plateau %+d\n", sens);
    else out.println("plateau occupé ou en défaut");
  } else if (!strcmp(c, "capteur")) {
    if (mots[1] && !strcmp(mots[1], "suivi")) g.suivreCapteur = !g.suivreCapteur;
    out.printf("TCRT5000 : %s, %lu fronts%s\n", g.alim.balle() ? "balle" : "vide", (unsigned long)g.alim.fronts(),
               g.suivreCapteur ? " (suivi actif)" : "");
  } else if (!strcmp(c, "esc")) {
    if (!aLArret() || g.roues.tournent() || g.rouesManuel) { out.println("roues arrêtées seulement"); return; }
    hw::DShotRMT& d = g.roues.dshot();
    if (mots[1] && !strcmp(mots[1], "bip")) { d.commande(-1, robot::DSHOT_BIP1, 1); out.println("bip"); }
    else if (mots[1] && !strcmp(mots[1], "sauve")) { d.commande(-1, robot::DSHOT_SAUVE, 10); out.println("réglages enregistrés dans l'ESC"); }
    else if (mots[1] && !strcmp(mots[1], "sens") && lireNombre(mots[2], v) && v >= 1 && v <= 3 && mots[3]) {
      int s = atoi(mots[3]);
      if (s != 1 && s != 2) { out.println("sens 1 ou 2"); return; }
      d.commande((int)v - 1, s == 1 ? robot::DSHOT_SENS_1 : robot::DSHOT_SENS_2, 10);
      robot::ecrireReglage(g.reg, ((int)v == 1) ? "sens_m1" : ((int)v == 2) ? "sens_m2" : "sens_m3", s == 1 ? 1.0f : -1.0f);
      ble::actualiserInfos();
      out.printf("moteur M%d : sens %d (puis « esc sauve »)\n", (int)v, s);
    } else out.println("usage : esc bip | esc sens <1-3> <1|2> | esc sauve");
  } else if (!strcmp(c, "regles")) regles(out);
  else if (!strcmp(c, "regle")) regle(mots[1], mots[2], out);
  else if (!strcmp(c, "sauve")) out.println(sauverReglages() ? "réglages enregistrés" : "échec de l'enregistrement");
  else if (!strcmp(c, "usine")) {
    robot::reglagesParDefaut(g.reg);
    appliquerReglages();
    out.println("réglages par défaut (« sauve » pour les garder)");
  } else out.printf("commande inconnue : %s (tape « aide »)\n", c);
}

}  // namespace app
