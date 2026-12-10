// Appli PingPongBot : Jouer, Calibration, Console, Mise à jour.
import { RobotBLE, RobotDemo } from "./robot.js";

const $ = (s, r = document) => r.querySelector(s);
const h = (tag, attrs = {}, ...enfants) => {
  const e = document.createElement(tag);
  for (const [k, v] of Object.entries(attrs)) {
    if (k.startsWith("on")) e.addEventListener(k.slice(2), v);
    else if (k === "html") e.innerHTML = v;
    else if (v !== false && v != null) e.setAttribute(k, v === true ? "" : v);
  }
  for (const c of enfants.flat()) if (c != null) e.append(c);
  return e;
};
const esc = (s) => String(s).replace(/[&<>"]/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" })[c]);

const ETATS = { arret: "Arrêt", demarrage: "Démarrage", preparation: "En jeu", alimentation: "En jeu", tir: "En jeu", pause: "Pause", DEFAUT: "Défaut" };
const COULEUR_EFFET = { lift: "#ff7a1a", coupe: "#21c4e8", plat: "#c7d0e4", haute: "#b07cff" };
const NOM_EFFET = { lift: "lift", coupe: "coupé", plat: "plat", haute: "chandelle" };
const BLUEFY = "https://apps.apple.com/app/bluefy-web-ble-browser/id1492822055";

const S = {
  liaison: null, mode: null, statut: "deconnecte",
  programme: null, info: null, reg: {}, etat: null,
  exSel: null, vue: "jouer", historique: [], iHist: 0,
};

const ios = /iPhone|iPad|iPod/.test(navigator.userAgent) || (navigator.platform === "MacIntel" && navigator.maxTouchPoints > 1);
const bleOk = RobotBLE.disponible();

// ------------------------------------------------------------------ outils
let tToast;
function toast(t) {
  const e = $("#toast");
  e.textContent = t;
  e.hidden = false;
  clearTimeout(tToast);
  tToast = setTimeout(() => (e.hidden = true), 2600);
}

function connecte() { return S.liaison && (S.statut === "connecte"); }

async function cmd(t, { silencieux = false } = {}) {
  if (!connecte()) { if (!silencieux) toast("Connecte d'abord le robot (ou essaie le mode démo)"); return false; }
  ecrireJournal("> " + t + "\n", "env");
  try { await S.liaison.envoyer(t); return true; } catch (e) { if (!silencieux) toast("Envoi impossible : " + e.message); return false; }
}

// envoi différé pour les curseurs (un seul envoi quand le doigt s'arrête)
const minuteries = {};
function plusTard(cle, fn, ms = 180) { clearTimeout(minuteries[cle]); minuteries[cle] = setTimeout(fn, ms); }

function reglage(nom) { return S.reg[nom]?.v; }
function regle(nom, v, apres) {
  if (S.reg[nom]) S.reg[nom].v = v;
  plusTard("r-" + nom, async () => { await cmd(`regle ${nom} ${+(+v).toFixed(3)}`); if (apres) apres(v); });
}

// ------------------------------------------------------------------ connexion
async function connecterBLE() {
  if (!bleOk) { afficherAccueil(); toast(ios ? "Ouvre cette page dans l'appli Bluefy" : "Bluetooth web indisponible ici"); return; }
  arreterLiaison();
  const l = new RobotBLE();
  brancher(l, "ble");
  try {
    await l.connecter();
    await chargerInfos();
  } catch (e) {
    arreterLiaison();
    if (e.name !== "NotFoundError") toast("Connexion impossible : " + e.message);
    majStatut("deconnecte");
  }
}

async function lancerDemo() {
  arreterLiaison();
  const l = new RobotDemo(S.programme);
  brancher(l, "demo");
  await l.connecter();
  await chargerInfos();
  toast("Mode démo : un robot simulé répond aux commandes");
}

function arreterLiaison() {
  if (S.liaison) { const l = S.liaison; S.liaison = null; try { l.deconnecter(); } catch (_) {} }
}

function brancher(l, mode) {
  S.liaison = l; S.mode = mode;
  l.addEventListener("statut", (e) => {
    if (S.liaison !== l) return;
    const prec = S.statut;
    majStatut(e.detail);
    if (prec === "reconnexion" && e.detail === "connecte") chargerInfos();
  });
  l.addEventListener("etat", (e) => { if (S.liaison === l) majEtat(e.detail); });
  l.addEventListener("journal", (e) => { if (S.liaison === l) ecrireJournal(e.detail); });
}

async function chargerInfos() {
  try {
    const info = await S.liaison.lireInfos();
    S.info = info;
    S.reg = Object.fromEntries(info.reglages.map((r) => [r.n, r]));
    if (info.programme?.exercices) { S.programme = info.programme; $("#ex-source").textContent = S.mode === "demo" ? "· robot simulé (démo)" : "· lus sur le robot"; }
    ecrireJournal(`[appli] ${info.nom} · firmware ${info.fw} (${String(info.build).slice(0, 7)}) · ${info.reglages.length} réglages\n`, "env");
    rendreListe(); rendreDetail(); rendreCalib(); rendreMaj();
  } catch (e) {
    toast("Lecture des réglages impossible : " + e.message);
  }
}

