// =====================================================================
//  v0.10g « Micro-Cardan + Gouttière pliable à la verticale »
//  - Tête Micro-3R (3× RS2205 2300 KV + roues Ø38 mm, Ø130 × 56 mm, ~270 g)
//  - Cardan 2× Feetech STS3215 12 V (bus série chaîné, tilt fixe horizontal)
//  - Bus 12 V natif (alim secteur S-120-12 ou batterie USB-C PD 12 V) :
//    ZERO convertisseur 6 V (3e STS3215 12 V en rotation continue pour l'étoile)
//  - Lecteur NFC PN532 fixe sur le capot du coffret électronique (0 fil NFC dans le cardan)
//  - Gouttières pliables à la verticale en 2 segments par côté (paramètre fold = 0..1) :
//      * ouvert (fold = 0) : 1,50 m d'envergure (pente 4 % vers le centre)
//      * replié (fold = 1) : ~25 × 23 × 47 cm (tient dans un sac à dos !)
//  Usage : openscad -D 'which="all"' -D 'fold=0' ex10g.scad
// =====================================================================
include <../tete/systeme_v10.scad>

which = "all";
fold  = 0;        // 0 = déployé (jeu), 1 = replié à la verticale (transport)
ai    = 0;
a     = angles[ai];

// ---------- Cotes de la base compacte & gouttières pliables ----------
y_e10   = 118.0;  // bord de la table (9 mm plus près que v0.9g ; dégage totalement la jonction devant la colonne !)
z_t10   = -10.0;  // dessus du plateau de table (épaisseur 20 mm : z = -30..-10)
g_y10   = 86.0;   // axe des gouttières et de la jonction (86 - 59 = +27 mm > rayon colonne 26 mm -> 0 collision !)
g_z0_10 = -36.0;  // axe des gouttières à la charnière interne
g_pente = 0.04;   // pente 4 % vers le centre (2,29°)
g_a0    = atan(g_pente);
g_xh    = 73.0;   // charnière interne rapprochée de 9 mm/côté (servo tilt désormais à x = 70 mm !)
g_L1    = 339.0;  // tronçon interne (avec 2e charnière à mi-course)
g_L2    = 338.0;  // tronçon externe (total ouvert : 2 × (73 + 677) = 1500 mm !)

j_R10   = 56.0;   // poche centrale Ø112 mm
j_f10   = -62.0;  // fond de la poche
z_p10   = -160.0; // dessous du pied-colonne (semelle compacte à z = -170..-160)
cham_z10 = z_p10 + 40.0;   // -120 mm : centre de la chambre d'entrée de la roue à 4 bras

// ---------- Cinématique des gouttières pliables ----------
// fold = 0 -> ouvert (pente 4 %) ; fold = 1 -> replié verticalement à 90° + tronçon 2 rabattu à 180° dos-à-dos
a_fold1 = fold * (90 - g_a0);
a_fold2 = fold * 180;

module gutter_seg(L, cap_end = false) {
    difference() {
        union() {
            rotate([0, 90, 0]) cylinder(d = 50, h = L, $fn = 40);
            if (cap_end) translate([L - 2.5, 0, 0]) rotate([0, 90, 0]) cylinder(d = 50, h = 2.5, $fn = 40);
        }
        translate([-1, 0, 0]) rotate([0, 90, 0]) cylinder(d = 46, h = L + (cap_end ? -1.5 : 2), $fn = 40);
        translate([-2, -30, 0]) cube([L + 4, 60, 30]);   // ouvert sur le dessus
    }
}

module hinge_lug(r = 7.5, w = 9) {
    difference() {
        rotate([90, 0, 0]) cylinder(r = r, h = w, center = true, $fn = 24);
        rotate([90, 0, 0]) cylinder(d = 4.2, h = w + 2, center = true, $fn = 20);   // axe M4 / goupille rapide
    }
}

