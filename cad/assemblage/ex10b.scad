// =====================================================================
//  v0.10b « Option B : Filet AliExpress / JOOLA (SANS gouttières) »
//  - Colonne collée au bord de table (y = 0, bord table à y = +32) :
//      * Les 2 crochets plats (6 mm) passent SOUS le rabat bleu du filet
//      * ZÉRO trou à découper dans le filet pour la colonne !
//  - Trémie centrale + étoile TPU placées DERRIÈRE la colonne (y = -82),
//    pile sous le point bas de la toile grise entonnoir du filet du commerce !
//  - Encombrement sac à dos : 21 × 21 × 41 cm monobloc, RIEN qui dépasse ou casse !
// =====================================================================
include <ex10g.scad>
which = "all";

yb_edge = 36.0;    // bord de table juste devant la colonne (y = 0) -> tête lancée pile au-dessus du bord !
yb_junc = -86.0;   // centre de la trémie / étoile TPU DERRIÈRE la colonne (122 mm derrière le bord de table)
yb_netb = -250.0;  // arrière du filet du commerce (~28,5 cm derrière le bord de table)
yb_netf = 440.0;   // retours latéraux 40 cm vers l'avant

// ---------- Pied-colonne Option B (entrée balle côté -Y depuis la trémie arrière, roue 4 bras côté +Y) ----------
module pied_colonne10b() {
    difference() {
        union() {
            translate([0, 0, z_p10]) cylinder(d = 58, h = 85, $fn = 48);
            translate([0, 0, z_p10]) cylinder(d = col_od10, h = colp_top10 - z_p10, $fn = 48);
            for (a = [45, 135, 225, 315]) hull() {
                translate([0, 0, z_p10]) cylinder(d = 56, h = 5, $fn = 40);
                rotate(a) translate([38, 0, z_p10]) cylinder(d = 12, h = 5, $fn = 20);
            }
            translate([25, -3, skirt_z10 + 2]) cube([3, 6, colp_top10 - skirt_z10 - 2]);
        }
        translate([0, 0, z_p10 + 6]) cylinder(d = col_id10, h = colp_top10 - z_p10, $fn = 40);
        // entrée latérale côté -Y (depuis la trémie arrière)
        translate([0, -22, cham_z10]) rotate([90, 0, 0]) cylinder(d = 43.5, h = 30, center = true, $fn = 36);
        // fente roue 4 bras côté +Y (sous la table, bien protégée)
        translate([-4.5, 2, z_p10 + 8]) cube([9, 38, 95]);
        for (y = [-8, 8]) translate([-20, y, skirt_z10 + 11]) rotate([0, -90, 0]) cylinder(d = 2.6, h = 10, $fn = 16);
    }
}

module roue_4bras10b() {
    translate([0, 42, cham_z10 + 6]) rotate([0, 90, 0]) difference() {
        union() {
            cylinder(d = 22, h = 7, center = true, $fn = 32);
            for (a = [0:90:270]) rotate(a) translate([0, -3.5, -3.5]) cube([42, 7, 7]);
        }
        cylinder(d = 4.2, h = 10, center = true, $fn = 20);
    }
}
module moteur_jga10b() translate([12, 42, cham_z10 + 6]) rotate([0, 90, 0]) cylinder(d = 25, h = 50, $fn = 32);

// ---------- Goulotte courte arrière (trémie y = -50 -> chambre pied y = 0) ----------
CHB10 = [[0, yb_junc + 36, j_f10 - 2], [0, yb_junc + 36, cham_z10 + 14], [0, -14, cham_z10]];
module goulotte10b() {
    difference() {
        for (i = [0:len(CHB10)-2]) hull() {
            translate(CHB10[i]) sphere(d = 50, $fn = 28);
            translate(CHB10[i+1]) sphere(d = 50, $fn = 28);
        }
        for (i = [0:len(CHB10)-2]) hull() {
            translate(CHB10[i]) sphere(d = 44, $fn = 28);
            translate(CHB10[i+1]) sphere(d = 44, $fn = 28);
        }
        // Dégagement net autour de la chambre Ø58 du pied-colonne
        translate([0, 0, z_p10]) cylinder(d = 58.6, h = 90, $fn = 48);
        translate([0, yb_junc, j_f10 - 4]) cylinder(r = j_R10 + 4, h = 40, $fn = 48);
    }
}

