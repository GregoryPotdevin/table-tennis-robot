"""Électronique détaillée + tous les câbles + fixations, pour v0.5 et v0.6.
Sorties : parts*/<carte>_0.stl, parts*/clip*_0.stl, site/cables.json, rapport de vérification."""
import numpy as np, trimesh, json, math, glob
from trimesh.transformations import rotation_matrix as R

def cr(P, n=10):
    """Catmull-Rom centripète, échantillonné (n points par segment)."""
    P = [np.array(p, float) for p in P]
    if len(P) == 2: return np.linspace(P[0], P[1], n + 1)
    Q = [2 * P[0] - P[1]] + P + [2 * P[-1] - P[-2]]
    out = []
    for i in range(1, len(Q) - 2):
        p0, p1, p2, p3 = Q[i - 1:i + 3]
        t0 = 0; t1 = t0 + np.linalg.norm(p1 - p0) ** .5 + 1e-6; t2 = t1 + np.linalg.norm(p2 - p1) ** .5 + 1e-6; t3 = t2 + np.linalg.norm(p3 - p2) ** .5 + 1e-6
        for t in np.linspace(t1, t2, n, endpoint=False):
            a1 = (t1 - t) / (t1 - t0) * p0 + (t - t0) / (t1 - t0) * p1
            a2 = (t2 - t) / (t2 - t1) * p1 + (t - t1) / (t2 - t1) * p2
            a3 = (t3 - t) / (t3 - t2) * p2 + (t - t2) / (t3 - t2) * p3
            b1 = (t2 - t) / (t2 - t0) * a1 + (t - t0) / (t2 - t0) * a2
            b2 = (t3 - t) / (t3 - t1) * a2 + (t - t1) / (t3 - t1) * a3
            out.append((t2 - t) / (t2 - t1) * b1 + (t - t1) / (t2 - t1) * b2)
    out.append(P[-1]); return np.array(out)
plen = lambda A: float(np.linalg.norm(np.diff(A, axis=0), axis=1).sum())
DZ = -8                                               # colonne v0.5 : col_top 242 (les coordonnées du module ci-dessous sont écrites pour 210)
up = lambda p: [p[0], p[1], p[2] + DZ]
flip = lambda p: [-p[0], p[1], 472 - p[2]]            # module tête retourné (v0.6) : drop_z0 + col_top

# ---------------- cartes électroniques (u le long de Y, v le long de X) ----------------
LAY = {"pd": (4, 34, 44, 56, 8), "fuse": (38, 63, 44, 54, 12), "wago1": (4, 24, 4, 17, 16), "wago2": (26, 46, 4, 17, 16),
       "buck": (26, 48, 22, 39, 8), "esp": (50, 113, 4, 32, 13), "tmc": (67, 87, 36, 51, 12), "drv1": (90, 115, 36, 56, 10), "buck6": (117, 142, 36, 56, 8)}
def boards(o, L, with2):
    x0, y0, z0 = o; out = {}
    for k, (u0, u1, v0, v1, h) in LAY.items():
        if not with2:                       # v0.6 : plus de DRV8871 (le plateau = servo treuil), le 6 V prend sa place
            if k == "buck6": continue
            if k == "drv1": k, h = "buck6", 8
        out[k] = ((x0 + v0, y0 + u0, z0 + 3), (x0 + v1, y0 + u1, z0 + 3 + h))
    out["eplate"] = ((x0, y0, z0), (x0 + 64, y0 + L, z0 + 3))
    return out
def top(b, fu=.5, fv=.5, dz=1):  # point sur le dessus d'une carte
    (a, b2) = b; return [a[0] + (b2[0] - a[0]) * fv, a[1] + (b2[1] - a[1]) * fu, b2[2] + dz]

V = {}
B5 = boards((-75, -250, 3), 145, True); B6 = boards((-97, -40, 15), 120, False)
B7 = boards((-115, -205, 3), 145, True)
B8 = {k: v for k, v in B7.items() if k != "tmc"}          # v0.8 : plus de TMC2209 (orientation = servo)
B5["switch"] = ((-80, -210, 44), (-72, -190, 56)); B6["switch"] = ((-102, 50, 34), (-94, 70, 46)); B7["switch"] = ((-120, -170, 44), (-112, -150, 56))

