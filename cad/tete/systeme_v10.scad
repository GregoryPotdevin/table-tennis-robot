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
pan_z0 = 128.0;                  // bas du corps STS3215 Pan (haut à 128 + 35 = 163)
pan_z1 = pan_z0 + sts_H;         // 163,0 mm
yb10   = pan_z1 + 4.0;           // 167,0 mm (dessous de la traverse de l'étrier ; palonnier 163..167)
trav_h10 = 9.0;                  // hauteur traverse étrier (dessus zt10 = 176)
zt10   = yb10 + trav_h10;        // 176,0 mm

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
            // jupe sur colonne
            translate([0, 0, skirt_z10]) cylinder(d = 60, h = colp_top10 - skirt_z10 + 10, $fn = 48);
            // pont entre jupe et cage du STS3215 Pan
            hull() {
                translate([0, 0, pan_z0 - 3]) cylinder(d = 58, h = 36, $fn = 48);
                translate([-sts_ax - 4, pan_y10 - sts_W/2 - 4, pan_z0 - 3])
                    cube([sts_L + 8, sts_W + 8, sts_H + 4.6]);
            }
            // plateau supérieur supportant la piste annulaire PTFE
            translate([0, pan_y10, yb10 - 6.4]) cylinder(d = 48, h = 4.0, $fn = 64);
        }
        // emboîtement colonne Ø52,4 sur toute la hauteur du pont + rainure de languette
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
        // logement du STS3215 Pan (glissé par le bas ou l'arrière) + dégagement palonnier
        translate([-sts_ax - 0.4, pan_y10 - sts_W/2 - 0.4, pan_z0 - 0.5])
            cube([sts_L + 0.8, sts_W + 0.8, sts_H + 1.0]);
        translate([0, pan_y10, pan_z1 - 1]) cylinder(d = 28, h = 8, $fn = 48);
        // 4 vis M3 latérales de maintien du STS3215 dans sa cage
        for (dx = [6, sts_L - 6], dz = [8, 27])
            translate([-sts_ax + dx, pan_y10 - sts_W/2 - 6, pan_z0 + dz])
                rotate([-90, 0, 0]) cylinder(d = 3.2, h = sts_W + 12, $fn = 16);
        // passage câble 3 fils sous le servo Pan (vers la colonne / coffret)
        translate([sts_L - sts_ax - 12, pan_y10 - 6, pan_z0 - 5]) cube([14, 12, 8]);
    }
}

// ---------- Étrier monobloc v0.10 + STS3215 Tilt FIXE horizontal ----------
// Bras gauche : palier Ø8,3 mm en x = -42..-35 (pivot court Ø8×16)
// Bras droit  : berceau fixe pour le 2e STS3215 (x = 37,5..72,5, y = 24,9..70,1, z = 199,65..224,35)
//               Axe de sortie à (37,5, 60, 212) -> palonnier alu Ø20 vissé au flasque droit du manchon (x = 32..37,5).
tilt_x0 = ear10_x + 10.0;         // 39,0 mm (face sortie du STS3215 Tilt : >= 1,8 mm de jeu partout)
tilt_x1 = tilt_x0 + sts_H;        // 74,0 mm
tilt_y0 = out_y10 + sts_ax - sts_L; // 24,9 mm (arrière du boîtier)
tilt_y1 = out_y10 + sts_ax;       // 70,1 mm (avant du boîtier)
tilt_z0 = out_z10 - sts_W/2;      // 199,65 mm
tilt_z1 = out_z10 + sts_W/2;      // 224,35 mm

module servo_tilt10() en_pan10() {
    translate([tilt_x0, tilt_y0, tilt_z0]) cube([sts_H, sts_L, sts_W]);
}
module palonnier_tilt10() en_pan10() {
    // palonnier alu Ø20 (fourni avec STS3215) + entretoise 1,5 mm sur le flasque droit du manchon
    translate([ear10_x + 3.0, out_y10, out_z10]) rotate([0, 90, 0]) cylinder(d = 20, h = 3.5, $fn = 48);
    translate([ear10_x + 6.5, out_y10, out_z10]) rotate([0, 90, 0]) cylinder(d = 6.0, h = 3.5, $fn = 24);
}
module axe_gauche10() en_pan10() {
    translate([-ear10_x - 5.5, out_y10, out_z10]) rotate([0, 90, 0]) cylinder(d = 8.0, h = 16.0, center = true, $fn = 32);
}

