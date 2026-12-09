// =====================================================================
//  VARIANTE d'étude « filet » (v0.9f) : un filet derrière la table renvoie les balles dans une gouttière,
//  qui les ramène par gravité dans le pied. Plus de seau, plateau, cales ni servo treuil.
//  Gouttière en U (tube PVC Ø50 fendu, ou gouttière du commerce) le long du bout de la table, à y = -300,
//  pente 4 % vers le centre ; au centre elle se déverse dans une goulotte prolongée qui passe dans
//  la fente de la planche du dessus jusqu'à l'entrée du pied (inchangée).
//  Jonction des 2 gouttières : boîte ronde avec une étoile à 3 branches (TPU) sur le servo 360° (G1, l'ex-servo treuil) :
//  elle évite que 2 balles se coincent à l'entrée et n'envoie qu'une balle à la fois dans la goulotte.
//  Caisse raccourcie (33 -> 26 cm) : batterie à plat sous la goulotte, électronique le long de la paroi gauche.
// =====================================================================
include <../tete/systeme_v9.scad>
which="x"; ai=0; a=angles[ai];
if (which=="chute") goulotte9f();
if (which=="gutter") gouttiere9f();
if (which=="junction") jonction9f();
if (which=="star") etoile9f();
if (which=="feedmotor") servo_treuil([0, g_y, 96]);
if (which=="gclamp") supports9f();
if (which=="ir") ir5();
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
if (which=="base") caisse9f();
if (which=="elec") translate([-115, cy0 + 3, 3]) cube([64, 145, 25]);   // plaque électronique (ESP32, drivers, Wago), déplacée
if (which=="battery") batterie9f();
if (which=="cradle") tiroir9f();
if (which=="tclamp") pinces7();
// v0.9 : pas d'arrêt d'urgence (l'interrupteur coupe tout)

if (which=="crank") roue8(0);
if (which=="liftmotor") translate([24, wh_c[0], wh_c[1]]) rotate([0,90,0]) cylinder(d = 25, h = 50);
if (which=="top") dessus9f();
if (which=="fork") etrier9();
if (which=="panmotor") servo_pan9();
if (which=="servo") servo_tilt9();
if (which=="horn") palonnier9();
if (which=="escsup") support9_esc();     // ESC plaqué contre l'arrière de la tête (bascule avec elle)
if (which=="escvis") vis9_esc();
if (which=="ptfe") ptfe9();
if (which=="nfc") en_tete() lecteur_nfc();
if (which=="nfcclip") en_tete() clips_nfc();
if (which=="axle") axe9();
if (which=="esc") esc9();
if (which=="link") biellette9();
if (which=="lever") levier9();

if (which=="foot") pied9();
if (which=="elbow") coude9b();
if (which=="bracket") translate([20, 22, 0]) equerre9();