function majStatut(st) {
  S.statut = st;
  const p = $("#pastille");
  const demo = S.mode === "demo" && st === "connecte";
  p.dataset.statut = demo ? "demo" : st;
  p.querySelector("span").textContent = {
    connecte: demo ? "Démo" : "Connecté", connexion: "Connexion…", reconnexion: "Reconnexion…", deconnecte: "Connecter",
  }[st];
  $("#bandeau").hidden = st !== "connecte" && !S.etat;
  if (st === "deconnecte") { document.body.classList.remove("en-jeu"); S.etat = null; $("#bandeau").hidden = true; $("#alarme").hidden = true; }
  if (st === "reconnexion") toast("Connexion perdue : reconnexion… (le robot s'arrête de lui-même)");
  majBoutons();
  afficherAccueil();
}

$("#pastille").addEventListener("click", () => {
  if (S.statut === "connecte" || S.statut === "reconnexion") {
    if (confirm(S.mode === "demo" ? "Quitter le mode démo ?" : "Se déconnecter du robot ?")) arreterLiaison(), majStatut("deconnecte");
  } else connecterBLE();
});

// ------------------------------------------------------------------ état en direct
function majEtat(e) {
  const prec = S.etat;
  S.etat = e;
  $("#bandeau").hidden = false;
  const b = $("#b-etat");
  b.textContent = e.urg ? "Urgence" : ETATS[e.m] || e.m;
  b.className = "b-etat " + ({ pause: "pause", DEFAUT: "defaut" }[e.m] || (["demarrage", "preparation", "alimentation", "tir"].includes(e.m) ? "jeu" : ""));
  const bt = $("#b-tirs");
  if (prec && e.t > prec.t) { bt.classList.remove("plus"); void bt.offsetWidth; bt.classList.add("plus"); }
  bt.textContent = e.t;
  document.body.classList.toggle("en-jeu", ["demarrage", "preparation", "alimentation", "tir"].includes(e.m));
  $("#b-cad").textContent = e.cad;
  $("#b-pas").textContent = e.pas >= 0 ? `pas ${e.pas + 1}/${e.np} · ${e.pos || "?"} ${NOM_EFFET[e.eff] || e.eff} ${e.prof}` : (e.arm ? `ex. ${e.ex}` : "armement des ESC…");
  // alarmes
  const al = $("#alarme");
  let txt = "";
  if (e.urg) txt = "Arrêt d'urgence enclenché : relâche-le puis Reset.";
  else if (e.m === "DEFAUT" || e.def !== "aucun") txt = `Défaut : ${e.def}. Dégage la balle, puis Reset.`;
  else if (e.ten > 0 && e.m !== "arret") txt = `Alimentation : ${e.ten} essai(s) raté(s)…`;
  al.hidden = !txt;
  if (txt) { al.innerHTML = esc(txt) + (e.ten > 0 && e.m !== "DEFAUT" && !e.urg ? "" : ' <button id="b-reset">Reset</button>'); const r = $("#b-reset"); if (r) r.onclick = () => cmd("reset"); }
  if (!S.exSel && e.ex) S.exSel = e.ex;
  if (!prec || prec.ex !== e.ex || prec.m !== e.m) { rendreListe(); rendreDetail(); }
  else if (prec.pas !== e.pas) majPasDetail();
  majRapides();
  majBoutons();
  majCalibDirect();
}

function enSeance() { return S.etat && !["arret", "DEFAUT"].includes(S.etat.m); }

function majBoutons() {
  const ok = connecte();
  const m = S.etat?.m;
  $("#a-start").disabled = !ok || (enSeance() && m !== "pause");
  $("#a-start span").textContent = m === "pause" ? "Reprise" : "Démarrer";
  $("#a-pause").disabled = !ok || !enSeance() || m === "pause";
}

$("#a-start").addEventListener("click", async () => {
  if (S.etat?.m !== "pause" && S.exSel && S.etat?.ex !== S.exSel) await cmd(`ex ${S.exSel}`);
  cmd("start");
});
$("#a-pause").addEventListener("click", () => cmd("pause"));
$("#a-stop").addEventListener("click", () => {
  if (!S.liaison) return toast("Pas de robot connecté");
  ecrireJournal("> stop\n", "env");
  S.liaison.stop().catch((e) => toast("STOP non envoyé : " + e.message));
  if (navigator.vibrate) navigator.vibrate(60);
});

// ------------------------------------------------------------------ onglet Jouer
function afficherAccueil() {
  const a = $("#accueil");
  a.innerHTML = "";
  if (S.statut === "connecte") return;
  const c = h("div", { class: "carte" + (bleOk ? "" : " compat") });
  if (bleOk) {
    c.append(h("div", { class: "accueil-tete" }, h("span", { class: "grosse-balle" }), h("h3", {}, "Prêt à jouer ?")),
      h("p", { class: "hint" }, "Allume le robot, active le Bluetooth, puis choisis « PingPongBot » dans la liste."),
      h("button", { class: "btn or gros", onclick: connecterBLE }, "Connecter en Bluetooth"));
  } else if (ios) {
    c.append(h("h3", {}, "Sur iPhone : ouvre l'appli dans Bluefy"),
      h("p", { html: "Safari (et Chrome sur iPhone) <b>ne gèrent pas le Bluetooth web</b>. Installe le navigateur gratuit <b>Bluefy</b>, puis ouvre cette même adresse dedans : tout fonctionne pareil." }),
      h("div", { class: "rang" },
        h("a", { class: "btn or", href: BLUEFY, target: "_blank", rel: "noopener" }, "Installer Bluefy (App Store)"),
        h("button", { class: "btn", onclick: () => navigator.clipboard?.writeText(location.href).then(() => toast("Adresse copiée : colle-la dans Bluefy")) }, "Copier l'adresse")),
      h("p", { class: "hint" }, "Sur Android, Mac ou PC : Chrome ou Edge."));
  } else {
    c.append(h("h3", {}, "Bluetooth web indisponible"),
      h("p", { html: "Ce navigateur ne gère pas le Bluetooth web. Utilise <b>Chrome</b> ou <b>Edge</b> (Android, Mac, PC) ; sur iPhone, le navigateur gratuit <a href=\"" + BLUEFY + "\">Bluefy</a>. Firefox et Safari ne le gèrent pas." }));
  }
  c.append(h("div", { class: "rang" }, h("button", { class: "btn", id: "b-demo", onclick: lancerDemo }, "Essayer en mode démo (sans robot)")));
  a.append(c);
}

