// =====================================================================
//  ATTENTION (26/12) : la roue à 4 bras à bras droits et le pied de cette version ne montent PAS les balles (elles se coincent à l'entrée du pied,
//  outils/ctrl_montee.py). Ne pas les imprimer. La roue à crochets de la v0.9 (roue9 + pied9(crochet = true)) n'est pas validée ici.
//  VARIANTE principale « gouttière » (v0.9g, 3e version, centrée ; avec la v0.9, la seule gardée depuis le 9/12) : comme sur la photo d'un autre robot,
//  la gouttière est plaquée contre le bout de la table, juste sous le plateau ; au centre, la jonction (agitateur) ;
//  la balle tombe par un trou à l'ARRIÈRE de la poche dans la chambre du pied, placé juste derrière, sur l'axe de la table,
//  sous le niveau de la table ; une REHAUSSE (tube imprimé, 153 mm de plus depuis le 9/12) remonte jusqu'au coude.
//  - Tête, étrier, servos, capots, coude : ceux de la v0.9, inclus tels quels, AU MÊME ENDROIT (axe à z = 232, 24 cm au-dessus de la table).
//  - Pied-colonne, roue à 4 bras, moteur, équerre : ceux de la v0.9, déplacés en bloc : 153 mm plus bas et tournés de 180°
//    (une translation ne suffit pas : l'entrée de la chambre est côté -Y, la jonction est devant, côté +Y).
//    La rehausse a une rainure à chaque bout (languette du pied d'un côté, du coude de l'autre).
//  - Colonne et tête sur l'axe de la table (x = 0), colonne à 127 mm derrière le bord ; jonction à cheval sur le bord (3 cm sous le plateau).
//  - Semelle (contreplaqué) sous le pied, pendue à 2 pinces de table à crochet ; coffret batterie + électronique sur la semelle.
//  Repère : celui de la v0.9 (colonne en x = 0, y = 0 ; table à z = -10 ; la balle part vers +Y).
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
if (which=="proxtir") en_tete() tcrt_tir();       // capteur de tir (10/12)
if (which=="suptir") en_tete() support_tir();
if (which=="fork") etrier9();
if (which=="forkr") etrier9_bras();     // bras droit démontable (10/12), vissé sur la traverse
if (which=="forkvis") vis9_etrier();   // 4 vis du palonnier d'orientation + 2 vis du bras droit
if (which=="panmotor") servo_pan9();
if (which=="servo") servo_tilt9();
if (which=="horn") palonnier9();       // palonnier alu disque, vissé sur le bras droit de l'étrier
if (which=="hornvis") vis9_palonnier();
if (which=="srvvis") vis9_servo();     // vis des pattes du servo d'inclinaison (il bascule avec la tête)
if (which=="escsup") support9_esc();     // ESC plaqué contre l'arrière de la tête (bascule avec elle)
if (which=="escvis") vis9_esc();
if (which=="ptfe") ptfe9();
if (which=="nfc") en_tete() lecteur_nfc();
if (which=="nfcclip") en_tete() clips_nfc();
if (which=="axle") axe9();
if (which=="axlevis") vis9_pivot();
if (which=="esc") esc9();
// ---- pied v0.9, déplacé en bloc (plus bas et tourné) ----
if (which=="foot") en_pied() pied9();
if (which=="bracket") en_pied() translate([20, 22, 0]) equerre9();
if (which=="crank") en_pied() roue8(0);
if (which=="liftmotor") en_pied() translate([24, wh_c[0], wh_c[1]]) rotate([0,90,0]) cylinder(d = 25, h = 50);
if (which=="ir") en_pied() ir5();
if (which=="elbow") coude9b();                      // coude : v0.9, à sa place
if (which=="riser") rehausse9g();
// ---- variante gouttière ----
if (which=="base") semelle9g();
if (which=="tclamp") pinces9g();
if (which=="gclamp") supports9g();
if (which=="gutter") gouttiere9g();
if (which=="junction") jonction9g();
if (which=="star") etoile9g();
if (which=="feedmotor") translate([j_x, j_y, 0]) rotate(ah) servo_treuil([0, 0, j_f - 7]);
if (which=="chute") goulotte9g();
if (which=="box") coffret9g();
if (which=="battery") translate(bat9g_p) cube([139, 80, 26.5]);
if (which=="elec") translate(elec9g_p) cube([145, 64, 25]);   // plaque électronique (ESP32-S3, drivers, Wago)