# ---------------- câbles du module tête (repère v0.5) ----------------
A = [23.3, -23.3, 182]          # ancrage fixe de la boucle de rotation (clip sur le collier du support)
Rp = [55, 20, 204]        # ancrage tournant : clip sous la traverse de fourche, le câble remonte par un trou vers l'ESC
P1 = [80, 30, 236]        # clip sous le bras de fourche (tourne avec l'orientation)
P2 = [45, 76, 262]        # clip sur le manchon (bascule avec la tête)
MOD_PAN = [
    dict(id="esc_in", n="Faisceau → ESC (par le trou de la traverse)", c="h", r=3.6, P=[Rp, [55, 20, 212], [55, 20, 219]], fix="Passe dans un trou Ø14 de la traverse."),
    dict(id="esc_ph", n="ESC → moteurs (9 phases)", c="m", r=2.6, P=[[66, 30, 228], [86, 30, 230], P1], fix="Gaine thermo par moteur, collier sur la traverse."),
    dict(id="servo", n="Câble du servo", c="s", r=1.4, P=[[102, 41, 274], [100, 22, 248], [96, -16, 226], [72, -14, 225], [60, 3, 224]], fix="Collier sur le bras de fourche."),
]
MOD_TILT = [
    dict(id="prox", n="Capteur de passage TCRT5000 (le tien, sur le manchon)", c="s", r=1.2, P=[P2, [42, 72, 290], [24, 66, 312], [11, 68, 318]], fix="Câble Dupont 3 fils, 1 collier sur le manchon. Alimenter en 3,3 V."),
    dict(id="mot0", n="Phases moteur haut", c="m", r=1.6, P=[P2, [46, 76, 300], [20, 76, 333], [-30, 77, 332], [-30, 86, 332], [-30, 92, 332], [-30, 102, 332]], fix="Par le trou du haut de la plaque arrière, collier sur le manchon."),
    dict(id="mot1", n="Phases moteur bas gauche", c="m", r=1.6, P=[P2, [47, 76, 245], [20, 77, 238], [-30.1, 77, 228], [-30.1, 86, 228], [-30.1, 92, 228], [-30.1, 102, 228]], fix="Par le trou bas gauche."),
    dict(id="mot2", n="Phases moteur bas droit", c="m", r=1.6, P=[P2, [52, 76, 276], [60, 77, 280], [60, 86, 280], [60, 92, 280], [60, 102, 280]], fix="Par le trou bas droit."),
]
A, Rp, P1, P2 = up(A), up(Rp), up(P1), up(P2)
for c in MOD_PAN + MOD_TILT: c["P"] = [up(p) if not isinstance(p, list) or len(p) == 3 else p for p in c["P"]]
def loop_pan(theta, Aa, Rr, z_flip=False, C0=(0, 0), rad=70):
    """Boucle de service orientation : de Aa (fixe) à Rr tourné de theta autour de l'axe vertical passant par C0."""
    c, s = math.cos(theta), math.sin(theta); cx, cy = C0
    Rt = np.array([cx + (Rr[0] - cx) * c - (Rr[1] - cy) * s, cy + (Rr[0] - cx) * s + (Rr[1] - cy) * c, Rr[2]]); Aa = np.array(Aa, float)
    mxy = (Aa[:2] + Rt[:2]) / 2 - [cx, cy]; mxy = mxy / (np.linalg.norm(mxy) + 1e-9) * rad + [cx, cy]
    M = np.array([mxy[0], mxy[1], (Aa[2] + Rt[2]) / 2])
    C = 2 * M - (Aa + Rt) / 2
    return np.array([(1 - t) ** 2 * Aa + 2 * (1 - t) * t * C + t ** 2 * Rt for t in np.linspace(0, 1, 28)])
def loop_tilt(pan, tilt, p1, p2, oz, sag, C0=(0, 0)):
    Rt = R(pan, [0, 0, 1], [C0[0], C0[1], 0]); Tt = R(tilt, [1, 0, 0], [0, 62, oz])
    a = (Rt @ np.append(p1, 1))[:3]; b = (Rt @ Tt @ np.append(p2, 1))[:3]
    C = (a + b) / 2 + (Rt[:3, :3] @ np.array(sag))
    return np.array([(1 - t) ** 2 * a + 2 * (1 - t) * t * C + t ** 2 * b for t in np.linspace(0, 1, 20)])

