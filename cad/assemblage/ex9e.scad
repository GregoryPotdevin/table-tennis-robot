// =====================================================================
//  VARIANTE d'étude « servo d'inclinaison en direct » (v0.9d) : à comparer à la v0.9 (biellette).
//  Le servo est coaxial au pivot droit (y = 62, z = 232) ; plus de palonnier, biellette ni levier.
//  Un accouplement imprimé serré sur le pivot Ø8 reçoit le palonnier rond alu du servo (4 vis M3).
//  Pour que le pivot ne rentre pas dans le servo, celui-ci est repoussé de 32 mm vers l'extérieur.
// =====================================================================
include <../tete/systeme_v9.scad>
dX = 32;  dY = out_y - pan_y;      // déplacement du servo par rapport à la v0.9 : +9 en x, +22 en y
module etrier9_plein() {
    difference() { translate([-48, pan_y - 8, yb]) cube([96, 16, 6]);
        translate([0, pan_y, yb - 1]) cylinder(d = 7, h = 8);
        for (a = [0:90:270]) translate([0, pan_y, yb - 1]) rotate(a) translate([8, 0, 0]) cylinder(d = 3.2, h = 8, $fn = 16); }
    for (s = [-1, 1]) {
        hull() { translate([s*43 - 4, pan_y - 2, yb]) cube([8, 10, 6]); translate([s*43 - 4, out_y - 8, out_z - 12]) cube([8, 8, 4]); }
        translate([s*43, out_y, out_z]) rotate([0,90,0]) cylinder(d = 18, h = 8, center = true);
    }
    difference() {                                                   // berceau du servo, déplacé sur l'axe du pivot
        union() {
            translate([72 + dX, 26 + dY, out_z - 20]) cube([3, 28, 60]);
            hull() { translate([39, pan_y + 1, yb]) cube([8, 7, 6]); translate([72 + dX, 26 + dY, out_z - 20]) cube([3, 28, 4]); }
        }
        translate([71 + dX, 29.6 + dY, out_z - 10.4]) cube([5, 20.8, 40.8]);
        for (y = [35, 45], z = [out_z - 15, out_z + 35]) translate([71 + dX, y + dY, z]) rotate([0,90,0]) cylinder(d = 2.6, h = 5, $fn = 16);
    }
    translate([47, -8, yb]) cube([42, 42, 4]);
}
module servo_tilt9() { translate([dX, dY, 0]) {
    translate([50, 30, out_z - 10]) cube([38, 20, 40]);
    translate([75, 30, out_z - 17]) cube([2.5, 20, 54]);
    translate([48.5, 40, out_z]) rotate([0,90,0]) cylinder(d = 6, h = 2);                    // cannelures
    translate([46.5, 40, out_z]) rotate([0,90,0]) cylinder(d = 24, h = 2);                   // palonnier rond alu
} }
module biellette9() { }
// pivot droit allongé jusqu'au servo repoussé ; l'accouplement suit
module axe9() { translate([-40, out_y, out_z]) rotate([0,90,0]) cylinder(d = 8, h = 18, center = true);
    translate([31, out_y, out_z]) rotate([0,90,0]) cylinder(d = 8, h = 22 + dX - 9); }
module levier9() { translate([dX - 9, 0, 0]) levier9d(); }
module levier9d() { difference() {                                                           // accouplement, tourne avec la tête
    union() { translate([47.5, out_y, out_z]) rotate([0,90,0]) cylinder(d = 16, h = 6);
              translate([53.5, out_y, out_z]) rotate([0,90,0]) cylinder(d = 26, h = 2); }
    translate([47, out_y, out_z]) rotate([0,90,0]) cylinder(d = 8.2, h = 6.6, $fn = 32);    // pivot Ø8 (fond plein côté servo)
    translate([47, out_y - 0.5, out_z]) cube([7, 1, 10]);                                    // fente de serrage
    translate([50.5, out_y - 9, out_z + 5.5]) rotate([-90,0,0]) cylinder(d = 2.6, h = 18, $fn = 16);   // vis de serrage M3
    for (a = [45:90:315]) translate([53, out_y + 8*cos(a), out_z + 8*sin(a)]) rotate([0,90,0]) cylinder(d = 3.2, h = 3, $fn = 16); } }   // vis du palonnier
which="x"; ai=0; a=angles[ai];
if (which=="chute") goulotte9();
if (which=="ir") ir5();
if (which=="plate") translate([0,bowl_y,floor_z]) plateau();
if (which=="frame") en_tete() frame();
if (which=="front") en_tete() front_plate();
if (which=="sleeve") en_tete() manchon_v4();
if (which=="hub") en_tete() wheel_frame(a) translate([adj,0,0]) hub();
if (which=="tyre") en_tete() wheel_frame(a) translate([adj,0,0]) tyre();
if (which=="clamp") en_tete() wheel_frame(a) translate([adj,0,0]) clamp();
if (which=="mplate") en_tete() wheel_frame(a) translate([adj,0,0]) motor_plate();
if (which=="motor") en_tete() wheel_frame(a) translate([adj,0,0]) { translate([0,0,bell_top]) cylinder(d=motor_d,h=motor_len); translate([0,0,web_back]) cylinder(d=10,h=adapter_h); }
if (which=="gate") en_tete() embout_vitesse();
if (which=="ringn") en_tete() bague_neutre();
if (which=="prox") en_tete() capteur_sortie();
if (which=="base") caisse();
if (which=="riser") cales7();
if (which=="bowl") seau();
if (which=="feedmotor") moteur_alim7();
if (which=="battery") batterie7();
if (which=="cradle") tiroir7();
if (which=="tclamp") pinces7();
if (which=="level") niveau7();
if (which=="estop") arret7();

if (which=="crank") roue8(0);
if (which=="liftmotor") translate([24, wh_c[0], wh_c[1]]) rotate([0,90,0]) cylinder(d = 25, h = 50);
if (which=="top") dessus8();
if (which=="cover") carter8();
if (which=="fork") etrier9();
if (which=="panmotor") servo_pan9();
if (which=="servo") servo_tilt9();
if (which=="axle") axe9();
if (which=="esc") esc9();
if (which=="escsup") support9_esc();     // ESC plaqué contre l'arrière de la tête (bascule avec elle)
if (which=="escvis") vis9_esc();
if (which=="link") biellette9();
if (which=="lever") levier9();

if (which=="foot") pied9();
if (which=="elbow") coude9b();
if (which=="bracket") translate([20, 22, 0]) equerre9();
