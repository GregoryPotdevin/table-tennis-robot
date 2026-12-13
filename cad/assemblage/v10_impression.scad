// Pièces imprimables v0.10 (tête + cardan) orientées à plat sur le plateau (z min = 0)
include <../tete/systeme_v9.scad>
include <../tete/systeme_v10.scad>

which = "x";

if (which=="cadre_v10")               translate([0, 0, inner_y10 + plate_t10]) rotate([90, 0, 0])  frame10();
if (which=="plaque_avant_v10")        translate([0, 0, inner_y10 + front_t10]) rotate([-90, 0, 0]) front_plate10();
if (which=="manchon_v10")             translate([0, 0, y_man10]) rotate([-90, 0, 0])               manchon_v10();
if (which=="support_esc_v10")         translate([0, 0, y_man10]) rotate([-90, 0, 0])               support_esc10();
if (which=="support_capteur_tir_v10") support_tir10_imp();
if (which=="coude_support_v10")       translate([0, 0, -skirt_z10])                                coude10();
if (which=="etrier_v10")              translate([0, 0, -yb10])                                     etrier10();
if (which=="bride_tilt_v10")          translate([0, 0, -bt10_z0])                                  bride_tilt10();
if (which=="palonnier_tilt_v10")      translate([0, 0, horn10_x1]) rotate([0, 90, 0])              palonnier_servo10();
if (which=="biellette_tilt_v10")      translate([0, 0, link10_x1]) rotate([0, 90, 0])              biellette_tilt10();
if (which=="moyeu_v10")               translate([0, 0, -tz0_10])                                   hub10();
if (which=="bande_tpu_v10")           translate([0, 0, -tz0_10])                                   tyre10();
if (which=="bague_serrage_v10")       translate([0, 0, -(tz0_10 - clamp_t10)])                     clamp10();
if (which=="plaque_moteur_v10")       translate([0, 0, -(bracket_z010 + bracket_t10)])             motor_plate10();
if (which=="bague_neutre_v10")        translate([0, 0, inner_y10 + plate_t10 + 3.0]) rotate([90, 0, 0]) bague_neutre10();
if (which=="cales_v10")               cales_v10();
