// =====================================================================
//  ATTENTION (26/12) : la roue à 4 bras à bras droits et le pied de cette version ne montent PAS les balles (elles se coincent à l'entrée du pied,
//  outils/ctrl_montee.py). Ne pas les imprimer. La roue à crochets de la v0.9 (roue9 + pied9(crochet = true)) n'est pas validée ici.
//  Assemblage v0.10 « Tête Micro-3R + Micro-Cardan 12 V » sur socle v0.9
//  Socle v0.9 d'avant le 26/12 (pied9 sans crochet, caisse, dessus9, seau9, goulotte9,
//  plateau, roue8, equerre9, tiroir9, batterie7).
//  Seuls la tête (3× 2207 1500 KV, roues Ø38, mini ESC 20×20) et le cardan
//  (coude10, etrier10 symétrique 82 mm, 2× STS3215 12 V, parallélogramme 1:1)
//  sont nouveaux.
// =====================================================================
include <../tete/systeme_v9.scad>
include <../tete/systeme_v10.scad>

which = "x"; ai = 0; a = angles10[ai];

// ---------- Socle v0.9 inchangé (de main) ----------
if (which=="chute")     goulotte9();
if (which=="feedprox")  capteur_goulotte9();
if (which=="ir")        ir5();
if (which=="plate")     translate([0, bowl_y, plat9_z]) plateau();
if (which=="base")      caisse();
if (which=="bowl")      seau9();
if (which=="feedmotor") moteur_alim9();
if (which=="battery")   batterie7();
if (which=="cradle")    tiroir9();
if (which=="tclamp")    pinces7();
if (which=="level")     niveau7();
if (which=="crank")     roue8(0);
if (which=="liftmotor") translate([24, wh_c[0], wh_c[1]]) rotate([0, 90, 0]) cylinder(d = 25, h = 50);
if (which=="top")       dessus9();
if (which=="foot")      pied9();
if (which=="bracket")   translate([20, 22, 0]) equerre9();

// ---------- Tête Micro-3R v0.10 ----------
if (which=="frame")     en_tete10() frame10();
if (which=="front")     en_tete10() front_plate10();
if (which=="sleeve")    en_tete10() manchon_v10();
if (which=="hub")       en_tete10() wheel_frame10(a) translate([adj10, 0, 0]) hub10();
if (which=="tyre")      en_tete10() wheel_frame10(a) translate([adj10, 0, 0]) tyre10();
if (which=="clamp")     en_tete10() wheel_frame10(a) translate([adj10, 0, 0]) clamp10();
if (which=="mplate")    en_tete10() wheel_frame10(a) translate([adj10, 0, 0]) motor_plate10();
if (which=="motor")     en_tete10() wheel_frame10(a) translate([adj10, 0, 0]) motor_2207();
if (which=="shim")      en_tete10() wheel_frame10(a) shim10_montee();
if (which=="ringn")     en_tete10() bague_neutre10();
if (which=="prox")      en_tete10() capteur_manchon10();
if (which=="proxtir")   en_tete10() tcrt_tir10();
if (which=="suptir")    en_tete10() support_tir10();
if (which=="escsup")    en_tete10() support_esc10();
if (which=="esc")       en_tete10() esc10();
if (which=="escnut")    en_tete10() ecrous10_esc();

// ---------- Cardan symétrique v0.10 ----------
if (which=="elbow")     coude10();
if (which=="panmotor")  servo_pan10();
if (which=="pannut")    ecrou10_pan();
if (which=="ptfe")      ptfe10();
if (which=="fork")      etrier10();
if (which=="tiltclamp") bride_tilt10();
if (which=="servo")     servo_tilt10();
if (which=="horn")      palonnier_servo10();
if (which=="horndisc")  disque_tilt10();
if (which=="hornvis")   vis10_manivelle();
if (which=="link")      biellette_tilt10();
if (which=="axle")      axes_pivots10();

// ---------- Vis factices v0.10 ----------
if (which=="headvis")   vis10_tete();
if (which=="escvis")    vis10_esc();
if (which=="forkvis")   vis10_etrier();
if (which=="linkvis")   vis10_biellette();
if (which=="axlevis")   vis10_pivots();
if (which=="basevis")   vis10_socle();

// Échos « VIS; » de toutes les vis v0.10 (espaces volontaires : ignoré par export.py)
if (which == "visall") { vis10_tete(); vis10_esc(); vis10_etrier(); vis10_manivelle(); vis10_biellette(); vis10_pivots(); vis10_socle(); }
