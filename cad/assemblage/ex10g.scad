// =====================================================================
//  ATTENTION (26/12) : la roue à 4 bras à bras droits et le pied de cette version ne montent PAS les balles (elles se coincent à l'entrée du pied,
//  outils/ctrl_montee.py). Ne pas les imprimer. La roue à crochets de la v0.9 (roue9 + pied9(crochet = true)) n'est pas validée ici.
//  v0.10g « Option A : Tête Micro-3R + Cardan 12 V + Gouttières pliables + Filet intégré »
//  - Réutilise à 100 % la tête v0.10 (3× 2207 1500 KV, roues Ø38, mini ESC 20×20),
//    le cardan symétrique 12 V (2× STS3215, tilt centré X=0, parallélogramme 1:1)
//    et le coude10 (emboîtement Ø52 + languette + 2 vis M3) validés sur main.
//  - Socle bas modulable pincé au bord de table :
//      * gouttières pliables à la verticale en 2 segments/côté (fold = 0..1)
//      * cadre filet incliné 14,5° + retours latéraux 40 cm (arceaux fibre Ø8 mm)
//      * 3e STS3215 12 V en mode continu pour l'étoile TPU (zéro buck 6 V)
//      * coffret latéral batterie UGREEN 25188 + ESP32-S3 + NFC PN532 fixe
// =====================================================================
include <../tete/systeme_v9.scad>
include <../tete/systeme_v10.scad>

which = "x";
fold  = 0;        // 0 = déployé (jeu), 1 = replié à la verticale (transport)
ai    = 0;
a     = angles10[ai];

// ---------- Cotes de la base compacte & gouttières pliables ----------
y_e10    = 120.0;  // bord de la table (dégage la jonction devant la colonne)
z_t10    = -10.0;  // dessus du plateau de table (ép. 20 mm : z = -30..-10)
g_y10    = 89.0;   // axe des gouttières et de la jonction (89 - 62 = +27 mm > rayon colonne 26 mm)
g_z0_10  = -36.0;  // axe des gouttières à la charnière interne
g_pente  = 0.04;   // pente 4 % vers le centre (2,29°)
g_a0     = atan(g_pente);
g_xh     = 73.0;   // charnière interne (envergure ouverte : 2 × (73 + 339 + 338) = 1500 mm)
g_L1     = 339.0;  // tronçon interne
g_L2     = 338.0;  // tronçon externe

j_R10    = 59.0;   // poche centrale Ø118 mm (dégage la goulotte du servo étoile)
j_f10    = -62.0;  // fond de la poche
z_p10    = -160.0; // dessous du pied-colonne (semelle à z = -170..-160)
cham_z10 = z_p10 + 40.0;   // -120 mm : centre chambre d'entrée roue à 4 bras

// ---------- Cinématique des gouttières pliables ----------
a_fold1 = fold * (90 - g_a0);
a_fold2 = fold * 180;

module gutter_seg10(L, cap_end = false) {
    difference() {
        union() {
            rotate([0, 90, 0]) cylinder(d = 50, h = L, $fn = 40);
            if (cap_end) translate([L - 2.5, 0, 0]) rotate([0, 90, 0]) cylinder(d = 50, h = 2.5, $fn = 40);
        }
        translate([-1, 0, 0]) rotate([0, 90, 0]) cylinder(d = 46, h = L + (cap_end ? -1.5 : 2), $fn = 40);
        translate([-2, -30, 0]) cube([L + 4, 60, 30]);
    }
}

module hinge_lug10(r = 7.5, w = 6.5) {
    difference() {
        rotate([90, 0, 0]) cylinder(r = r, h = w, center = true, $fn = 24);
        rotate([90, 0, 0]) cylinder(d = 4.2, h = w + 2, center = true, $fn = 20);
    }
}