function exercice(n) { return S.programme?.exercices.find((e) => e.n === n); }

function rendreListe() {
  const l = $("#liste");
  if (!S.programme) return;
  l.innerHTML = "";
  for (const e of S.programme.exercices) {
    const enCours = S.etat && S.etat.ex === e.n && enSeance();
    l.append(h("button", { class: "ex", "aria-pressed": String(S.exSel === e.n), "aria-label": `Exercice ${e.n} ${e.nom}`, onclick: () => choisir(e.n) },
      h("span", { class: "vign", html: miniTable(e, -1, true) }),
      h("span", { class: "n" }, e.n),
      enCours ? h("span", { class: "encours" }, "en jeu") : null,
      h("span", { class: "txt" },
        h("span", { class: "nom" }, e.nom),
        h("span", { class: "m" }, h("span", { class: "niv" }, "●".repeat(e.niveau) + "○".repeat(3 - e.niveau)), ` ${e.cadence}/min · ${e.sequence.length} pas`))));
  }
}

function choisir(n) {
  S.exSel = n;
  rendreListe(); rendreDetail();
  if (connecte()) cmd(`ex ${n}`, { silencieux: true });
  $("#detail").scrollIntoView({ behavior: "smooth", block: "start" });
}

// mini-table vue de dessus : robot en haut, joueur en bas, coup droit à droite (droitier).
// mini = vignette de carte (moitié joueur seulement, sans légende).
function miniTable(ex, cour, mini = false) {
  const W = 300, H = mini ? 206 : 300;
  const x0 = mini ? 22 : 40, x1 = W - x0;
  const yR = mini ? -60 : 22, yFilet = mini ? 14 : 112, yFond = mini ? 196 : 280;
  const xm = (x0 + x1) / 2;
  const xPos = (p) => {
    const deg = typeof p.pos === "number" ? p.pos : S.programme.positions[p.pos] ?? 0;
    return xm + (deg / 20) * ((x1 - x0) / 2) * 0.92;
  };
  const yProf = { court: yFilet + (yFond - yFilet) * 0.22, mi: yFilet + (yFond - yFilet) * 0.52, long: yFond - (yFond - yFilet) * 0.14 };
  let s = `<svg class="table-svg" viewBox="0 0 ${W} ${H}" role="img" aria-label="Séquence de l'exercice ${esc(ex.nom)} sur la table">`;
  s += `<rect x="${x0}" y="${mini ? yFilet : yR + 16}" width="${x1 - x0}" height="${yFond - (mini ? yFilet : yR + 16)}" fill="#1a4c9c" stroke="#f4f7ff" stroke-width="${mini ? 3 : 3}"/>`;
  s += `<line x1="${xm}" y1="${mini ? yFilet : yR + 16}" x2="${xm}" y2="${yFond}" stroke="#f4f7ff" stroke-width="1.2" opacity=".8"/>`;
  s += `<line x1="${x0 - 10}" y1="${yFilet}" x2="${x1 + 10}" y2="${yFilet}" stroke="#f4f7ff" stroke-width="${mini ? 5 : 4}"/>`;
  if (!mini) {
    s += `<rect x="${xm - 18}" y="${yR - 10}" width="36" height="20" rx="5" fill="#070d1a" stroke="#93a3c4"/><circle cx="${xm}" cy="${yR}" r="5" fill="#ff7a1a"/>`;
    s += `<text x="${x0}" y="${H - 3}" font-size="12" font-weight="800" fill="#93a3c4">REVERS</text><text x="${x1}" y="${H - 3}" font-size="12" font-weight="800" text-anchor="end" fill="#93a3c4">COUP DROIT</text>`;
  }
  const vus = {};
  ex.sequence.forEach((p, i) => {
    const x = xPos(p), y = yProf[p.prof] ?? yProf.long;
    const k = `${Math.round(x)}-${Math.round(y)}`;
    const dec = ((vus[k] = (vus[k] || 0) + 1) - 1) * (mini ? 20 : 26);
    const c = COULEUR_EFFET[p.effet] || "#888";
    const actif = cour === i;
    const chemin = `M${xm} ${yR + 8} Q ${(xm + x + dec) / 2} ${yFilet - (mini ? 10 : 60)} ${x + dec} ${y}`;
    s += `<path d="${chemin}" fill="none" stroke="${c}" stroke-width="${actif ? 5 : mini ? 3 : 2.5}" stroke-linecap="round" stroke-dasharray="${actif ? "" : "6 6"}" opacity="${cour >= 0 && !actif ? 0.35 : 0.95}"/>`;
    s += `<circle cx="${x + dec}" cy="${y}" r="${actif ? 15 : mini ? 12 : 12}" fill="${c}" stroke="#fff" stroke-width="2.5"/><text x="${x + dec}" y="${y + 5}" font-size="${mini ? 14 : 14}" font-weight="900" text-anchor="middle" fill="#fff">${i + 1}</text>`;
    if (actif) s += `<circle r="7" fill="#ff7a1a" stroke="#fff" stroke-width="1.5"><animateMotion dur="0.9s" repeatCount="indefinite" path="${chemin}"/></circle>`;
  });
  if (ex.aleatoire && mini) s += `<text x="${x1 - 4}" y="${yFond - 8}" font-size="26" font-weight="900" text-anchor="end" fill="#fff" opacity=".85">?</text>`;
  return s + "</svg>";
}