module gouttiere10g_seg1(s = 1) {
    mirror([s < 0 ? 1 : 0, 0, 0])
    translate([g_xh, g_y10, g_z0_10])
    rotate([0, -(g_a0 + a_fold1), 0]) {
        // Tronçon 1 (interne) + oreilles renforcées r = 7,5 mm (double cisaillement)
        gutter_seg(g_L1, false);
        translate([0, -22, 0]) hinge_lug(7.5, 8);
        translate([0,  22, 0]) hinge_lug(7.5, 8);
        // Bossage de la 2e charnière sur le dos inférieur (dz = -25) à x = g_L1
        translate([g_L1, -12, -25]) hinge_lug(6.5, 7);
        translate([g_L1,  12, -25]) hinge_lug(6.5, 7);
    }
}
module gouttiere10g_seg2(s = 1) {
    mirror([s < 0 ? 1 : 0, 0, 0])
    translate([g_xh, g_y10, g_z0_10])
    rotate([0, -(g_a0 + a_fold1), 0])
    translate([g_L1, 0, -25]) rotate([0, a_fold2, 0]) translate([0, 0, 25]) {
        gutter_seg(g_L2, true);
        translate([0, -19, -25]) hinge_lug(6.5, 7);
        translate([0,  19, -25]) hinge_lug(6.5, 7);
    }
}
module gouttiere10g_side(s = 1) { gouttiere10g_seg1(s); gouttiere10g_seg2(s); }
module gouttiere10g() { gouttiere10g_side(1); gouttiere10g_side(-1); }

// Mini-crochets clippés sans vis sur le bord de table (soutiennent les gouttières ouvertes à ±420 mm)
module supports10g() {
    if (fold < 0.05) {
        for (s = [-1, 1]) {
            x = s * 420;
            zg = g_z0_10 + (abs(x) - g_xh) * g_pente;
            translate([x - 10, y_e10 - 5, zg - 29]) cube([20, 5, -5 - (zg - 29)]);
            translate([x - 10, y_e10, z_t10]) cube([20, 22, 5]);                       // crochet dessus table
            translate([x - 10, y_e10, z_t10 - 25]) cube([20, 18, 5]);                  // pince ressort dessous
            translate([x - 10, g_y10 - 26, zg - 29]) cube([20, y_e10 - 5 - (g_y10 - 26), 5]); // berceau gouttière
        }
    }
}

// ---------- Jonction centrale + becs de charnière + 3e STS3215 12 V (étoile) ----------
module jonction10g() {
    difference() {
        union() {
            // poche centrale Ø118 ext
            translate([0, g_y10, j_f10 - 4]) cylinder(r = j_R10 + 3, h = 38, $fn = 64);
            // 2 becs latéraux jusqu'aux charnières internes (x = ±73) + oreilles renforcées + butées 4 %
            for (s = [-1, 1]) mirror([s < 0 ? 1 : 0, 0, 0]) {
                translate([j_R10 - 6, g_y10, g_z0_10]) rotate([0, 90, 0]) cylinder(d = 50, h = g_xh - (j_R10 - 6), $fn = 36);
                translate([g_xh, g_y10 - 14, g_z0_10]) hinge_lug(7.5, 8);
                translate([g_xh, g_y10 + 14, g_z0_10]) hinge_lug(7.5, 8);
                // butée mécanique sous la charnière (maintient la pente 4 % en position ouverte)
                translate([g_xh - 8, g_y10 - 14, g_z0_10 - 29]) cube([14, 28, 5]);
            }
            // 2 jambes rigides vers la semelle compacte
            for (sx = [-44, 44]) {
                translate([sx - 6, g_y10 - 6, z_p10]) cube([12, 12, j_f10 - 4 - z_p10]);
                translate([sx - 12, g_y10 - 12, z_p10]) cube([24, 24, 5]);
            }
            // cage du 3e STS3215 12 V (mode rotation continue) sous la jonction
            translate([-sts_W/2 - 3, g_y10 - sts_ax - 3, j_f10 - 4 - sts_H - 3])
                cube([sts_W + 6, sts_L + 6, sts_H + 3]);
        }
        // poche intérieure Ø112
        translate([0, g_y10, j_f10]) cylinder(r = j_R10, h = 42, $fn = 64);
        // passage des 2 gouttières dans la poche
        translate([-g_xh - 2, g_y10, g_z0_10]) rotate([0, 90, 0]) cylinder(d = 46, h = 2*(g_xh + 2), $fn = 36);
        translate([-g_xh - 2, g_y10 - 28, g_z0_10]) cube([2*(g_xh + 2), 56, 32]);
        // trou de chute Ø44 vers la goulotte arrière (en y = g_y10 - 36 = 30)
        translate([0, g_y10 - 36, j_f10 - 6]) cylinder(d = 44, h = 10, $fn = 40);
        // trou axe + logement du 3e STS3215
        translate([0, g_y10, j_f10 - 6]) cylinder(d = 12, h = 8, $fn = 24);
        translate([-sts_W/2 - 0.4, g_y10 - sts_ax - 0.4, j_f10 - 4 - sts_H - 0.5])
            cube([sts_W + 0.8, sts_L + 0.8, sts_H + 1.0]);
    }
}

