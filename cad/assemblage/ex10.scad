// =====================================================================
//  v0.10 « Micro-Cardan sur Caisse / Seau compact »
//  Même tête Micro-3R (3× RS2205 + Ø38 mm), même cardan 2× STS3215 12 V
//  et même coude10 que v0.10g, posés sur la caisse bois + seau existants.
//  - Lecteur NFC PN532 déplacé sur la planche de la caisse (devant le seau) :
//    0 fil NFC dans le cardan, 0 métal moteur derrière l'antenne.
//  - 3e STS3215 12 V (ou servo treuil existant) sous la planche pour le plateau.
// =====================================================================
include <../tete/systeme_v10.scad>

which = "all";
ai    = 0;
a     = angles[ai];

// ---------- Cotes caisse/seau compactes ----------
z_base10 = 0;         // fond de caisse
z_plan10 = 100;       // dessous de la planche (contreplaqué 10 mm : z = 100..110)
cham_z_c = 40;        // chambre d'entrée de balle (dans la caisse, sous la planche)

module pied_caisse10() {
    difference() {
        union() {
            translate([0, 0, z_base10]) cylinder(d = 58, h = 85, $fn = 48);
            translate([0, 0, z_base10]) cylinder(d = col_od10, h = colp_top10 - z_base10, $fn = 48);
            for (ang = [150, 210, 300]) hull() {
                cylinder(d = 52, h = 5, $fn = 40);
                rotate(ang) translate([38, 0, 0]) cylinder(d = 14, h = 5, $fn = 20);
            }
            translate([25, -3, skirt_z10 + 2]) cube([3, 6, colp_top10 - skirt_z10 - 2]);
        }
        translate([0, 0, 6]) cylinder(d = col_id10, h = colp_top10, $fn = 40);
        translate([0, -22, cham_z_c]) rotate([90, 0, 0]) cylinder(d = 43.5, h = 30, center = true, $fn = 36);
        translate([-4.5, -4, 4]) cube([9, 40, 88]);
        for (y = [-8, 8]) translate([-20, y, skirt_z10 + 11]) rotate([0, -90, 0]) cylinder(d = 2.6, h = 10, $fn = 16);
    }
}

CHG10C = [[0, -108, 108], [0, -76, 86], [0, -54, 52], [0, -14, cham_z_c]];
module goulotte_caisse10() {
    difference() {
        for (i = [0:len(CHG10C)-2]) hull() {
            translate(CHG10C[i]) sphere(d = 50, $fn = 24);
            translate(CHG10C[i+1]) sphere(d = 50, $fn = 24);
        }
        for (i = [0:len(CHG10C)-2]) hull() {
            translate(CHG10C[i]) sphere(d = 44, $fn = 24);
            translate(CHG10C[i+1]) sphere(d = 44, $fn = 24);
        }
        translate([0, 0, -1]) cylinder(d = col_od10 + 0.6, h = 140, $fn = 40);
        translate([-40, -140, 100]) cube([80, 100, 30]);
    }
}

module planche_caisse10() {
    difference() {
        translate([-132, -260, z_plan10]) cube([264, 340, 10]);
        translate([0, 0, z_plan10 - 1]) cylinder(d = 60, h = 12, $fn = 40);
        hull() for (y = [-108, -72]) translate([0, y, z_plan10 - 1]) cylinder(d = 52, h = 12, $fn = 32);
    }
}

module nfc_caisse10() {
    // Lecteur NFC PN532 encastré sur le dessus de la planche, côté gauche devant le seau
    translate([-105, 10, z_plan10 + 8.4]) cube([42.7, 40.4, 1.6]);
}

if (which == "all") {
    color("Gainsboro") en_tete10() frame10();
    color([0.55, 0.75, 0.95, 0.45]) en_tete10() front_plate10();
    color("LightSteelBlue") en_tete10() manchon_v10();
    color("SlateGray") en_tete10() support_esc10();
    color("ForestGreen") en_tete10() esc10();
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
    color("SlateGray") pied_caisse10();
    color("LightSteelBlue") goulotte_caisse10();
    color([0.8, 0.65, 0.45, 0.6]) planche_caisse10();
    color("FireBrick") nfc_caisse10();
}
