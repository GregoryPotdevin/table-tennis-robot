// =====================================================================
//  VARIANTE d'étude « gouttière » (v0.9g) : le robot est posé sur la gouttière du filet, DERRIÈRE la table.
//  Plus de caisse, de planche ni de tiroir : rien sur le plateau, sauf 4 crochets de 25 mm au bord.
//  - Tête, étrier, servos, coude, pied-colonne, roue à 4 bras : ceux de la v0.9, inclus tels quels
//    (même repère : axe de la tête à z = 232, soit 24 cm au-dessus de la table).
//  - Le pied est vissé sur une semelle (contreplaqué 10 mm) au niveau du plateau, derrière le bord de la table (y = 76) ;
//    2 pinces de table à crochet + console la tiennent en porte-à-faux.
//  - La jonction des gouttières (agitateur 3 branches sur servo 360°) est juste derrière le pied,
//    une goulotte courte (8 cm) l'amène dans la chambre (fin identique à la v0.9).
//  - Batterie + électronique dans un coffret vissé SOUS la semelle (sous le niveau de la table).
//  Repère : celui de la v0.9 (z = 0 = dessus de la semelle, table à z = -10, la balle part vers +Y).
// =====================================================================
include <../tete/systeme_v9.scad>
which="x"; ai=0; a=angles[ai];
// ---- tête : strictement la v0.9 ----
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
if (which=="fork") etrier9();
if (which=="panmotor") servo_pan9();
if (which=="servo") servo_tilt9();
if (which=="horn") palonnier9();
if (which=="covesc") capot9_esc();
if (which=="covpan") capot9_pan();
if (which=="axle") axe9();
if (which=="esc") esc9();
if (which=="link") biellette9();
if (which=="lever") levier9();
// ---- pied : strictement la v0.9 ----
if (which=="foot") pied9();
if (which=="elbow") coude9b();
if (which=="bracket") translate([20, 22, 0]) equerre9();
if (which=="crank") roue8(0);
if (which=="liftmotor") translate([24, wh_c[0], wh_c[1]]) rotate([0,90,0]) cylinder(d = 25, h = 50);
if (which=="ir") ir5();
// ---- variante gouttière ----
if (which=="base") semelle9g();
if (which=="tclamp") pinces9g();
if (which=="gclamp") supports9g();
if (which=="gutter") gouttiere9g();
if (which=="junction") jonction9g();
if (which=="star") etoile9g();
if (which=="feedmotor") servo_treuil([0, g_y, j_f - 7]);
if (which=="chute") goulotte9g();
if (which=="box") coffret9g();
if (which=="battery") translate(bat9g_p) cube([139, 80, 26.5]);
if (which=="elec") translate(elec9g_p) cube([145, 64, 25]);   // plaque électronique (ESP32-S3, drivers, Wago), à plat
// v0.9g : pas de caisse, de planche du dessus, de capot de roue ni de tiroir

// ---------------- cotes de la variante ----------------
y_e = 76;                            // bord de la table (le plateau est en y > 76, dessus à z = -10, épaisseur 20)
z_t = -10;                           // dessus de la table = dessous de la semelle
g_y = -120; g_z0 = 105; g_pente = 0.04; g_x0 = 54; g_x1 = 762;   // axe de la gouttière (z à l'entrée de la jonction)
j_r = 50; j_f = 80;                  // poche de la jonction : rayon intérieur, dessus du fond (balle au centre à z = 101)
s_y0 = g_y - 60; s_y1 = y_e - 6; s_x = 110;   // semelle : de y -190 à 70, x ±110
CHG = [[0, g_y + 40, j_f + 21], [0, g_y + 56, j_f + 19], [0, -55, 88], [0, -16, 80]];   // goulotte : jonction -> pied (dernier tronçon = v0.9)
bat9g_p = [-139/2, -117, -43];       // batterie à plat dans le coffret
elec9g_p = [-145/2, -31, -43];
function gz(x) = g_z0 + g_pente * (abs(x) - g_x0);

