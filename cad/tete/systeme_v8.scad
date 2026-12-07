// =====================================================================
//  v0.8 = v0.7 (ta caisse, ton seau) + 2 simplifications :
//   - inclinaison : le servo EST le pivot droit (palonnier vissé sur l'oreille du manchon), plus de pivot de ce côté
//   - orientation : un 2e servo + engrenages droits (pignon 44 dents sur le servo, couronne 80 dents sur la bague)
//     -> plus de NEMA17, de TMC2209, de courroie ni de capteur Hall (le servo connaît sa position)
// =====================================================================
include <systeme_v7.scad>
srv_x0 = 41.5;                       // face du servo côté palonnier
module servo_incl8() {
    translate([0, out_y, out_z]) {
        translate([37.5, 0, 0]) rotate([0,90,0]) cylinder(d = 24, h = 3.5);          // palonnier alu Ø24, vissé sur l'oreille
        translate([srv_x0 - 0.5, 0, 0]) rotate([0,90,0]) cylinder(d = 6, h = 1.5);
        translate([srv_x0, -10, -10]) cube([38, 20, 40]);                            // corps DS3218 (axe à 10 mm d'un bout)
        translate([srv_x0 + 25, -10, -17]) cube([2.5, 20, 54]);                      // pattes de fixation
    }
}
module fourche8() {
    translate([0,0,bear_z+14]) difference() { hull() { cylinder(d=96, h=8); for (s=[-1,1]) translate([s*fork_x, 0, 0]) cylinder(d=24, h=8); } translate([0,0,-1]) cylinder(d=60, h=10); translate([55,20,-1]) cylinder(d=14, h=10); }
    hull() {   // bras gauche : pivot Ø8 comme avant
        translate([-(fork_x+3), 0, bear_z+18]) cube([6, 22, 8], center=true);
        translate([-(fork_x+3), out_y, out_z]) rotate([0,90,0]) cylinder(d=26, h=6, center=true);
    }
    hull() {   // bras droit : monte jusqu'aux pattes du servo
        translate([fork_x+3, 0, bear_z+18]) cube([6, 22, 8], center=true);
        translate([srv_x0 + 27.5, out_y - 10, out_z - 22]) cube([6, 20, 8]);
    }
    translate([srv_x0 + 27.5, out_y - 10, out_z - 22]) cube([6, 20, 62]);            // plaque où se vissent les pattes du servo
}
module axe8() { s = -1; translate([s*(pin_in + (fork_x+8-pin_in)/2), out_y, out_z]) rotate([0,90,0]) cylinder(d=8, h=fork_x+8-pin_in, center=true); }
module gear(n, m, h) { r = n*m/2; cylinder(r = r - 1.25*m, h = h); for (i = [0:n-1]) rotate(i*360/n) translate([r - 1.25*m, -m*0.75, 0]) cube([2.25*m, m*1.5, h]); }
module couronne8() {   // couronne 80 dents (module 1) sur la bague tournante + roulement 61810
    translate([0,0,bear_z]) difference() { gear(80, 1, 10); translate([0,0,-1]) cylinder(d=65.2, h=12); }
    translate([0,0,bear_z]) difference() { cylinder(d=68, h=7); translate([0,0,-1]) cylinder(d=50.2, h=9); }
}
module pignon8() { translate([-62, 0, bear_z + 1]) difference() { gear(44, 1, 8); translate([0,0,-1]) cylinder(d=6, h=10); } }
module servo_orient8() { translate([-62, 0, 0]) {
    translate([-30, -10, bear_z - 46]) cube([40, 20, 38]);                           // corps (axe à 10 mm du bout côté colonne)
    translate([-37, -10, bear_z - 16]) cube([54, 20, 2.5]);                          // pattes vissées sous le support
    translate([0,0,bear_z - 8]) cylinder(d = 6, h = 10);
} }
// support v0.8 : la plaque s'allonge jusqu'au servo, 2 piliers descendent jusqu'à ses pattes (2 vis M3 chacun)
module support8() {
    translate([0,0,bear_z-6]) difference() {
        hull() { cylinder(d = 60, h = 4); translate([-103, -13, 0]) cube([10, 26, 4]); translate([-52, -13, 0]) cube([10, 26, 4]); }
        translate([0,0,-1]) cylinder(d = col_od + 0.4, h = 6);
        translate([-62,0,-1]) cylinder(d = 12, h = 6);                       // passage de l'axe du servo
    }
    translate([0,0,bear_z-26]) difference() { cylinder(d = 60, h = 20); translate([0,0,-1]) cylinder(d = col_od + 0.4, h = 22); }
    for (x0 = [-100, -52]) translate([x0, -12, bear_z - 13.5]) difference() {   // piliers jusqu'aux pattes du servo
        cube([7, 24, 7.5]);
        for (y = [5, 19]) hull() for (dx = [-1.5, 1.5]) translate([3.5 + dx, y, -1]) cylinder(d = 3.2, h = 9, $fn = 16);   // trous oblongs : réglage de l'engrènement
    }
}
// ---------- v0.8 : roue à 4 bras à la place du piston ----------
// La balle arrive par la goulotte sur le fond de la chambre (centre z 77). Une roue à 4 bras (axe X, centre y 32 z 77,
// rayon 40) passe par une fente du pied : chaque bras prend la balle par-dessous et la monte de 40 mm en poussant la pile.
// Le bras suivant est déjà sous la balle quand le précédent ressort : la pile ne retombe jamais -> plus de cliquets.
wh_c = [32, 77]; wh_r = 40;
floor8 = 57;
module pied8() {
    difference() {
        translate([0,0,foot_bot]) cylinder(d = 58, h = foot_top - foot_bot);
        translate([0,0,floor8]) cylinder(d = col_id, h = foot_top);                       // chambre + pile
        translate([0,0,foot_top - 20]) cylinder(d = col_od + 0.4, h = 21);                // emboîture PVC
        translate([0,-20,cham_z]) rotate([90,0,0]) cylinder(d = 43, h = 30, center = true);   // entrée de la goulotte
        translate([-4.5, -4, 30]) cube([9, 40, 100]);                                        // fente des bras (côté +Y et fond)
        translate([-10, wh_c[0], wh_c[1]]) rotate([0,90,0]) cylinder(d = 16, h = 60);     // passage du moyeu
    }
}
module roue8(a = 0) { translate([0, wh_c[0], wh_c[1]]) rotate([a,0,0]) {
    rotate([0,90,0]) cylinder(d = 14, h = 6, center = true);
    translate([0,0,0]) rotate([0,90,0]) cylinder(d = 9, h = 24);                          // moyeu jusqu'au moteur
    for (k = [0:3]) rotate([k*90,0,0]) hull() {
        rotate([0,90,0]) cylinder(d = 10, h = 6, center = true);
        translate([0, -(wh_r - 4), 0]) rotate([0,90,0]) cylinder(d = 8, h = 6, center = true);   // bras, bout arrondi
    }
} }
module moteur8() {
    translate([24, wh_c[0], wh_c[1]]) rotate([0,90,0]) cylinder(d = 25, h = 50);           // JGA25 ≈ 30 tr/min (2 balles/s)
    translate([20, 22, 0]) difference() { cube([4, 30, wh_c[1] + 12]); translate([-1, wh_c[0] - 22, wh_c[1]]) rotate([0,90,0]) cylinder(d = 11, h = 6); }   // équerre vissée au fond
}
module carter8() { difference() {                                                       // capot sur la fente de la planche : la roue dépasse de 17 mm
    union() { translate([-8, 28.5, ch + top_t]) cube([16, 43.5, 24]);
        for (s = [-1, 1]) translate([s * 13.5, 50, ch + top_t]) hull() { cylinder(d = 11, h = 3); translate([-s * 6, -5.5, 0]) cube([1, 11, 3]); } }   // oreilles vissées sur la planche
    for (s = [-1, 1]) translate([s * 13.5, 50, ch + top_t - 1]) cylinder(d = 3.5, h = 6, $fn = 16);
    translate([-5, 27, ch + top_t - 1]) cube([10, 42, 22]);
} }
module dessus8() { difference() { dessus7(); translate([-5.5, 26, ch - 1]) cube([11, 44, top_t + 2]); } }
