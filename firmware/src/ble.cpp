#include "ble.h"

#include "config.h"

#if BLE_ACTIF
#include <Arduino.h>
#include <NimBLEDevice.h>
#include <freertos/FreeRTOS.h>
#include <freertos/queue.h>
#include <freertos/semphr.h>
#include <string.h>

#include <atomic>
#include <string>

#include "app.h"
#include "telemetrie.h"

namespace ble {

namespace {

constexpr size_t LIGNE_MAX = 96;
struct Ligne { char t[LIGNE_MAX]; };

QueueHandle_t sFile = nullptr;
SemaphoreHandle_t sMutexInfos = nullptr;
std::atomic<bool> sStop{false};
std::atomic<bool> sConnecte{false};
std::atomic<bool> sConnexion{false};     // événement « client connecté » à traiter dans la boucle
std::atomic<bool> sDeconnexion{false};   // événement « connexion perdue » à traiter dans la boucle
std::atomic<uint16_t> sConn{0xFFFF};

NimBLEServer* sServeur = nullptr;
NimBLECharacteristic* sEtat = nullptr;
NimBLECharacteristic* sJournal = nullptr;
NimBLECharacteristic* sInfos = nullptr;

// journal : tampon circulaire écrit par la boucle, vidé par morceaux
constexpr size_t JOURNAL_TAILLE = 2048;
char sJ[JOURNAL_TAILLE];
size_t sJDebut = 0, sJLong = 0;

std::string sDocInfos;   // construit sur le cœur principal (actualiserInfos), lu sous sMutexInfos
uint32_t tEtat = 0;

bool estStop(const char* s) {
  while (*s == ' ' || *s == '\t') s++;
  if (strncmp(s, "stop", 4)) return false;
  s += 4;
  while (*s == ' ' || *s == '\t' || *s == '\r') s++;
  return *s == 0;
}

void empiler(const char* s, size_t n) {
  if (n == 0) return;
  Ligne l;
  if (n >= LIGNE_MAX) n = LIGNE_MAX - 1;
  memcpy(l.t, s, n);
  l.t[n] = 0;
  if (estStop(l.t)) {
    // prioritaire : traité au tout début du prochain tour de boucle, et
    // tout ce qui attendait (un « start » par exemple) est jeté
    sStop = true;
    xQueueReset(sFile);
    return;
  }
  xQueueSend(sFile, &l, 0);   // file pleine : commande perdue (l'appli renverra)
}

size_t charge() {
  uint16_t c = sConn;
  uint16_t mtu = (sServeur && c != 0xFFFF) ? sServeur->getPeerMTU(c) : 23;
  if (mtu < 23) mtu = 23;
  return (size_t)mtu - 3;
}

void notifier(NimBLECharacteristic* ch, const char* d, size_t n) {
  size_t max = charge();
  size_t pos = 0;
  while (pos < n) {
    size_t k = robot::coupeUtf8(d + pos, n - pos, max);
    ch->setValue((const uint8_t*)d + pos, k);
    ch->notify();
    pos += k;
  }
}

class RappelsServeur : public NimBLEServerCallbacks {
  void onConnect(NimBLEServer*, ble_gap_conn_desc* desc) override {
    sConn = desc->conn_handle;
    sConnecte = true;
    sConnexion = true;
  }
  void onDisconnect(NimBLEServer*, ble_gap_conn_desc*) override {
    sConn = 0xFFFF;
    sConnecte = false;
    sDeconnexion = true;
    NimBLEDevice::startAdvertising();   // l'appli peut se reconnecter
  }
};

class RappelsCommande : public NimBLECharacteristicCallbacks {
  void onWrite(NimBLECharacteristic* c) override {
    auto v = c->getValue();
    const char* d = (const char*)v.data();
    size_t n = v.length();
    // plusieurs commandes possibles, séparées par '\n'
    size_t debut = 0;
    for (size_t i = 0; i <= n; i++) {
      if (i == n || d[i] == '\n' || d[i] == ';') {
        size_t l = i - debut;
        while (l && (d[debut + l - 1] == '\r' || d[debut + l - 1] == ' ')) l--;
        if (l) empiler(d + debut, l);
        debut = i + 1;
      }
    }
  }
};

class RappelsInfos : public NimBLECharacteristicCallbacks {
  void onWrite(NimBLECharacteristic* c) override {
    auto v = c->getValue();
    std::string s((const char*)v.data(), v.length());
    int k = atoi(s.c_str());
    std::string m;
    if (sMutexInfos && xSemaphoreTake(sMutexInfos, pdMS_TO_TICKS(100)) == pdTRUE) {
      m = robot::morceau(sDocInfos.data(), sDocInfos.size(), TAILLE_MORCEAU_INFOS, k);
      xSemaphoreGive(sMutexInfos);
    }
    c->setValue((const uint8_t*)m.data(), m.size());
  }
};

}  // namespace

void actualiserInfos() {
  if (!sMutexInfos) return;
  std::string doc = app::documentInfos();
  std::string m0;
  if (xSemaphoreTake(sMutexInfos, pdMS_TO_TICKS(100)) == pdTRUE) {
    sDocInfos = std::move(doc);
    m0 = robot::morceau(sDocInfos.data(), sDocInfos.size(), TAILLE_MORCEAU_INFOS, 0);
    xSemaphoreGive(sMutexInfos);
    if (sInfos) sInfos->setValue((const uint8_t*)m0.data(), m0.size());
  }
}

void demarrer() {
  sFile = xQueueCreate(8, sizeof(Ligne));
  sMutexInfos = xSemaphoreCreateMutex();
  NimBLEDevice::init(cfg::BLE_NOM);
  NimBLEDevice::setMTU(247);
  NimBLEDevice::setPower(ESP_PWR_LVL_P9);
  sServeur = NimBLEDevice::createServer();
  sServeur->setCallbacks(new RappelsServeur());
  NimBLEService* svc = sServeur->createService(UUID_SERVICE);
  NimBLECharacteristic* cmd =
      svc->createCharacteristic(UUID_COMMANDE, NIMBLE_PROPERTY::WRITE | NIMBLE_PROPERTY::WRITE_NR);
  cmd->setCallbacks(new RappelsCommande());
  sEtat = svc->createCharacteristic(UUID_ETAT, NIMBLE_PROPERTY::NOTIFY);
  sJournal = svc->createCharacteristic(UUID_JOURNAL, NIMBLE_PROPERTY::NOTIFY);
  sInfos = svc->createCharacteristic(UUID_INFOS, NIMBLE_PROPERTY::READ | NIMBLE_PROPERTY::WRITE);
  sInfos->setCallbacks(new RappelsInfos());
  actualiserInfos();
  svc->start();
  NimBLEAdvertising* adv = NimBLEDevice::getAdvertising();
  adv->addServiceUUID(UUID_SERVICE);
  adv->setScanResponse(true);
  adv->start();
  Serial.printf("Bluetooth : « %s » visible (appli web)\n", cfg::BLE_NOM);
}

bool connecte() { return sConnecte; }

void journal(const uint8_t* d, size_t n) {
  if (!sConnecte) return;
  for (size_t i = 0; i < n; i++) {
    if (sJLong == JOURNAL_TAILLE) {   // plein : on perd le plus ancien
      sJDebut = (sJDebut + 1) % JOURNAL_TAILLE;
      sJLong--;
    }
    sJ[(sJDebut + sJLong) % JOURNAL_TAILLE] = (char)d[i];
    sJLong++;
  }
}

void boucle(uint32_t now) {
  if (!sFile) return;
  Print& out = app::journal();
  // 1) stop prioritaire
  if (sStop.exchange(false)) {
    app::arreter(out);
  }
  // 2) connexion perdue : arrêt de sécurité (réglage « ble_arret »)
  if (sDeconnexion.exchange(false)) {
    sJLong = 0;
    if (app::g.reg.bleArret >= 0.5f && app::enMouvement()) {
      app::arreter(out);
      out.println("connexion Bluetooth perdue : arrêt de sécurité (« regle ble_arret 0 » pour le désactiver)");
    } else {
      Serial.println("Bluetooth : déconnecté");
    }
  }
  if (sConnexion.exchange(false)) {
    sJLong = 0;
    tEtat = 0;
    Serial.println("Bluetooth : appli connectée");
  }
  // 3) une commande par tour (la boucle reste rapide)
  Ligne l;
  if (xQueueReceive(sFile, &l, 0) == pdTRUE) app::executer(l.t, out);
  if (!sConnecte) return;
  // 4) état ~5 Hz
  if (now - tEtat >= cfg::BLE_ETAT_PERIODE_MS) {
    tEtat = now;
    char buf[512];
    robot::Instantane e;
    app::instantane(e);
    size_t n = robot::formaterEtat(e, buf, sizeof buf);
    if (n) notifier(sEtat, buf, n);
  }
  // 5) journal : au plus 2 notifications par tour, sans couper un caractère UTF-8
  for (int k = 0; k < 2 && sJLong; k++) {
    char tmp[256];
    size_t max = charge();
    if (max > sizeof tmp - 1) max = sizeof tmp - 1;
    size_t m = sJLong < max + 1 ? sJLong : max + 1;   // un octet de plus pour voir où couper
    for (size_t i = 0; i < m; i++) tmp[i] = sJ[(sJDebut + i) % JOURNAL_TAILLE];
    size_t n = robot::coupeUtf8(tmp, m, max);
    sJournal->setValue((const uint8_t*)tmp, n);
    sJournal->notify();
    sJDebut = (sJDebut + n) % JOURNAL_TAILLE;
    sJLong -= n;
  }
}

}  // namespace ble

#else
namespace ble {
void demarrer() {}
void boucle(uint32_t) {}
void actualiserInfos() {}
void journal(const uint8_t*, size_t) {}
bool connecte() { return false; }
}  // namespace ble
#endif
