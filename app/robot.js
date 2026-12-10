// Liaison avec le robot : Bluetooth LE (Web Bluetooth) ou simulateur (mode démo).
// Les deux exposent la même interface :
//   connecter(), deconnecter(), envoyer(cmd), stop(), lireInfos()
//   événements : "etat" (objet JSON du firmware), "journal" (texte), "statut" ("connexion"|"connecte"|"reconnexion"|"deconnecte")

export const UUID = {
  service: "50500001-7069-6e67-706f-6e67626f7400",
  commande: "50500002-7069-6e67-706f-6e67626f7400",
  etat: "50500003-7069-6e67-706f-6e67626f7400",
  journal: "50500004-7069-6e67-706f-6e67626f7400",
  infos: "50500005-7069-6e67-706f-6e67626f7400",
};
export const NOM_ROBOT = "PingPongBot";

const enc = new TextEncoder();

class Liaison extends EventTarget {
  emettre(type, detail) { this.dispatchEvent(new CustomEvent(type, { detail })); }
}

// ------------------------------------------------------------------ Bluetooth
export class RobotBLE extends Liaison {
  constructor() {
    super();
    this.appareil = null;
    this.c = {};
    this.file = [];          // opérations GATT, une à la fois
    this.occupe = false;
    this.voulu = false;      // l'utilisateur veut rester connecté
    this.essais = 0;
    this.bufEtat = "";
    this.decEtat = new TextDecoder();
    this.decJournal = new TextDecoder();
    this._onEtat = (e) => this._recuEtat(e.target.value);
    this._onJournal = (e) => this.emettre("journal", this.decJournal.decode(e.target.value, { stream: true }));
    this._onPerdu = () => this._perdu();
  }

  static disponible() { return !!(navigator.bluetooth && navigator.bluetooth.requestDevice); }

  async connecter() {
    this.emettre("statut", "connexion");
    this.appareil = await navigator.bluetooth.requestDevice({
      filters: [{ services: [UUID.service] }, { name: NOM_ROBOT }],
      optionalServices: [UUID.service],
    });
    this.appareil.removeEventListener("gattserverdisconnected", this._onPerdu);
    this.appareil.addEventListener("gattserverdisconnected", this._onPerdu);
    this.voulu = true;
    await this._ouvrir();
  }

  async _ouvrir() {
    const serveur = await this.appareil.gatt.connect();
    const svc = await serveur.getPrimaryService(UUID.service);
    for (const k of ["commande", "etat", "journal", "infos"]) this.c[k] = await svc.getCharacteristic(UUID[k]);
    this.bufEtat = "";
    this.c.etat.removeEventListener("characteristicvaluechanged", this._onEtat);
    this.c.journal.removeEventListener("characteristicvaluechanged", this._onJournal);
    this.c.etat.addEventListener("characteristicvaluechanged", this._onEtat);
    this.c.journal.addEventListener("characteristicvaluechanged", this._onJournal);
    await this.c.etat.startNotifications();
    await this.c.journal.startNotifications();
    this.essais = 0;
    this.emettre("statut", "connecte");
  }

  _recuEtat(dv) {
    this.bufEtat += this.decEtat.decode(dv, { stream: true });
    let i;
    while ((i = this.bufEtat.indexOf("\n")) >= 0) {
      const ligne = this.bufEtat.slice(0, i);
      this.bufEtat = this.bufEtat.slice(i + 1);
      try { this.emettre("etat", JSON.parse(ligne)); } catch (_) { /* morceau perdu : on attend la ligne suivante */ }
    }
    if (this.bufEtat.length > 4000) this.bufEtat = "";
  }

  async _perdu() {
    for (const op of this.file) op.ko(new Error("connexion perdue"));
    this.file = [];
    if (!this.voulu) { this.emettre("statut", "deconnecte"); return; }
    // reconnexion automatique (le robot s'arrête de lui-même s'il était en séance)
    this.emettre("statut", "reconnexion");
    while (this.voulu && this.essais < 8) {
      this.essais++;
      await new Promise((r) => setTimeout(r, Math.min(1000 * this.essais, 5000)));
      if (!this.voulu) break;
      try { await this._ouvrir(); return; } catch (_) { /* nouvel essai */ }
    }
    this.voulu = false;
    this.emettre("statut", "deconnecte");
  }

  deconnecter() {
    this.voulu = false;
    if (this.appareil && this.appareil.gatt.connected) this.appareil.gatt.disconnect();
    else this.emettre("statut", "deconnecte");
  }