module gouttiere10g_seg1(s = 1) {
    mirror([s < 0 ? 1 : 0, 0, 0])
    translate([g_xh, g_y10, g_z0_10])
    rotate([0, -(g_a0 + a_fold1), 0]) {
        translate([0.4, 0, 0]) gutter_seg10(g_L1 - 0.8, false);
        // Oreilles externes charnière #1 sous le fond (z = -31,5, y = ±21 : 0 contact avec le bec de jonction)
        for (sy = [-1, 1]) {
            translate([0, sy * 21, -31.5]) hinge_lug10(6.5, 6.4);
            translate([0.4, sy * 21 - 3.2, -31.5]) cube([10, 6.4, 14]);
        }
        // Oreilles internes charnière #2 sous le fond (z = -31,5, y = ±10)
        for (sy = [-1, 1]) {
            translate([g_L1, sy * 10, -31.5]) hinge_lug10(6.5, 6.4);
            translate([g_L1 - 10, sy * 10 - 3.2, -31.5]) cube([9.6, 6.4, 9]);
        }
    }
}
module gouttiere10g_seg2(s = 1) {
    mirror([s < 0 ? 1 : 0, 0, 0])
    translate([g_xh, g_y10, g_z0_10])
    rotate([0, -(g_a0 + a_fold1), 0])
    translate([g_L1, 0, -31.5]) rotate([0, a_fold2, 0]) translate([0, 0, 31.5]) {
        translate([0.4, 0, 0]) gutter_seg10(g_L2 - 0.4, true);
        // Oreilles externes charnière #2 (y = ±18, z = -31,5 : +1,6 mm de jeu sur oreilles seg1)
        for (sy = [-1, 1]) {
            translate([0, sy * 18, -31.5]) hinge_lug10(6.5, 6.4);
            translate([0.4, sy * 18 - 3.2, -31.5]) cube([10, 6.4, 12]);
        }
    }
}
module gouttiere10g_side(s = 1) { gouttiere10g_seg1(s); gouttiere10g_seg2(s); }
module gouttiere10g() { gouttiere10g_side(1); gouttiere10g_side(-1); }

// Mini-crochets clippés sans vis sur le bord de table (à x = ±520 mm, au milieu du tronçon 2, hors charnière #2)
module supports10g() {
    if (fold < 0.05) {
        for (s = [-1, 1]) {
            x = s * 520;
            zg = g_z0_10 + (abs(x) - 12 - g_xh) * g_pente;
            translate([x - 10, y_e10 - 5, zg - 31.0]) cube([20, 5, -5 - (zg - 31.0)]);
            translate([x - 10, y_e10, z_t10]) cube([20, 22, 5]);
            translate([x - 10, y_e10, z_t10 - 25]) cube([20, 18, 5]);
            translate([x - 10, g_y10 - 26, zg - 31.0]) cube([20, y_e10 - 5 - (g_y10 - 26), 5]);
        }
    }
}

// ---------- Jonction centrale + becs de charnière + 3e STS3215 12 V (étoile) ----------
module jonction10g() {
    difference() {
        union() {
            translate([0, g_y10, j_f10 - 4]) cylinder(r = j_R10 + 3, h = 38, $fn = 64);
            for (s = [-1, 1]) mirror([s < 0 ? 1 : 0, 0, 0]) {
                translate([j_R10 - 6, g_y10, g_z0_10]) rotate([0, 90, 0]) cylinder(d = 50, h = g_xh - (j_R10 - 6), $fn = 36);
                // Oreilles internes charnière #1 sous le bec (z = -31,5, y = ±13 : +1,6 mm de jeu sur seg1 à ±21)
                for (sy = [-1, 1]) {
                    translate([g_xh, g_y10 + sy * 13, g_z0_10 - 31.5]) hinge_lug10(6.5, 6.4);
                    translate([g_xh - 10, g_y10 + sy * 13 - 3.2, g_z0_10 - 31.5]) cube([10, 6.4, 9]);
                }
            }
            for (sx = [-44, 44]) {
                translate([sx - 6, g_y10 - 6, z_p10]) cube([12, 12, j_f10 - 4 - z_p10]);
                translate([sx - 12, g_y10 - 12, z_p10]) cube([24, 24, 5]);
            }
            // Cage du 3e STS3215 12 V (paroi 2,6 mm côté -Y -> y = 73,3, dégage goulotte à 72,8 !)
            translate([-mes_sts_W/2 - 3, g_y10 - mes_sts_ax - 2.6, j_f10 - 4 - mes_sts_H - 3])
                cube([mes_sts_W + 6, mes_sts_L + 5.6, mes_sts_H + 3]);
        }
        translate([0, g_y10, j_f10]) cylinder(r = j_R10, h = 42, $fn = 64);
        translate([-g_xh - 2, g_y10, g_z0_10]) rotate([0, 90, 0]) cylinder(d = 46, h = 2*(g_xh + 2), $fn = 36);
        translate([-g_xh - 2, g_y10 - 28, g_z0_10]) cube([2*(g_xh + 2), 56, 32]);
        // Trou de chute Ø43,5 en y = g_y10 - 37 = 49,0 (bord externe goulotte 49 + 23,8 = 72,8 < 73,3 cage servo !)
        translate([0, g_y10 - 37, j_f10 - 6]) cylinder(d = 43.5, h = 10, $fn = 40);
        translate([0, g_y10, j_f10 - 6]) cylinder(d = 12, h = 8, $fn = 24);
        translate([-mes_sts_W/2 - 0.4, g_y10 - mes_sts_ax - 0.4, j_f10 - 4 - mes_sts_H - 0.5])
            cube([mes_sts_W + 0.8, mes_sts_L + 0.8, mes_sts_H + 1.0]);
    }
}