module servo_etoile10g() {
    // 3e Feetech STS3215 12 V (mode roue continue : 100 % 12 V, zéro buck 6 V !)
    translate([-sts_W/2, g_y10 - sts_ax, j_f10 - 4 - sts_H]) cube([sts_W, sts_L, sts_H]);
}

module etoile10g() {
    translate([0, g_y10, j_f10 + 1.5]) difference() {
        union() {
            cylinder(d = 32, h = 13, $fn = 36);
            for (a = [30, 150, 270]) rotate(a) translate([14, -3.5, 0]) cube([j_R10 - 3 - 14, 7, 11]);
        }
        translate([0, 0, -1]) cylinder(d = 10, h = 8, $fn = 24);
        translate([0, 0, -1]) cylinder(d = 3.2, h = 18, $fn = 16);
    }
}

// ---------- Goulotte courte jonction -> chambre du pied ----------
CHG10 = [[0, g_y10 - 36, j_f10 - 2], [0, g_y10 - 36, cham_z10 + 14], [0, 14, cham_z10]];
module goulotte10g() {
    difference() {
        for (i = [0:len(CHG10)-2]) hull() {
            translate(CHG10[i]) sphere(d = 50, $fn = 28);
            translate(CHG10[i+1]) sphere(d = 50, $fn = 28);
        }
        for (i = [0:len(CHG10)-2]) hull() {
            translate(CHG10[i]) sphere(d = 44, $fn = 28);
            translate(CHG10[i+1]) sphere(d = 44, $fn = 28);
        }
        // Dégagement net autour de la chambre Ø58 du pied et du fond de la jonction
        translate([0, 0, z_p10]) cylinder(d = 58.6, h = 90, $fn = 48);
        translate([0, g_y10, j_f10 - 4.2]) cylinder(r = j_R10 + 4, h = 42, $fn = 48);
    }
}

// ---------- Pied-colonne + roue à 4 bras + moteur JGA25 12 V + pont de verrouillage transport ----------
module pied_colonne10g() {
    difference() {
        union() {
            // chambre basse + fût de colonne jusqu'à colp_top10 = 180
            translate([0, 0, z_p10]) cylinder(d = 58, h = 85, $fn = 48);
            translate([0, 0, z_p10]) cylinder(d = col_od10, h = colp_top10 - z_p10, $fn = 48);
            // embase de fixation sur la semelle
            for (a = [45, 135, 225, 315]) hull() {
                translate([0, 0, z_p10]) cylinder(d = 56, h = 5, $fn = 40);
                rotate(a) translate([38, 0, z_p10]) cylinder(d = 12, h = 5, $fn = 20);
            }
            // languette anti-rotation pour coude10
            translate([25, -3, skirt_z10 + 2]) cube([3, 6, colp_top10 - skirt_z10 - 2]);
            // pont d'appui haut transport (z = 52..66, sous le servo Pan à z = 85) : maintient les gouttières en 2 points + sangle velcro !
            for (s = [-1, 1]) mirror([s < 0 ? 1 : 0, 0, 0]) hull() {
                translate([22, -6, 52]) cube([6, 12, 14]);
                translate([g_xh - 5, g_y10 - 18, 52]) cube([5, 36, 14]);
            }
        }
        // alésage chambre + colonne
        translate([0, 0, z_p10 + 6]) cylinder(d = col_id10, h = colp_top10 - z_p10, $fn = 40);
        // entrée latérale de balle depuis goulotte10g (côté +Y)
        translate([0, 22, cham_z10]) rotate([90, 0, 0]) cylinder(d = 43.5, h = 30, center = true, $fn = 36);
        // fente de la roue à 4 bras (côté -Y)
        translate([-4.5, -40, z_p10 + 8]) cube([9, 38, 95]);
        // 2 trous M3 de blocage coude
        for (y = [-8, 8]) translate([-20, y, skirt_z10 + 11]) rotate([0, -90, 0]) cylinder(d = 2.6, h = 10, $fn = 16);
        // passants sangle velcro dans le pont d'appui transport
        for (s = [-1, 1]) translate([s * (g_xh - 14) - 2, g_y10 - 12, 54]) cube([4, 24, 10]);
    }
}