# ---------------- câbles fixes ----------------
def st5():
    b = B5; G = [-45, 40, 133]
    return [
     dict(id="usb", n="USB-C batterie → module PD", c="u", r=2.4, P=[[53, -258, 25], [40, -270, 10], [-10, -268, 8], [-30, -255, 9], top(b["pd"], 0, .5, 0)], fix="2 embases adhésives au fond du socle."),
     dict(id="chg", n="Prise de charge → batterie (USB-C)", c="u", r=2.4, P=[[-11, -288, 25], [10, -282, 20], [45, -268, 22], [53, -259, 32]], fix="Prise vissée dans la paroi arrière."),
     dict(id="pdf", n="Module PD → fusible (15 V)", c="p", r=1.8, P=[top(b["pd"], 1, .5, 0), top(b["fuse"], 0, .5, 0)], fix="Court, soudé."),
     dict(id="fsw", n="Fusible → interrupteur", c="p", r=1.8, P=[top(b["fuse"], 1, .5), [-50, -192, 30], [-72, -200, 50]], fix="Embase adhésive sur la paroi gauche."),
     dict(id="swau", n="Interrupteur ↔ arrêt d'urgence (aller-retour)", c="p", r=2.2, P=[[-72, -200, 50], [-72, -120, 70], [-72, -20, 88], [-74, 5, 95]], fix="3 embases sur la paroi gauche."),
     dict(id="auw", n="Arrêt d'urgence → Wago +15 V", c="p", r=1.8, P=[[-70, 0, 90], [-68, -80, 50], [-66, -200, 26], top(b["wago1"])], fix="Avec le câble précédent."),
     dict(id="gnd", n="Masse PD → Wago masse", c="n", r=1.8, P=[top(b["pd"], 1, .2, 0), [-30, -214, 22], [-45, -226, 28], top(b["wago2"], .5, .5, 4)], fix="Sur la platine."),
     dict(id="wtmc", n="Wago → TMC2209 (15 V)", c="p", r=1.4, P=[top(b["wago1"], .8, .5, 4), [-45, -195, 28], top(b["tmc"], .2, .5, 3)], fix="Sur la platine."),
     dict(id="wdrv", n="Wago → DRV8871 du piston + convertisseur 6 V (15 V)", c="p", r=1.4, P=[top(b["wago1"], .9, .5, 4), [-42, -190, 30], [-28, -150, 26], top(b["drv1"], .3, .5, 3), [-28, -125, 22], top(b["buck6"], .5, .5, 3)], fix="Sur la platine."),
     dict(id="wbk", n="Wago → convertisseur 5 V", c="p", r=1.4, P=[top(b["wago2"], .5, .8), top(b["buck"], .2)], fix="Sur la platine."),
     dict(id="b5v", n="Convertisseur → ESP32 (5 V)", c="p", r=1.2, P=[top(b["buck"], .9), top(b["esp"], .05)], fix="Sur la platine."),
     dict(id="etmc", n="ESP32 → TMC2209 (STEP DIR EN UART)", c="s", r=1.2, P=[top(b["esp"], .35, .95), top(b["tmc"], .3, .2)], fix="Nappe Dupont."),
     dict(id="edrv", n="ESP32 → DRV8871 du piston (G8, G9)", c="s", r=1.2, P=[top(b["esp"], .7, .95, 2), [-40, -150, 24], top(b["drv1"], .5, .2, 3)], fix="Nappe Dupont."),
     dict(id="nema", n="TMC2209 → NEMA17 orientation", c="m", r=2.0, P=[top(b["tmc"], .9), [-52, -100, 25], [-52, 20, 60], [-47, 38, 120], G, [-55, 32, 150], [-62, 23, 162]], fix="Dans le faisceau jusqu'au passe-fil, puis collier sur le support moteur."),
     dict(id="mplt", n="Servo treuil du plateau : 6 V + signal ESP32 (G1)", c="s", r=1.4, P=[top(b["buck6"], .2), [-18, -150, 40], [-14, -195, 70], [-11, -198, 95]], fix="Rallonge servo, 2 embases sous le bol."),
     dict(id="mpsh", n="DRV8871 → moteur du poussoir", c="m", r=1.6, P=[top(b["drv1"], .8), [-5, -140, 16], [-5, -100, 12], [0, -60, 12], [45, -40, 12], [60, 20, 14], [66, 55, 25], [63, 60, 33]], fix="4 embases au fond du socle, loin de la manivelle."),
     dict(id="irp", n="ESP32 → IR passage (×2)", c="s", r=1.3, P=[top(b["esp"], .6, .3), [-56, -20, 60], [-44, -6, 110], [-39, -4, 117]], fix="Collier sur le pied de colonne."),
     dict(id="irp2", n="IR passage, côté droit", c="s", r=1.1, P=[[-44, -6, 110], [-30, 40, 112], [30, 40, 112], [39, -4, 117]], fix="Contourne le pied par l'avant, au-dessus des cliquets, 2 colliers."),
     dict(id="hall", n="ESP32 → capteur d'origine (Hall)", c="s", r=1.1, P=[G, [0, 46, 150], [40, 32, 168], [46, 7, 187]], fix="Collier sur le collier du support."),
     dict(id="lvl", n="ESP32 → capteur de niveau", c="s", r=1.1, P=[top(b["esp"], .3, .5, 3), [-50, -110, 30], [-10, -100, 26], [30, -100, 14], [70, -110, 60], [72, -110, 126], [82, -150, 150], [85, -170, 180]], fix="Embases au fond et sur la paroi droite, sort sous le capot."),
     dict(id="harn", n="Faisceau vers la tête (gaine tressée)", c="h", r=3.6, P=[top(b["esp"], .8, .5, 3), [-58, -40, 40], [-48, 30, 100], G, [0, 44, 150], [38, 20, 158], [34, -12, 165], A], fix="15 V + masse, 6 V servo, 3,3 V, 3 DShot, signal servo, TCRT5000 (+ 2 IR plus tard). Passe-fil dans le capot, collier sur le collier du support."),
    ]
def st6():
    b = B6; G = [-78, -100, 62]; T = [-78, -100, 300]
    return [
     dict(id="usb", n="USB-C batterie → module PD", c="u", r=2.4, P=[[30, -102, 28], [-20, -108, 24], [-47, -60, 22], top(b["pd"], 0, .5, 0)], fix="Embases dans le boîtier."),
     dict(id="pdf", n="Module PD → fusible (15 V)", c="p", r=1.8, P=[top(b["pd"], 1, .5, 0), top(b["fuse"], 0, .5, 0)], fix="Court, soudé."),
     dict(id="fsw", n="Fusible → interrupteur", c="p", r=1.8, P=[top(b["fuse"], 1, .5), [-80, 50, 40], [-94, 60, 40]], fix="Embase sur la paroi."),
     dict(id="swau", n="Interrupteur ↔ arrêt d'urgence", c="p", r=2.2, P=[[-94, 60, 40], [-85, 90, 48], [-70, 100, 56]], fix="Embase sous le couvercle."),
     dict(id="auw", n="Arrêt d'urgence → Wago +15 V", c="p", r=1.8, P=[[-68, 98, 55], [-85, 40, 45], top(b["wago1"])], fix="Avec le précédent."),
     dict(id="gnd", n="Masse PD → Wago masse", c="n", r=1.8, P=[top(b["pd"], 1, .2, 0), [-62, -5, 36], top(b["wago2"], .5, .5, 4)], fix="Sur la platine."),
     dict(id="wtmc", n="Wago → TMC2209 (15 V)", c="p", r=1.4, P=[top(b["wago1"], .8, .5, 6), [-74, 8, 42], top(b["tmc"], .2)], fix="Sur la platine."),
     dict(id="wdrv", n="Wago → convertisseur 6 V (15 V)", c="p", r=1.4, P=[top(b["wago1"], .9), [-66, 30, 40], [-60, 50, 34], top(b["buck6"], .3)], fix="Sur la platine."),
     dict(id="wbk", n="Wago → convertisseur 5 V", c="p", r=1.4, P=[top(b["wago2"], .5, .8), top(b["buck"], .2)], fix="Sur la platine."),
     dict(id="b5v", n="Convertisseur → ESP32 (5 V)", c="p", r=1.2, P=[top(b["buck"], .9), top(b["esp"], .05)], fix="Sur la platine."),
     dict(id="etmc", n="ESP32 → TMC2209", c="s", r=1.2, P=[top(b["esp"], .35, .95), top(b["tmc"], .3, .2)], fix="Nappe Dupont."),
     dict(id="harn", n="Faisceau principal (gaine tressée)", c="h", r=4.2, P=[top(b["esp"], .2, .5, 3), [-80, -25, 46], [-84, -70, 46], [-78, -96, 48], G, [-78, -100, 80], [-78, -100, 120], [-78, -100, 200], T], fix="Sort par le passe-fil du couvercle et longe le tube arrière gauche du trépied : 4 colliers."),
     dict(id="harn2", n="Faisceau vers la tête", c="h", r=3.6, P=[T, [-52, -58, 299], [-36, -36, 298], flip(A)], fix="Collier sur le collier du support."),
     dict(id="nema", n="TMC2209 → NEMA17 orientation", c="m", r=2.0, P=[T, [-40, -84, 280], [20, -64, 278], [55, -40, 284], [62, -23, 300]], fix="Collier sur la platine."),
     dict(id="mplt", n="Servo treuil du plateau : 6 V + signal ESP32 (G1)", c="s", r=1.4, P=[T, [-40, -84, 292], [-14, -88, 300]], fix="Rallonge servo, collier sur la platine."),
     dict(id="irp", n="ESP32 → IR passage (×2)", c="s", r=1.3, P=[[-78, -100, 312], [-40, -12, 322], [-36, -4, 322]], fix="Collier sur le tube de descente."),
     dict(id="irp2", n="IR passage, côté droit", c="s", r=1.1, P=[[-40, -12, 322], [0, -34, 328], [36, -4, 322]], fix="Contourne le tube par l'arrière."),
     dict(id="hall", n="ESP32 → capteur d'origine (Hall)", c="s", r=1.1, P=[[-78, -100, 296], [-50, -30, 286], [-46, -7, 282]], fix="Collier sur le collier du support."),
     dict(id="lvl", n="ESP32 → capteur de niveau", c="s", r=1.1, P=[[-78, -100, 318], [-46, -140, 326], [0, -140, 326], [40, -129, 326], [80, -60, 326], [116, -60, 332], [116, -60, 368], [120, -60, 376]], fix="Colliers sous l'anneau, puis le long du réservoir."),
    ]