// ---------------- cotes de la variante ----------------
y_e = 127;                           // bord de la table (plateau en y > 90, dessus à z = -10, épaisseur 20)
z_t = -10;
g_y = y_e - 31; g_z0 = -40; g_pente = 0.04; g_x0 = 64; g_x1 = 762;   // gouttière Ø50 : 6 mm derrière le bord (plaque des pinces) ; bord haut à -40 au centre, -12 aux coins
j_R = 60; j_f = -65; j_rb = 39;      // jonction : poche Ø120, dessus du fond ; rayon du trajet de la balle (moyeu Ø36)
j_y = g_y; j_D = j_y;                // centre de la jonction (sur l'axe de la gouttière) ; distance jonction - colonne (96)
j_x = 0;                             // centre de la table : jonction, colonne et tête sur l'axe de la table
th = atan2(j_y, j_x);                // direction colonne -> jonction (90° : droit devant)
ah = th - 180;                       // direction jonction -> colonne (-90°) : trou de chute à l'arrière de la poche
r_p = th - 270;                      // rotation du pied (-180°) : son entrée (côté -Y) regarde la jonction, devant
z_p = -153;                          // le pied descend de 153 mm (= longueur ajoutée par la rehausse ; 185 avant le 9/12 : la chambre du pied v0.9 est descendue de 32 mm)
s_x0 = -135; s_x1 = 205; s_y0 = -110; s_y1 = y_e - 6;   // semelle
bat9g_p = [48, -77, z_p + 3];
elec9g_p = [48, -69, z_p + 33];
function gz(x) = g_z0 + g_pente * (abs(x - j_x) - g_x0);
module en_pied() { translate([0, 0, z_p]) rotate(r_p) children(); }

// rehausse : tube imprimé Ø52/44 entre le haut du pied (emboîté sur 24 mm, comme le coude) et le coude (même tenon que le pied v0.9)
module rehausse9g() { difference() {
    union() {
        translate([0, 0, z_p + skirt_z]) cylinder(d = 60, h = colp_top - skirt_z + 6);     // douille sur le tenon du pied
        translate([0, 0, z_p + colp_top]) cylinder(d = 52, h = colp_top - z_p - colp_top); // fût
        translate([0, 0, skirt_z - 11]) cylinder(d = 58, h = 10);                            // épaulement sous la jupe du coude
        translate([25, -3, skirt_z + 2]) cube([3, 6, colp_top - skirt_z - 2]);              // languette du coude (comme le pied v0.9)
    }
    translate([0, 0, z_p + skirt_z - 2]) cylinder(d = col_id, h = colp_top - z_p - skirt_z + 4);
    translate([0, 0, z_p + skirt_z - 1]) cylinder(d = 52.4, h = colp_top - skirt_z + 1);    // la colonne du pied s'emboîte
    translate([0, 0, z_p]) rotate(r_p) {
        translate([24.5, -3.4, skirt_z - 1]) cube([4, 6.8, colp_top - skirt_z + 1]);       // rainure de la languette du pied
        for (y = [-8, 8]) translate([-24, y, skirt_z + 12]) rotate([0,-90,0]) cylinder(d = 3.4, h = 10, $fn = 16); }
    for (y = [-8, 8]) translate([-20, y, skirt_z + 12]) rotate([0,-90,0]) cylinder(d = 2.6, h = 10, $fn = 16);   // vis du coude (taraudées)
} }
// semelle : contreplaqué 15 mm sous le pied ; le pied (3 vis), l'équerre, les jambes de la jonction et le coffret s'y vissent
module semelle9g() { translate([s_x0, s_y0, z_p - 15]) cube([s_x1 - s_x0, s_y1 - s_y0, 15]); }
// pince de table (celle de la v0.5 : plaque, mâchoire, vis M8, molette, patin) + crochet sur le plateau ;
// la plaque passe entre la table et la gouttière (6 mm) et descend jusqu'à zb ; tablette sous la gouttière
module pince9g(x, zb) {
    translate([x - 15, y_e - 6, zb]) cube([30, 6, -4 - zb]);                                // plaque
    translate([x - 15, y_e, z_t]) cube([30, 25, 6]);                                        // crochet : 25 mm sur le bord du plateau
    translate([x - 15, y_e - 6, -52]) cube([30, 58, 8]);                                    // mâchoire sous la table
    translate([x, y_e + 34, -60]) cylinder(d = 8, h = 28);                                  // vis M8
    translate([x, y_e + 34, -66]) cylinder(d = 26, h = 8, $fn = 8);                         // molette
    translate([x, y_e + 34, -32]) cylinder(d = 18, h = 2);                                  // patin
    translate([x - 15, g_y - 29, gz(x) - 32]) cube([30, y_e - 6 - g_y + 29, 6]);            // tablette sous la gouttière
    translate([x - 15, g_y - 29, gz(x) - 32]) cube([30, 4, 20]);                            // butée arrière
}
module pinces9g() { for (x = [-120, 120]) { pince9g(x, z_p - 15);
    hull() { translate([x - 3, y_e - 7, z_p]) cube([6, 1, 80]); translate([x - 3, y_e - 90, z_p]) cube([6, 1, 1]); }   // voile sur la semelle
} }
module supports9g() { for (x = [j_x - 450, j_x + 450]) pince9g(x, gz(x) - 32); }
module gouttiere9g() { for (s = [-1, 1]) translate([j_x, 0, 0]) mirror([s < 0 ? 1 : 0, 0, 0])
    translate([g_x0, g_y, g_z0]) rotate([0, -atan(g_pente), 0]) difference() {
        L = (g_x1 - g_x0) / cos(atan(g_pente));
        union() { rotate([0,90,0]) cylinder(d = 50, h = L); translate([L - 2, 0, 0]) rotate([0,90,0]) cylinder(d = 50, h = 2); }
        translate([-1, 0, 0]) rotate([0,90,0]) cylinder(d = 46, h = L - 1);
        translate([-1, -30, 0]) cube([L + 2, 60, 30]);
    } }