function rendreDetail() {
  const d = $("#detail");
  const ex = exercice(S.exSel);
  if (!ex) { d.innerHTML = ""; return; }
  const cour = S.etat && S.etat.ex === ex.n && enSeance() ? S.etat.pas : -1;
  const alea = { position: "position au hasard", effet: "effet au hasard", tout: "pas au hasard" }[ex.aleatoire];
  d.innerHTML = `<div class="carte det"><div class="det-tete"><div><h3>${esc(ex.nom)}</h3>
    <div class="chips"><span class="chip">niveau <b class="niv">${"●".repeat(ex.niveau)}${"○".repeat(3 - ex.niveau)}</b></span><span class="chip">${ex.cadence} balles/min</span>${alea ? `<span class="chip">${alea}</span>` : ""}</div></div>
    <div class="gros-n">${ex.n}</div></div>
    <p class="hint">${esc(ex.but || "")}</p><div class="det-table">${miniTable(ex, cour)}</div>
    <div class="det-corps"><div class="pas-liste">${ex.sequence.map((p, i) => `<span class="${i === cour ? "cour" : ""}">${i + 1}. ${esc(p.pos)} · <b style="color:${COULEUR_EFFET[p.effet]}">${NOM_EFFET[p.effet] || p.effet}</b> · ${p.prof}${p.coup ? " · " + esc(p.coup) : ""}</span>`).join("")}</div>
    <div id="rapides"></div></div></div>`;
  rendreRapides();
}

function majPasDetail() {
  const ex = exercice(S.exSel);
  if (!ex) return;
  const cour = S.etat && S.etat.ex === ex.n && enSeance() ? S.etat.pas : -1;
  const t = $("#detail .det-table");
  if (t) t.innerHTML = miniTable(ex, cour);
  const items = document.querySelectorAll("#detail .pas-liste > span");
  items.forEach((el, i) => el.classList.toggle("cour", i === cour));
}

function curseur({ nom, label, min, max, pas, fmt = (v) => v, vers = (v) => v, depuis = (v) => v, aide, apres, local }) {
  const v0 = depuis(reglage(nom) ?? local ?? min);
  const val = h("span", { class: "val" }, fmt(v0));
  const r = h("input", { type: "range", min, max, step: pas, value: v0, "aria-label": label, "data-nom": nom });
  const envoyer = (v) => { val.textContent = fmt(v); if (!nom.startsWith("_")) regle(nom, vers(v), apres); };
  r.addEventListener("input", () => envoyer(+r.value));
  const pm = (sens) => h("button", { class: "pm", "aria-label": (sens > 0 ? "plus " : "moins ") + label, onclick: () => {
    r.value = Math.min(max, Math.max(min, +r.value + sens * pas)); envoyer(+r.value);
  } }, sens > 0 ? "+" : "−");
  return h("div", { class: "reglage" }, h("label", {}, label), val,
    h("div", { class: "ligne" }, pm(-1), r, pm(1)), aide ? h("div", { class: "aide" }, aide) : null);
}

function rendreRapides() {
  const z = $("#rapides");
  if (!z) return;
  z.innerHTML = "";
  z.append(h("h3", { style: "margin-top:12px" }, "Réglages rapides"),
    curseur({ nom: "cadence", label: "Cadence", min: 0, max: 90, pas: 5, local: 0, fmt: (v) => (v ? v + " balles/min" : "celle de l'exercice") }),
    curseur({ nom: "vitesse", label: "Vitesse", min: 50, max: 150, pas: 5, local: 1, vers: (v) => v / 100, depuis: (v) => Math.round(v * 100), fmt: (v) => v + " %" }),
    curseur({ nom: "lat", label: "Effet latéral", min: -1, max: 1, pas: 0.1, local: 0, fmt: (v) => (Math.abs(v) < 0.05 ? "aucun" : (v > 0 ? "+" : "") + (+v).toFixed(1)), aide: "Écarte les vitesses des roues du bas : le sens réel se valide au premier essai." }));
  const seg = h("div", { class: "seg", role: "group", "aria-label": "Niveau du joueur" });
  [["1", "Doux"], ["2", "Normal"], ["3", "Fort"]].forEach(([n, t]) =>
    seg.append(h("button", { "aria-pressed": String((reglage("niveau") ?? 2) == n), onclick: () => {
      seg.querySelectorAll("button").forEach((b) => b.setAttribute("aria-pressed", "false"));
      seg.children[n - 1].setAttribute("aria-pressed", "true");
      if (S.reg.niveau) S.reg.niveau.v = +n;
      cmd(`niveau ${n}`);
    } }, t)));
  z.append(h("div", { class: "reglage" }, h("label", {}, "Niveau"), h("span", {}), h("div", { class: "ligne" }, seg)));
}