def st7():
    b = B7; G = [-45, 40, 95]; D = np.array([-40, 45, 0])
    base = {c["id"]: c for c in st5()}
    def sh(cid, n=None):                     # même câble que la v0.5 sur la platine, décalé avec elle
        c = dict(base[cid]); P = []
        for p in c["P"]: P.append(p)
        c["P"] = [list(np.array(p, float) + D) for p in P]
        if n: c["n"] = n
        return c
    out = [
     dict(id="usb", n="USB-C batterie → module PD (à débrancher pour sortir la batterie)", c="u", r=2.4, P=[[104, -62, 40], [80, -52, 12], [20, -45, 8], [-46, -52, 8], [-48, -150, 12], [-60, -196, 20], top(b["pd"], 0, .5, 0)], fix="Embases adhésives au fond de la caisse, boucle de 10 cm côté tiroir."),
     dict(id="fsw", n="Fusible → interrupteur", c="p", r=1.8, P=[top(b["fuse"], 1, .5), [-90, -140, 35], [-112, -160, 50]], fix="Embase sur la paroi gauche."),
     dict(id="swau", n="Interrupteur ↔ arrêt d'urgence (aller-retour)", c="p", r=2.2, P=[[-112, -160, 50], [-114, -60, 62], [-108, 40, 78], [-100, 60, 88]], fix="3 embases sur la paroi gauche."),
     dict(id="auw", n="Arrêt d'urgence → Wago +15 V", c="p", r=1.8, P=[[-97, 58, 86], [-104, -40, 55], [-100, -170, 30], top(b["wago1"])], fix="Avec le câble précédent."),
     dict(id="nema", n="TMC2209 → NEMA17 orientation", c="m", r=2.0, P=[top(b["tmc"], .9), [-70, -60, 30], [-55, 20, 60], [-47, 38, 82], G, [-55, 32, 150], [-62, 23, 162]], fix="Faisceau jusqu'au passe-fil de la planche, collier sur le support moteur."),
     dict(id="mplt", n="Servo treuil du plateau : 6 V + signal ESP32 (G1)", c="s", r=1.4, P=[top(b["buck6"], .2), [-40, -100, 30], [-16, -185, 60], [-11, -204, 80]], fix="Rallonge servo, 2 embases au fond."),
     dict(id="mpsh", n="DRV8871 → moteur du poussoir", c="m", r=1.6, P=[top(b["drv1"], .8), [-45, -90, 16], [-40, -60, 12], [0, -60, 12], [45, -40, 12], [60, 20, 14], [66, 55, 25], [63, 60, 33]], fix="4 embases au fond de la caisse, loin de la manivelle."),
     dict(id="irp", n="ESP32 → IR passage (×2, plus tard)", c="s", r=1.3, P=[top(b["esp"], .6, .3), [-60, -20, 40], [-50, 30, 75], G, [-44, -6, 110], [-39, -4, 117]], fix="Par le passe-fil, collier sur le pied de colonne."),
     base["irp2"], base["hall"] | dict(P=[G] + base["hall"]["P"][1:]),
     dict(id="lvl", n="ESP32 → capteur de niveau (plus tard)", c="s", r=1.1, P=[top(b["esp"], .3, .5, 3), [-60, -20, 40], [-50, 30, 75], G, [-20, 70, 106], [60, 60, 106], [112, -40, 106], [121, -150, 120], [121, -160, 175]], fix="Par le passe-fil, puis colliers adhésifs sur la planche et le seau."),
     dict(id="harn", n="Faisceau vers la tête (gaine tressée)", c="h", r=3.6, P=[top(b["esp"], .8, .5, 3), [-90, -60, 40], [-60, 20, 70], G, [0, 44, 150], [38, 20, 158], [34, -12, 165], A], fix="15 V + masse, 6 V servo, 3,3 V, 3 DShot, signal servo, TCRT5000. Passe-fil de la planche, collier sur le collier du support."),
    ]
    out += [sh(k) for k in ("pdf", "gnd", "wtmc", "wdrv", "wbk", "b5v", "etmc", "edrv")]
    for c in out:                          # traversée verticale du passe-fil de la planche
        P = [list(map(float, p)) for p in c["P"]]
        for i in range(len(P) - 1, -1, -1):
            if P[i] == [float(x) for x in G] and c["id"] in ("irp", "lvl"):
                if i + 1 < len(P): P.insert(i + 1, [-45, 41, 110])
                if i > 0: P.insert(i, [-45, 40, 80])
        c["P"] = P
    return out