// jonction : poche Ø120 ; les 2 gouttières arrivent à 38 mm du centre ; trou de chute Ø44 dans le fond, côté colonne ;
// servo 360° dessous (tourné : son corps ne gêne pas la chute) ; 2 jambes jusqu'à la semelle
JL = [[-50, 0], [50, 0]];
module jonction9g() { translate([j_x, j_y, 0]) difference() {
    union() { translate([0, 0, j_f - 4]) cylinder(r = j_R + 3, h = 36);
        rotate(ah) for (y = [-37, 11]) translate([-6, y, j_f - 14.5]) cube([12, 6, 10.5]);  // pattes du servo
        for (p = JL) { translate([p[0] - 6, p[1] - 6, z_p]) cube([12, 12, j_f - 4 - z_p]);
            translate([p[0] - 15, p[1] - 15, z_p]) cube([30, 30, 5]); } }
    translate([0, 0, j_f]) cylinder(r = j_R, h = 40);                                       // poche
    translate([0, 0, j_f - 5]) cylinder(d = 12, h = 6);                                     // axe du servo
    translate([-80, g_y - j_y, g_z0]) rotate([0, 90, 0]) cylinder(d = 46, h = 160);        // arrivée des gouttières
    rotate(ah) translate([j_rb, 0, j_f - 6]) cylinder(d = 44, h = 8);                       // trou de chute
    rotate(ah) for (y = [-37, 11]) translate([0, y + 3, j_f - 23]) cylinder(d = 2.6, h = 12, $fn = 16);
    for (p = JL, d = [-9, 9]) translate([p[0], p[1] + d, z_p - 1]) cylinder(d = 4.5, h = 8, $fn = 20);
} }
module etoile9g() { translate([j_x, j_y, j_f + 1]) difference() {                       // TPU : la branche plie au lieu de pincer une balle
    union() { cylinder(d = 36, h = 14); for (a = [30, 150, 270]) rotate(a) translate([16, -4, 0]) cube([j_R - 3 - 16, 8, 12]); }
    translate([0, 0, -1]) cylinder(d = 10.4, h = 9);                                        // emboîtée sur le palonnier rond du servo
    translate([0, 0, -1]) cylinder(d = 3.2, h = 20, $fn = 16);
} }
// goulotte : chute verticale sous le trou de la jonction, puis le tronçon d'entrée de la v0.9 (repère du pied)
CHG = [[0, -57, j_f - 2 - z_p], [0, -57, 58], [0, -16, 48]];   // repère du pied (chambre à z 45) : même trajet dans le monde qu'avant le 9/12
module goulotte9g() { difference() { en_pied() tube3(CHG, 50, 44);
    en_pied() { translate([0, 0, col_bot - 1]) cylinder(d = col_id, h = 100);
        translate([0, 0, -1]) cylinder(d = 58.6, h = 160);
        translate([0, -57, 63]) cylinder(d = 44, h = 40); }
    translate([j_x, j_y, j_f - 4.5]) cylinder(r = j_R + 3.5, h = 40);                       // bout à bout sous la jonction (collé)
} }
// coffret (PETG ou contreplaqué) sur la semelle, derrière la jonction : batterie à plat, plaque électronique au-dessus ;
// la batterie sort par le côté -X, couvercle vissé
module coffret9g() { difference() {
    translate([45, -80, z_p]) cube([155, 89, 62]);
    translate([48, -77, z_p + 3]) cube([149, 83, 56]);
    translate([196, -76, z_p + 3]) cube([5, 82, 28]);                                       // trappe de la batterie (côté +X)
    translate([60, -20, z_p + 58]) cylinder(d = 16, h = 6);                               // passe-fil du faisceau
} }