module etrier10() en_pan10() {
    difference() {
        union() {
            // traverse + disque d'appui sur la piste PTFE Ø46
            translate([-ear10_x - 12, pan_y10 - 11, yb10]) cube([ear10_x + 12 + tilt_x0 + 16, 22, trav_h10]);
            translate([0, pan_y10, yb10]) cylinder(d = 46, h = trav_h10, $fn = 64);
            // bras gauche vers palier pivot Ø8
            hull() {
                translate([-ear10_x - 12, pan_y10 - 11, yb10]) cube([7, 22, trav_h10]);
                translate([-ear10_x - 12, out_y10 - 6, out_z10 - 10]) cube([7, 12, 8]);
            }
            translate([-ear10_x - 8.5, out_y10, out_z10]) rotate([0, 90, 0]) cylinder(d = 18, h = 7, center = true, $fn = 40);
            // bras droit : montant vertical + berceau rigide du STS3215 Tilt (parois dessous, arrière, dessus)
            hull() {
                translate([tilt_x0 + 2, pan_y10 - 11, yb10]) cube([14, 22, trav_h10]);
                translate([tilt_x0 + 2, tilt_y0 - 4, tilt_z0 - 5]) cube([sts_H - 2, sts_L + 4, 5]);
            }
            // flanc arrière et chapeau supérieur du berceau Tilt (entoure le STS3215 sans dépasser devant y = 70,1)
            translate([tilt_x0 + 2, tilt_y0 - 4, tilt_z0 - 5]) cube([sts_H - 2, 4, sts_W + 9]);
            translate([tilt_x0 + 2, tilt_y0 - 4, tilt_z1 + 0.3]) cube([sts_H - 2, sts_L + 2, 3.7]);
            // paroi extérieure +X du berceau (reprend l'axe fou arrière du STS3215 !)
            translate([tilt_x1 + 0.4, tilt_y0 - 4, tilt_z0 - 5]) cube([4, sts_L + 4, sts_W + 9]);
        }
        // trous de montage sur palonnier alu Ø24 du servo Pan
        translate([0, pan_y10, yb10 - 1]) cylinder(d = 7, h = trav_h10 + 2, $fn = 24);
        for (a = [0:90:270]) translate([0, pan_y10, yb10 - 1]) rotate(a)
            translate([8, 0, 0]) cylinder(d = 3.2, h = trav_h10 + 2, $fn = 16);
        // palier gauche Ø8,3 + vis sans tête M3×5 par le dessus
        translate([-ear10_x - 8.5, out_y10, out_z10]) rotate([0, 90, 0]) cylinder(d = 8.3, h = 14, center = true, $fn = 36);
        translate([-ear10_x - 8.5, out_y10, out_z10 + 2]) cylinder(d = 2.5, h = 10, $fn = 16);
        // logement du STS3215 Tilt (jeu 0,3 mm)
        translate([tilt_x0 - 0.5, tilt_y0 - 0.3, tilt_z0 - 0.3]) cube([sts_H + 0.9, sts_L + 1.0, sts_W + 0.6]);
        // 4 vis M3 de fixation du STS3215 Tilt (dessus/dessous) + trou d'axe fou arrière Ø6
        for (dx = [10, 28], dy = [6, sts_L - 6])
            translate([tilt_x0 + dx, tilt_y0 + dy, tilt_z0 - 6]) cylinder(d = 3.2, h = sts_W + 12, $fn = 16);
        translate([tilt_x1 - 1, out_y10, out_z10]) rotate([0, 90, 0]) cylinder(d = 6.2, h = 8, $fn = 24);
    }
}
