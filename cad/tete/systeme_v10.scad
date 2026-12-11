// =====================================================================
//  v0.10 « Micro-Cardan 12 V » : tête Ø130 mm (3× RS2205 + Ø38 mm)
//  + cardan 2× Feetech STS3215 12 V (bus série 1 fil chaîné, zéro XL4015 6 V)
//  - Orientation (pan) : STS3215 dans le coude compact + piste annulaire PTFE
//    (reprend 100 % du basculement sur 360°, sans charger le réducteur).
//  - Inclinaison (tilt) : STS3215 monté FIXE horizontalement sur le bras droit
//    de l'étrier (corps vers -Y, dégagé de la tête sur toute l'enveloppe ±20°/-15..+20°).
//    Avantages : tête symétrique (CG centré X ≈ 0), ZERO fil servo dans la boucle
//    d'inclinaison, démontage de la tête en 4 vis.
//  - NFC déplacé sur le socle (zéro fil NFC dans le cardan ni près des roues).
// =====================================================================
include <tete_v10.scad>
part = "none";

// ---------- Paramètres Feetech STS3215 12 V (ST-3215-C018) ----------
sts_L  = 45.2;    // longueur du boîtier
sts_W  = 24.7;    // épaisseur du boîtier
sts_H  = 35.0;    // hauteur du boîtier (sans la cannelure)
sts_ax = 10.1;    // distance axe de sortie -> face avant du boîtier

// ---------- Repère monde (colonne en x = 0, y = 0 ; balle vers +Y) ----------
col_od10   = 52.0;
col_id10   = 42.6;
coude_id10 = 43.2;
coude_od10 = 47.6;

colp_top10 = 180.0;              // haut de colonne (20 mm plus bas que v0.9)
skirt_z10  = 156.0;              // bas de jupe du coude (24 mm d'emboîtement)
out_z10    = 212.0;              // axe de tir horizontal / axe d'inclinaison Z
pan_y10    = 38.0;               // axe vertical d'orientation Y
out_y10    = 60.0;               // axe horizontal d'inclinaison Y (+22 mm devant pan)
head_y10   = out_y10 - piv10_y;  // 105,0 mm (centre des 3 roues)

pan_deg  = 0;                    // ±20°
tilt_deg = 0;                    // -15°..+20°

// Cinématique de la tête (orientation autour de pan_y10, inclinaison autour de out_y10/out_z10)
module en_pan10() translate([0, pan_y10, 0]) rotate([0, 0, pan_deg]) translate([0, -pan_y10, 0]) children();
module en_tete10()
    en_pan10()
    translate([0, out_y10, out_z10]) rotate([tilt_deg, 0, 0])
    translate([0, head_y10 - out_y10, 0]) children();

// ---------- Trajectoire du coude (R = 32 mm, centré en y = 32, z = 180) ----------
ELB10 = [for (i = [0:12]) let(a = i * 90 / 12) [32 * (1 - cos(a)), 180 + 32 * sin(a)]];

// ---------- Coude + logement STS3215 Pan + piste annulaire PTFE ----------
// Descendu de 40 mm pour loger le servo Tilt AU CENTRE (X = 0) sous le manchon -> ZÉRO bosse latérale !
pan_z0 = 88.0;                   // bas du corps STS3215 Pan (haut à 88 + 35 = 123)
pan_z1 = pan_z0 + sts_H;         // 123,0 mm
yb10   = pan_z1 + 4.0;           // 127,0 mm (dessous de la traverse de l'étrier ; palonnier 123..127)
trav_h10 = 8.0;                  // hauteur traverse étrier (dessus zt10 = 135)
zt10   = yb10 + trav_h10;        // 135,0 mm

module servo_pan10() {
    translate([-sts_ax, pan_y10 - sts_W/2, pan_z0]) cube([sts_L, sts_W, sts_H]);
    translate([0, pan_y10, pan_z1]) cylinder(d = 6, h = 4.0, $fn = 24);
    translate([0, pan_y10, pan_z1 + 1.5]) difference() {
        cylinder(d = 24, h = 2.5, $fn = 48);      // palonnier alu Ø24 fourni avec STS3215
        for (a = [0:90:270]) rotate(a) translate([8, 0, -1]) cylinder(d = 3, h = 5, $fn = 16);
    }
}

module ptfe10() {
    // piste annulaire PTFE (2 mm d'épaisseur) à 0,4 mm sous la traverse : reprend tout le basculement sur ±20°
    translate([0, pan_y10, yb10 - 2.4]) difference() {
        cylinder(d = 46, h = 2.0, $fn = 64);
        translate([0, 0, -0.5]) cylinder(d = 30, h = 3.0, $fn = 64);
    }
}