wh10_y = -42; wh10_z = cham_z10 + 6;
module roue_4bras10g() {
    translate([0, wh10_y, wh10_z]) rotate([0, 90, 0]) difference() {
        union() {
            cylinder(d = 22, h = 7, center = true, $fn = 32);
            for (a = [0:90:270]) rotate(a) translate([0, -3.5, -3.5]) cube([42, 7, 7]);
        }
        cylinder(d = 4.2, h = 10, center = true, $fn = 20);
    }
}
module moteur_jga10g() {
    translate([16, wh10_y, wh10_z]) rotate([0, 90, 0]) cylinder(d = 25, h = 50, $fn = 32);
}

// ---------- Semelle compacte 225 × 231 (tient sur P2S 256 mm) + 2 pinces M8 intégrées ----------
module chassis10g() {
    translate([-132, -118, z_p10 - 10]) cube([225, y_e10 - 5 + 118, 10]);
    // 2 pinces de table M8 robustes (x = ±78 mm)
    for (x = [-78, 78]) {
        translate([x - 12, y_e10 - 5, z_p10 - 10]) cube([24, 5, -4 - (z_p10 - 10)]);
        translate([x - 12, y_e10, z_t10]) cube([24, 24, 6]);                         // crochet sur table
        translate([x - 12, y_e10 - 5, -52]) cube([24, 54, 8]);                       // mâchoire sous table
        translate([x, y_e10 + 32, -58]) cylinder(d = 8, h = 28, $fn = 20);           // vis M8
        translate([x, y_e10 + 32, -64]) cylinder(d = 24, h = 7, $fn = 8);            // molette
        // voile raidisseur court (y = 73..112 : entièrement devant le coffret !)
        hull() {
            translate([x - 3, y_e10 - 6, z_p10]) cube([6, 1, 70]);
            translate([x - 3, y_e10 - 45, z_p10]) cube([6, 1, 1]);
        }
    }
}

// ---------- Coffret batterie UGREEN 25188 (80×139×26,5) + ESP32 + NFC fixe ----------
module coffret10g() {
    difference() {
        translate([-128, -114, z_p10]) cube([88, 148, 68]);
        translate([-125, -111, z_p10 + 3]) cube([82, 142, 62]);
        // logement du lecteur NFC PN532 affleurant sur le dessus arrière du coffret (z = -92)
        translate([-106, -102, z_p10 + 64]) cube([44, 42, 5]);
    }
}
module batterie10g()  translate([-124, -109, z_p10 + 4])  cube([80, 139, 26.5]);
module elec10g()      translate([-124, -109, z_p10 + 34]) cube([80, 139, 22]);
module nfc_socle10g() translate([-105.3, -101, z_p10 + 66.4]) cube([42.7, 40.4, 1.6]);

// ---------- Option A : Cadre filet intégré aux gouttières pliables + retours latéraux 40 cm ----------
module rod_between(p1, p2, d = 8) {
    v = p2 - p1;
    L = norm(v);
    b = acos(v[2] / L);
    c = atan2(v[1], v[0]);
    translate(p1) rotate([0, 0, c]) rotate([0, b, 0]) cylinder(d = d, h = L, $fn = 16);
}

netA_x   = 766;
netA_y0  = g_y10 - 24;              // 62 mm (bord arrière des gouttières)
netA_yt  = netA_y0 - 165;           // -103 mm (incliné ~14,5° vers l'arrière)
netA_yf  = y_e10 + 400;             // +40 cm le long de la table
netA_p0  = [netA_x, netA_y0,  -10];
netA_top = [netA_x, netA_yt,  630];
netA_f0  = [netA_x, netA_yf,  -10];
netA_ft  = [netA_x, netA_yf,  430];