def st8():
    b = B8; G = [-45, 40, 95]
    out = [c for c in st7() if c["id"] not in ("nema", "hall", "wtmc", "etmc")]
    for c in out:
        if c["id"] == "mpsh":
            c.update(n="DRV8871 → moteur de la roue à 4 bras", P=[top(b["drv1"], .8), [-45, -90, 16], [-40, -60, 12], [0, -60, 12], [45, -40, 12], [80, 0, 20], [80, 32, 60], [76, 32, 72]], fix="4 embases au fond de la caisse, puis le long de l'équerre du moteur.")
        if c["id"] == "irp2":
            c.update(P=[[-44, -6, 110], [-30, 40, 130], [30, 40, 130], [39, -4, 117]], fix="Passe au-dessus du capot de la roue, 2 colliers.")
    out.append(dict(id="srvpan", n="Servo d'orientation : 6 V + signal ESP32 (G15)", c="s", r=1.4, P=[top(b["buck6"], .5), [-70, -60, 30], [-55, 20, 60], [-47, 38, 82], G, [-62, 30, 120], [-78, 12, 150]], fix="Rallonge servo dans le faisceau, puis collier sur le support."))
    return out
# ---------------- v0.9 : coude fixe, étrier tournant autour de (0, 40), tête à z 232 ----------------
G9 = [45, 40, 95]         # passe-fil de la planche : à droite depuis le 9/12 (il était en x -45)
A9 = [47.5, 43, 152]      # clip fixe : plaqué contre la FACE DROITE du coude (26/12 : en [38, 58, 170] le cadre tapait dedans, tête à droite et vers le bas)
R9 = [34, 53.8, 186]      # clip tournant : collé sur la face de la traverse de l'étrier côté tête (y 50), sous le bras droit
# 9/12 : le servo d'inclinaison est embarqué sur la tête (côté droit) ; la boucle d'inclinaison passe donc À GAUCHE
# (le côté droit du dos de la tête est pris par le servo et son berceau) : le faisceau longe la traverse vers le bras gauche.
P19 = [-44, 63, 207]      # clip sur le bras gauche de l'étrier, sous l'axe
P29 = [-45, 76, 214]      # clip sur le bord gauche de la bride du manchon
# v0.9 du 8/12 (2e version) : l'ESC est plaqué debout contre l'arrière de la tête (il bascule avec elle). Les 9 phases ne passent
# aucune boucle ; le faisceau (15 V + masse + 3 DShot, avec les fils du TCRT5000, du lecteur NFC et, depuis le 9/12, du servo
# d'inclinaison) passe les deux boucles.
MOD9_PAN = [
    dict(id="esc_in", n="Faisceau → bras gauche de l'étrier (15 V + masse + 3 DShot, 6 V + signal du servo d'inclinaison, 2 TCRT5000, NFC)", c="h", r=3.0, P=[R9, [20, 57, 191], [-20, 57, 191], [-33, 58, 198], [-38, 64, 205], P19], fix="Du clip collé derrière la traverse, longe la traverse vers la gauche (derrière le bossage, au-dessus de l'arc d'appui) puis le bras gauche jusqu'au clip sous l'axe, 2 colliers."),
]
MOD9_TILT = [dict(c, P=[P29, [-47, 77.5, 238], [-46, 77, 252], [-42, 68, 266], [-32, 60, 276], [-10, 58, 280], [12, 58, 284], [21, 59, 285]], fix="Câble Dupont 3 fils : du clip de la bride (côté gauche), monte le long du bord gauche de la bride, passe derrière l'ESC (au-dessus de ses écrous) jusqu'à la fiche (qui monte à 60° derrière le bas droit de l'ESC). Alimenter en 3,3 V.") for c in MOD_TILT if c["id"] == "prox"]
MOD9_TILT += [
    dict(id="esc_in2", n="Faisceau → ESC (15 V + masse + 3 DShot)", c="h", r=3.0, P=[P29, [-47, 77, 236], [-46.5, 76, 254], [-42, 69, 266], [-26, 64, 265.5], [-4, 64.5, 265.5]], fix="Du clip de la bride (côté gauche), monte le long du bord gauche de la bride (1 collier), passe derrière la patte gauche du support et arrive par la gauche sur les pastilles d'alimentation (bas de l'ESC), sous ses écrous."),
    dict(id="srvt", n="Câble du servo d'inclinaison (6 V + signal G7)", c="s", r=1.4, P=[[80.5, 62, 201], [80.5, 66, 192], [70, 76, 190], [40, 78, 190], [0, 78, 191], [-30, 78, 194], [-44, 77.5, 205], P29], fix="Sort sous le corps du servo (côté opposé au palonnier), passe sous le berceau puis sous la bride du manchon (2 colliers) jusqu'au clip de gauche, où il rejoint le faisceau. Le servo bascule avec la tête : seul le faisceau passe la boucle d'inclinaison."),
    dict(id="mot0", n="ESC → moteur du haut (3 phases)", c="m", r=1.6, P=[[-14, 68, 288], [-21, 68.5, 287], [-26, 73, 285], [-30, 82, 284], [-30, 92, 284], [-30, 102, 284]], fix="5 cm : du bord gauche de l'ESC directement dans le trou du haut de la plaque arrière, juste à côté (le trou Ø16 est un passe-fil, pas un trou de vis)."),
    dict(id="mot1", n="ESC → moteur bas gauche (3 phases)", c="m", r=1.6, P=[[-12, 68, 272], [-22, 68, 266], [-34, 68, 264], [-43, 72, 262], [-45, 77.5, 245], [-45, 77.5, 212], [-40, 77.5, 196], [-30.1, 77, 180], [-30.1, 86, 180], [-30.1, 92, 180], [-30.1, 102, 180]], fix="Passe derrière la patte gauche du support, descend le long du bord gauche de la bride du manchon avec le faisceau (1 collier), puis entre par le trou bas gauche."),
    dict(id="mot2", n="ESC → moteur bas droit (3 phases)", c="m", r=1.6, P=[[12, 68, 290], [24, 68, 288], [33, 70, 284], [42, 75, 276], [52, 77.5, 270], [55.3, 77.5, 260], [55.3, 77.5, 242], [58, 80, 236], [60, 86, 232], [60, 92, 232], [60, 102, 232]], fix="Du bord droit de l'ESC, passe au-dessus de la patte droite du support, descend dans la goulotte du berceau du servo (entre le servo et la plaque arrière) et entre par le trou bas droit."),
]
MOD9_TILT.append(dict(id="tir", n="Capteur de tir TCRT5000 n°2 (3,3 V, masse, signal G11)", c="s", r=1.2,
    P=[P29, [-47, 77.5, 238], [-46, 77, 254], [-42, 70, 268], [-36, 72, 276], [-29, 76, 282], [-30, 86, 274], [-30, 100, 272], [-33, 112, 265], [-38, 121, 261], [-38, 128, 256], [-36, 130, 253]],
    fix="Câble Dupont 3 fils (10/12) : monte avec le faisceau le long du bord gauche de la bride, entre dans la tête par le trou Ø16 des phases du moteur du haut, puis longe le carter vers l'avant (créneau haut gauche, entre la roue du haut et la roue bas gauche) jusqu'à la fiche du capteur, derrière la plaque avant. 1 point de colle chaude sur le carter, loin des roues. Alimenter en 3,3 V."))
