include <../tete/systeme_v9.scad>
which = "x";
module bed() { children(); }
if (which=="pied_colonne")      pied9();
if (which=="coude_support")     translate([0,0,-skirt_z]) coude9b();
if (which=="etrier")            translate([0,0,-yb]) etrier9();
if (which=="levier")            rotate([0,-90,0]) translate([-47.5,-out_y,-out_z]) levier9();
if (which=="roue_4bras")        rotate([0,-90,0]) translate([3,-wh_c[0],-wh_c[1]]) roue9_imp();
if (which=="capot_roue")        rotate([180,0,0]) translate([0,0,-(ch + top_t + 24)]) carter8();
if (which=="support_esc")       translate([0,0,head_y + esc_yp]) rotate([-90,0,0]) support9_esc();   // à plat sur sa face avant (côté plaque) ; supports sous les 2 pattes
if (which=="capot_servo_pan")   rotate([180,0,0]) translate([0,-pan_y,-(bear_z + 28.5)]) capot9_pan();
if (which=="goulotte")          goulotte9();
if (which=="equerre_moteur")    equerre9();
if (which=="tiroir_batterie")   tiroir7();
