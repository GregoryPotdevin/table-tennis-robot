include <../tete/systeme_v9.scad>
which = "x";
module bed() { children(); }
if (which=="pied_colonne")      pied9();
if (which=="coude_support")     translate([0,0,-skirt_z]) coude9b();
if (which=="etrier")            translate([0,0,-yb]) etrier9();
if (which=="levier")            rotate([0,-90,0]) translate([-47.5,-out_y,-out_z]) levier9();
if (which=="roue_4bras")        rotate([0,-90,0]) translate([3,-wh_c[0],-wh_c[1]]) roue9_imp();
if (which=="capot_roue")        rotate([180,0,0]) translate([0,0,-(ch + top_t + 24)]) carter8();
if (which=="boitier_esc")       translate([0,0,eb_y1]) rotate([-90,0,0]) boitier9_esc();   // debout sur sa face avant (y 75) : sans support
if (which=="couvercle_esc")     rotate([180,0,0]) translate([0,0,-(eb_ztop + 2)]) couvercle9_esc();
if (which=="capot_servo_pan")   rotate([180,0,0]) translate([0,-pan_y,-(bear_z + 28.5)]) capot9_pan();
if (which=="goulotte")          goulotte9();
if (which=="equerre_moteur")    equerre9();
if (which=="tiroir_batterie")   tiroir7();