// ---------------- variante filet ----------------
cy0 = -140;                          // caisse raccourcie : intérieur 233 au lieu de 305 (arrière = bord de la table, y -152)
g_y = cy0 - cw - 62; g_z0 = 128; g_pente = 0.04; g_x0 = 54; g_x1 = 762;   // axe de la gouttière (z à l'entrée de la jonction)
j_r = 50; j_f = 103;                 // poche de la jonction : rayon intérieur, dessus du fond
CHF = [[0, g_y + 40, 124], [0, -140, 117], [0, -48, 58], [0, -16, 48]];      // goulotte : de la jonction à l'entrée du pied (fin identique à la v0.9 : chambre à z 45 depuis le 9/12)
function gz(x) = g_z0 + g_pente * (abs(x) - g_x0);
module goulotte9f() { difference() { tube3(CHF, 50, 44);
    translate([0, 0, col_bot - 1]) cylinder(d = col_id, h = 100);
    translate([0, 0, -1]) cylinder(d = 58.6, h = 160);
    translate([0, g_y, j_f]) cylinder(r = j_r + 0.5, h = 60);
    translate([0, g_y, j_f - 4.5]) cylinder(r = j_r + 3.5, h = 5);                           // pas dans le fond de la jonction                              // le départ s'emboîte dans la paroi de la jonction
} }
module jonction9f() { translate([0, g_y, 0]) difference() {
    union() { translate([0, 0, j_f - 4]) cylinder(r = j_r + 3, h = 36);
        for (y = [-37, 11]) translate([-6, y, 88.5]) cube([12, 6, j_f - 4 - 88.5]);         // pattes du servo (vis M3 par-dessous)
        for (s = [-1, 1]) { translate([s*40 - 10, 0, j_f - 4]) cube([20, cy0 - cw - g_y, 4]);   // 2 languettes vissées sur l'arrière de la caisse
            translate([s*40 - 10, cy0 - cw - g_y - 6, 40]) cube([20, 6, j_f - 40]); } }
    translate([0, 0, j_f]) cylinder(r = j_r, h = 40);                                       // poche
    translate([0, 0, j_f - 5]) cylinder(d = 12, h = 6);                                     // axe du servo
    translate([-70, 0, g_z0]) rotate([0, 90, 0]) cylinder(d = 46, h = 140);                // arrivée des gouttières
    translate([0, 20, 123]) rotate([-90, 0, 0]) cylinder(d = 53, h = 50);                  // sortie : la goulotte s'emboîte
    for (y = [-37, 11]) translate([0, y + 3, 80]) cylinder(d = 2.6, h = 12, $fn = 16);
} }
module etoile9f() { translate([0, g_y, j_f + 1]) difference() {                         // TPU : la branche plie au lieu de pincer une balle
    union() { cylinder(d = 14, h = 14); for (a = [30, 150, 270]) rotate(a) translate([5, -4, 0]) cube([j_r - 3 - 5, 8, 12]); }
    translate([0, 0, -1]) cylinder(d = 10.4, h = 9);                                        // emboîtée sur le palonnier rond du servo
    translate([0, 0, -1]) cylinder(d = 3.2, h = 20, $fn = 16);
} }
module gouttiere9f() { for (s = [-1, 1]) mirror([s < 0 ? 1 : 0, 0, 0])
    translate([g_x0, g_y, g_z0]) rotate([0, -atan(g_pente), 0]) difference() {
        L = (g_x1 - g_x0) / cos(atan(g_pente));
        union() { rotate([0,90,0]) cylinder(d = 50, h = L); translate([L - 2, 0, 0]) rotate([0,90,0]) cylinder(d = 50, h = 2); }
        translate([-1, 0, 0]) rotate([0,90,0]) cylinder(d = 46, h = L - 1);
        translate([-1, -30, 0]) cube([L + 2, 60, 30]);
    } }
module supports9f() { for (x = [-450, 450]) { zb = gz(x) - 26;
    translate([0, 0, -cb]) pince_table(cy0 - cw, x);
    translate([x - 15, cy0 - cw - 6, -52]) cube([30, 6, zb + 52]);
    translate([x - 15, g_y - 28, zb - 6]) cube([30, cy0 - cw - g_y + 28, 6]);
    translate([x - 15, g_y - 28, zb - 6]) cube([30, 4, 20]); } }
module dessus9f() { translate([0, 0, ch]) difference() {
    translate([-cx - cw, cy0 - cw, 0]) cube([2*(cx + cw), cy1 - cy0 + 2*cw, top_t]);
    translate([0, 0, -1]) cylinder(d = 62, h = top_t + 2);
    hull() { translate([0, -30, -1]) cylinder(d = 54, h = top_t + 2); translate([0, cy0 - cw - 30, -1]) cylinder(d = 54, h = top_t + 2); }
    translate([-45, 40, -1]) cylinder(d = 16, h = top_t + 2);
} }                                                       // (9/12 : plus de fente pour la roue, elle passe sous la planche)
// caisse : comme la v0.7 mais plus courte ; tiroir batterie (à plat, 139 selon x) par la paroi +X
bat9_p = [cx - 3 - 139, cy0 + 7, 3];
module caisse9f() { difference() {
    translate([-cx-cw, cy0-cw, -cb]) cube([2*(cx+cw), cy1-cy0+2*cw, ch+cb]);
    translate([-cx, cy0, 0]) cube([2*cx, cy1-cy0, ch+1]);
    translate([cx-1, bat9_p[1] - 4, -0.5]) cube([cw+2, 88, 35]);
    translate([-27, cy0-cw-1, ch-15]) cube([54, cw+2, 16]);                               // encoche : passage de la goulotte
} }
module batterie9f() { translate(bat9_p) cube([139, 80, 26.5]); }
module tiroir9f() { translate(bat9_p + [-3, -3, -3]) difference() {
    union() { cube([139 + 6, 86, 16]); translate([139 + 3, 0, 0]) cube([3 + cw, 86, 34]); translate([139 + 3 + cw, 30, 12]) cube([8, 26, 12]); }
    translate([3, 3, 3]) cube([139, 80, 30]);
    translate([-1, 12, 6]) cube([10, 62, 20]);                                              // fenêtre : câble USB-C
} }