MOD9_TILT.append(dict(id="nfc", n="Lecteur NFC PN532 (I2C : 3,3 V, masse, SDA G16, SCL G17)", c="s", r=1.3,
    P=[P29, [-47, 77.5, 238], [-46, 77, 254], [-42, 70, 268], [-36, 72, 276], [-29, 76, 282], [-30, 86, 274], [-30, 100, 272], [-27, 112, 261.5], [-24, 140, 261], [-20, 152, 261], [-6, 156.5, 261.5]],
    fix="4 fils soudés sur la carte (sans connecteur). Monte avec le faisceau le long du bord gauche de la bride, entre dans le trou du haut de la plaque arrière, sous le support Hall, puis sous le moteur du haut jusqu'au bas de la carte. ATTENTION : ce dernier tronçon passe à ≈ 7 mm de la roue du haut (8 000 tr/min) : glisse les 4 fils dans une gaine thermo et plaque-les par 2 points de colle chaude (ou un collier adhésif) sous le moteur, puis vérifie à la main, roue arrêtée, qu'aucun fil ne peut l'atteindre. Interrupteurs de la carte : I2C (SW1 ON, SW2 OFF)."))
# v0.9 du 9/12 : platine à DROITE, contre le tiroir (batterie, moteur de la roue, servo d'orientation et clip A9 sont à droite),
# 60 mm de large (x 26..86 : entre la goulotte et le berceau), y -205..-60 ; cartes retournées bout pour bout : module PD, fusible
# et Wago devant (près du port de la batterie et de l'interrupteur), pilotes et 6 V derrière (près du servo treuil).
# Passe-fil de la planche à droite (x 45, y 40) ; interrupteur sur la paroi droite, devant l'ouverture du tiroir.
def boards9(x0=26, y1=-60, z0=3, L=145, W=60):
    out = {}
    for k, (u0, u1, v0, v1, h) in LAY.items():
        if k == "tmc": continue
        out[k] = ((x0 + v0, y1 - u1, z0 + 3), (x0 + v1, y1 - u0, z0 + 3 + h))
    out["eplate"] = ((x0, y1 - L, z0), (x0 + W, y1, z0 + 3))
    out["switch"] = ((112, -50, 44), (120, -30, 56))
    return out