function majRapides() {
  const e = S.etat;
  if (!e) return;
  // le robot fait foi (une commande de la console ou du NFC peut avoir changé la séance)
  if (S.reg.niveau && S.reg.niveau.v !== e.niv) { S.reg.niveau.v = e.niv; rendreRapides(); }
}

// ------------------------------------------------------------------ onglet Calibration
function etape(num, titre, ...corps) {
  return h("details", { class: "etape" }, h("summary", {}, h("span", { class: "num" }, num), titre), h("div", { class: "corps" }, ...corps));
}
const bouton = (t, c, cls = "btn") => h("button", { class: cls, onclick: typeof c === "function" ? c : () => cmd(c) }, t);
const p = (html, cls = "hint") => h("p", { class: cls, html });

function rendreCalib() {
  const v = $("#v-calib");
  v.innerHTML = "";
  v.append(h("h2", { class: "titre" }, "Calibration"),
    p("Reprend le « premier essai » de <code>firmware/README.md</code>, dans l'ordre. <b>Pas de balle dans le robot ni personne devant la tête pour les étapes 1 à 5.</b> Les réglages changent tout de suite ; « Sauvegarder » les garde après extinction."),
    h("div", { class: "sauver" }, bouton("Sauvegarder sur le robot", "sauve", "btn or"), bouton("Relire", () => chargerInfos().then(() => toast("Réglages relus"))), bouton("Valeurs d'usine", () => confirm("Remettre tous les réglages par défaut ?") && cmd("usine").then((ok) => ok && setTimeout(chargerInfos, 250)))));
  if (!connecte()) v.append(h("div", { class: "carte compat" }, p("Connecte le robot (ou lance le mode démo depuis l'onglet Jouer) pour régler.", "")));

  const butees = S.info?.butees || { pan: [-20, 20], tilt: [-15, 20] };
  const sens = (k) => (reglage("sens_m" + k) ?? 1) < 0 ? 2 : 1;

  v.append(
    etape(1, "ESC : armement et bip",
      p("Réglages AM32 (une fois, avec AM32 Configurator) : protocole DShot300 ou auto, <b>Complementary PWM désactivé</b>, <b>Brake on stop désactivé</b>, puissance de démarrage basse (~1/3), limite ~15 A par moteur, condensateur 1000 µF près de l'ESC."),
      p("À la mise sous tension, le robot envoie « zéro gaz » 3 s : l'ESC joue ses bips d'armement."),
      h("p", {}, "ESC : ", h("b", { id: "c-arm" }, "–")),
      h("div", { class: "rang" }, bouton("Faire biper les 3 moteurs", "esc bip"))),

    etape(2, "Sens de chaque roue",
      p("Chaque roue tourne seule à 3 m/s (rampe, arrêt auto après 20 s). Elle doit tirer la balle <b>vers l'avant</b>. Sinon : Arrêter, attendre l'arrêt complet, Inverser, puis « Enregistrer dans l'ESC ». Vérifie aussi que M1 est la roue du haut (sinon <code>MOTEUR_DE_ROUE</code> dans config.h)."),
      h("div", { class: "grille3" }, ...[["Haut", 1, "3 0 0"], ["Bas gauche", 2, "0 3 0"], ["Bas droite", 3, "0 0 3"]].map(([nom, k, vv]) =>
        h("div", { class: "roue" }, h("b", {}, `M${k} · ${nom}`), h("div", { class: "vit", id: "c-v" + k }, "0,0"), h("div", { class: "hint" }, "m/s"),
          h("div", { class: "rang" }, bouton("Tourner", `roues ${vv}`, "btn or"), bouton("Inverser", () => { const s = sens(k) === 1 ? 2 : 1; if (S.reg["sens_m" + k]) S.reg["sens_m" + k].v = s === 1 ? 1 : -1; cmd(`esc sens ${k} ${s}`); }))))),
      h("div", { class: "rang" }, bouton("Arrêter les roues", "roues 0", "btn plein"), bouton("Enregistrer dans l'ESC", "esc sauve"))),

    etape(3, "Visée : centre, sens et butées",
      p("Règle le <b>centre</b> jusqu'à ce que la tête soit droite (chaque changement replace la tête à 0°)."),
      curseur({ nom: "pan_centre", label: "Centre orientation (µs)", min: 1000, max: 2000, pas: 1, fmt: (v) => v + " µs", apres: () => cmd("vise 0 0", { silencieux: true }) }),
      curseur({ nom: "tilt_centre", label: "Centre inclinaison (µs)", min: 1000, max: 2000, pas: 1, fmt: (v) => v + " µs", apres: () => cmd("vise 0 0", { silencieux: true }) }),
      p("<b>Sens</b> : « +10° » doit tourner la tête vers le coup droit du joueur (droitier), et la relever pour l'inclinaison. Sinon, inverse."),
      h("div", { class: "rang" }, bouton("Orientation +10°", "vise 10 0"), bouton("Inverser l'orientation", () => inverser("pan_us_deg")),
        bouton("Inclinaison +10°", "vise 0 10"), bouton("Inverser l'inclinaison", () => inverser("tilt_us_deg"))),
      p("<b>Type de servo</b> (à vérifier au testeur de servo AVANT le premier mouvement : de 500 à 2500 µs, un servo 180° fait un demi-tour, un 270° trois quarts de tour). Un 270° réglé en 180° fait 1,5 fois chaque mouvement : la tête bascule trop et touche. Par défaut : 180° (<code>SERVO_COURSE_DEG</code> dans config.h). Ces boutons ne valent qu'après « Sauvegarder sur le robot ». Si tu as changé <code>SERVO_COURSE_DEG</code> et reflashé alors que des réglages étaient déjà enregistrés, ceux-ci gardent l'ancienne échelle : « Valeurs d'usine » puis « Sauvegarder sur le robot »."),
      h("div", { class: "rang" }, bouton("Servos 180° (11,11 µs/°)", () => echelle(11.11)), bouton("Servos 270° (7,41 µs/°)", () => echelle(7.41))),
      p("<b>Butées</b> : chaque curseur amène la tête à la butée. Elle ne doit rien toucher (vérifie à la main). Les butées mécaniques sont ±20° et −15/+20° ; au-delà de ±15° d'orientation, l'inclinaison reste ≥ −12°."),
      curseur({ nom: "pan_min", label: "Butée côté revers", min: butees.pan[0], max: 0, pas: 0.5, fmt: (v) => v + "°", apres: (x) => cmd(`vise ${x} 0`, { silencieux: true }) }),
      curseur({ nom: "pan_max", label: "Butée côté coup droit", min: 0, max: butees.pan[1], pas: 0.5, fmt: (v) => v + "°", apres: (x) => cmd(`vise ${x} 0`, { silencieux: true }) }),
      curseur({ nom: "tilt_min", label: "Inclinaison basse", min: butees.tilt[0], max: 0, pas: 0.5, fmt: (v) => v + "°", apres: (x) => cmd(`vise 0 ${x}`, { silencieux: true }) }),
      curseur({ nom: "tilt_max", label: "Inclinaison haute", min: 0, max: butees.tilt[1], pas: 0.5, fmt: (v) => v + "°", apres: (x) => cmd(`vise 0 ${x}`, { silencieux: true }) }),
      h("div", { class: "rang" }, bouton("Coin haut droite", "vise 20 20"), bouton("Coin bas gauche", "vise -20 -12"), bouton("Tout en bas", "vise 0 -15"), bouton("Centre", "vise 0 0"), bouton("Visée auto", "vise off", "btn plein")),
      h("p", {}, "Position actuelle : ", h("b", { id: "c-vise" }, "–"))),

    etape(4, "Alimentation et capteurs",
      p("Passe une balle devant chaque capteur : l'état doit changer ici (sinon règle le potentiomètre du module TCRT5000)."),
      h("div", { class: "capteurs", id: "c-capteurs" }),
      h("div", { class: "rang" }, bouton("Suivi dans la console", "capteur suivi")),
      p("<b>Roue à 4 bras</b> : « avant » doit faire monter les balles (sinon inverse les fils du moteur)."),
      h("div", { class: "rang" }, bouton("Avant 2 s", "roue4 av 2000", "btn or"), bouton("Arrière 0,5 s", "roue4 ar 500"), bouton("Stop", "roue4 stop")),
      p("<b>Plateau du seau</b> : un pas par appui, dans le bon sens (sinon inverse). S'il tourne au repos, ajuste le neutre."),
      h("div", { class: "rang" }, bouton("Plateau +", "plateau +", "btn or"), bouton("Plateau −", "plateau -"), bouton("Inverser le sens", () => inverser("plat_delta"))),
      curseur({ nom: "plat_neutre", label: "Neutre du treuil", min: 1300, max: 1700, pas: 1, fmt: (v) => v + " µs" }),
      curseur({ nom: "plat_pas", label: "Durée d'un pas", min: 50, max: 3000, pas: 10, fmt: (v) => v + " ms" })),

    etape(5, "Vitesse : étalonnage du rendement",
      p("Lance les 3 roues à une vitesse connue, filme une balle au ralenti (ou mesure-la), puis entre la vitesse réelle : le rendement est recalculé (<i>nouveau = actuel × mesurée ÷ commandée</i>)."),
      curseur({ nom: "_vtest", label: "Vitesse de test", min: 3, max: 20, pas: 0.5, local: 10, fmt: (v) => v + " m/s" }),
      h("div", { class: "rang" }, bouton("Lancer les roues", () => cmd(`roues ${valeurTest()}`), "btn or"), bouton("Arrêter", "roues 0", "btn plein")),
      h("div", { class: "rang" }, h("input", { id: "c-mesure", class: "champ", type: "number", step: "0.1", inputmode: "decimal", placeholder: "mesurée (m/s)" }),
        bouton("Calculer", () => {
          const m = +$("#c-mesure").value, c = valeurTest(), r0 = reglage("rendement") ?? 0.85;
          if (!(m > 0)) return toast("Entre la vitesse mesurée");
          const r = Math.min(1, Math.max(0.3, r0 * m / c));
          regle("rendement", +r.toFixed(3), () => toast(`rendement = ${r.toFixed(3)} (pense à Sauvegarder)`));
        })),
      h("p", {}, "Rendement actuel : ", h("b", { id: "c-rend" }, String(reglage("rendement") ?? "–"))),
      p("Puis règle les vitesses et inclinaisons par profondeur pour que les balles tombent où il faut (lance l'exercice 1 pour essayer)."),
      ...["court", "mi", "long"].map((k) => curseur({ nom: "v_" + k, label: "Vitesse " + k, min: 2, max: 30, pas: 0.5, fmt: (v) => v + " m/s" })),
      ...["court", "mi", "long"].map((k) => curseur({ nom: "tilt_" + k, label: "Inclinaison " + k, min: -15, max: 20, pas: 0.5, fmt: (v) => v + "°" })),
      h("div", { class: "rang" }, bouton("Essayer l'exercice 1", async () => { await cmd("ex 1"); cmd("start"); }, "btn or"))),

    etape(6, "Effet latéral",
      p("Lance une séance, puis essaie +0,5 et −0,5 : note de quel côté la balle tourne. Le signe de « lat » se fixe à ce moment-là."),
      h("div", { class: "rang" }, bouton("lat +0,5", "lat 0.5"), bouton("lat 0", "lat 0"), bouton("lat −0,5", "lat -0.5")),
      curseur({ nom: "gain_lat", label: "Écart des roues du bas pour lat = ±1", min: 0, max: 0.6, pas: 0.01, fmt: (v) => Math.round(v * 100) + " %" })),

    etape(7, "Sécurité Bluetooth",
      p("Si la connexion est perdue pendant une séance ou un test, le robot s'arrête (roues en rampe). Le bouton STOP passe avant toute autre commande."),
      curseur({ nom: "ble_arret", label: "Arrêt si connexion perdue", min: 0, max: 1, pas: 1, fmt: (v) => (v ? "oui" : "non") }),
      curseur({ nom: "pause_max", label: "Pause maximale", min: 5000, max: 600000, pas: 5000, fmt: (v) => Math.round(v / 1000) + " s" })),

    etape("…", "Tous les réglages", tableReglages()));
}

