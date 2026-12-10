// Configuration du robot lance-balles : broches, options et constantes physiques.
// Tout ce qui dépend du câblage ou de la mécanique est ici. Les valeurs
// « à étalonner » se règlent aussi à chaud par la console (commande `regle`)
// et sont gardées en mémoire (NVS) : voir firmware/README.md.
//
// Ce fichier est du C++ pur (pas d'Arduino) : il est aussi utilisé par les
// tests natifs.
#pragma once
#include <stdint.h>

// ---------------------------------------------------------------------------
// Options (0 = désactivé). Peuvent être forcées par -D dans platformio.ini.
// ---------------------------------------------------------------------------
#ifndef BLE_ACTIF
#define BLE_ACTIF 1             // Bluetooth LE (appli web, « PingPongBot ») : voir src/ble.cpp
#endif
#ifndef WIFI_ACTIF
#define WIFI_ACTIF 0            // petite page web en point d'accès Wi-Fi
#endif
#ifndef ARRET_URGENCE_ACTIF
#define ARRET_URGENCE_ACTIF 0   // entrée NF d'arrêt d'urgence (v0.5-v0.8 ; en v0.9 l'interrupteur coupe tout)
#endif
#ifndef CAPTEUR_GOULOTTE_ACTIF
#define CAPTEUR_GOULOTTE_ACTIF 0  // TCRT5000 « goulotte pleine » (à venir) : pilote le plateau du seau
#endif
#ifndef CAPTEUR_TIR_ACTIF
#define CAPTEUR_TIR_ACTIF 1     // TCRT5000 « tir » à la sortie de la tête (v0.9, étape « Capteur de tir ») : confirmation, comptage, bourrage.
                                // Sans ce capteur câblé sur G11, remets 0 (sinon chaque tir est compté comme raté).
#endif
#ifndef CAPTEUR_NIVEAU_ACTIF
#define CAPTEUR_NIVEAU_ACTIF 0  // TCRT5000 « niveau bas » dans le seau (prévu « plus tard »)
#endif
#ifndef LED_ACTIF
#define LED_ACTIF 0             // LED WS2812 d'état (option)
#endif
#ifndef BOUTON_ACTIF
#define BOUTON_ACTIF 1          // bouton BOOT de la carte = marche / arrêt
#endif
#ifndef NFC_ACTIF
#define NFC_ACTIF 1
#endif

#ifndef FW_BUILD
#define FW_BUILD "local"        // remplacé par le commit en CI (PLATFORMIO_BUILD_FLAGS)
#endif

