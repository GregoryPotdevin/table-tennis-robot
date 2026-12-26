// =====================================================================
//  ATTENTION (26/12) : la roue à 4 bras à bras droits et le pied de cette version ne montent PAS les balles (elles se coincent à l'entrée du pied,
//  outils/ctrl_montee.py). Ne pas les imprimer. La roue à crochets de la v0.9 (roue9 + pied9(crochet = true)) n'est pas validée ici.
//  v0.10b « Option B : Tête Micro-3R + Cardan 12 V + Filet du commerce (SANS gouttières) »
//  - Réutilise à 100 % la tête v0.10 (3× 2207 1500 KV, roues Ø38, mini ESC 20×20),
//    le cardan symétrique 12 V (2× STS3215, tilt centré X=0, parallélogramme 1:1)
//    et le coude10 (emboîtement Ø52 + languette + 2 vis M3) validés sur main.
//  - Colonne collée au bord de table (y = 0, bord à y = +36) : les 2 crochets plats (6 mm)
//    passent sous le rabat du filet du commerce (zéro trou à découper dans la toile !).
//  - Trémie centrale + étoile TPU placées DERRIÈRE la colonne (y = -86), pile sous le point bas
//    de la toile entonnoir du filet récupérateur du commerce (~25–35 €).
// =====================================================================
include <../tete/systeme_v9.scad>
include <../tete/systeme_v10.scad>

which = "x";
ai    = 0;
a     = angles10[ai];

z_t10    = -10.0;  // dessus du plateau de table
j_R10    = 59.0;   // poche centrale Ø118 mm (dégage la goulotte du servo étoile)
j_f10    = -62.0;  // fond de la poche
z_p10    = -160.0; // dessous du pied-colonne (semelle à z = -170..-160)
cham_z10 = z_p10 + 40.0;   // -120 mm : centre chambre roue à 4 bras

yb_edge  = 36.0;   // bord de table devant la colonne
yb_junc  = -86.0;  // centre trémie / étoile TPU derrière la colonne
yb_netb  = -250.0; // arrière du filet du commerce
yb_netf  = 440.0;  // retours latéraux 40 cm

module rod_between10b(p1, p2, d = 11) {
    v = p2 - p1; L = norm(v);
    b = acos(v[2] / L); c = atan2(v[1], v[0]);
    translate(p1) rotate([0, 0, c]) rotate([0, b, 0]) cylinder(d = d, h = L, $fn = 16);
}

// ---------- Pied-colonne Option B (même sommet Ø52 / z = 156 que pied9 pour coude10 !) ----------
module pied_colonne10b() {
    difference() {
        union() {
            translate([0, 0, z_p10]) cylinder(d = 58, h = 85, $fn = 48);
            translate([0, 0, z_p10]) cylinder(d = col_od10, h = colp_top10 - z_p10, $fn = 48);
            for (ang = [45, 135, 225, 315]) hull() {
                translate([0, 0, z_p10]) cylinder(d = 56, h = 5, $fn = 40);
                rotate(ang) translate([38, 0, z_p10]) cylinder(d = 12, h = 5, $fn = 20);
            }
            translate([25, -3, skirt_z10 + 2]) cube([3, 6, colp_top10 - skirt_z10 - 2]);
        }
        translate([0, 0, z_p10 + 6]) cylinder(d = col_id10, h = colp_top10 - z_p10 + 1, $fn = 48);
        // Entrée latérale oblongue côté -Y (+12 mm vers le haut) : balle Ø40,6 passe librement
        hull() for (dz = [0, 12]) translate([0, -22, cham_z10 + dz]) rotate([90, 0, 0]) cylinder(d = 43.5, h = 34, center = true, $fn = 36);
        // Fente roue à 4 bras côté +Y (z = -158..-60, dégage le rayon 42 mm)
        translate([-4.5, 2, z_p10 + 2]) cube([9, 38, 98]);
        for (y = [-8, 8]) translate([-20, y, skirt_z10 + 12]) rotate([0, -90, 0]) cylinder(d = 2.6, h = 10, $fn = 16);
    }
}