function valeurTest() { return +($('[data-nom="_vtest"]')?.value || 10); }
function inverser(nom) {
  const v = reglage(nom);
  if (v == null) return toast("Réglage inconnu : relis les réglages");
  regle(nom, -v);
  toast(`${nom} = ${-v}`);
}
function echelle(x) {
  for (const n of ["pan_us_deg", "tilt_us_deg"]) { const v = reglage(n) ?? 1; regle(n, Math.sign(v || 1) * x); }
}

function tableReglages() {
  if (!S.info) return p("Connecte le robot pour voir ses réglages.");
  const t = h("table", { class: "tab-reg" });
  for (const r of S.info.reglages) {
    const i = h("input", { type: "number", step: "any", inputmode: "decimal", value: S.reg[r.n].v, min: r.min, max: r.max, "aria-label": r.n });
    i.addEventListener("change", () => {
      const v = +i.value;
      if (!(v >= r.min && v <= r.max)) return toast(`${r.n} : entre ${r.min} et ${r.max}`);
      regle(r.n, v);
    });
    t.append(h("tr", {}, h("td", {}, h("b", {}, r.n), h("div", { class: "hint", style: "margin:0" }, `${r.a} [${r.min}..${r.max}]`)), h("td", {}, i)));
  }
  return t;
}