module net_clampsA() {
    if (fold < 0.05) {
        for (s = [-1, 1]) mirror([s < 0 ? 1 : 0, 0, 0]) {
            zg = g_z0_10 + (750 - g_xh) * g_pente;
            translate([744, y_e10 - 5, zg - 29]) cube([28, 5, -4 - (zg - 29)]);
            translate([744, y_e10, z_t10]) cube([28, 26, 6]);
            translate([744, y_e10 - 5, -44]) cube([28, 36, 7]);
            translate([758, y_e10 + 18, -50]) cylinder(d = 8, h = 22, $fn = 16);
            translate([740, g_y10 - 26, zg - 29]) cube([30, y_e10 - 5 - (g_y10 - 26), 5]);
            hull() {
                translate([netA_x, netA_y0, -10]) rotate([14.5, 0, 0]) cylinder(d = 16, h = 34, $fn = 24);
                translate([756, y_e10 - 5, -10]) cube([16, 6, 20]);
            }
            // Mini-clip avant latéral (+40 cm)
            translate([752, netA_yf - 12, z_t10]) cube([22, 24, 5]);
            translate([752, netA_yf - 12, z_t10 - 25]) cube([22, 24, 5]);
            translate([768, netA_yf - 12, z_t10 - 25]) cube([6, 24, 30]);
            translate([netA_x, netA_yf, -10]) cylinder(d = 15, h = 28, $fn = 20);
        }
    }
}

module net_jointsA() {
    if (fold < 0.05) {
        for (s = [-1, 1]) mirror([s < 0 ? 1 : 0, 0, 0]) {
            translate(netA_top) sphere(d = 17, $fn = 20);
            rod_between(netA_top, netA_top + [-32, 0, 0], 13);
            rod_between(netA_top, netA_top + [0, 8, -32], 13);
            rod_between(netA_top, netA_top + [0, 30, -10], 13);
            translate(netA_ft) sphere(d = 15, $fn = 20);
            rod_between(netA_ft, netA_ft + [0, 0, -28], 12);
            rod_between(netA_ft, netA_ft + [0, -28, 9], 12);
        }
    }
}

module net_polesA() {
    if (fold < 0.05) {
        rod_between([-netA_x, netA_yt, 630], [netA_x, netA_yt, 630], 8);
        for (s = [-1, 1]) mirror([s < 0 ? 1 : 0, 0, 0]) {
            rod_between(netA_p0, netA_top, 8);
            rod_between(netA_top, netA_ft, 8);
            rod_between(netA_f0, netA_ft, 8);
        }
    }
}

module net_meshA() {
    if (fold < 0.05) {
        difference() {
            union() {
                hull() {
                    translate([-netA_x + 4, netA_yt, 628]) cube([2 * (netA_x - 4), 2, 2]);
                    translate([-netA_x + 4, netA_y0, -12]) cube([2 * (netA_x - 4), 2, 2]);
                }
                hull() {
                    translate([-netA_x + 6, netA_y0, -12]) cube([2 * (netA_x - 6), 2, 2]);
                    translate([-netA_x + 6, netA_y0 + 14, -34]) cube([2 * (netA_x - 6), 2, 2]);
                }
            }
            // Fente velcro centrale autour du fût de colonne / coude
            translate([-34, -40, -40]) cube([68, 140, 235]);
        }
        for (s = [-1, 1]) mirror([s < 0 ? 1 : 0, 0, 0]) {
            hull() {
                translate([netA_x - 2, netA_yt, 628]) cube([2, 2, 2]);
                translate([netA_x - 2, netA_y0, -10]) cube([2, 2, 2]);
                translate([netA_x - 2, netA_yf, -10]) cube([2, 2, 2]);
                translate([netA_x - 2, netA_yf, 428]) cube([2, 2, 2]);
            }
        }
    }
}

