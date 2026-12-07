// =====================================================================
//  VARIANTE d'étude « filet » (v0.9f) : un filet derrière la table renvoie les balles dans une gouttière,
//  qui les ramène par gravité dans le pied. Plus de seau, plateau, cales ni servo treuil.
//  Gouttière en U (tube PVC Ø50 fendu, ou gouttière du commerce) le long du bout de la table, à y = -300,
//  pente 4 % vers le centre ; au centre elle se déverse dans une goulotte prolongée qui passe dans
//  la fente de la planche du dessus jusqu'à l'entrée du pied (inchangée).
// =====================================================================
include <../tete/systeme_v9.scad>
which="x"; ai=0; a=angles[ai];
if (which=="chute") goulotte9f();
if (which=="gutter") gouttiere9f();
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
if (which=="base") caisse();
if (which=="battery") batterie7();
if (which=="cradle") tiroir7();
if (which=="tclamp") pinces7();
// v0.9 : pas d'arrêt d'urgence (l'interrupteur coupe tout)

if (which=="crank") roue8(0);
if (which=="liftmotor") translate([24, wh_c[0], wh_c[1]]) rotate([0,90,0]) cylinder(d = 25, h = 50);
if (which=="top") dessus9f();
if (which=="cover") carter8();
if (which=="fork") etrier9();
if (which=="panmotor") servo_pan9();
if (which=="servo") servo_tilt9();
if (which=="horn") palonnier9();
if (which=="axle") axe9();
if (which=="esc") esc9();
if (which=="link") biellette9();
if (which=="lever") levier9();

if (which=="foot") pied9();
if (which=="elbow") coude9b();
if (which=="bracket") translate([20, 22, 0]) equerre9();

// ---------------- variante filet ----------------
g_y = -300; g_z0 = 128; g_pente = 0.04; g_x0 = 26; g_x1 = 762;   // axe de la gouttière (z au centre), demi-longueur = demi-largeur de table
CHF = [[0, g_y, g_z0], [0, -224, 118], [0, -106, 106], [0, -55, 88], [0, -16, 80]];   // goulotte prolongée (fin identique à la v0.9)
function gz(x) = g_z0 + g_pente * (abs(x) - g_x0);
module goulotte9f() { difference() { tube3(CHF, 50, 44);
    translate([0, 0, col_bot - 1]) cylinder(d = col_id, h = 100);                          // débouche dans la colonne
    translate([0, 0, -1]) cylinder(d = 58.6, h = 160);                                     // emboîtée sur le pied
    translate([-40, g_y, g_z0]) rotate([0,90,0]) cylinder(d = 46, h = 80);                 // arrivée des 2 gouttières
    translate([-26, g_y - 26, g_z0]) cube([52, 40, 30]);                                   // ouverte sur le dessus au départ
} }
module gouttiere9f() { for (s = [-1, 1]) mirror([s < 0 ? 1 : 0, 0, 0])
    translate([g_x0, g_y, g_z0]) rotate([0, -atan(g_pente), 0]) difference() {
        L = (g_x1 - g_x0) / cos(atan(g_pente));
        union() { rotate([0,90,0]) cylinder(d = 50, h = L); translate([L - 2, 0, 0]) rotate([0,90,0]) cylinder(d = 50, h = 2); }
        translate([-1, 0, 0]) rotate([0,90,0]) cylinder(d = 46, h = L - 1);
        translate([-1, -30, 0]) cube([L + 2, 60, 30]);                                     // demi-tube : ouvert en haut
    } }
// 2 supports pincés au bout de la table (x = ±450) : bras horizontal sous la gouttière
module supports9f() { for (x = [-450, 450]) { zb = gz(x) - 26;
    translate([0, 0, -cb]) pince_table(cy0 - cw, x);
    translate([x - 15, cy0 - cw - 6, -52]) cube([30, 6, zb + 52]);                          // montant
    translate([x - 15, g_y - 28, zb - 6]) cube([30, cy0 - cw - g_y + 28, 6]);               // bras
    translate([x - 15, g_y - 28, zb - 6]) cube([30, 4, 20]); } }                            // butée arrière
module dessus9f() { translate([0, 0, ch]) difference() {
    translate([-cx - cw, cy0 - cw, 0]) cube([2*(cx + cw), cy1 - cy0 + 2*cw, top_t]);       // plus de porte-à-faux : planche au ras de la caisse
    translate([0, 0, -1]) cylinder(d = 62, h = top_t + 2);
    hull() { translate([0, -30, -1]) cylinder(d = 54, h = top_t + 2); translate([0, cy0 - cw - 30, -1]) cylinder(d = 54, h = top_t + 2); }   // fente de la goulotte, jusqu'au bord arrière
    translate([-45, 40, -1]) cylinder(d = 16, h = top_t + 2);
    translate([-5.5, 26, -1]) cube([11, 44, top_t + 2]);
} }