module coude10() {
    difference() {
        union() {
            // canal coudé
            for (i = [0:len(ELB10)-2]) hull() {
                translate([0, ELB10[i][0], ELB10[i][1]]) sphere(d = coude_od10, $fn = 32);
                translate([0, ELB10[i+1][0], ELB10[i+1][1]]) sphere(d = coude_od10, $fn = 32);
            }
            // bec évasé en sortie
            translate([0, 24, out_z10]) rotate([-90, 0, 0]) cylinder(d = 54, h = 9.5, $fn = 48);
            // jupe longue sur colonne (descend jusqu'au pont pan_z0 - 3)
            translate([0, 0, pan_z0 - 3]) cylinder(d = 60, h = colp_top10 - (pan_z0 - 3) + 10, $fn = 48);
            // pont entre jupe et cage du STS3215 Pan
            hull() {
                translate([0, 0, pan_z0 - 3]) cylinder(d = 58, h = 36, $fn = 48);
                translate([-sts_ax - 4, pan_y10 - sts_W/2 - 4, pan_z0 - 3])
                    cube([sts_L + 8, sts_W + 8, sts_H + 4.6]);
            }
            // plateau supérieur supportant la piste annulaire PTFE
            translate([0, pan_y10, yb10 - 6.4]) cylinder(d = 48, h = 4.0, $fn = 64);
        }
        // emboîtement colonne Ø52,4 sur toute la hauteur de la jupe + rainure de languette
        translate([0, 0, pan_z0 - 5]) cylinder(d = col_od10 + 0.4, h = colp_top10 - (pan_z0 - 5), $fn = 48);
        translate([24.5, -3.4, skirt_z10 - 1]) cube([4, 6.8, colp_top10 - skirt_z10 + 1]);
        // passage des 2 vis M3 de blocage coude/colonne
        for (y = [-8, 8]) translate([-24, y, skirt_z10 + 11]) rotate([0, -90, 0]) cylinder(d = 3.4, h = 10, $fn = 16);
        // alésage du canal de balle + évasement sortie
        translate([0, 0, colp_top10 - 0.5]) cylinder(d1 = col_id10, d2 = coude_id10, h = 3, $fn = 40);
        for (i = [0:len(ELB10)-2]) hull() {
            translate([0, ELB10[i][0], ELB10[i][1]]) sphere(d = coude_id10, $fn = 32);
            translate([0, ELB10[i+1][0], ELB10[i+1][1]]) sphere(d = coude_id10, $fn = 32);
        }
        translate([0, 23, out_z10]) rotate([-90, 0, 0]) cylinder(d1 = coude_id10, d2 = 50, h = 11.5, $fn = 48);
        translate([-60, 33.5, out_z10 - 30]) cube([120, 60, 60]);   // coupe nette de la sortie à y = 33,5
        // logement du STS3215 Pan + dégagement palonnier
        translate([-sts_ax - 0.4, pan_y10 - sts_W/2 - 0.4, pan_z0 - 0.5])
            cube([sts_L + 0.8, sts_W + 0.8, sts_H + 1.0]);
        translate([0, pan_y10, pan_z1 - 1]) cylinder(d = 28, h = 8, $fn = 48);
        for (dx = [6, sts_L - 6], dz = [8, 27])
            translate([-sts_ax + dx, pan_y10 - sts_W/2 - 6, pan_z0 + dz])
                rotate([-90, 0, 0]) cylinder(d = 3.2, h = sts_W + 12, $fn = 16);
        translate([sts_L - sts_ax - 12, pan_y10 - 6, pan_z0 - 5]) cube([14, 12, 8]);
    }
}

// ---------- Étrier SYMÉTRIQUE ultra-fin + STS3215 Tilt CACHÉ AU CENTRE (X = 0) + parallélogramme 1:1 ----------
// Largeur totale de l'étrier : x = -38..+38 (76 mm seulement, PLUS ÉTROIT que la tête 124 mm !)
// STS3215 Tilt caché verticalement au centre sur la traverse :
//   x = -17,5..+17,5 (axe de sortie en +X), y = 34,0..58,7 (dégage colonne et tête), z = 136,0..181,2
//   Axe de sortie en (x = 17,5, y = 46,35, z = 171,1) -> palonnier r = 18 mm + biellette 1:1 vers guignol manchon !
tilt_yc = 46.35;                   // centre Y du STS3215 Tilt (y = 34,0..58,7 -> +8 mm devant colonne, +5 mm derrière tête)
tilt_z0 = zt10 + 1.0;              // 136,0 mm (posé sur la traverse de l'étrier)
tilt_z1 = tilt_z0 + sts_L;         // 181,2 mm (+7,6 mm sous le manchon Ø46,4 !)
tilt_sz = tilt_z1 - sts_ax;        // 171,1 mm (axe Z de sortie du servo Tilt)
link_r  = 18.0;                    // rayon du parallélogramme 1:1 (palonnier servo = guignol manchon)
link_x  = 21.5;                    // plan X de la biellette (entre le servo x=17,5 et le guignol x=24..28)

module servo_tilt10() en_pan10() {
    translate([-sts_H/2, tilt_yc - sts_W/2, tilt_z0]) cube([sts_H, sts_W, sts_L]);
    translate([sts_H/2, tilt_yc, tilt_sz]) rotate([0, 90, 0]) cylinder(d = 6.0, h = 3.0, $fn = 24);
}

