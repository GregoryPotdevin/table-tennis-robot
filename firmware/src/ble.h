// Bluetooth LE (option BLE_ACTIF, activée par défaut) : serveur GATT
// « PingPongBot » pour l'appli web (Web Bluetooth). Voir firmware/README.md.
//
// Service 50500001-7069-6e67-706f-6e67626f7400 :
//   …0002 commande  (write)  : texte, même interpréteur que la console série
//                              (plusieurs commandes séparées par '\n') ;
//                              « stop » passe avant tout le reste.
//   …0003 état      (notify) : JSON compact sur une ligne, ~5 Hz, découpé en
//                              notifications de (MTU - 3) octets, fin = '\n'.
//   …0004 journal   (notify) : réponses aux commandes et événements (texte).
//   …0005 infos     (write + read) : document JSON (version, options, butées,
//                              réglages, exercices.json) en morceaux : écrire
//                              le numéro k ("0", "1"…), puis lire "k/N|données".
#pragma once
#include <stddef.h>
#include <stdint.h>

namespace ble {

constexpr const char* UUID_SERVICE = "50500001-7069-6e67-706f-6e67626f7400";
constexpr const char* UUID_COMMANDE = "50500002-7069-6e67-706f-6e67626f7400";
constexpr const char* UUID_ETAT = "50500003-7069-6e67-706f-6e67626f7400";
constexpr const char* UUID_JOURNAL = "50500004-7069-6e67-706f-6e67626f7400";
constexpr const char* UUID_INFOS = "50500005-7069-6e67-706f-6e67626f7400";
constexpr size_t TAILLE_MORCEAU_INFOS = 480;

void demarrer();
// À appeler au début de chaque tour de boucle : stop prioritaire, commandes
// reçues, sécurité en cas de perte de connexion, état et journal.
void boucle(uint32_t now);
void actualiserInfos();                       // rafraîchit le cache infos depuis le cœur principal
void journal(const uint8_t* d, size_t n);   // copie du journal vers l'appli
bool connecte();

}  // namespace ble