module servo_etoile10g() {
    translate([-mes_sts_W/2, g_y10 - mes_sts_ax, j_f10 - 4 - mes_sts_H]) cube([mes_sts_W, mes_sts_L, mes_sts_H]);
}

module etoile10g() {
    translate([0, g_y10, j_f10 + 1.5]) difference() {
        union() {
            cylinder(d = 32, h = 13, $fn = 36);
            for (ang = [30, 150, 270]) rotate(ang) translate([14, -3.5, 0]) cube([j_R10 - 3 - 14, 7, 11]);
        }
        translate([0, 0, -1]) cylinder(d = 10, h = 8, $fn = 24);
        translate([0, 0, -1]) cylinder(d = 3.2, h = 18, $fn = 16);
    }
}

// ---------- Goulotte courte jonction -> chambre du pied (OD 47,6 / ID 43,2 : paroi 2,2 mm) ----------
CHG10 = [[0, g_y10 - 37, j_f10 - 2], [0, g_y10 - 37, cham_z10 + 14], [0, 14, cham_z10]];
module goulotte10g() {
    difference() {
        for (i = [0:len(CHG10)-2]) hull() {
            translate(CHG10[i]) sphere(d = 47.6, $fn = 28);
            translate(CHG10[i+1]) sphere(d = 47.6, $fn = 28);
        }
        for (i = [0:len(CHG10)-2]) hull() {
            translate(CHG10[i]) sphere(d = 43.2, $fn = 28);
            translate(CHG10[i+1]) sphere(d = 43.2, $fn = 28);
        }
        translate([0, 0, z_p10 - 5]) cylinder(d = 58.6, h = 110, $fn = 48);
        translate([0, g_y10, j_f10 - 4.2]) cylinder(r = j_R10 + 4, h = 50, $fn = 48);
    }
}

// ---------- Pied-colonne Option A (même sommet Ø52 / z = 156 que pied9 pour coude10 !) ----------
module pied_colonne10g() {
    difference() {
        union() {
            translate([0, 0, z_p10]) cylinder(d = 58, h = 85, $fn = 48);
            translate([0, 0, z_p10]) cylinder(d = col_od10, h = colp_top10 - z_p10, $fn = 48);
            for (ang = [45, 135, 225, 315]) hull() {
                translate([0, 0, z_p10]) cylinder(d = 56, h = 5, $fn = 40);
                rotate(ang) translate([38, 0, z_p10]) cylinder(d = 12, h = 5, $fn = 20);
            }
            // Languette anti-rotation identique à pied9 (coude10 interchangeable sans modification)
            translate([25, -3, skirt_z10 + 2]) cube([3, 6, colp_top10 - skirt_z10 - 2]);
            // Pont d'appui haut transport (z = 52..66, 66 mm sous coude10)
            for (s = [-1, 1]) mirror([s < 0 ? 1 : 0, 0, 0]) hull() {
                translate([22, -6, 52]) cube([6, 12, 14]);
                translate([g_xh - 5, g_y10 - 18, 52]) cube([5, 36, 14]);
            }
        }
        translate([0, 0, z_p10 + 6]) cylinder(d = col_id10, h = colp_top10 - z_p10 + 1, $fn = 48);
        // Entrée latérale oblongue vers le haut (+12 mm) : balle Ø40,6 passe librement depuis goulotte10g
        hull() for (dz = [0, 12]) translate([0, 22, cham_z10 + dz]) rotate([90, 0, 0]) cylinder(d = 43.5, h = 34, center = true, $fn = 36);
        // Fente roue à 4 bras (dégage le rayon 42 mm : z = -158..-63)
        translate([-4.5, -40, z_p10 + 2]) cube([9, 38, 98]);
        // 2 trous M3 de blocage coude10 (z = skirt_z10 + 12 = 144, identique à pied9)
        for (y = [-8, 8]) translate([-20, y, skirt_z10 + 12]) rotate([0, -90, 0]) cylinder(d = 2.6, h = 10, $fn = 16);
        for (s = [-1, 1]) translate([s * (g_xh - 14) - 2, g_y10 - 12, 54]) cube([4, 24, 10]);
    }
}