module roue_4bras10b() {
    translate([0, 42, cham_z10 + 6]) rotate([0, 90, 0]) difference() {
        union() {
            cylinder(d = 22, h = 7, center = true, $fn = 32);
            for (ang = [0:90:270]) rotate(ang) translate([0, -3.5, -3.5]) cube([42, 7, 7]);
        }
        cylinder(d = 4.2, h = 10, center = true, $fn = 20);
    }
}
module moteur_jga10b() translate([12, 42, cham_z10 + 6]) rotate([0, 90, 0]) cylinder(d = 25, h = 50, $fn = 32);

// ---------- Goulotte courte arrière (trémie y = -49 -> chambre pied y = 0 ; OD 47,6 / ID 43,2) ----------
CHB10 = [[0, yb_junc + 37, j_f10 - 2], [0, yb_junc + 37, cham_z10 + 14], [0, -14, cham_z10]];
module goulotte10b() {
    difference() {
        for (i = [0:len(CHB10)-2]) hull() {
            translate(CHB10[i]) sphere(d = 47.6, $fn = 28);
            translate(CHB10[i+1]) sphere(d = 47.6, $fn = 28);
        }
        for (i = [0:len(CHB10)-2]) hull() {
            translate(CHB10[i]) sphere(d = 43.2, $fn = 28);
            translate(CHB10[i+1]) sphere(d = 43.2, $fn = 28);
        }
        translate([0, 0, z_p10 - 5]) cylinder(d = 58.6, h = 110, $fn = 48);
        translate([0, yb_junc, j_f10 - 4.2]) cylinder(r = j_R10 + 4, h = 50, $fn = 48);
    }
}

// ---------- Trémie centrale arrière (sous le point bas du filet du commerce) ----------
module jonction10b() {
    difference() {
        union() {
            translate([0, yb_junc, j_f10 - 4]) cylinder(r = j_R10 + 3, h = 38, $fn = 64);
            hull() {
                translate([0, yb_junc, j_f10 + 20]) cylinder(r = j_R10 + 3, h = 2, $fn = 64);
                translate([0, yb_junc - 6, -24]) cylinder(r = 76, h = 4, $fn = 64);
            }
            translate([0, yb_junc - 6, -24]) cylinder(r = 80, h = 5, $fn = 64);
            // 2 jambes rigides (x = ±38 : +8 mm devant le coffret UGREEN à x = -56)
            for (sx = [-38, 38]) {
                translate([sx - 6, yb_junc - 6, z_p10]) cube([12, 12, j_f10 - 4 - z_p10]);
                translate([sx - 10, yb_junc - 10, z_p10]) cube([20, 20, 5]);
            }
            // Cage du 3e STS3215 tournée vers -Y (paroi 2,6 mm côté +Y -> y = -73,3, dégage goulotte à -72,8 !)
            translate([-mes_sts_W/2 - 3, yb_junc + mes_sts_ax - mes_sts_L - 3, j_f10 - 4 - mes_sts_H - 3])
                cube([mes_sts_W + 6, mes_sts_L + 5.6, mes_sts_H + 3]);
        }
        translate([0, yb_junc, j_f10]) cylinder(r = j_R10, h = 38, $fn = 64);
        hull() {
            translate([0, yb_junc, j_f10 + 19]) cylinder(r = j_R10, h = 2, $fn = 64);
            translate([0, yb_junc - 6, -18]) cylinder(r = 72, h = 4, $fn = 64);
        }
        translate([0, 0, z_p10 - 5]) cylinder(d = col_od10 + 4, h = 300, $fn = 40);
        translate([0, yb_junc + 37, j_f10 - 6]) cylinder(d = 43.5, h = 10, $fn = 40);
        translate([0, yb_junc, j_f10 - 6]) cylinder(d = 12, h = 8, $fn = 24);
        translate([-mes_sts_W/2 - 0.4, yb_junc + mes_sts_ax - mes_sts_L - 0.4, j_f10 - 4 - mes_sts_H - 0.5])
            cube([mes_sts_W + 0.8, mes_sts_L + 0.8, mes_sts_H + 1.0]);
    }
}
module servo_etoile10b() translate([-mes_sts_W/2, yb_junc + mes_sts_ax - mes_sts_L, j_f10 - 4 - mes_sts_H]) cube([mes_sts_W, mes_sts_L, mes_sts_H]);
module etoile10b() {
    translate([0, yb_junc, j_f10 + 1.5]) difference() {
        union() {
            cylinder(d = 32, h = 13, $fn = 36);
            for (ang = [30, 150, 270]) rotate(ang) translate([14, -3.5, 0]) cube([j_R10 - 3 - 14, 7, 11]);
        }
        translate([0, 0, -1]) cylinder(d = 10, h = 8, $fn = 24);
        translate([0, 0, -1]) cylinder(d = 3.2, h = 18, $fn = 16);
    }
}

