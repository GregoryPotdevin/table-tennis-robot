include <../tete/systeme_v9.scad>
which = "x";
module bed() { children(); }
if (which=="pied_colonne")      pied9(crochet = true);
if (which=="coude_support")     translate([0,0,-skirt_z]) coude9b();
if (which=="etrier")            translate([0,0,-yb]) etrier9();
if (which=="etrier_bras_droit") etrier9_bras_imp();   // 10/12 : couché sur sa face intérieure, sans supports
if (which=="roue_4bras")        rotate([0,-90,0]) translate([3,-wh_c[0],-wh_c[1]]) roue9_imp();
if (which=="support_esc")       translate([0,0,head_y + esc_yp]) rotate([-90,0,0]) support9_esc();   // à plat sur sa face avant (côté plaque) ; supports sous les 2 pattes
if (which=="goulotte")          translate([0,0,99.5]) rotate([180,0,0]) goulotte9(bouche = true);   // 10/12 : retournée, face arasée (sous le seau, z 99,5) sur le plateau
if (which=="equerre_moteur")    equerre9();
if (which=="tiroir_batterie")   tiroir9();   // façade 3 mm + rebord (9/12)