// ---------- Trémie centrale arrière (sous le point bas du filet AliExpress) ----------
module jonction10b() {
    difference() {
        union() {
            translate([0, yb_junc, j_f10 - 4]) cylinder(r = j_R10 + 3, h = 38, $fn = 64);
            hull() {
                translate([0, yb_junc, j_f10 + 20]) cylinder(r = j_R10 + 3, h = 2, $fn = 64);
                translate([0, yb_junc - 6, -24]) cylinder(r = 76, h = 4, $fn = 64);
            }
            translate([0, yb_junc - 6, -24]) cylinder(r = 80, h = 5, $fn = 64);
            for (sx = [-44, 44]) {
                translate([sx - 6, yb_junc - 6, z_p10]) cube([12, 12, j_f10 - 4 - z_p10]);
                translate([sx - 12, yb_junc - 12, z_p10]) cube([24, 24, 5]);
            }
            // Cage du 3e STS3215 tournée vers -Y (dégage totalement la goulotte côté +Y !)
            translate([-sts_W/2 - 3, yb_junc + sts_ax - sts_L - 3, j_f10 - 4 - sts_H - 3])
                cube([sts_W + 6, sts_L + 6, sts_H + 3]);
        }
        translate([0, yb_junc, j_f10]) cylinder(r = j_R10, h = 38, $fn = 64);
        hull() {
            translate([0, yb_junc, j_f10 + 19]) cylinder(r = j_R10, h = 2, $fn = 64);
            translate([0, yb_junc - 6, -18]) cylinder(r = 72, h = 4, $fn = 64);
        }
        translate([0, 0, z_p10]) cylinder(d = col_od10 + 4, h = 300, $fn = 40);
        translate([0, yb_junc + 36, j_f10 - 6]) cylinder(d = 44, h = 10, $fn = 40);
        translate([0, yb_junc, j_f10 - 6]) cylinder(d = 12, h = 8, $fn = 24);
        translate([-sts_W/2 - 0.4, yb_junc + sts_ax - sts_L - 0.4, j_f10 - 4 - sts_H - 0.5])
            cube([sts_W + 0.8, sts_L + 0.8, sts_H + 1.0]);
    }
}
module servo_etoile10b() translate([-sts_W/2, yb_junc + sts_ax - sts_L, j_f10 - 4 - sts_H]) cube([sts_W, sts_L, sts_H]);
module etoile10b() {
    translate([0, yb_junc, j_f10 + 1.5]) difference() {
        union() {
            cylinder(d = 32, h = 13, $fn = 36);
            for (a = [30, 150, 270]) rotate(a) translate([14, -3.5, 0]) cube([j_R10 - 3 - 14, 7, 11]);
        }
        translate([0, 0, -1]) cylinder(d = 10, h = 8, $fn = 24);
        translate([0, 0, -1]) cylinder(d = 3.2, h = 18, $fn = 16);
    }
}

// ---------- Semelle compacte 226 × 200 + 2 pinces plates passant SOUS le rabat bleu du filet ----------
module chassis10b() {
    translate([-130, -148, z_p10 - 10]) cube([226, 200, 10]);
    for (x = [-82, 82]) {
        translate([x - 12, yb_edge - 5, z_p10 - 10]) cube([24, 5, -4 - (z_p10 - 10)]);
        translate([x - 12, yb_edge, z_t10]) cube([24, 26, 6]);              // crochet plat 6 mm sous le rabat bleu !
        translate([x - 12, yb_edge - 5, -52]) cube([24, 54, 8]);
        translate([x, yb_edge + 32, -58]) cylinder(d = 8, h = 28, $fn = 20);
        translate([x, yb_edge + 32, -64]) cylinder(d = 24, h = 7, $fn = 8);
    }
}
module coffret10b() {
    difference() {
        translate([-126, -142, z_p10]) cube([88, 148, 68]);
        translate([-123, -139, z_p10 + 3]) cube([82, 142, 62]);
        translate([-104, -134, z_p10 + 64]) cube([44, 42, 5]);
    }
}
module batterie10b()  translate([-122, -137, z_p10 + 4])  cube([80, 139, 26.5]);
module elec10b()      translate([-122, -137, z_p10 + 34]) cube([80, 139, 22]);
module nfc_socle10b() translate([-103.3, -133, z_p10 + 66.4]) cube([42.7, 40.4, 1.6]);