// semelle : contreplaqué 10 mm au niveau du plateau ; le pied (3 vis à bois), l'équerre du moteur et la jonction s'y vissent
module semelle9g() { difference() {
    translate([-s_x, s_y0, z_t]) cube([2*s_x, s_y1 - s_y0, -z_t]);
    translate([-45, -50, z_t - 1]) cylinder(d = 16, h = 12);                               // passe-fil vers le coffret
} }
// pince de table v0.5 + crochet sur le plateau (porte le poids) + console sous la semelle (avec son voile)
module pince9g(x) {
    translate([0, 0, z_t]) pince_table(y_e, x);
    translate([x - 15, y_e, z_t]) cube([30, 25, 6]);                                       // crochet : 25 mm sur le bord du plateau
}
module pinces9g() { for (x = [-95, 95]) { pince9g(x);
    translate([x - 15, s_y1 - 60, z_t - 6]) cube([30, 60, 6]);                             // console vissée sous la semelle (4 vis à bois)
    hull() { translate([x - 3, s_y1 - 50, z_t - 7]) cube([6, 50, 1]); translate([x - 3, s_y1 - 1, -46]) cube([6, 1, 30]); }   // voile
} }
// supports de la gouttière (x = ±45 cm) : pince à crochet, montant, bras jusque derrière la gouttière, jambe de force
module supports9g() { for (x = [-450, 450]) { zb = gz(x) - 26;
    pince9g(x);
    translate([x - 15, y_e - 6, z_t + 30]) cube([30, 6, zb - z_t - 30]);                   // montant (prolonge la plaque de la pince)
    translate([x - 15, g_y - 29, zb - 10]) cube([30, y_e - g_y + 29, 10]);                  // bras
    translate([x - 15, g_y - 29, zb - 10]) cube([30, 4, 24]);                               // butée arrière de la gouttière
    hull() { translate([x - 3, y_e - 7, -20]) cube([6, 1, 10]); translate([x - 3, -40, zb - 11]) cube([6, 10, 1]); }   // jambe de force
} }
module gouttiere9g() { for (s = [-1, 1]) mirror([s < 0 ? 1 : 0, 0, 0])
    translate([g_x0, g_y, g_z0]) rotate([0, -atan(g_pente), 0]) difference() {
        L = (g_x1 - g_x0) / cos(atan(g_pente));
        union() { rotate([0,90,0]) cylinder(d = 50, h = L); translate([L - 2, 0, 0]) rotate([0,90,0]) cylinder(d = 50, h = 2); }
        translate([-1, 0, 0]) rotate([0,90,0]) cylinder(d = 46, h = L - 1);
        translate([-1, -30, 0]) cube([L + 2, 60, 30]);
    } }
// jonction : poche ronde Ø100, 2 jambes vissées sur la semelle, servo 360° dessous
module jonction9g() { translate([0, g_y, 0]) difference() {
    union() { translate([0, 0, j_f - 4]) cylinder(r = j_r + 3, h = 36);
        for (y = [-37, 11]) translate([-6, y, j_f - 14.5]) cube([12, 6, 10.5]);         // pattes du servo (vis M3 par-dessous)
        for (s = [-1, 1]) { translate([s*40 - 10, -6, 0]) cube([20, 12, j_f - 4]);          // 2 jambes
            translate([s*40 - 10, -18, 0]) cube([20, 36, 5]); } }                              // pieds (2 vis à bois chacun)
    translate([0, 0, j_f]) cylinder(r = j_r, h = 40);                                       // poche
    translate([0, 0, j_f - 5]) cylinder(d = 12, h = 6);                                     // axe du servo
    translate([-70, 0, g_z0]) rotate([0, 90, 0]) cylinder(d = 46, h = 140);                // arrivée des gouttières
    translate([0, 20, j_f + 20]) rotate([-90, 0, 0]) cylinder(d = 53, h = 50);                  // sortie : la goulotte s'emboîte
    for (y = [-37, 11]) translate([0, y + 3, j_f - 23]) cylinder(d = 2.6, h = 12, $fn = 16);
    for (s = [-1, 1], y = [-12, 12]) translate([s*40, y, -1]) cylinder(d = 4.5, h = 8, $fn = 20);
} }
module etoile9g() { translate([0, g_y, j_f + 1]) difference() {                         // TPU : la branche plie au lieu de pincer une balle
    union() { cylinder(d = 14, h = 14); for (a = [30, 150, 270]) rotate(a) translate([5, -4, 0]) cube([j_r - 3 - 5, 8, 12]); }
    translate([0, 0, -1]) cylinder(d = 10.4, h = 9);                                        // emboîtée sur le palonnier rond du servo
    translate([0, 0, -1]) cylinder(d = 3.2, h = 20, $fn = 16);
} }
// goulotte courte : sortie de la jonction -> entrée du pied (chute de 1 cm, puis le tronçon de la v0.9)
module goulotte9g() { difference() { tube3(CHG, 50, 44);
    translate([0, 0, col_bot - 1]) cylinder(d = col_id, h = 100);
    translate([0, 0, -1]) cylinder(d = 58.6, h = 160);
    translate([0, g_y, j_f]) cylinder(r = j_r + 0.5, h = 60);
    translate([0, g_y, j_f - 4.5]) cylinder(r = j_r + 3.5, h = 5);
    translate([0, g_y, j_f - 4.5]) cylinder(r = j_r + 3, h = 37);                          // bout à bout contre la jonction (collé)
} }
// coffret sous la semelle (PETG ou contreplaqué) : batterie à plat + plaque électronique ; la batterie sort par le côté -X
module coffret9g() { difference() {
    union() { translate([-78, -123, -46]) cube([156, 162, 36]);
        for (y = [-133, 39]) translate([-60, y, z_t - 6]) cube([120, 10, 6]); }           // brides vissées sous la semelle
    translate([-75, -120, -43]) cube([150, 156, 40]);
    translate([-79, -118, -43]) cube([5, 82, 29]);                                          // trappe de la batterie (côté -X)
    for (x = [-45, 45], y = [-128, 44]) translate([x, y, z_t - 7]) cylinder(d = 4.5, h = 8, $fn = 20);
} }