module palonnier_servo10() en_pan10() {
    // Palonnier servo (r = 18 mm vers -Y, tourne de tilt_deg autour de l'axe servo (tilt_yc, tilt_sz))
    translate([sts_H/2 + 1.5, tilt_yc, tilt_sz]) rotate([tilt_deg, 0, 0]) difference() {
        hull() {
            rotate([0, 90, 0]) cylinder(d = 12, h = 3.0, $fn = 24);
            translate([0, -link_r, 0]) rotate([0, 90, 0]) cylinder(d = 9, h = 3.0, $fn = 24);
        }
        translate([-1, 0, 0]) rotate([0, 90, 0]) cylinder(d = 3.2, h = 5, $fn = 16);
        translate([-1, -link_r, 0]) rotate([0, 90, 0]) cylinder(d = 3.2, h = 5, $fn = 16);
    }
}
module biellette_tilt10() en_pan10() {
    // Biellette rigide parallélogramme 1:1 (se translate en cercle avec le palonnier et le guignol !)
    p_srv  = [link_x, tilt_yc - link_r * cos(tilt_deg), tilt_sz - link_r * sin(tilt_deg)];
    p_head = [link_x, out_y10 - link_r * cos(tilt_deg), out_z10 - link_r * sin(tilt_deg)];
    hull() {
        translate([link_x + 0.5, p_srv[1], p_srv[2]]) rotate([0, 90, 0]) cylinder(d = 7.5, h = 3.2, $fn = 20);
        translate([link_x + 0.5, p_head[1], p_head[2]]) rotate([0, 90, 0]) cylinder(d = 7.5, h = 3.2, $fn = 20);
    }
}
module palonnier_tilt10() { palonnier_servo10(); biellette_tilt10(); }

module axe_gauche10() en_pan10() {
    // 2 pivots courts symétriques Ø8×16 (gauche & droite)
    for (sx = [-1, 1])
        translate([sx * (ear10_x + 3.5), out_y10, out_z10]) rotate([0, 90, 0]) cylinder(d = 8.0, h = 15.0, center = true, $fn = 32);
}

module etrier10() en_pan10() {
    difference() {
        union() {
            // Traverse + disque d'appui sur piste PTFE Ø46
            translate([-ear10_x - 10, pan_y10 - 11, yb10]) cube([2 * (ear10_x + 10), 22, trav_h10]);
            translate([0, pan_y10, yb10]) cylinder(d = 46, h = trav_h10, $fn = 64);
            // 2 bras latéraux SYMÉTRIQUES ultra-fins (x = ±31..±38 : ZÉRO bosse sur le côté !)
            for (sx = [-1, 1]) mirror([sx < 0 ? 1 : 0, 0, 0]) {
                hull() {
                    translate([ear10_x + 3, pan_y10 - 11, yb10]) cube([7, 22, trav_h10]);
                    translate([ear10_x + 3, out_y10 - 7, out_z10 - 10]) cube([7, 14, 8]);
                }
                translate([ear10_x + 6.5, out_y10, out_z10]) rotate([0, 90, 0]) cylinder(d = 17, h = 7, center = true, $fn = 40);
            }
            // Berceau central ouvert pour le STS3215 Tilt caché (semelle + flanc gauche -X + 2 pattes Y)
            translate([-sts_H/2 - 3.5, tilt_yc - sts_W/2 - 3, zt10 - 1])
                cube([sts_H + 3.5, sts_W + 6, 4.5]);
            translate([-sts_H/2 - 3.5, tilt_yc - sts_W/2 - 3, zt10 - 1])
                cube([3.5, sts_W + 6, sts_L - 6]);
        }
        // Trous de montage sur palonnier alu Ø24 du servo Pan
        translate([0, pan_y10, yb10 - 1]) cylinder(d = 7, h = trav_h10 + 2, $fn = 24);
        for (a = [0:90:270]) translate([0, pan_y10, yb10 - 1]) rotate(a)
            translate([8, 0, 0]) cylinder(d = 3.2, h = trav_h10 + 2, $fn = 16);
        // 2 paliers symétriques Ø8,3 + vis sans tête M3×5 par le dessus
        for (sx = [-1, 1]) {
            translate([sx * (ear10_x + 6.5), out_y10, out_z10]) rotate([0, 90, 0]) cylinder(d = 8.3, h = 14, center = true, $fn = 36);
            translate([sx * (ear10_x + 6.5), out_y10, out_z10 + 2]) cylinder(d = 2.5, h = 10, $fn = 16);
        }
        // Dégagement net du STS3215 Tilt au centre
        translate([-sts_H/2 - 0.3, tilt_yc - sts_W/2 - 0.3, tilt_z0 - 0.3])
            cube([sts_H + 0.6, sts_W + 0.6, sts_L + 0.6]);
        // 2 vis M3 de blocage du STS3215 par le flanc gauche -X
        for (dz = [10, 32])
            translate([-sts_H/2 - 5, tilt_yc, tilt_z0 + dz]) rotate([0, 90, 0]) cylinder(d = 3.2, h = 8, $fn = 16);
    }
}
