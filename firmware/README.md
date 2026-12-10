# Firmware du robot (ESP32-S3)

Programme du robot v0.9 : 3 roues en DShot, visée par 2 servos, alimentation par la roue à 4 bras et le plateau du seau, exercices de `programmes/exercices.json` choisis en posant une face déco (pastille NFC), depuis la console série ou depuis l'**appli web en Bluetooth** : https://gregorypotdevin.github.io/table-tennis-robot/app/

> **État** : la logique est testée sur PC (25 tests g++). La compilation ESP32-S3 est faite par GitHub Actions à chaque push (workflow *Publier le site, l'appli et le firmware*), qui publie aussi l'image à flasher depuis le navigateur. Pas encore essayé sur la vraie carte.

## Organisation

| Fichier | Rôle |
|---|---|
| `include/config.h` | **broches**, options, constantes physiques (KV, tension, Ø roue, butées, temps) |
| `include/exercices_json.h` | `exercices.json` embarqué (régénéré à chaque compilation par `scripts/gen_exercices.py`) |
| `lib/robot_core/` | logique pure, sans Arduino, testée sur PC : |
| · `programme` | lecture d'`exercices.json` (positions, effets, exercices ; refuse un fichier incohérent) |
| · `sequenceur` | pas suivant (ordre, ou hasard position / effet), cadence, niveau |
| · `vitesses` | effet → vitesses des 3 roues (ratios du JSON, profondeur, effet latéral), m/s ↔ gaz, rampe |
| · `visee` | bornes, butée logicielle orientation/inclinaison, mouvement en rampe |
| · `alimentation` | machine d'états roue à 4 bras + plateau + capteur de passage, bourrage |
| · `lanceur` | enchaîne visée, roues et alimentation au rythme de la cadence |
| · `ndef` | lecture du code `PP:EXnn` d'une pastille NTAG215 |
| · `reglages` | réglages modifiables à chaud et gardés en mémoire (NVS) |
| · `dshot.h` | trame DShot (CRC) |
| · `telemetrie` | état en JSON compact, réglages et infos en JSON, découpage en morceaux (MTU, UTF-8) pour le Bluetooth |
| `src/` | matériel : `dshot_rmt` (DShot par le RMT), `materiel` (roues, servos, DRV8871, capteurs, LED), `nfc` (PN532, tâche séparée), `console`, `ble` (Bluetooth LE, NimBLE), `wifi_ui` (option), `main` |
| `test/` | tests (`test_core`) ; `test/gxx/lancer.sh` les lance avec g++ seul |

## Câblage (notice v0.9, onglet Câblage)

| Broche | Raccordement | Remarque |
|---|---|---|
| G4 | ESC M1, DShot | roue du **haut** (ordre à vérifier, `MOTEUR_DE_ROUE`) |
| G5 | ESC M2, DShot | roue **bas gauche** |
| G6 | ESC M3, DShot | roue **bas droite** |
| G7 | servo d'inclinaison DS3218 (signal) | 6 V du convertisseur dédié |
| G15 | servo d'orientation (signal) | 6 V |
| G1 | servo treuil 360° du plateau | 6 V ; impulsions coupées au repos |
| G8 | DRV8871 IN1 (roue à 4 bras, avant) | PWM 20 kHz, 80 % max sous 15 V |
| G9 | DRV8871 IN2 (marche arrière) | dégagement d'un bourrage |
| G38 | TCRT5000 de passage, sortie D0 | 3,3 V ; interruption. **Voir points ouverts** |
| G16 / G17 | PN532 SDA / SCL | 3,3 V, I2C 100 kHz, SW1 ON / SW2 OFF |
| G10 | TCRT5000 « goulotte pleine » (D0) | option `CAPTEUR_GOULOTTE_ACTIF`, désactivée |
| G11 | TCRT5000 « tir » à la sortie de la tête (D0, interruption) | option `CAPTEUR_TIR_ACTIF`, **activée** en v0.9 (remets 0 si le capteur n'est pas câblé) |
| G14 | TCRT5000 de niveau bas (seau) | option `CAPTEUR_NIVEAU_ACTIF`, désactivée |
| G21 | contact NF d'arrêt d'urgence vers la masse | option `ARRET_URGENCE_ACTIF` (en v0.9 l'interrupteur coupe tout) |
| G47 | LED WS2812 | option `LED_ACTIF` ; **voir points ouverts** |
| G0 | bouton BOOT de la carte | marche / arrêt |
| G12, G13 | IR vitesse B (plus tard), libre | non utilisées |

Masse commune partout. Servos sur leur convertisseur 6 V, jamais sur le 5 V de l'ESP32.

## Flasher depuis le navigateur (le plus simple)

Ordinateur avec **Chrome ou Edge** (Web Serial ; impossible depuis un iPhone), câble USB-C de données sur le port « COM/UART » de l'ESP32-S3 :
1. ouvre https://gregorypotdevin.github.io/table-tennis-robot/app/#maj ;
2. « Installer / mettre à jour le firmware », choisis le port ;
3. **première fois** : accepte « Effacer l'appareil » ; ensuite, ne pas effacer garde les réglages ;
4. carte non reconnue : maintiens BOOT, appuie sur RESET, relâche BOOT, réessaie.

L'image (`/app/firmware/pingpongbot-esp32s3.bin`, bootloader + partitions + boot_app0 + appli fusionnés à l'offset 0x0) et son `manifest.json` (ESP Web Tools) sont produits par `.github/workflows/pages.yml` à chaque modification de `firmware/` ou `programmes/`. À la main : `esptool.py --chip esp32s3 write_flash 0x0 pingpongbot-esp32s3.bin`.

## Bluetooth LE et appli web

Activé par défaut (`BLE_ACTIF`). Le robot s'annonce **« PingPongBot »**. Appli : https://gregorypotdevin.github.io/table-tennis-robot/app/ (Jouer, Calibration, Console, Mise à jour ; mode démo sans robot). **iPhone** : Safari ne gère pas le Bluetooth web, utiliser le navigateur gratuit **Bluefy** ; Android, Mac, PC : Chrome ou Edge.

Service `50500001-7069-6e67-706f-6e67626f7400` (NimBLE-Arduino 1.4) :

| Caractéristique | | Contenu |
|---|---|---|
| `…0002` commande | write | texte, **même interpréteur que la console série** (`app::executer`) ; plusieurs commandes séparées par `\n` ou `;`. `stop` est traité en priorité au tour de boucle suivant, et les commandes en attente sont jetées. |
| `…0003` état | notify | JSON sur une ligne, ~5 Hz, découpé en notifications de MTU − 3 octets, terminé par `\n` : `m` état, `ex`/`nom`, `pas`/`np`/`pos`/`eff`/`prof` pas courant, `t` balles tirées (séance), `so` passages à la sortie, `cad`, `niv`, `lat`, `vf`, `def` défaut (bourrage…), `ten` essais ratés, `pan`/`tilt`, `v` [3 roues m/s], `arm`, `cap` {b manchon, g goulotte, s sortie, n niveau ; -1 = absent ; f fronts}, `pl` plateau, `r4` roue à 4 bras, `V` tension (null : pas de mesure), `nfc`, `man`, `ms`. |
| `…0004` journal | notify | réponses aux commandes et événements (tirs, défauts, NFC), comme la console série. |
| `…0005` infos | write + read | document JSON (version, options, butées, **tous les réglages** avec bornes et aide, `exercices.json`) en morceaux de 480 octets : écrire `k`, lire `k/N|données`. |

Sécurité : si la connexion est perdue pendant une séance (ou un test des roues / de la roue à 4 bras), le robot s'arrête (`regle ble_arret 0` pour désactiver). La reconnexion est automatique côté appli. Le Wi-Fi reste une option désactivée (`esp32s3_wifi`).

## Capteurs à venir (options de `config.h`, désactivées)

- **`CAPTEUR_GOULOTTE_ACTIF`** (TCRT5000 sur la goulotte, G10) : le plateau du seau ne tourne que si le capteur est **libre depuis > 0,5 s** (`goul_libre`) **et** la roue à 4 bras arrêtée ; il s'arrête dès qu'une balle arrive devant le capteur, puis **recule de 7,5°** (`plat_recul`, durée calculée avec `plat_deg_s`, à mesurer). Rotation limitée à `plat_max` sans balle (pause, puis inversion après `plat_inv` essais).
- **`CAPTEUR_TIR_ACTIF`** (TCRT5000 à la sortie de la tête, G11), en plus du capteur du manchon (« balle prête ») : un tir n'est compté que si la balle passe la sortie ; balle partie du manchon mais pas vue à la sortie après `sortie_max` ms, ou sortie masquée plus de `sortie_bloq` ms → défaut **« bourrage à la sortie »** (arrêt, pas de nouvel essai : la balle est dans les roues).

## Compiler, flasher, tester

```sh
pip install platformio
cd firmware
pio run -e esp32s3 -t upload      # ou esp32s3_wifi pour la page web
pio device monitor                # 115200 bauds
pio test -e native                # tests de la logique pure
test/gxx/lancer.sh                # mêmes tests avec g++ seul
```

Chaque compilation relit `../programmes/exercices.json` : modifier un exercice = recompiler et reflasher. Un JSON incohérent (position ou effet inconnu…) est refusé au démarrage avec un message, et `pio test -e native` échoue aussi.

## Premier essai (dans cet ordre)

**Pas de balle dans le robot ni personne devant la tête pour les étapes 1 à 5.**

1. **Réglages de l'ESC AM32** (une fois, avec AM32 Configurator via l'Arduino Nano ou le port de l'ESC) :
   - protocole auto ou DShot300 ;
   - **Complementary PWM : désactivé** et **Brake on stop : désactivé** : le moteur ralentit en roue libre, sans renvoyer d'énergie sur le bus. Un freinage actif peut faire monter le 15 V au-delà de ce qu'acceptent les convertisseurs 5 V / 6 V ;
   - **puissance de démarrage limitée** (startup power bas, ~ 1/3) et limite de courant raisonnable (~ 15 A par moteur) ;
   - le condensateur 1000 µF au plus près de l'ESC.
2. **Armement** : à la mise sous tension, l'ESP32 envoie « zéro gaz » pendant 3 s (`ESC_ARMEMENT_MS`) ; l'ESC joue ses bips d'armement. `esc bip` doit faire biper les 3 moteurs.
3. **Sens des moteurs** : `roues 3` (3 m/s, en rampe, arrêt auto après 20 s). Chaque roue doit tirer la balle vers l'avant. Sinon : `stop`, attendre l'arrêt, puis `esc sens <1-3> 2` (ou `1`) et `esc sauve`. Vérifie aussi que M1 est bien la roue du haut : sinon change `MOTEUR_DE_ROUE` dans `config.h`.
4. **Servos** : `vise C 0` → la tête doit être droite. Sinon `regle pan_centre 1520` (µs), `regle tilt_centre …`. `vise CD` doit tourner côté coup droit du joueur : sinon inverse le signe (`regle pan_us_deg -11.11`). Pareil pour `tilt_us_deg` (+ = tête qui monte). DS3218 version 270° : `11.11` → `7.41` (ou `SERVO_COURSE_DEG = 270` dans `config.h`, qui calcule les µs/degré ; vérifie le type au testeur de servo AVANT le premier mouvement : un 270° réglé en 180° bascule 1,5 fois trop et la tête touche). **Attention** : `SERVO_COURSE_DEG` ne donne que les valeurs par défaut ; si des réglages sont déjà enregistrés (NVS, après un `sauve`), ils sont relus au démarrage et gardent l'ancienne échelle. Après avoir changé `SERVO_COURSE_DEG` et reflashé : `usine` puis `sauve` (appli : « Valeurs d'usine » puis « Sauvegarder sur le robot »). Vérifie à la main les butées : `vise 20 20`, `vise -20 -12`, `vise 0 -15` ; la tête ne doit rien toucher. `sauve`.
5. **Alimentation** : `capteur suivi`, puis passe une balle devant le TCRT5000 : « balle » / « vide » doit s'afficher (sinon règle le potentiomètre du module ou `TCRT_BALLE_NIVEAU_BAS`). `roue4 av 2000` : la roue à 4 bras tourne vers le haut (sinon inverse les fils du moteur). `plateau +` : un pas du plateau, dans le bon sens (sinon `regle plat_delta -250`). Si le treuil tourne au repos, ajuste `plat_neutre`.
6. **Vitesses** : `ex 1`, `start`. Les roues montent en vitesse en ≥ 2 s, puis une balle part toutes les 1,5 s. Filme au ralenti : la vitesse réelle de balle sert à régler `rendement` (étalonnage m/s ↔ gaz), puis `v_court`, `v_mi`, `v_long` et `tilt_court/mi/long` pour que les balles tombent où il faut. `sauve`.
7. **Effet latéral** : `lat 0.5` puis `lat -0.5` : note de quel côté la balle tourne ; le signe de `lat` est à fixer à ce moment-là.

## Commandes série (115200 bauds, fin de ligne LF)

| Commande | Effet |
|---|---|
| `start` / `pause` / `stop` / `reset` | départ (ou reprise) ; pause (plus de balle, roues à vitesse, arrêt auto après `pause_max`) ; arrêt (roues en rampe) ; effacer un défaut (bourrage, urgence) |
| `etat`, `liste`, `ex <n>` | état complet ; liste des exercices ; choisir l'exercice n |
| `cadence <n>` | balles/min forcée (`0` = celle de l'exercice) |
| `niveau <1-3>` | 1 doux (cadence ×0,85), 2 normal, 3 fort (×1,15) ; vitesse ±7,5 % |
| `lat <-1..1>`, `vitesse <0.3-2>` | effet latéral ajouté ; facteur global de vitesse |
| `vise <RVL…CDL|deg> [tilt]`, `vise off` | visée manuelle (robot à l'arrêt) |
| `roues <v>` / `roues <v1> <v2> <v3>` / `roues 0` | test des roues en m/s, 20 s max |
| `roue4 av|ar|stop [ms]`, `plateau +|-` | roue à 4 bras ; un pas de plateau |
| `capteur [suivi]` | état du TCRT5000 ; `suivi` affiche chaque changement |
| `esc bip`, `esc sens <1-3> <1|2>`, `esc sauve` | commandes DShot (roues arrêtées) |
| `regles`, `regle <nom> <val>`, `sauve`, `usine` | réglages ; enregistrer en NVS ; valeurs par défaut |

Le bouton BOOT de la carte fait marche / arrêt. Avec `pio run -e esp32s3_wifi`, le robot crée le réseau « RobotPingPong » (mot de passe dans `config.h`), page sur http://192.168.4.1 (gros bouton STOP, exercice, cadence, niveau, champ de commande).

## Fonctionnement

- **Séance** : pour chaque balle, le séquenceur donne position / effet / profondeur ; la tête vise (inclinaison d'abord), les roues prennent leur vitesse (rampe), puis la roue à 4 bras tourne jusqu'à ce que le capteur voie le tir, et s'arrête. La balle suivante part une période (60 / cadence s) plus tard ; le délai de l'alimentation est mesuré et anticipé.
- **Effets** : vitesses = vitesse de base (profondeur) × ratios d'`exercices.json` (haut, bas gauche, bas droite), × facteurs de `DECALAGES_EFFET` ; si une roue dépasse `vmax`, les 3 sont réduites ensemble (l'effet est gardé). `lat` (pas ou réglage) écarte les deux roues du bas : effet latéral. Un pas peut avoir `"lat": 0.5` ou un angle numérique (`"pos": -7`).
- **Capteur de passage** : `regle capteur 0` (actuel) = il voit la balle qui attend avant les roues, le tir est sa disparition (anti-rebond 4 ms) ; `regle capteur 1` = capteur à la sortie de la tête, le tir est son passage (compté par interruption, même très bref).
- **Plateau** : jamais en continu. Un pas (`plat_pas` ms) après chaque essai raté (la goulotte est peut-être vide), au plus un toutes les `plat_interv` ms, et inversion de sens après `plat_inv` pas sans balle (blocage probable). Options : un pas tous les `plat_n_tirs` tirs ; capteur de goulotte (`CAPTEUR_GOULOTTE_ACTIF`) qui demande un pas quand elle n'est pas pleine. Au repos, le servo ne reçoit plus d'impulsion (pas de fluage).
- **Sécurité** : roues toujours en rampe (montée ≥ 2 s, descente à 3 m/s², pas de freinage) ; bourrage = `tentatives` essais ratés d'affilée (chacun suivi d'un recul de la roue à 4 bras et d'un pas de plateau) → tout s'arrête ; « plus de balles » si le capteur de niveau est actif ; butée logicielle d'inclinaison (≥ −12° si |orientation| > 15°) ; chien de garde de 3 s (redémarrage) ; la tâche DShot envoie 0 si la boucle ne rafraîchit plus les consignes depuis 250 ms ; test des roues limité à 20 s ; commandes manuelles refusées en séance.
- **NFC** : le PN532 est interrogé toutes les 300 ms dans sa tâche. Une pastille posée dont le texte NDEF contient `PP:EXnn` choisit l'exercice nn (en séance, l'exercice change à la balle suivante). La même pastille n'est relue qu'après avoir été retirée. Pour écrire une pastille : appli « NFC Tools », enregistrement **Texte** `PP:EX05`.

## Points ouverts

- Compilation vérifiée par la CI, pas encore sur la vraie carte ; bibliothèques : ArduinoJson 7, ESP32Servo 3, Adafruit PN532 1.3, NimBLE-Arduino 1.4 ; plateforme `espressif32@6.x` (Arduino 2.0.x) obligatoire pour le pilote RMT utilisé.
- Bluetooth : appairage sans code (n'importe quel téléphone proche peut se connecter) ; à durcir si besoin.
- **G38** : sur l'ESP32-S3-DevKitC-1 **v1.1**, c'est aussi la LED RGB de la carte (G48 sur la v1.0). Le TCRT5000 la pilotera ; si la détection est perturbée, passe le capteur sur **G13** (libre en v0.9) et change `PIN_TCRT_PASSAGE`.
- **G47** : en 1,8 V sur les modules à mémoire 1,8 V (ex. N16R16**V**). Vérifie le module avant d'y brancher la LED (option désactivée).
- **Alimentation 12 V** (alimentation secteur S-120-12) au lieu du module PD 15 V : mets `TENSION_V = 12.0f` dans `config.h` (estimation gaz ↔ vitesse et limite du JGA25, qui passe alors à 100 %).
- Ordre M1/M2/M3 ↔ roues, signes des servos, sens du plateau et de `lat`, niveau actif des TCRT5000 : à vérifier au premier essai (voir plus haut).
- PN532 sans broche IRQ : la bibliothèque Adafruit interroge l'octet « prêt » en I2C ; à valider sur la vraie carte (si les lectures échouent, câbler IRQ sur G13).
- Vitesses et inclinaisons par profondeur, décalages par effet (`DECALAGES_EFFET`) : valeurs de départ, à étalonner sur la table.
- Variante gouttière (v0.9g) : l'étoile (servo 360°) peut reprendre la sortie G1 et la logique du plateau (pas, inversion) ; non testé.