B9 = boards9()
def st9():
    b = B9; G = G9; SW = [116, -40, 50]
    H = [[45, -80, 30], [46, -20, 36], [46, 5, 60], [45, 25, 76], G]          # tronc commun : platine -> passe-fil, au-dessus du moteur de la roue
    out = [
     dict(id="usb", n="USB-C batterie → module PD (à débrancher pour sortir la batterie)", c="u", r=2.4, P=[[104, -62, 40], [97, -55, 34], [86, -57, 24], top(b["pd"], 1, .5, 0)], fix="Court : du port avant de la batterie au module PD, juste devant le tiroir. 1 embase au fond."),
     dict(id="pdf", n="Module PD → fusible (15 V)", c="p", r=1.8, P=[top(b["pd"], 0, .5, 0), [76, -96, 22], top(b["fuse"], 1, .5, 0)], fix="Court, soudé."),
     dict(id="fsw", n="Fusible → interrupteur", c="p", r=1.8, P=[top(b["fuse"], .9, .7), [84, -64, 30], [98, -54, 40], SW], fix="Embase sur la paroi droite."),
     dict(id="sww", n="Interrupteur → Wago +15 V", c="p", r=1.8, P=[SW, [96, -48, 38], [62, -56, 30], top(b["wago1"], .8, .5, 4)], fix="Passe devant le module PD, 1 embase au fond."),
     dict(id="gnd", n="Masse PD → Wago masse", c="n", r=1.8, P=[top(b["pd"], .2, .2, 0), [58, -92, 26], top(b["wago2"], .5, .5, 4)], fix="Sur la platine."),
     dict(id="wdrv", n="Wago → DRV8871 de la roue + convertisseur 6 V (15 V)", c="p", r=1.4, P=[top(b["wago1"], .2, .5, 4), [44, -112, 28], [60, -146, 26], top(b["drv1"], .8, .5, 3), [86, -172, 22], top(b["buck6"], .8, .5, 3)], fix="Sur la platine."),
     dict(id="wbk", n="Wago → convertisseur 5 V", c="p", r=1.4, P=[top(b["wago2"], .5, .8, 4), top(b["buck"], .5, .2)], fix="Sur la platine."),
     dict(id="b5v", n="Convertisseur → ESP32 (5 V)", c="p", r=1.2, P=[top(b["buck"], .1, .5), top(b["esp"], .95, .5)], fix="Sur la platine."),
     dict(id="edrv", n="ESP32 → DRV8871 de la roue (G8, G9)", c="s", r=1.2, P=[top(b["esp"], .3, .95, 2), top(b["drv1"], .5, .2, 3)], fix="Nappe Dupont."),
     dict(id="mplt", n="Servo treuil du plateau : 6 V + signal ESP32 (G1)", c="s", r=1.4, P=[top(b["buck6"], .3, .2), [44, -190, 30], [20, -181, 58], [11.5, -178, 72]], fix="Rallonge servo courte : le servo est vissé sous la planche, juste à côté de la platine."),
     dict(id="mpsh", n="DRV8871 → moteur de la roue à 4 bras", c="m", r=1.6, P=[top(b["drv1"], .8, .8), [84, -120, 28], [84, -60, 28], [80, 0, 36], [76, 32, 45]], fix="Longe le bord droit de la platine (2 embases au fond) jusqu'aux bornes du moteur."),
     dict(id="feedp", n="ESP32 → capteur « goulotte pleine » (OPTION, TCRT5000, signal G10)", c="s", r=1.2, P=[top(b["esp"], .6, .3), [40, -128, 30], [52, -70, 30], [46, -56, 50], [41, -50, 63], [39.6, -49.5, 65]], fix="Option : câble Dupont 3 fils court, de la platine au capteur vissé sur le flanc droit de la goulotte (sous la planche). Sans capteur, le plateau tourne par cycles (voir la notice)."),
     dict(id="lvl", n="ESP32 → capteur de niveau (plus tard)", c="s", r=1.1, P=[top(b["esp"], .3, .5, 3)] + H + [[62, 30, 104], [110, 0, 104], [122, -90, 104], [122, -140, 110], [121, -150, 140]], fix="Par le passe-fil, puis colliers adhésifs sur la planche (côté droit) et le seau."),
     dict(id="srvpan", n="Servo d'orientation : 6 V + signal ESP32 (G15)", c="s", r=1.4, P=[top(b["buck6"], .5), [55, -150, 30]] + H + [[46, 52, 125], [32, 57, 137], [20, 53, 141]], fix="Rallonge servo dans le faisceau jusqu'au passe-fil, puis 1 collier sur la plaque du coude."),
     dict(id="harn", n="Faisceau vers la tête (gaine tressée)", c="h", r=3.6, P=[top(b["esp"], .85, .3, 3)] + H + [[46.5, 42, 130], A9], fix="15 V + masse, 6 V servo, 3 DShot, signal servo d'inclinaison, 2 TCRT5000 (balle prête G38, tir G11), lecteur NFC (SDA G16, SCL G17 ; 3,3 V partagé avec les TCRT5000). Passe-fil de la planche (à droite), puis tout droit vers le haut jusqu'au collier plaqué contre la face droite du coude, à mi-hauteur (centre du collier 47 mm au-dessus de la planche, au milieu de la largeur de la face). Pas sur l'arête ni devant le coude : le cadre de la tête y passe quand elle tourne à droite vers le bas."),
    ]
    for c in out:                          # traversée verticale du passe-fil de la planche
        P = [list(p) for p in c["P"]]
        for i in range(len(P) - 1, -1, -1):
            if P[i] == G:
                if i + 1 < len(P): P.insert(i + 1, [G[0], G[1] + 1, 110])
                if i > 0: P.insert(i, [G[0], G[1], 80])
        c["P"] = P
    return out
CABLES = {"v5": st5(), "v6": st6(), "v7": st7(), "v8": st8(), "v9": st9()}
LOOPS = {
 "v5": dict(pan=dict(A=A, R=Rp, z=None), tilt=dict(P1=P1, P2=P2, oz=272, sag=[10, 0, -16])),
 "v6": dict(pan=dict(A=flip(A), R=flip(Rp)), tilt=dict(P1=flip(P1), P2=flip(P2), oz=200, sag=[-10, 0, 16])),
}
LOOPS["v7"] = LOOPS["v5"]; LOOPS["v8"] = LOOPS["v5"]
LOOPS["v9"] = dict(pan=dict(A=A9, R=R9, C=[0, 40], rad=51), tilt=dict(P1=P19, P2=P29, oz=232, sag=[-8, 0, -10], C=[0, 40]))   # 9/12 : boucle à gauche