namespace cfg {

constexpr const char* FW_VERSION = "0.3";

// ---------------------------------------------------------------------------
// Broches ESP32-S3 (notice v0.9, onglet Câblage, « 2 · Signaux ESP32-S3 »).
// Broches évitées par la notice : 0, 3, 45, 46 (démarrage), 19-20 (USB),
// 26-37 (mémoire). Le bouton BOOT (G0) est lu seulement après le démarrage.
// ---------------------------------------------------------------------------
constexpr int PIN_ESC_M1 = 4;    // DShot moteur 1 (roue du haut, à vérifier)
constexpr int PIN_ESC_M2 = 5;    // DShot moteur 2 (bas gauche, à vérifier)
constexpr int PIN_ESC_M3 = 6;    // DShot moteur 3 (bas droite, à vérifier)
constexpr int PIN_SERVO_TILT = 7;     // servo d'inclinaison DS3218, PWM 50 Hz
constexpr int PIN_SERVO_PLATEAU = 1;  // servo treuil 360° du plateau du seau
constexpr int PIN_DRV_IN1 = 8;   // DRV8871 IN1 : roue à 4 bras, marche avant
constexpr int PIN_DRV_IN2 = 9;   // DRV8871 IN2 : marche arrière (bourrage)
// Capteurs TCRT5000 à venir (options CAPTEUR_GOULOTTE_ACTIF, CAPTEUR_TIR_ACTIF) :
constexpr int PIN_TCRT_GOULOTTE = 10; // « goulotte pleine » (ex-« IR passage ») : D0, pull-up
constexpr int PIN_TCRT_TIR = 11;      // « tir » à la sortie de la tête (ex-« IR vitesse A ») : D0, interruption
constexpr int PIN_IR_VITESSE_B = 12;  // plus tard (non utilisé ici)
constexpr int PIN_LIBRE_13 = 13;      // libre en v0.9 (ancien Hall d'origine)
constexpr int PIN_NIVEAU_BAS = 14;    // TCRT5000 de niveau bas (plus tard)
constexpr int PIN_SERVO_PAN = 15;     // servo d'orientation, PWM 50 Hz, 6 V
constexpr int PIN_I2C_SDA = 16;       // PN532 (I2C, 3,3 V)
constexpr int PIN_I2C_SCL = 17;
constexpr uint32_t I2C_FREQ_HZ = 100000;  // 100 kHz : fil de ~60 cm vers la tête
constexpr int PIN_ARRET_URGENCE = 21; // contact NF vers la masse, pull-up (anciennes versions)
// ATTENTION G38 : sur l'ESP32-S3-DevKitC-1 v1.1, G38 porte aussi la LED RGB
// de la carte (v1.0 : G48). Le TCRT5000 la pilote alors au passage des
// balles : sans danger, mais si la lecture est perturbée, passe le capteur
// sur G13 (libre en v0.9) et change la ligne ci-dessous.
constexpr int PIN_TCRT_PASSAGE = 38;  // TCRT5000 de passage (D0), interruption
// ATTENTION G47 : en 1,8 V sur les modules à mémoire 1,8 V (ex. N16R16V) ;
// vérifie le module avant d'y brancher la LED (option désactivée par défaut).
constexpr int PIN_LED = 47;           // WS2812 (option)
constexpr int PIN_BOUTON = 0;         // bouton BOOT de la carte

// Indices des moteurs dans les tableaux de vitesses : ordre des ratios
// d'exercices.json (haut, bas gauche, bas droite). Si M1..M3 ne sont pas
// branchés dans cet ordre, change la correspondance ici.
constexpr int MOTEUR_DE_ROUE[3] = {0, 1, 2};  // roue i → moteur (0 = M1/G4)

// ---------------------------------------------------------------------------
// Tête : moteurs, roues, ESC
// ---------------------------------------------------------------------------
constexpr int DSHOT_DEBIT = 300;        // 300 ou 600 (AM32 accepte les deux)
constexpr uint32_t ESC_ARMEMENT_MS = 3000;  // zéro gaz envoyé au démarrage
constexpr uint32_t DSHOT_PERIODE_US = 1000; // une trame par ms et par ESC
constexpr uint32_t DSHOT_CHIEN_GARDE_MS = 250; // consignes pas rafraîchies → 0
constexpr float MOTEUR_KV = 1000.0f;    // A2212 1000 KV
// Tension du bus moteurs : 15 V (module PD) ou 12 V (alimentation secteur
// S-120-12). Sert à l'estimation vitesse ↔ gaz et à la limite du JGA25.
constexpr float TENSION_V = 15.0f;
constexpr float RENDEMENT_DEFAUT = 0.85f; // régime en charge / régime à vide (à étalonner)
constexpr float DIAMETRE_ROUE_MM = 56.0f; // tyre_od de cad/roues/tete_3roues.scad
constexpr float VITESSE_MAX_MS = 30.0f; // plafond de sécurité (vitesse de surface)
constexpr float VITESSE_MIN_MS = 2.5f;  // en dessous l'ESC tourne mal
// Rampes des roues (m/s de surface par seconde). Montée lente : 0 → 11 m/s
// en 2,75 s (≥ 2 s demandé). Descente aussi en rampe, jamais d'arrêt brutal :
// le freinage renvoie de l'énergie sur le bus et peut le faire monter
// au-dessus de l'entrée des convertisseurs (voir README, réglages AM32).
constexpr float RAMPE_MONTEE_MS_PAR_S = 4.0f;
constexpr float RAMPE_DESCENTE_MS_PAR_S = 3.0f;
constexpr float RAMPE_MONTEE_MIN_S = 2.0f;   // démarrage depuis l'arrêt : au moins 2 s

// Vitesse de base (m/s de surface de roue) et inclinaison selon la profondeur
// (court, mi, long). Cohérent avec outils/sim.py (v0.9, tête à z 242 mm) :
// une balle lente/courte demande plus d'inclinaison qu'une balle longue, et
// le coupé (portance Magnus) demande moins d'inclinaison que le lift.
constexpr float VITESSE_PROF[3] = {7.0f, 9.0f, 11.0f};
constexpr float TILT_PROF[3] = {8.0f, 5.0f, 3.0f};
constexpr float GAIN_LATERAL = 0.25f;  // écart bas gauche / bas droite pour lat = ±1

// Décalages par effet (nom d'exercices.json) : inclinaison (°) et facteur de vitesse.
struct DecalageEffet { const char* nom; float tilt; float vitesse; };
constexpr DecalageEffet DECALAGES_EFFET[] = {
  {"lift", 0.0f, 1.0f},
  {"coupe", -4.0f, 0.80f},
  {"plat", 0.0f, 1.0f},
  {"haute", 14.0f, 0.9f},   // chandelle : la tête monte
};

// ---------------------------------------------------------------------------
// Visée (servos DS3218, prise directe)
// ---------------------------------------------------------------------------
constexpr float PAN_MIN = -20.0f, PAN_MAX = 20.0f;    // butées mécaniques v0.9
constexpr float TILT_MIN = -15.0f, TILT_MAX = 20.0f;
// Butée logicielle (revue mécanique) : à -20°/-15° la tête passe à 1,6 mm du
// servo d'orientation (flexion de l'étrier possible). Si |orientation| > 15°,
// l'inclinaison reste ≥ -12°. Les servos sont menés en rampe, inclinaison
// d'abord, pour respecter cette règle pendant le mouvement aussi.
constexpr float PAN_GRAND = 15.0f;
constexpr float TILT_MIN_GRAND_PAN = -12.0f;
constexpr float VISEE_DEG_PAR_S = 200.0f;   // vitesse commandée des servos
// (si la batterie coupe pendant les visées rapides : pointes de 8-10 A sous 6 V pour 45 W de PD 15 V 3 A,
// descends à 120 ou 100 ici puis reflashe : ce n'est pas un réglage de l'appli)
constexpr float SERVO_CENTRE_US = 1500.0f;
// TYPE DE SERVO (orientation et inclinaison) : à vérifier AVANT le premier mouvement, au testeur de servo
// (500 → 2500 µs : un servo 180° fait un demi-tour, un 270° trois quarts de tour). Le DS3218 existe dans
// les deux versions, avec la même étiquette. Si un 270° est réglé en 180°, chaque degré commandé en fait
// 1,5 et la tête bascule jusqu'à toucher. Les 2 servos de la tête doivent être du même type (sinon :
// réglages pan_us_deg / tilt_us_deg séparés, ou boutons 180°/270° de l'appli, onglet Calibration).
// ATTENTION, RÉGLAGES ENREGISTRÉS (NVS) : SERVO_COURSE_DEG ne fixe que les valeurs PAR DÉFAUT de
// pan_us_deg / tilt_us_deg. Dès qu'une sauvegarde existe sur le robot (« sauve », bouton « Sauvegarder
// sur le robot »), elle est relue au démarrage et l'emporte sur config.h. Après avoir changé cette
// valeur et reflashé : commande « usine » puis « sauve » (appli : « Valeurs d'usine » puis « Sauvegarder
// sur le robot »), ou boutons « Servos 180° / 270° » de l'onglet Calibration puis « Sauvegarder ».
constexpr float SERVO_COURSE_DEG = 180.0f;  // 180 ou 270
static_assert(SERVO_COURSE_DEG == 180.0f || SERVO_COURSE_DEG == 270.0f, "SERVO_COURSE_DEG : 180 ou 270");
constexpr float SERVO_US_PAR_DEG = 2000.0f / SERVO_COURSE_DEG;  // 500-2500 µs sur toute la course : 11,11 (180°) ou 7,41 (270°)
constexpr float SERVO_US_MIN = 500.0f, SERVO_US_MAX = 2500.0f;
constexpr float SERVO_MS_PAR_DEG = 3.0f;    // temps de déplacement estimé (marge comprise)
constexpr uint32_t SERVO_MS_MIN = 60;

// ---------------------------------------------------------------------------
// Alimentation en balles
// ---------------------------------------------------------------------------
// JGA25 12 V : rapport cyclique max = 12 V / tension du bus (80 % sous 15 V).
constexpr float ROUE4_PUISSANCE = (12.0f / TENSION_V) < 1.0f ? (12.0f / TENSION_V) : 1.0f;
constexpr uint32_t ROUE4_PWM_HZ = 20000;
constexpr bool TCRT_BALLE_NIVEAU_BAS = true;   // D0 du module TCRT5000 : LOW = objet vu
constexpr int MODE_CAPTEUR_DEFAUT = 0;  // 0 = avant les roues (actuel), 1 = à la sortie de la tête
constexpr uint32_t DELAI_TIR_MAX_MS = 1500;   // alimentation sans tir → tentative ratée
constexpr uint32_t RECUL_MS = 300;            // marche arrière de dégagement
constexpr uint8_t TENTATIVES_MAX = 4;         // tentatives ratées d'affilée → bourrage
constexpr uint32_t ANTI_REBOND_MS = 4;
constexpr uint32_t PLATEAU_PAS_MS = 350;      // durée d'un pas du plateau
constexpr uint32_t PLATEAU_ATTENTE_MS = 700;  // laisse rouler les balles dans la goulotte
constexpr uint32_t PLATEAU_INTERVALLE_MIN_MS = 1500;
constexpr uint8_t PLATEAU_PAS_AVANT_INVERSION = 2;
constexpr uint16_t PLATEAU_TOUS_LES_N_TIRS = 0;   // pas préventif (0 = jamais)
constexpr float PLATEAU_NEUTRE_US = 1500.0f;
constexpr float PLATEAU_DELTA_US = 250.0f;    // vitesse du treuil pendant un pas
constexpr bool CAPTEUR_GOULOTTE_PLEINE_NIVEAU_BAS = true;  // D0 LOW = balle devant le capteur de goulotte
// Plateau avec capteur de goulotte : il ne tourne que si la goulotte est libre
// depuis GOULOTTE_LIBRE_MS et la roue à 4 bras arrêtée ; il s'arrête dès qu'une
// balle arrive devant le capteur, puis recule de PLATEAU_RECUL_DEG.
constexpr uint32_t GOULOTTE_LIBRE_MS = 500;
constexpr uint32_t PLATEAU_MAX_MS = 4000;      // rotation sans balle → pause (PLATEAU_INTERVALLE_MIN_MS), inversion
constexpr float PLATEAU_RECUL_DEG = 7.5f;      // 5 à 10°
constexpr float PLATEAU_DEG_PAR_S = 180.0f;    // vitesse du treuil à ±PLATEAU_DELTA_US (à mesurer)
// Capteur de tir à la sortie de la tête (en plus de celui du manchon, « balle prête »)
constexpr bool TCRT_TIR_NIVEAU_BAS = true;     // D0 LOW = balle vue
constexpr uint32_t SORTIE_DELAI_MAX_MS = 300;  // balle partie du manchon, pas vue à la sortie → bourrage sortie
constexpr uint32_t SORTIE_BLOQUEE_MS = 400;    // sortie masquée en continu → bourrage sortie
constexpr bool NIVEAU_BAS_NIVEAU_BAS = false; // TCRT du seau : HIGH = plus de balle devant (à vérifier)

// ---------------------------------------------------------------------------
// Séquenceur
// ---------------------------------------------------------------------------
constexpr uint32_t DEMARRAGE_MS = 2500;      // montée en vitesse avant la 1re balle
constexpr uint32_t AVANCE_ALIM_MS = 250;     // l'alimentation démarre avant le temps
constexpr uint32_t DELAI_APRES_TIR_MS = 40;  // la balle sort avant que la tête bouge
constexpr float MS_PAR_MS_VITESSE = 1000.0f / RAMPE_MONTEE_MS_PAR_S + 20.0f;  // attente par m/s de changement
constexpr uint16_t CADENCE_MIN = 5, CADENCE_MAX = 90;   // balles par minute
constexpr uint32_t PAUSE_MAX_MS = 60000;     // pause plus longue → arrêt complet

// ---------------------------------------------------------------------------
// Divers
// ---------------------------------------------------------------------------
constexpr uint32_t WATCHDOG_S = 3;
constexpr uint32_t NFC_PERIODE_MS = 300;
constexpr uint32_t NFC_TIMEOUT_MS = 40;
constexpr uint32_t TEST_ROUES_MAX_MS = 20000;   // test manuel des roues : arrêt auto
// Bluetooth LE (appli web https://gregorypotdevin.github.io/table-tennis-robot/app/)
constexpr const char* BLE_NOM = "PingPongBot";
constexpr uint32_t BLE_ETAT_PERIODE_MS = 200;  // notification d'état : 5 Hz
constexpr bool BLE_ARRET_SI_PERTE = true;      // connexion perdue en séance → arrêt (réglage « ble_arret »)
constexpr const char* WIFI_SSID = "RobotPingPong";
constexpr const char* WIFI_MDP = "pingpong1";   // 8 caractères minimum

}  // namespace cfg