// ---------- Semelle compacte 244 × 200 (tient sur P2S 256 mm) + 2 pinces plates ----------
module chassis10b() {
    translate([-148, -148, z_p10 - 10]) cube([244, 200, 10]);
    for (x = [-82, 82]) {
        translate([x - 12, yb_edge - 5, z_p10 - 10]) cube([24, 5, -4 - (z_p10 - 10)]);
        translate([x - 12, yb_edge, z_t10]) cube([24, 26, 6]);
        translate([x - 12, yb_edge - 5, -52]) cube([24, 54, 8]);
        translate([x, yb_edge + 32, -58]) cylinder(d = 8, h = 28, $fn = 20);
        translate([x, yb_edge + 32, -64]) cylinder(d = 24, h = 7, $fn = 8);
    }
}
module coffret10b() {
    difference() {
        translate([-144, -142, z_p10]) cube([88, 148, 68]);
        translate([-141, -139, z_p10 + 3]) cube([82, 142, 62]);
        translate([-122, -134, z_p10 + 64]) cube([44, 42, 5]);
    }
}
module batterie10b()  translate([-140, -137, z_p10 + 4])  cube([80, 139, 26.5]);
module elec10b()      translate([-140, -137, z_p10 + 34]) cube([80, 139, 22]);
module nfc_socle10b() translate([-121.3, -133, z_p10 + 66.4]) cube([42.7, 40.4, 1.6]);

// ---------- Filet récupérateur du commerce (visuel / enveloppe) ----------
netB_x  = 770;
netB_zh = 640;

module com_frame10b() {
    for (s = [-1, 1]) mirror([s < 0 ? 1 : 0, 0, 0]) {
        translate([750, yb_edge + 30, z_t10 - 30]) cube([28, 36, 38]);
        rod_between10b([netB_x, yb_edge + 48, -10], [netB_x, yb_netb, 45], 11);
        rod_between10b([netB_x, yb_netb, 45], [netB_x, yb_netb, netB_zh], 11);
        rod_between10b([netB_x, yb_netb, netB_zh], [netB_x, yb_netf, 460], 11);
        rod_between10b([netB_x, yb_edge + 48, -10], [netB_x, yb_netf, -10], 11);
        rod_between10b([netB_x, yb_netf, -10], [netB_x, yb_netf, 460], 11);
    }
    rod_between10b([-netB_x, yb_netb, netB_zh], [netB_x, yb_netb, netB_zh], 11);
    rod_between10b([-netB_x, yb_netb, 45],      [netB_x, yb_netb, 45],      11);
}

module com_net10b() {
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

// ---------- Exports complets Option B (tête + cardan + coude10 communs + socle Option B) ----------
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

if (which=="foot")      pied_colonne10b();
if (which=="crank")     roue_4bras10b();
if (which=="liftmotor") moteur_jga10b();
if (which=="chute")     goulotte10b();
if (which=="junction")  jonction10b();
if (which=="star")      etoile10b();
if (which=="feedmotor") servo_etoile10b();
if (which=="base")      chassis10b();
if (which=="box")       coffret10b();
if (which=="battery")   batterie10b();
if (which=="elec")      elec10b();
if (which=="nfc")       nfc_socle10b();
if (which == "comframe") com_frame10b();
if (which == "comnet")   com_net10b();
if (which == "visall") { vis10_tete(); vis10_esc(); vis10_etrier(); vis10_manivelle(); vis10_biellette(); vis10_pivots(); vis10_socle(); }
