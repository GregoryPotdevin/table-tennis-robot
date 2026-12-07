// =====================================================================
//  Robot ping-pong – v0.7 « récup » : la v0.5 posée sur TA caisse en bois,
//  avec TON seau comme bol, TON plateau, TON servo treuil et TON capteur TCRT5000.
//  Repère : z = 0 = fond intérieur de la caisse (la table est à z = -10).
//  Tout ce qui est au-dessus (pied, piston, colonne, tête) = v0.5 à l'identique.
// =====================================================================
include <systeme_v5.scad>
$fn = 56;
// ---------- caisse (mesures : intérieur 305 x 240, profondeur 90 ; parois 12 et fond 10 supposés) ----------
cx = 120; cy0 = -212; cy1 = 93; ch = 90; cw = 12; cb = 10;
top_t = 10; top_y0 = -300;             // planche du dessus : dépasse de 7,5 cm à l'arrière pour porter le seau
riser = 32;                            // 3 cales en bois sous le seau
// ---------- seau (intérieur Ø200, extérieur Ø230, hauteur 170) ----------
bowl_y  = -178;               // assez loin pour que la fourche (orientation ±40°) passe devant le seau
seau_ri = 100; seau_ro = 115; seau_h = 170;
floor_z = 135;                         // = 90 + 10 + 32 + 3 (caisse + planche + cales + fond du seau), comme la v0.5 : goulotte, pied et colonne inchangés
// ---------- plateau (Ø à mesurer : 192 provisoire) ----------
plate_r = 96; pocket_r = 72; n_pockets = 3;   // ton plateau : 3 alvéoles
hole_a = 90; hole_p = [0, bowl_y + pocket_r];      // trou de sortie droit vers la colonne
CH = [[0, -106, 109], [0, -55, 88], [0, -16, 80]];   // (valeurs écrites en dur : OpenSCAD évalue une variable redéfinie à la place de sa 1re définition)

module caisse() { difference() {
    translate([-cx-cw, cy0-cw, -cb]) cube([2*(cx+cw), cy1-cy0+2*cw, ch+cb]);
    translate([-cx, cy0, 0]) cube([2*cx, cy1-cy0, ch+1]);
    translate([cx-1, -211, -0.5]) cube([cw+2, 152, 87.5]);            // ouverture du tiroir batterie (côté +X)
} }
module dessus7() { translate([0,0,ch]) difference() {
    translate([-cx-cw, top_y0, 0]) cube([2*(cx+cw), cy1+cw-top_y0, top_t]);
    translate([0,0,-1]) cylinder(d = 62, h = top_t+2);                                   // pied de colonne
    hull() { translate([0,-118,-1]) cylinder(d = 54, h = top_t+2); translate([0,-30,-1]) cylinder(d = 54, h = top_t+2); }   // goulotte
    translate([-10.5, bowl_y-30.5, -1]) cube([21, 41, top_t+2]);                          // servo treuil (posé par le dessus)
    translate([-45, 40, -1]) cylinder(d = 16, h = top_t+2);                               // passe-fil du faisceau
    translate([-100, 60, -1]) cylinder(d = 23, h = top_t+2);                              // arrêt d'urgence
} }
module cales7() { for (a = [30, 150, 270]) translate([0, bowl_y, ch+top_t]) rotate(a) translate([85, 0, 0]) translate([-20,-20,0]) cube([40, 40, riser]); }
module seau() { translate([0, bowl_y, ch+top_t+riser]) difference() {
    cylinder(r = seau_ro, h = seau_h);
    translate([0,0,3]) cylinder(r = seau_ri, h = seau_h);
    translate([0,0,-1]) cylinder(d = 12, h = 5);
    translate([0, pocket_r, -1]) cylinder(d = 44, h = 5);
} }
module moteur_alim7() { servo_treuil([0, bowl_y, ch + top_t + 10]); }   // pattes vissées SUR la planche, boîtier dans la caisse
// tiroir batterie : berceau imprimé qui coulisse par l'ouverture de la paroi droite, languette pour tirer
bat7_p = [cx - 3 - 26.5, -206, 3];
module batterie7() { translate(bat7_p) cube([26.5, 139, 80]); }
module tiroir7() { translate(bat7_p + [-3, -3, -3]) difference() {
    union() { cube([26.5+6, 145, 30]); translate([26.5+3, 0, 0]) cube([3+cw, 145, 84]); translate([26.5+3+cw, 60, 40]) cube([8, 25, 12]); }
    translate([3, 3, 3]) cube([26.5, 139, 40]);
    translate([-1, 8, 10]) cube([10, 129, 30]);          // fenêtre : câble USB-C côté intérieur
    for (i=[0:6]) translate([26, 14 + i*18, 20]) cube([30, 6, 50]);   // aération
} }
module electronique7() { }
module niveau7() { translate([seau_ro, bowl_y - 10, ch+top_t+riser + 45]) cube([10, 20, 12]); }
module arret7() { translate([-100, 60, ch+top_t]) { cylinder(d = 40, h = 4); translate([0,0,4]) cylinder(d = 30, h = 18); } }
module pinces7() { translate([0,0,-cb]) for (x = [-60, 60]) pince_table(cy0 - cw, x); }
