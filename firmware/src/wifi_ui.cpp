#include "wifi_ui.h"

#include "config.h"

#if WIFI_ACTIF
#include <Arduino.h>
#include <StreamString.h>
#include <WebServer.h>
#include <WiFi.h>

#include "app.h"

static WebServer sServeur(80);

static const char PAGE[] PROGMEM = R"html(<!DOCTYPE html><html lang="fr"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1"><title>Robot ping-pong</title>
<style>body{font:16px system-ui;margin:12px;max-width:480px}button{font-size:18px;margin:4px;padding:10px 14px}
#stop{background:#c62828;color:#fff;width:100%;font-size:24px}pre{background:#f2f2f2;padding:8px;white-space:pre-wrap}</style>
</head><body><h1>Robot ping-pong</h1>
<button id="stop" onclick="c('stop')">STOP</button>
<p><button onclick="c('start')">Départ</button><button onclick="c('reset')">Reset</button><button onclick="c('etat')">État</button></p>
<p>Exercice <input id="ex" type="number" min="1" max="99" value="1" style="width:4em"><button onclick="c('ex '+ex.value)">Choisir</button></p>
<p>Cadence <input id="ca" type="number" min="0" max="90" value="0" style="width:4em"><button onclick="c('cadence '+ca.value)">OK</button>
 Niveau <button onclick="c('niveau 1')">1</button><button onclick="c('niveau 2')">2</button><button onclick="c('niveau 3')">3</button></p>
<p><input id="cmd" placeholder="commande (aide)"><button onclick="c(cmd.value)">Envoyer</button></p>
<pre id="out"></pre>
<script>function c(x){fetch('/cmd?c='+encodeURIComponent(x)).then(r=>r.text()).then(t=>out.textContent=t)}c('liste')</script>
</body></html>)html";

void wifiDemarrer(Print& out) {
  WiFi.mode(WIFI_AP);
  if (!WiFi.softAP(cfg::WIFI_SSID, cfg::WIFI_MDP)) {
    out.println("Wi-Fi : échec du point d'accès");
    return;
  }
  sServeur.on("/", []() { sServeur.send_P(200, "text/html", PAGE); });
  sServeur.on("/cmd", []() {
    StreamString s;
    app::executer(sServeur.arg("c").c_str(), s);
    sServeur.send(200, "text/plain; charset=utf-8", s);
  });
  sServeur.begin();
  out.printf("Wi-Fi : réseau « %s », page http://%s\n", cfg::WIFI_SSID, WiFi.softAPIP().toString().c_str());
}

void wifiBoucle() { sServeur.handleClient(); }

#else
void wifiDemarrer(Print&) {}
void wifiBoucle() {}
#endif