# ---------------- maillages des cartes et fixations ----------------
def box(a, b): m = trimesh.creation.box(extents=np.array(b) - np.array(a)); m.apply_translation((np.array(a) + np.array(b)) / 2); return m
def ring(p, t, rr, w=1.6):
    m = trimesh.creation.torus(major_radius=rr, minor_radius=w / 2, major_sections=24, minor_sections=8)
    m.apply_transform(trimesh.geometry.align_vectors([0, 0, 1], t / np.linalg.norm(t))); m.apply_translation(p); return m
def clip_fixe(ver, a):   # v0.9 : plaqué contre la face droite du coude, le faisceau y monte à la verticale
    return ring(np.array(a, float), np.array([0, 0, 1.] if ver == "v9" else [1., 0, 0]), 5.5, 2.4)
def clips_for(cs, every):
    out = []
    for c in cs:
        A_ = cr(c["P"]); L = plen(A_); k = max(1, int(L // every))
        cum = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(A_, axis=0), axis=1))])
        for j in range(1, k + 1):
            s = L * j / (k + 1); i = min(len(A_) - 2, np.searchsorted(cum, s))
            out.append(ring(A_[i], A_[i + 1] - A_[i], c["r"] + 1.6))
    return out
TYPES = ["eplate", "esp", "tmc", "drv1", "buck6", "buck", "wago1", "wago2", "pd", "fuse", "switch"]
import os
for ver, d, B in (("v5", "parts", B5), ("v6", "parts6", B6), ("v7", "parts7", B7), ("v8", "parts8", B8), ("v9", "parts9", B9)):
    for f in glob.glob(d + "/elec_0.stl") + glob.glob(d + "/drv_1.stl"): os.remove(f)
    for k in TYPES:
        if k in B:
            name = {"drv1": "drv", "buck6": "buck", "wago1": "wago", "wago2": "wago"}.get(k, k)
            idx = {"buck6": 1, "wago2": 1}.get(k, 0)
            box(*B[k]).export(f"{d}/{name}_{idx}.stl")
    if ver not in CABLES: continue
    cs = CABLES[ver]
    trimesh.util.concatenate(clips_for([c for c in cs if c["c"] != "u" and plen(cr(c["P"])) > 60], 90)).export(f"{d}/clip_0.stl")
    G = {"v5": [-45, 40, 133], "v6": [-78, -100, 62], "v7": [-45, 40, 95], "v8": [-45, 40, 95], "v9": G9}[ver]
    ring(np.array(G, float), np.array([0, 0, 1.]), 6.5, 3.4).export(f"{d}/grommet_0.stl")
    pa = LOOPS[ver]["pan"]; ti = LOOPS[ver]["tilt"]
    clip_fixe(ver, pa["A"]).export(f"{d}/clipfix_0.stl")
    trimesh.util.concatenate([ring(np.array(pa["R"], float), np.array([1., 0, 0]), 5.5, 2.4), ring(np.array(ti["P1"], float), np.array([0, 1., 0]), 5.5, 2.4)]).export(f"{d}/clippan_0.stl")
    ring(np.array(ti["P2"], float), np.array([0, 1., 0]), 5.5, 2.4).export(f"{d}/cliptilt_0.stl")

# ---------------- JSON pour la vue 3D ----------------
def jcab(c, g, P=None):
    A_ = cr(P or c["P"]); return dict(id=c["id"], n=c["n"], c=c["c"], r=c["r"], g=g, fix=c["fix"], L=round(plen(A_) / 10) * 10 + 60, pts=np.round(A_, 1).tolist())
out = {}
for ver in ("v5", "v6", "v7", "v8", "v9"):
    fl = flip if ver == "v6" else (lambda p: p)
    MP, MT = (MOD9_PAN, MOD9_TILT) if ver == "v9" else (MOD_PAN, MOD_TILT)
    pm = 20 if ver == "v9" else 40
    lst = [jcab(c, "st") for c in CABLES[ver]]
    lst += [jcab(c, "pan", [fl(p) for p in c["P"]]) for c in MP]
    lst += [jcab(c, "tilt", [fl(p) for p in c["P"]]) for c in MT]
    pa = LOOPS[ver]["pan"]; ti = LOOPS[ver]["tilt"]; C0 = pa.get("C", [0, 0]); rad = pa.get("rad", 70)
    Lp = max(plen(loop_pan(math.radians(a), pa["A"], pa["R"], C0=C0, rad=rad)) for a in range(-pm - 5, pm + 6, 5))
    Lt = max(plen(loop_tilt(math.radians(p), math.radians(t), ti["P1"], ti["P2"], ti["oz"], ti["sag"], C0)) for p in (-pm, 0, pm) for t in range(-15, 21, 5))
    out[ver] = dict(cables=lst, loop=dict(pan=dict(A=pa["A"], R=pa["R"], C=C0, rad=rad, L=round(Lp * 1.15 / 10) * 10), tilt=dict(P1=ti["P1"], P2=ti["P2"], oz=ti["oz"], sag=ti["sag"], L=round(Lt * 1.15 / 10) * 10)))
json.dump(out, open("site/cables.json", "w"))
print({v: (len(out[v]["cables"]), out[v]["loop"]["pan"]["L"], out[v]["loop"]["tilt"]["L"]) for v in out})
