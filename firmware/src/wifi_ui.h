// Petite page web de commande (option WIFI_ACTIF, désactivée par défaut) :
// le robot crée son propre réseau Wi-Fi (cfg::WIFI_SSID), page sur http://192.168.4.1
#pragma once
#include <Print.h>

void wifiDemarrer(Print& out);
void wifiBoucle();