// ---------- Sélection des pièces pour export / vérification ----------
if (which == "all") {
    color("Gainsboro") en_tete10() frame10();
    color([0.55, 0.75, 0.95, 0.45]) en_tete10() front_plate10();
    color("LightSteelBlue") en_tete10() manchon_v10();
    color("SlateGray") en_tete10() support_esc10();
    color("ForestGreen") en_tete10() esc10();
    color("Gold") en_tete10() capteur_manchon10();
    color("Gold") en_tete10() tcrt_tir10();
    for (ang = angles) en_tete10() wheel_frame10(ang) translate([adj, 0, 0]) {
        color("DarkOrange") hub10();
        color([0.15, 0.15, 0.15]) tyre10();
        color("DarkOrange") clamp10();
        motor_rs2205();
        color("SteelBlue") motor_plate10();
    }
    color("SteelBlue") etrier10();
    color([0.18, 0.18, 0.22]) servo_tilt10();
    color("Silver") palonnier_tilt10();
    color("Silver") axe_gauche10();
    color("CadetBlue") coude10();
    color([0.18, 0.18, 0.22]) servo_pan10();
    color("White") ptfe10();
    color("SlateGray") pied_colonne10g();
    color("DarkOrange") roue_4bras10g();
    color("DimGray") moteur_jga10g();
    color("LightSteelBlue") goulotte10g();
    color("CadetBlue") jonction10g();
    color("DarkOrange") etoile10g();
    color([0.18, 0.18, 0.22]) servo_etoile10g();
    color("Silver") gouttiere10g();
    color("SteelBlue") supports10g();
    color("Peru") chassis10g();
    color([0.3, 0.35, 0.4, 0.7]) coffret10g();
    color("DarkSlateGray") batterie10g();
    color("ForestGreen") elec10g();
    color("FireBrick") nfc_socle10g();
    color("SteelBlue") net_clampsA();
    color("DarkOrange") net_jointsA();
    color([0.2, 0.2, 0.24]) net_polesA();
    color([0.15, 0.2, 0.28, 0.22]) net_meshA();
}

// Exports individuels pour outils/verif10.py et Three.js
if (which == "frame")     en_tete10() frame10();
if (which == "front")     en_tete10() front_plate10();
if (which == "sleeve")    en_tete10() manchon_v10();
if (which == "ringn")     en_tete10() bague_neutre10();
if (which == "escsup")    en_tete10() support_esc10();
if (which == "esc")       en_tete10() esc10();
if (which == "prox")      en_tete10() capteur_manchon10();
if (which == "proxtir")   en_tete10() tcrt_tir10();
if (which == "suptir")    en_tete10() support_tir10();
if (which == "hub")       en_tete10() wheel_frame10(a) translate([adj, 0, 0]) hub10();
if (which == "tyre")      en_tete10() wheel_frame10(a) translate([adj, 0, 0]) tyre10();
if (which == "clamp")     en_tete10() wheel_frame10(a) translate([adj, 0, 0]) clamp10();
if (which == "mplate")    en_tete10() wheel_frame10(a) translate([adj, 0, 0]) motor_plate10();
if (which == "motor")     en_tete10() wheel_frame10(a) translate([adj, 0, 0]) motor_rs2205();
if (which == "fork")      etrier10();
if (which == "servo")     servo_tilt10();
if (which == "horn")      palonnier_servo10();
if (which == "link")      biellette_tilt10();
if (which == "axle")      axe_gauche10();
if (which == "elbow")     coude10();
if (which == "panmotor")  servo_pan10();
if (which == "ptfe")      ptfe10();
if (which == "foot")      pied_colonne10g();
if (which == "crank")     roue_4bras10g();
if (which == "liftmotor") moteur_jga10g();
if (which == "chute")     goulotte10g();
if (which == "junction")  jonction10g();
if (which == "star")      etoile10g();
if (which == "feedmotor") servo_etoile10g();
if (which == "gutter")    gouttiere10g();
if (which == "gutter1r")  gouttiere10g_seg1(1);
if (which == "gutter2r")  gouttiere10g_seg2(1);
if (which == "gutter1l")  gouttiere10g_seg1(-1);
if (which == "gutter2l")  gouttiere10g_seg2(-1);
if (which == "gclamp")    supports10g();
if (which == "base")      chassis10g();
if (which == "box")       coffret10g();
if (which == "battery")   batterie10g();
if (which == "elec")      elec10g();
if (which == "nfc")       nfc_socle10g();
if (which == "netclamp")  net_clampsA();
if (which == "netjoint")  net_jointsA();
if (which == "netpole")   net_polesA();
if (which == "netmesh")   net_meshA();