  _operation(fn, prioritaire = false) {
    return new Promise((ok, ko) => {
      const op = { fn, ok, ko };
      if (prioritaire) this.file.unshift(op); else this.file.push(op);
      this._suivante();
    });
  }

  async _suivante() {
    if (this.occupe) return;
    const op = this.file.shift();
    if (!op) return;
    this.occupe = true;
    try { op.ok(await op.fn()); } catch (e) { op.ko(e); }
    this.occupe = false;
    this._suivante();
  }

  envoyer(cmd) {
    if (!this.c.commande) return Promise.reject(new Error("non connecté"));
    return this._operation(() => this.c.commande.writeValue(enc.encode(cmd)));
  }

  // STOP : passe devant toutes les commandes en attente (qui sont annulées)
  stop() {
    for (const op of this.file) op.ko(new Error("annulée par STOP"));
    this.file = [];
    const data = enc.encode("stop");
    return this._operation(() =>
      this.c.commande.writeValueWithoutResponse ? this.c.commande.writeValueWithoutResponse(data) : this.c.commande.writeValue(data), true);
  }

  // Document d'infos en morceaux : écrire k, lire "k/N|données"
  async lireInfos() {
    let k = 0, n = 1, doc = "";
    const dec = new TextDecoder();
    while (k < n) {
      const v = await this._operation(async () => {
        await this.c.infos.writeValue(enc.encode(String(k)));
        return this.c.infos.readValue();
      });
      const s = dec.decode(v);
      const m = s.match(/^(\d+)\/(\d+)\|/);
      if (!m || +m[1] !== k) throw new Error("infos : morceau inattendu");
      n = +m[2];
      doc += s.slice(m[0].length);
      k++;
    }
    return JSON.parse(doc);
  }
}