function majCalibDirect() {
  const e = S.etat;
  if (!e || S.vue !== "calib") return;
  const arm = $("#c-arm");
  if (arm) arm.textContent = e.arm ? "armés" : "armement en cours…";
  [0, 1, 2].forEach((i) => { const x = $("#c-v" + (i + 1)); if (x) x.textContent = typeof e.v?.[i] === "number" ? e.v[i].toFixed(1).replace(".", ",") : "–"; });
  const vi = $("#c-vise");
  if (vi) vi.textContent = `orientation ${e.pan}° · inclinaison ${e.tilt}°`;
  const rd = $("#c-rend");
  if (rd) rd.textContent = String(reglage("rendement") ?? "–");
  const c = $("#c-capteurs");
  if (c) {
    const un = (nom, v, oui, non) => `<div class="capteur ${v === 1 ? "on" : v < 0 ? "na" : ""}"><b>${nom}</b><span>${v < 0 ? "absent" : v ? oui : non}</span></div>`;
    c.innerHTML = un("Manchon (balle prête)", e.cap.b, "balle", "vide") + un("Goulotte pleine", e.cap.g, "balle", "libre") +
      un("Sortie de la tête (tir)", e.cap.s, "balle", "libre") + un("Seau presque vide", e.cap.n, "oui", "non") +
      `<div class="capteur"><b>Fronts comptés</b><span>${e.cap.f}</span></div><div class="capteur"><b>Roue 4 bras · plateau</b><span>${["arrière", "arrêt", "avant"][e.r4 + 1]} · ${e.pl ? (e.pl > 0 ? "+" : "−") : "arrêt"}</span></div>`;
  }
}

// ------------------------------------------------------------------ onglet Console
const PUCES = ["aide", "etat", "liste", "regles", "reset", "capteur", "esc bip", "vise off"];
for (const t of PUCES) $("#puces").append(h("button", { onclick: () => cmd(t) }, t));
let lignes = 0;
function ecrireJournal(t, cls) {
  const j = $("#journal");
  const bas = j.scrollHeight - j.scrollTop - j.clientHeight < 40;
  if (cls) j.append(h("span", { class: cls }, t)); else j.append(document.createTextNode(t));
  lignes += (t.match(/\n/g) || []).length;
  while (lignes > 600 && j.firstChild) { lignes -= ((j.firstChild.textContent || "").match(/\n/g) || []).length; j.firstChild.remove(); }
  if (bas) j.scrollTop = j.scrollHeight;
}
$("#f-cmd").addEventListener("submit", (e) => {
  e.preventDefault();
  const i = $("#cmd"), t = i.value.trim();
  if (!t) return;
  if (t === "stop") $("#a-stop").click(); else cmd(t);
  S.historique.push(t); S.iHist = S.historique.length;
  i.value = "";
});
$("#cmd").addEventListener("keydown", (e) => {
  if (e.key !== "ArrowUp" && e.key !== "ArrowDown") return;
  S.iHist = Math.max(0, Math.min(S.historique.length, S.iHist + (e.key === "ArrowUp" ? -1 : 1)));
  e.target.value = S.historique[S.iHist] || "";
  e.preventDefault();
});