wh10_y = -42; wh10_z = cham_z10 + 6;
module roue_4bras10g() {
    translate([0, wh10_y, wh10_z]) rotate([0, 90, 0]) difference() {
        union() {
            cylinder(d = 22, h = 7, center = true, $fn = 32);
            for (ang = [0:90:270]) rotate(ang) translate([0, -3.5, -3.5]) cube([42, 7, 7]);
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
    for (x = [-78, 78]) {
        translate([x - 12, y_e10 - 5, z_p10 - 10]) cube([24, 5, -4 - (z_p10 - 10)]);
        translate([x - 12, y_e10, z_t10]) cube([24, 24, 6]);
        translate([x - 12, y_e10 - 5, -52]) cube([24, 54, 8]);
        translate([x, y_e10 + 32, -58]) cylinder(d = 8, h = 28, $fn = 20);
        translate([x, y_e10 + 32, -64]) cylinder(d = 24, h = 7, $fn = 8);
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
        translate([-106, -102, z_p10 + 64]) cube([44, 42, 5]);
    }
}
module batterie10g()  translate([-124, -109, z_p10 + 4])  cube([80, 139, 26.5]);
module elec10g()      translate([-124, -109, z_p10 + 34]) cube([80, 139, 22]);
module nfc_socle10g() translate([-105.3, -101, z_p10 + 66.4]) cube([42.7, 40.4, 1.6]);

// ---------- Option A : Cadre filet intégré aux gouttières pliables + retours latéraux 40 cm ----------
module rod_between10(p1, p2, d = 8) {
    v = p2 - p1;
    L = norm(v);
    b = acos(v[2] / L);
    c = atan2(v[1], v[0]);
    translate(p1) rotate([0, 0, c]) rotate([0, b, 0]) cylinder(d = d, h = L, $fn = 16);
}

netA_x   = 766;
netA_y0  = g_y10 - 24;
netA_yt  = netA_y0 - 165;
netA_yf  = y_e10 + 400;
netA_p0  = [netA_x, netA_y0,  -10];
netA_top = [netA_x, netA_yt,  630];
netA_f0  = [netA_x, netA_yf,  -10];
netA_ft  = [netA_x, netA_yf,  430];

module net_clampsA() {
    if (fold < 0.05) {
        for (s = [-1, 1]) mirror([s < 0 ? 1 : 0, 0, 0]) {
            zg = g_z0_10 + (738 - g_xh) * g_pente;
            translate([744, y_e10 - 5, zg - 31.2]) cube([28, 5, -4 - (zg - 31.2)]);
            translate([744, y_e10, z_t10]) cube([28, 26, 6]);
            translate([744, y_e10 - 5, -44]) cube([28, 36, 7]);
            translate([758, y_e10 + 18, -50]) cylinder(d = 8, h = 22, $fn = 16);
            translate([740, g_y10 - 26, zg - 31.2]) cube([30, y_e10 - 5 - (g_y10 - 26), 5]);
            hull() {
                translate([netA_x, netA_y0, -10]) rotate([14.5, 0, 0]) cylinder(d = 16, h = 34, $fn = 24);
                translate([756, y_e10 - 5, -10]) cube([16, 6, 20]);
            }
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
            rod_between10(netA_top, netA_top + [-32, 0, 0], 13);
            rod_between10(netA_top, netA_top + [0, 8, -32], 13);
            rod_between10(netA_top, netA_top + [0, 30, -10], 13);
            translate(netA_ft) sphere(d = 15, $fn = 20);
            rod_between10(netA_ft, netA_ft + [0, 0, -28], 12);
            rod_between10(netA_ft, netA_ft + [0, -28, 9], 12);
        }
    }
}

module net_polesA() {
    if (fold < 0.05) {
        rod_between10([-netA_x, netA_yt, 630], [netA_x, netA_yt, 630], 8);
        for (s = [-1, 1]) mirror([s < 0 ? 1 : 0, 0, 0]) {
            rod_between10(netA_p0, netA_top, 8);
            rod_between10(netA_top, netA_ft, 8);
            rod_between10(netA_f0, netA_ft, 8);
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

// ---------- Exports individuels (tête + cardan identiques à ex10.scad + bas Option A) ----------
if (which=="frame")     en_tete10() frame10();
if (which=="front")     en_tete10() front_plate10();
if (which=="sleeve")    en_tete10() manchon_v10();
if (which=="hub")       en_tete10() wheel_frame10(a) translate([adj10, 0, 0]) hub10();
if (which=="tyre")      en_tete10() wheel_frame10(a) translate([adj10, 0, 0]) tyre10();
if (which=="clamp")     en_tete10() wheel_frame10(a) translate([adj10, 0, 0]) clamp10();
if (which=="mplate")    en_tete10() wheel_frame10(a) translate([adj10, 0, 0]) motor_plate10();
if (which=="motor")     en_tete10() wheel_frame10(a) translate([adj10, 0, 0]) motor_2207();
if (which=="shim")      en_tete10() wheel_frame10(a) shim10_montee();
if (which=="ringn")     en_tete10() bague_neutre10();
if (which=="prox")      en_tete10() capteur_manchon10();
if (which=="proxtir")   en_tete10() tcrt_tir10();
if (which=="suptir")    en_tete10() support_tir10();
if (which=="escsup")    en_tete10() support_esc10();
if (which=="esc")       en_tete10() esc10();
if (which=="escnut")    en_tete10() ecrous10_esc();

if (which=="elbow")     coude10();
if (which=="panmotor")  servo_pan10();
if (which=="pannut")    ecrou10_pan();
if (which=="ptfe")      ptfe10();
if (which=="fork")      etrier10();
if (which=="tiltclamp") bride_tilt10();
if (which=="servo")     servo_tilt10();
if (which=="horn")      palonnier_servo10();
if (which=="horndisc")  disque_tilt10();
if (which=="hornvis")   vis10_manivelle();
if (which=="link")      biellette_tilt10();
if (which=="axle")      axes_pivots10();

if (which=="headvis")   vis10_tete();
if (which=="escvis")    vis10_esc();
if (which=="forkvis")   vis10_etrier();
if (which=="linkvis")   vis10_biellette();
if (which=="axlevis")   vis10_pivots();
if (which=="basevis")   vis10_socle();

if (which=="foot")      pied_colonne10g();
if (which=="crank")     roue_4bras10g();
if (which=="liftmotor") moteur_jga10g();
if (which=="chute")     goulotte10g();
if (which=="junction")  jonction10g();
if (which=="star")      etoile10g();
if (which=="feedmotor") servo_etoile10g();
if (which=="gutter1r")  gouttiere10g_seg1(1);
if (which=="gutter2r")  gouttiere10g_seg2(1);
if (which=="gutter1l")  gouttiere10g_seg1(-1);
if (which=="gutter2l")  gouttiere10g_seg2(-1);
if (which=="gclamp")    supports10g();
if (which=="base")      chassis10g();
if (which=="box")       coffret10g();
if (which=="battery")   batterie10g();
if (which=="elec")      elec10g();
if (which=="nfc")       nfc_socle10g();
if (which=="netclamp")  net_clampsA();
if (which == "netjoint") net_jointsA();
if (which == "netpole")  net_polesA();
if (which == "netmesh")  net_meshA();
if (which == "visall") { vis10_tete(); vis10_esc(); vis10_etrier(); vis10_manivelle(); vis10_biellette(); vis10_pivots(); vis10_socle(); }
