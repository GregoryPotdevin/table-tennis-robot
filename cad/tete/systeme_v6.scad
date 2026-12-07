// =====================================================================
//  Robot ping-pong – v0.6 « gravité » (CONCEPT)
//  Réservoir fixe EN HAUT, plateau à alvéoles (principe de ta v2),
//  la balle tombe dans le tube de descente = axe de rotation gauche-droite,
//  coude tournant, inclinaison par la fourche, tête 3 roues (pièces v0.4).
//  Aucun pousseur, aucune remontée : la gravité fait tout.
// =====================================================================
include <systeme_v5.scad>
$fn = 56;
drop_z0 = 270;   // bout du tube fixe : le module tête (pièces v0.5) s'y emboîte, retourné -> axe d'inclinaison à z = 200
res_z   = 340;               // dessous du fond du réservoir
res_c   = [0, -60]; res_r = 110; res_h = 200;
rpocket = 60;                // le trou du fond tombe sur l'axe (0,0)
post_y  = -150;


// ---------------- FIXE ----------------
module socle6()  { translate([-110, -230, 0]) cube([220, 360, 12]); }
// trépied : 3 tubes alu Ø16 (ou tiges filetées M8 dans un tube) entre le boîtier et l'anneau sous le réservoir
TRI = [for (a = [270, 210, 330]) [res_c[0] + 100*cos(a), res_c[1] + 100*sin(a)]];
module trepied() { for (p = TRI) translate([p[0], p[1], 12]) cylinder(d = 16, h = res_z - 6 - 12); }
module anneau() { translate([res_c[0], res_c[1], res_z - 8]) difference() { cylinder(r = 112, h = 8); translate([0,0,-1]) cylinder(r = 88, h = 10); }
    for (p = TRI) translate([p[0], p[1], res_z - 22]) difference() { cylinder(d = 26, h = 16); translate([0,0,-1]) cylinder(d = 16.3, h = 15); } }
module pinces6() { for (x = [-70, 70]) pince_table(-230, x); }
module reservoir() {
    translate([res_c[0], res_c[1], res_z]) difference() {
        cylinder(r = res_r, h = res_h);
        translate([0,0,4]) cylinder(r = res_r - 3, h = res_h);
        translate([0, rpocket, -1]) cylinder(d = 44, h = 6);   // trou de sortie, sur l'axe
        translate([0,0,-1]) cylinder(d = 8, h = 6);
    }
}
module tube_descente() { translate([0,0,drop_z0]) difference() { cylinder(d = 50, h = res_z + 4 - drop_z0); translate([0,0,-1]) cylinder(d = 44, h = res_z + 10 - drop_z0); } }
// MODULE TÊTE COMMUN : exactement les pièces de la v0.5, retournées de 180° autour de Y
MOD_T = col_top;   // hauteur du bout de colonne dans la v0.5
module flip() { translate([0,0,drop_z0]) rotate([0,180,0]) translate([0,0,-MOD_T]) children(); }
module platine() {   // sous le fond : tient le tube de descente et le moteur du plateau
    translate([0,0,res_z - 4]) difference() {
        hull() { cylinder(d = 72, h = 4); translate([res_c[0], res_c[1], 0]) cylinder(d = 46, h = 4); }
        translate([0,0,-1]) cylinder(d = 50.4, h = 6);
        translate([res_c[0], res_c[1], -1]) cylinder(d = 12, h = 6);   // axe du servo treuil
    }
}
module moteur_plateau6() { servo_treuil([res_c[0], res_c[1], res_z - 14]); }
module ir6() { for (s=[-1,1]) translate([s*(col_od/2 + 5), 0, 322]) cube([10, 16, 14], center = true); }
box6 = [[-100, -118, 12], [200, 240, 50]];   // boîtier sous la tête : batterie + électronique
module boitier6() { translate(box6[0]) difference() { cube(box6[1]); translate([22, 18, 40]) cylinder(d = 16, h = 20);   // passe-fil
 for (i=[0:6]) translate([110, 20 + i*14, 40]) cube([60, 6, 20]); translate([3,3,-1]) cube(box6[1] - [6,6,4]); translate([box6[1][0]-4, 15, 1]) cube([6, 145, 34]); } }   // trappe batterie côté +X
module electronique6() { translate([-90, 20, 14]) cube([52, 28, 12]); translate([-90, 60, 14]) cube([25, 20, 6]); translate([-60, -112, 14]) cube([30, 12, 20]); }
bat6_p = [-10, -100, 15];
module batterie6() { translate(bat6_p) cube([80, 139, 26.5]); }
module berceau6() { translate(bat6_p + [-3, -3, -3]) difference() { cube([86, 145, 15]); translate([3,3,3]) cube([80, 139, 20]); translate([83, 3, 3]) cube([10, 139, 20]); } }

// ---------------- plateau du réservoir (tourne autour de res_c) ----------------
module plateau6() {   // centré, z = 0 sur le fond
    difference() {
        union() { cylinder(r = res_r - 6, h = 8); cylinder(r = 16, h = 22); }
        translate([0,0,-1]) cylinder(d = 6.2, h = 30);
        for (i=[0:3]) rotate(i*90) translate([rpocket, 0, -1]) cylinder(d = 43, h = 10);
    }
    for (i=[0:3]) rotate(i*90 + 45) translate([62, 0, 8]) scale([1.8, 0.5, 0.6]) sphere(d = 16);
}

module niveau6() { translate([res_c[0] + res_r, res_c[1] - 10, res_z + 30]) cube([10, 20, 12]); }
module arret6() { translate([-70, 100, 62]) { cylinder(d = 40, h = 4); translate([0,0,4]) cylinder(d = 30, h = 18); } }