// ------------------------------------------------------------------ Simulateur (mode démo)
// Réglages : copie de firmware/lib/robot_core/reglages.cpp (noms, bornes, défauts).
const REGLAGES = [
  ["pan_centre", 1500, 1000, 2000, "µs du servo d'orientation à 0°"],
  ["pan_us_deg", 11.11, -20, 20, "µs par degré (signe = sens)"],
  ["tilt_centre", 1500, 1000, 2000, "µs du servo d'inclinaison à 0°"],
  ["tilt_us_deg", 11.11, -20, 20, "µs par degré (signe = sens)"],
  ["pan_decal", 0, -10, 10, "correction d'orientation (°)"],
  ["tilt_decal", 0, -10, 10, "correction d'inclinaison (°)"],
  ["pan_min", -20, -20, 0, "butée d'orientation côté revers (°)"],
  ["pan_max", 20, 0, 20, "butée d'orientation côté coup droit (°)"],
  ["tilt_min", -15, -15, 0, "butée d'inclinaison basse (°)"],
  ["tilt_max", 20, 0, 20, "butée d'inclinaison haute (°)"],
  ["tension", 15, 10, 20, "tension du bus moteurs (V : 12 pour S-120-12, 15 pour PD)"],
  ["rendement", 0.85, 0.3, 1, "étalonnage vitesse : régime réel / KV×V"],
  ["vitesse", 1, 0.3, 2, "facteur global des vitesses"],
  ["gain_lat", 0.25, 0, 0.6, "écart des roues du bas pour lat = ±1"],
  ["vmax", 30, 5, 40, "plafond de vitesse de surface (m/s)"],
  ["v_court", 7, 2, 30, "vitesse de base, balle courte (m/s)"],
  ["v_mi", 9, 2, 30, "vitesse de base, mi-longue (m/s)"],
  ["v_long", 11, 2, 30, "vitesse de base, longue (m/s)"],
  ["tilt_court", 8, -15, 20, "inclinaison, balle courte (°)"],
  ["tilt_mi", 5, -15, 20, "inclinaison, mi-longue (°)"],
  ["tilt_long", 3, -15, 20, "inclinaison, longue (°)"],
  ["capteur", 0, 0, 1, "TCRT5000 : 0 avant les roues, 1 sortie de la tête"],
  ["delai_tir", 1500, 300, 5000, "ms d'alimentation sans tir avant nouvel essai"],
  ["recul", 300, 0, 2000, "ms de marche arrière après un essai raté"],
  ["tentatives", 4, 1, 10, "essais ratés d'affilée avant « bourrage »"],
  ["anti_rebond", 4, 0, 50, "ms d'absence de balle pour valider un tir"],
  ["post_tir", 0, 0, 1000, "ms de roue à 4 bras après le tir"],
  ["roue4", 0.8, 0.2, 1, "rapport cyclique du moteur de la roue à 4 bras"],
  ["plat_neutre", 1500, 1300, 1700, "µs d'arrêt du servo treuil"],
  ["plat_delta", 250, -500, 500, "écart µs pendant un pas (signe = sens)"],
  ["plat_pas", 350, 50, 3000, "durée d'un pas du plateau (ms)"],
  ["plat_attente", 700, 0, 5000, "attente après un pas (ms)"],
  ["plat_interv", 1500, 200, 60000, "intervalle minimum entre 2 pas (ms)"],
  ["plat_inv", 2, 0, 10, "pas sans balle avant inversion (0 = jamais)"],
  ["plat_n_tirs", 0, 0, 100, "pas préventif tous les N tirs (0 = jamais)"],
  ["goul_libre", 500, 100, 5000, "goulotte libre depuis (ms) avant de tourner le plateau"],
  ["plat_max", 4000, 500, 20000, "rotation max du plateau sans balle (ms)"],
  ["plat_recul", 7.5, 0, 30, "recul du plateau après une balle (°)"],
  ["plat_deg_s", 180, 20, 1000, "vitesse du treuil (°/s, pour le recul)"],
  ["sortie_max", 300, 50, 2000, "balle partie, pas vue à la sortie après (ms) → bourrage"],
  ["sortie_bloq", 400, 100, 5000, "capteur de sortie masqué (ms) → bourrage"],
  ["cadence", 0, 0, 90, "balles/min forcée (0 = celle de l'exercice)"],
  ["niveau", 2, 1, 3, "niveau du joueur : 1 doux, 2 normal, 3 fort"],
  ["lat", 0, -1, 1, "effet latéral ajouté à tous les pas"],
  ["demarrage", 2500, 500, 10000, "montée en vitesse avant la 1re balle (ms)"],
  ["avance_alim", 250, 0, 1500, "avance de l'alimentation sur le temps (ms)"],
  ["pause_max", 60000, 5000, 600000, "pause plus longue → arrêt (ms)"],
  ["ble_arret", 1, 0, 1, "1 : arrêt si la connexion Bluetooth est perdue en séance"],
  ["sens_m1", 1, -1, 1, "mémo du sens moteur 1"],
  ["sens_m2", 1, -1, 1, "mémo du sens moteur 2"],
  ["sens_m3", 1, -1, 1, "mémo du sens moteur 3"],
];
const DECALAGES = { lift: [0, 1], coupe: [-4, 0.8], plat: [0, 1], haute: [14, 0.9] };

export class RobotDemo extends Liaison {
  constructor(programme) {
    super();
    this.prog = programme;
    this.reg = Object.fromEntries(REGLAGES.map((r) => [r[0], r[1]]));
    this.sauves = { ...this.reg };
    this.m = "arret";
    this.ex = programme.exercices[0];
    this.tirs = 0; this.idx = 0; this.compte = 0;
    this.pan = 0; this.tilt = 0; this.cible = { pan: 0, tilt: 0, v: [0, 0, 0] };
    this.v = [0, 0, 0];
    this.manuel = null; this.viseMan = null;
    this.t0 = performance.now();
    this.def = "aucun";
    this.balle = 1; this.fronts = 0; this.suivi = false;
    this.armeA = performance.now() + 1500;   // armement des ESC (3 s sur le vrai robot)
  }
  static disponible() { return true; }
  ms() { return Math.round(performance.now() - this.t0); }
  dire(t) { setTimeout(() => this.emettre("journal", t.endsWith("\n") ? t : t + "\n"), 30); }

  async connecter() {
    this.emettre("statut", "connexion");
    await new Promise((r) => setTimeout(r, 300));
    this.timer = setInterval(() => this._tic(), 50);
    this.timerEtat = setInterval(() => this.emettre("etat", this._etat()), 200);
    this.emettre("statut", "connecte");
    this.dire(`=== Robot ping-pong (démo) : ${this.prog.exercices.length} exercices. Tape « aide ». ===`);
  }
  deconnecter() { clearInterval(this.timer); clearInterval(this.timerEtat); this.emettre("statut", "deconnecte"); }
  async lireInfos() {
    return {
      nom: "PingPongBot (démo)", fw: "démo", build: "simulateur",
      opt: { goulotte: 0, tir: 0, niveau: 0, nfc: 1, wifi: 0 },
      butees: { pan: [-20, 20], tilt: [-15, 20] },
      reglages: REGLAGES.map(([n, , min, max, a]) => ({ n, v: this.reg[n], min, max, a })),
      programme: this.prog,
    };
  }
  async stop() { this._executer("stop"); }
  async envoyer(cmd) { for (const l of cmd.split(/[\n;]/)) if (l.trim()) this._executer(l.trim()); }