// ------------------------------------------------------------------ onglet Mise à jour
let ewtCharge = false;
async function rendreMaj() {
  const v = $("#v-maj");
  const serie = "serial" in navigator;
  let ver = null;
  try { ver = await (await fetch("firmware/version.json", { cache: "no-store" })).json(); } catch (_) {}
  v.innerHTML = "";
  v.append(h("h2", { class: "titre" }, "Mise à jour du firmware"),
    h("div", { class: "carte" },
      h("p", {}, "Firmware publié : ", h("b", {}, ver ? `${ver.version} (${ver.commit}, ${ver.date.replace("T", " ")})` : "pas encore publié")),
      h("p", {}, "Firmware du robot : ", h("b", {}, S.info ? `${S.info.fw} (${String(S.info.build).slice(0, 7)})` : "connecte le robot pour le voir")),
      serie ? h("div", { id: "flash" }, h("esp-web-install-button", { manifest: "firmware/manifest.json" },
        h("button", { slot: "activate", class: "btn or gros flash-btn" }, "Installer / mettre à jour le firmware"),
        h("span", { slot: "unsupported", class: "hint" }, "Navigateur non compatible : Chrome ou Edge sur ordinateur."),
        h("span", { slot: "not-allowed", class: "hint" }, "Ouvre la page en HTTPS.")))
        : h("div", { class: "attention", html: ios ? "<b>Impossible depuis un iPhone</b> : le flash passe par le câble USB (Web Serial), que seuls <b>Chrome</b> et <b>Edge sur ordinateur</b> (Mac, PC, Linux) proposent. Ouvre cette page sur ton ordinateur." : "Ce navigateur n'a pas Web Serial : utilise <b>Chrome</b> ou <b>Edge</b> sur ordinateur." })),
    h("div", { class: "carte" }, h("h3", {}, "Comment faire"),
      h("ol", { html: `<li>Ordinateur avec <b>Chrome</b> ou <b>Edge</b>, câble USB-C <b>de données</b>.</li>
        <li>Branche l'ESP32-S3 sur son port <b>« COM » / « UART »</b> (l'autre, « USB », marche aussi). Pas besoin d'alimenter les moteurs.</li>
        <li>« Installer » → choisis le port (CP210x, CH343 ou « USB JTAG/serial »).</li>
        <li><b>Première fois</b> : accepte « Effacer l'appareil » (réglages remis à zéro). Ensuite, une mise à jour garde les réglages si tu n'effaces pas.</li>
        <li>Si la carte n'est pas reconnue : maintiens <b>BOOT</b>, appuie sur <b>RESET</b>, relâche BOOT, puis réessaie.</li>
        <li>À la fin, appuie sur RESET : le robot réapparaît en Bluetooth sous « PingPongBot ».</li>` }),
      p("Le firmware est compilé par GitHub Actions à chaque modification de <code>firmware/</code> ou des exercices, puis publié ici avec un manifest ESP Web Tools. Ligne de commande : <code>pio run -e esp32s3 -t upload</code>.")));
  if (serie && !ewtCharge && S.vue === "maj") {
    ewtCharge = true;
    import("https://unpkg.com/esp-web-tools@10/dist/web/install-button.js?module").catch(() => {
      ewtCharge = false;
      toast("ESP Web Tools non chargé (hors ligne ?)");
    });
  }
}

// ------------------------------------------------------------------ navigation
function montrer(vue) {
  S.vue = vue;
  for (const b of document.querySelectorAll(".onglets button")) b.setAttribute("aria-selected", String(b.dataset.v === vue));
  for (const s of document.querySelectorAll(".vue")) s.hidden = s.id !== "v-" + vue;
  if (vue === "calib") majCalibDirect();
  if (vue === "maj") rendreMaj();
  if (vue === "console") { const j = $("#journal"); j.scrollTop = j.scrollHeight; }
  history.replaceState(null, "", "#" + vue);
  window.scrollTo(0, 0);
}
for (const b of document.querySelectorAll(".onglets button")) b.addEventListener("click", () => montrer(b.dataset.v));

// ------------------------------------------------------------------ démarrage
async function init() {
  try {
    S.programme = await (await fetch("exercices.json")).json();
    $("#ex-source").textContent = "· programme embarqué";
  } catch (_) {
    $("#ex-source").textContent = "· connecte le robot pour les lire";
  }
  S.exSel = S.programme?.exercices[0]?.n ?? null;
  afficherAccueil(); rendreListe(); rendreDetail(); rendreCalib(); rendreMaj();
  const v = location.hash.slice(1);
  if (["jouer", "calib", "console", "maj"].includes(v)) montrer(v);
  if (new URLSearchParams(location.search).has("demo") && S.programme) lancerDemo();
  ecrireJournal("Journal du robot. Les commandes sont celles de la console série (« aide »).\n");
  if ("serviceWorker" in navigator && location.protocol === "https:") navigator.serviceWorker.register("sw.js").catch(() => {});
}
init();