// ---------- Filet récupérateur bleu AliExpress / JOOLA (exactement comme la photo) ----------
netB_x  = 770;
netB_zh = 640;

module com_frame10b() {
    for (s = [-1, 1]) mirror([s < 0 ? 1 : 0, 0, 0]) {
        translate([750, yb_edge + 30, z_t10 - 30]) cube([28, 36, 38]);
        rod_between([netB_x, yb_edge + 48, -10], [netB_x, yb_netb, 45], 11);
        rod_between([netB_x, yb_netb, 45], [netB_x, yb_netb, netB_zh], 11);
        rod_between([netB_x, yb_netb, netB_zh], [netB_x, yb_netf, 460], 11);
        rod_between([netB_x, yb_edge + 48, -10], [netB_x, yb_netf, -10], 11);
        rod_between([netB_x, yb_netf, -10], [netB_x, yb_netf, 460], 11);
    }
    rod_between([-netB_x, yb_netb, netB_zh], [netB_x, yb_netb, netB_zh], 11);
    rod_between([-netB_x, yb_netb, 45],      [netB_x, yb_netb, 45],      11);
}

module com_net10b() {
    // Toile arrière + 2 ailes latérales + entonnoir tombant droit dans la trémie arrière (ZÉRO collision colonne !)
    hull() {
        translate([-netB_x + 4, yb_netb, netB_zh - 2]) cube([2 * (netB_x - 4), 2, 2]);
        translate([-netB_x + 4, yb_netb, 45])          cube([2 * (netB_x - 4), 2, 2]);
    }
    for (s = [-1, 1]) mirror([s < 0 ? 1 : 0, 0, 0]) {
        hull() {
            translate([netB_x - 2, yb_netb, netB_zh - 2]) cube([2, 2, 2]);
            translate([netB_x - 2, yb_netb, 45])          cube([2, 2, 2]);
            translate([netB_x - 2, yb_netf, -10])         cube([2, 2, 2]);
            translate([netB_x - 2, yb_netf, 458])         cube([2, 2, 2]);
        }
        // Entonnoir bas descendant vers la trémie centrale à (0, yb_junc - 6, -24) (derrière la colonne !)
        hull() {
            translate([netB_x - 4, yb_netb, 45])  cube([2, 2, 2]);
            translate([netB_x - 4, yb_edge, -10]) cube([2, 2, 2]);
            translate([72, yb_junc - 6, -24])     cube([2, 2, 2]);
            translate([32, yb_edge - 6, -10])     cube([2, 2, 2]);
        }
        hull() {
            translate([netB_x - 4, yb_netb, 45])  cube([2, 2, 2]);
            translate([0, yb_netb, 45])           cube([2, 2, 2]);
            translate([0, yb_junc - 6, -24])      cube([2, 2, 2]);
            translate([72, yb_junc - 6, -24])     cube([2, 2, 2]);
        }
    }
}

if (which == "footb")      pied_colonne10b();
if (which == "crankb")     roue_4bras10b();
if (which == "liftmotorb") moteur_jga10b();
if (which == "chuteb")     goulotte10b();
if (which == "junctionb")  jonction10b();
if (which == "starb")      etoile10b();
if (which == "feedmotorb") servo_etoile10b();
if (which == "baseb")      chassis10b();
if (which == "boxb")       coffret10b();
if (which == "batteryb")   batterie10b();
if (which == "elecb")      elec10b();
if (which == "nfcb")       nfc_socle10b();
if (which == "comframe")   com_frame10b();
if (which == "comnet")     com_net10b();