  cadence() {
    const f = [0.85, 1, 1.15][this.reg.niveau - 1] || 1;
    const c = this.reg.cadence > 0 ? this.reg.cadence : this.ex.cadence * f;
    return Math.round(Math.min(90, Math.max(5, c)));
  }
  _pas() {
    const seq = this.ex.sequence;
    let i = this.compte % seq.length;
    let p = { ...seq[i] };
    const tire = Math.floor(Math.random() * seq.length);
    if (this.ex.aleatoire === "position") p.pos = seq[tire].pos;
    if (this.ex.aleatoire === "effet") p.effet = seq[tire].effet;
    if (this.ex.aleatoire === "tout") { p = { ...seq[tire] }; i = tire; }
    this.idx = i; this.compte++;
    return p;
  }
  _consigne(p) {
    const prof = { court: 0, mi: 1, long: 2 }[p.prof] ?? 2;
    const pan = typeof p.pos === "number" ? p.pos : this.prog.positions[p.pos] ?? 0;
    const d = DECALAGES[p.effet] || [0, 1];
    const tilt = [this.reg.tilt_court, this.reg.tilt_mi, this.reg.tilt_long][prof] + d[0] + this.reg.tilt_decal;
    const fn = 1 + ([0.85, 1, 1.15][this.reg.niveau - 1] - 1) * 0.5;
    const base = [this.reg.v_court, this.reg.v_mi, this.reg.v_long][prof] * fn * d[1] * this.reg.vitesse;
    const r = this.prog.effets[p.effet] || [1, 1, 1];
    const lat = (p.lat || 0) + this.reg.lat;
    const v = [base * r[0], base * r[1] * (1 + lat * this.reg.gain_lat), base * r[2] * (1 - lat * this.reg.gain_lat)];
    return { pan: Math.max(this.reg.pan_min, Math.min(this.reg.pan_max, pan + this.reg.pan_decal)),
      tilt: Math.max(this.reg.tilt_min, Math.min(this.reg.tilt_max, tilt)), v, p };
  }
  _tic() {
    const now = performance.now();
    const dt = 0.05;
    // roues en rampe (4 m/s² en montée, 3 en descente)
    let cible = [0, 0, 0];
    if (["demarrage", "preparation", "alimentation", "tir", "pause"].includes(this.m)) cible = this.cible.v;
    else if (this.manuel && now < this.manuel.fin) cible = this.manuel.v;
    else if (this.manuel) { this.manuel = null; this.dire("test des roues terminé"); }
    if (now < this.armeA) cible = [0, 0, 0];
    this.v = this.v.map((x, i) => x < cible[i] ? Math.min(cible[i], x + 4 * dt) : Math.max(cible[i], x - 3 * dt));
    // visée
    const vc = this.m === "arret" && this.viseMan ? this.viseMan : this.cible;
    const pas = 200 * dt;
    this.pan += Math.max(-pas, Math.min(pas, vc.pan - this.pan));
    this.tilt += Math.max(-pas, Math.min(pas, vc.tilt - this.tilt));
    if (this.m === "pause" && now - this.tPause > this.reg.pause_max) { this.m = "arret"; this.dire("pause trop longue : arrêt"); }
    if (!["demarrage", "preparation"].includes(this.m) || now < this.tProchain) return;
    // tir
    this.m = "tir";
    this.tirs++; this.fronts += 2;
    this.balle = 0; setTimeout(() => (this.balle = 1), 150);
    const c = this.cible;
    this.dire(`tir ${this.tirs}  pan ${c.pan >= 0 ? "+" : ""}${c.pan.toFixed(1)}°  tilt ${c.tilt >= 0 ? "+" : ""}${c.tilt.toFixed(1)}°  v ${c.v.map((x) => x.toFixed(1)).join("/")} m/s`);
    setTimeout(() => {
      if (this.m !== "tir") return;
      this.cible = this._consigne(this._pas());
      this.m = "preparation";
      this.tProchain = now + 60000 / this.cadence();
    }, 40);
  }
  _etat() {
    const enSeance = !["arret", "DEFAUT"].includes(this.m);
    const p = this.cible.p || {};
    const r1 = (x) => Math.round(x * 10) / 10;
    return {
      m: this.m, urg: 0, ex: this.ex.n, nom: this.ex.nom, pas: enSeance ? this.idx : -1, np: this.ex.sequence.length,
      pos: enSeance && typeof p.pos === "string" ? p.pos : "", eff: enSeance ? p.effet || "" : "", prof: enSeance ? p.prof || "" : "",
      t: this.tirs, so: 0, cad: this.cadence(), niv: this.reg.niveau, lat: r1(this.reg.lat), vf: r1(this.reg.vitesse),
      def: this.def, ten: 0, pan: r1(this.pan), tilt: r1(this.tilt), v: this.v.map(r1),
      arm: performance.now() >= this.armeA ? 1 : 0, cap: { b: this.balle, g: -1, s: -1, n: -1, f: this.fronts },
      pl: 0, r4: this.m === "tir" ? 1 : 0, V: null, nfc: 1, man: this.manuel || this.viseMan ? 1 : 0, ms: this.ms(),
    };
  }
  _executer(ligne) {
    const m = ligne.split(/\s+/);
    const c = m[0];
    const n = (x) => (x !== undefined && x !== "" && !isNaN(+x) ? +x : null);
    const aLArret = this.m === "arret" || this.m === "DEFAUT";
    switch (c) {
      case "aide": case "?":
        return this.dire("Commandes (démo) : start | pause | stop | reset | etat | liste | ex <n> | cadence <n> | niveau <1-3> | lat <-1..1> | vitesse <0.3-2> | vise <pos|deg> [tilt] | vise off | roues <v> [v2 v3] | roue4 av|ar|stop [ms] | plateau +|- | capteur [suivi] | esc bip|sens <1-3> <1|2>|sauve | regles | regle <nom> <val> | sauve | usine");
      case "start": case "go":
        if (this.m === "DEFAUT") return this.dire("en défaut : « reset » d'abord");
        if (performance.now() < this.armeA) return this.dire("ESC en cours d'armement, réessaie dans un instant");
        this.viseMan = null; this.manuel = null;
        if (this.m === "pause") {
          this.m = "preparation"; this.tProchain = performance.now() + 500;
          return this.dire(`reprise : exercice ${this.ex.n}, ${this.cadence()} balles/min`);
        }
        if (!aLArret) return;
        this.tirs = 0; this.compte = 0;
        this.cible = this._consigne(this._pas());
        this.m = "demarrage";
        this.tProchain = performance.now() + Math.max(this.reg.demarrage, (Math.max(...this.cible.v) / 4) * 1000 + 300);
        return this.dire(`départ : exercice ${this.ex.n}, ${this.cadence()} balles/min (montée en vitesse)`);
      case "pause":
        if (aLArret || this.m === "pause") return this.dire("pas de séance en cours");
        this.m = "pause"; this.tPause = performance.now();
        return this.dire(`pause : plus de balle, les roues tournent encore (arrêt auto après ${this.reg.pause_max / 1000} s) ; « start » pour reprendre`);
      case "stop":
        if (this.m !== "DEFAUT") this.m = "arret";
        this.manuel = null;
        this.cible = { ...this.cible, v: [0, 0, 0] };
        return this.dire("arrêt (les roues ralentissent en rampe)");
      case "reset": this.m = "arret"; this.def = "aucun"; return this.dire("défaut effacé");
      case "etat":
        return this.dire(`état : ${this.m} | exercice ${this.ex.n} ${this.ex.nom} | cadence ${this.cadence()}/min | tirs ${this.tirs}\nvisée : pan ${this.pan.toFixed(1)}° tilt ${this.tilt.toFixed(1)}°\nroues : ${this.v.map((x) => x.toFixed(1)).join(" / ")} m/s\nfirmware démo | Bluetooth : appli connectée`);
      case "liste":
        return this.dire(this.prog.exercices.map((e) => `  ${String(e.n).padStart(2)}  ${e.nom.padEnd(14)} niveau ${e.niveau}  ${e.cadence}/min  ${e.sequence.length} pas`).join("\n"));
      case "ex": {
        const e = this.prog.exercices.find((x) => x.n === n(m[1]));
        if (!e) return this.dire(`exercice ${m[1]} inconnu`);
        this.ex = e; this.compte = 0;
        if (!aLArret && this.m !== "pause") this.cible = this._consigne(this._pas());
        return this.dire(`exercice ${e.n} « ${e.nom} » (niveau ${e.niveau}, ${this.cadence()} balles/min)`);
      }
      case "cadence": case "niveau": case "lat": case "vitesse": return this._regle(c, m[1]);
      case "regle": return this._regle(m[1], m[2]);
      case "regles":
        return this.dire(REGLAGES.map(([nom, , min, max, a]) => `  ${nom.padEnd(12)} ${String(this.reg[nom]).padStart(9)}   [${min}..${max}] ${a}`).join("\n"));
      case "sauve": this.sauves = { ...this.reg }; return this.dire("réglages enregistrés");
      case "usine": this.reg = Object.fromEntries(REGLAGES.map((r) => [r[0], r[1]])); return this.dire("réglages par défaut (« sauve » pour les garder)");
      case "vise": {
        if (!aLArret) return this.dire("à l'arrêt seulement");
        if (m[1] === "off") { this.viseMan = null; return this.dire("visée automatique"); }
        const pan = m[1] in this.prog.positions ? this.prog.positions[m[1]] : n(m[1]);
        const tilt = m[2] !== undefined ? n(m[2]) : this.viseMan?.tilt ?? 0;
        if (pan === null || tilt === null) return this.dire("usage : vise <position|degrés> [tilt]");
        this.viseMan = { pan: Math.max(this.reg.pan_min, Math.min(this.reg.pan_max, pan)), tilt: Math.max(this.reg.tilt_min, Math.min(this.reg.tilt_max, tilt)) };
        return this.dire(`visée pan ${this.viseMan.pan.toFixed(1)}° tilt ${this.viseMan.tilt.toFixed(1)}° (bornes et butée appliquées)`);
      }
      case "roues": {
        if (!aLArret) return this.dire("à l'arrêt, sans défaut, seulement");
        const v = m.length === 2 ? [n(m[1]), n(m[1]), n(m[1])] : [n(m[1]), n(m[2]), n(m[3])];
        if (v.some((x) => x === null)) return this.dire("usage : roues <v> | roues <v1> <v2> <v3>  (m/s)");
        this.manuel = v.some((x) => x > 0) ? { v, fin: performance.now() + 20000 } : null;
        return this.dire(`roues → ${v.map((x) => x.toFixed(1)).join(" / ")} m/s en rampe, arrêt auto après 20 s`);
      }
      case "roue4": return this.dire(aLArret ? `roue à 4 bras : ${m[1] || "stop"} pendant ${m[2] || 1000} ms` : "à l'arrêt seulement");
      case "plateau": return this.dire(`pas de plateau ${m[1] === "-" ? -1 : 1}`);
      case "capteur": if (m[1] === "suivi") this.suivi = !this.suivi; return this.dire(`TCRT5000 : ${this.balle ? "balle" : "vide"}, ${this.fronts} fronts${this.suivi ? " (suivi actif)" : ""}`);
      case "esc":
        if (m[1] === "bip") return this.dire("bip");
        if (m[1] === "sauve") return this.dire("réglages enregistrés dans l'ESC");
        if (m[1] === "sens" && n(m[2]) >= 1 && n(m[2]) <= 3) { this.reg["sens_m" + m[2]] = m[3] === "1" ? 1 : -1; return this.dire(`moteur M${m[2]} : sens ${m[3]} (puis « esc sauve »)`); }
        return this.dire("usage : esc bip | esc sens <1-3> <1|2> | esc sauve");
      default: return this.dire(`commande inconnue : ${c} (tape « aide »)`);
    }
  }
  _regle(nom, val) {
    const r = REGLAGES.find((x) => x[0] === nom);
    const v = val !== undefined && val !== "" && !isNaN(+val) ? +val : null;
    if (!nom || v === null) return this.dire("usage : regle <nom> <valeur>  (liste : regles)");
    if (!r) return this.dire(`réglage inconnu : ${nom}`);
    if (v < r[2] || v > r[3]) return this.dire(`${nom} : valeur hors [${r[2]}..${r[3]}]`);
    this.reg[nom] = v;
    if (this.m === "preparation" || this.m === "demarrage") this.cible = { ...this._consigne(this.cible.p || this.ex.sequence[0]) };
    return this.dire(`${nom} = ${v} (« sauve » pour le garder)`);
  }
}
