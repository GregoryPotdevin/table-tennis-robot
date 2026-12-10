// =====================================================================
//  Robot ping-pong – v0.5 « bol + colonne avant » (CONCEPT, esprit HP-07)
//  Repère : table à z = 0, axe de la colonne = axe Z, la balle part vers +Y.
//  Bol en entonnoir derrière la colonne (-Y), plateau à alvéoles au fond,
//  goulotte sous le bol -> pied de colonne -> roue à doigts -> pile -> tête.
//  UN seul motoréducteur : arbre le long de Y, renvoi conique vers le plateau,
//  roue à 4 doigts en bout d arbre, renvoi 1:1 : 1 alvéole = 1 poussée.
//  Partie haute (roulement, coude, fourche, servo, tête) = v0.4.
// =====================================================================
include <systeme_v4.scad>
$fn = 56;

// ---------- Bol ----------
bowl_y  = -170;              // centre du bol
floor_z = 135;               // fond du bol (= dessus du socle)
bowl_r1 = 70; bowl_r2 = 120; bowl_h = 160;   // ~200 balles
// ---------- Plateau à alvéoles ----------
plate_r = 66; plate_t = 8; pocket_r = 44; n_pockets = 4;
hole_a  = 60;                // angle du trou de sortie dans le fond (vers l'avant)
hole_p  = [pocket_r*cos(hole_a), bowl_y + pocket_r*sin(hole_a)];
// ---------- Pied de colonne ----------
cham_z  = 77;                // centre de la balle qui attend
col_bot = 55;
// ---------- Poussoir (bielle-manivelle) : remplace la roue à doigts ----------
cup_bdc = 55;                // haut du piston au point bas = fond de la chambre
crank_c = [60, 33];          // centre de la manivelle (y, z), axe X — en ligne sous l axe du piston
crank_r = 27;                // course = 54 mm
rod_L   = 45;                // bielle
pin_y   = 60;                // axe du piston, au bout de sa patte (sort par la fente avant du pied)
foot_bot = 8;

// ======================= FIXE =======================
module socle5() {
    difference() {
        translate([-78, -292, 0]) cube([156, 390, floor_z - 2]);
        translate([-75, -289, 3]) cube([150, 384, floor_z]);
        translate([70, -262, 8]) cube([12, 160, 92]);           // trappe batterie (côté +X)
        translate([-20, -295, 20]) cube([18, 10, 10]);          // prise USB-C de charge (arrière)
    }
}
module bol() {
    translate([0, bowl_y, floor_z]) difference() {
        union() { cylinder(r1 = bowl_r1, r2 = bowl_r2, h = bowl_h); cylinder(r = bowl_r1, h = 3); }
        translate([0,0,3]) cylinder(r1 = bowl_r1 - 2.5, r2 = bowl_r2 - 2.5, h = bowl_h);
        translate([0,0,-1]) cylinder(d = 10, h = 6);
        translate([hole_p[0], hole_p[1] - bowl_y, -1]) cylinder(d = 44, h = 6);
    }
}
col_top = 202;               // abaissé d'une balle (40 mm) : sortie à 27 cm au lieu de 31 ; la balle qui attend en haut de pile s'arrête pile devant la poche de la bague (jonction manchon / tête)
bear_z  = col_top - 14;
foot_top = 145;              // haut du pied imprimé ; le PVC s'emboîte dedans sur 20 mm (abaissé de 30 avec la colonne)
module colonne5() {         // tube PVC Ø50 (le pied imprimé fait le bas)
    translate([0,0,foot_top - 20]) difference() { cylinder(d = col_od, h = col_top - foot_top + 20); translate([0,0,-1]) cylinder(d = col_id, h = col_top); }
}
PAWL_A = [60, -60];          // cliquets à ±60° de l'avant : hors de la fente du piston (avant) et de l'entrée (arrière)
module pied_colonne() {     // imprimé : chambre, entrée latérale, fente des doigts, fenêtres des cliquets, emboîture PVC
    difference() {
        translate([0,0,foot_bot]) cylinder(d = 58, h = foot_top - foot_bot);
        translate([0,0,cup_bdc]) cylinder(d = col_id, h = foot_top);                     // chambre + pile
        translate([0,0,foot_bot - 1]) cylinder(d = 33.8, h = cup_bdc);                   // guide du piston
        translate([0,0,foot_top - 20]) cylinder(d = col_od + 0.4, h = 21);
        translate([0,-20,cham_z]) rotate([90,0,0]) cylinder(d = 43, h = 30, center = true);
        translate([-4.5, 10, 44]) cube([9, 30, 70]);                                      // fente avant : patte du piston
        for (a = PAWL_A) rotate(a) translate([-6, 15, 81]) cube([12, 20, 28]);
    }
    for (a = PAWL_A) rotate(a) for (s=[-1,1]) translate([s*7.5, 27, 89]) rotate([0,90,0]) difference() { cylinder(d = 9, h = 3, center = true); cylinder(d = 3.2, h = 4, center = true); }  // chapes de l'axe M3
}
module cliquets() {         // 2 cliquets PETG sur axe M3 (+ petit ressort), dents vers le haut
    for (a = PAWL_A) rotate(a) {
        hull() { translate([0,27,89]) rotate([0,90,0]) cylinder(d = 7, h = 6, center = true); translate([0,17.5,101]) rotate([0,90,0]) cylinder(d = 2.5, h = 6, center = true); }
        translate([0,27,89]) rotate([0,90,0]) cylinder(d = 3, h = 18, center = true);
    }
}
// goulotte : trou du fond -> entrée de la colonne (côté -Y)
module tube3(P, od, id) {
    difference() {
        union() for (i=[0:len(P)-2]) hull() { translate(P[i]) sphere(d=od,$fn=24); translate(P[i+1]) sphere(d=od,$fn=24); }
        union() for (i=[0:len(P)-2]) hull() { translate(P[i]) sphere(d=id,$fn=24); translate(P[i+1]) sphere(d=id,$fn=24); }
    }
}
CH = [[hole_p[0], hole_p[1], floor_z - 26], [hole_p[0]*0.5, -95, 100], [0, -38, cham_z + 5], [0, -16, cham_z + 3]];
module goulotte5() { difference() { tube3(CH, 50, 44);
    translate([hole_p[0], hole_p[1], floor_z - 30]) cylinder(d = 44, h = 40);      // ouverture sous le trou
    translate([0,0,col_bot - 1]) cylinder(d = col_id, h = 100); } }                 // débouche dans la colonne
// moteur du plateau : petit motoréducteur JGA25 vertical sous le bol
// servo treuil 360° 35 kg (le tien) : boîtier standard 40 x 20 x 38, pattes 54 mm, axe au-dessus
module servo_treuil(p) { translate(p) { translate([-10,-30,-38]) cube([20, 40, 38]); translate([-10,-37,-10]) cube([20, 54, 2.5]); cylinder(d = 6, h = 6); translate([0,0,4]) cylinder(d = 10, h = 8); } }
module moteur_alim() { servo_treuil([0, bowl_y, floor_z - 14]); }
// moteur du poussoir : JGA25 couché selon X, devant le pied de colonne
module moteur_pousse() { translate([12.5, crank_c[0], crank_c[1]]) rotate([0,90,0]) cylinder(d = 25, h = 50); translate([7, crank_c[0], crank_c[1]]) rotate([0,90,0]) cylinder(d = 4, h = 6); 
    translate([12.5, crank_c[0] - 16, 0]) cube([4, 32, crank_c[1]]); }   // équerre de fixation sur le fond
// manivelle (tourne autour de X) : disque + maneton, dessinée maneton en bas (point mort bas)
module manivelle() { translate([7, crank_c[0], crank_c[1]]) rotate([0,90,0]) cylinder(r = 30, h = 5);
    translate([3.5, crank_c[0], crank_c[1] - crank_r]) rotate([0,90,0]) cylinder(d = 5, h = 9); }
// piston au point bas : Ø33, dessus creusé, patte vers l'avant avec son axe
module piston() {
    difference() { translate([0,0,cup_bdc - 46]) cylinder(d = 32, h = 46); translate([0,0,cup_bdc + 11.3]) sphere(r = 20); }
    translate([-3, 10, cup_bdc - 9]) cube([6, pin_y - 10 + 4, 9]);
    translate([-3, pin_y, cup_bdc - 4]) rotate([0,90,0]) cylinder(d = 8, h = 6);
}
module moteur_orient5() { translate([-62-21.15, -21.15, bear_z-42]) cube([42.3,42.3,40]); translate([-62,0,bear_z-2]) cylinder(d=12.7,h=14); }
module support5() {
    translate([0,0,bear_z-6]) difference() { hull() { cylinder(d = 60, h = 4); translate([-62,0,0]) cylinder(d = 48, h = 4); } translate([0,0,-1]) cylinder(d = col_od + 0.4, h = 6); translate([-62,0,-1]) cylinder(d = 23, h = 6); }
    translate([0,0,bear_z-26]) difference() { cylinder(d = 60, h = 20); translate([0,0,-1]) cylinder(d = col_od + 0.4, h = 22); }
}
module courroie5() { difference() {
    hull() { translate([0,0,bear_z+3]) cylinder(d=80, h=7); translate([-62,0,bear_z+3]) cylinder(d=16, h=7); }
    hull() { translate([0,0,bear_z+2]) cylinder(d=78.4, h=9); translate([-62,0,bear_z+2]) cylinder(d=14.4, h=9); } } }
module ir5() { for (s=[-1,1]) translate([s*34, 0, 117]) cube([10,16,14], center=true); }   // au-dessus des cliquets, à travers 2 trous du pied
module electronique5() { translate([-72,-115,4]) cube([52,28,12]); translate([-72,-80,4]) cube([25,20,6]); translate([-60,-285,8]) cube([30,12,20]); }  // ESP32, driver TB6612 (moteur d'alimentation), déclencheur PD + interrupteur + fusible + 5 V  // ESP32, ESC 4-en-1, déclencheur PD + interrupteur + fusible
bat = [26.5, 139, 80];       // UGREEN Nexode 20000 mAh 100 W (réf. 25188), posée sur la tranche
bat_p = [40, -255, 6];
module batterie5() { translate(bat_p) cube(bat); }
module berceau5() {          // berceau imprimé : la batterie se glisse par la trappe
    translate(bat_p + [-3, -3, -3]) difference() { cube([bat[0] + 6, bat[1] + 6, 30]); translate([3,3,3]) cube([bat[0], bat[1], 40]); translate([bat[0]+2, 3, 3]) cube([10, bat[1], 40]); }
}
module trappe5() { difference() { translate([78, -265, 5]) cube([3, 166, 98]); for (i=[0:7]) translate([77, -245 + i*16, 20]) cube([5, 6, 70]); } }   // fentes d'aération
// pince de table (commune v0.5 / v0.6) : se visse à l'arrière du socle, crochète le bord de la table, molette M8 dessous
module pince_table(rear, x) {
    translate([x - 15, rear - 6, -42]) cube([30, 6, 72]);          // plaque arrière (derrière le bord)
    translate([x - 15, rear - 6, -42]) cube([30, 58, 8]);          // mâchoire sous la table
    translate([x, rear + 34, -50]) cylinder(d = 8, h = 28);        // vis M8
    translate([x, rear + 34, -56]) cylinder(d = 26, h = 8, $fn = 8);   // molette
    translate([x, rear + 34, -22]) cylinder(d = 18, h = 2);        // patin
}
module pinces5() { for (x = [-50, 50]) pince_table(-292, x); }
module prise_usbc() { translate([-24, -294, 16]) cube([26, 6, 18]); }

// ======================= TOURNE =======================
module plateau() {        // centré sur l'axe du bol, z = 0 au fond
    difference() {
        union() { cylinder(r = plate_r, h = plate_t); cylinder(r = 16, h = 22); }
        translate([0,0,-1]) cylinder(d = 6.2, h = 30);
        for (i=[0:n_pockets-1]) rotate(i*360/n_pockets) translate([pocket_r,0,-1]) cylinder(d = 43, h = plate_t + 2);
    }
    for (i=[0:n_pockets-1]) rotate(i*360/n_pockets + 45) translate([42,0,plate_t]) scale([1.8,0.5,0.6]) sphere(d = 16);  // agitateurs
}

// ======================= AJOUTS « tout ce qui manque » =======================
// 1) OPTION : arche ouverte à 2 barrières IR (30 mm d'écart) devant la plaque avant.
//    Rien au-dessus ni en dessous de la balle, 10 mm de jeu sur les côtés : elle ne peut pas taper dedans.
gate_y = [inner_y + front_t + 10, inner_y + front_t + 40];
module embout_vitesse() {
    for (s = [-1,1]) {
        translate([s*37, inner_y + front_t + 25, 0]) cube([14, 40, 22], center = true);              // montant (capteurs dedans)
        translate([s*37, inner_y + front_t + 1.5, 0]) cube([14, 3, 40], center = true);              // patte vissée sur la plaque avant
    }
}
// 2) ESC 4-en-1 sur la fourche : il tourne avec la tête, seuls ~5 fils passent la rotation
module esc_fourche() { translate([30, 4, bear_z + 22]) cube([40, 40, 10]); }
// 3) Origine de l'orientation : capteur à effet Hall fixe + aimant dans la couronne
module capteur_hall() {
    translate([28, -6, bear_z - 6]) cube([22, 12, 4]);
    translate([42, -6, bear_z - 2]) cube([7, 12, 12]);
}
// 4) Niveau bas de balles : capteur IR réfléchissant sur la paroi du bol
module niveau5() { translate([0, bowl_y, floor_z + 45]) rotate(0) translate([bowl_r1 + 45*(bowl_r2-bowl_r1)/bowl_h + 1, -10, -6]) cube([10, 20, 12]); }
// 5) Arrêt d'urgence (en plus du bouton Bluetooth et de l'app)
module arret5() { translate([-78, 5, 95]) rotate([0,-90,0]) { cylinder(d = 40, h = 4); translate([0,0,4]) cylinder(d = 30, h = 18); } }
// capot avant du socle : protège la manivelle, porte le passe-fil du faisceau
module capot5() { translate([0,0,floor_z - 5]) difference() {
    translate([-75, -95, 0]) cube([150, 190, 3]);
    translate([0,0,-1]) cylinder(r = 42, h = 5);                // colonne + capteurs IR
    translate([-45, 40, -1]) cylinder(d = 16, h = 5);           // passe-fil du faisceau
    translate([0, bowl_y, -1]) cylinder(r = bowl_r1 + 8, h = 5); } }

// ======================= v1 / plus tard =======================
// Bague dans la poche du manchon (repère tête). v1 : bague NEUTRE (PETG, même Ø que le tube).
// Plus tard : même bague en TPU avec une lèvre conique Ø37 qui retient la balle tant qu'elle n'est pas poussée.
ring_y0 = -inner_y - plate_t - 3;     // bague de 3 mm dans la poche de 3,3 mm de la face avant du manchon (10/12)
module bague_neutre() { difference() { translate([0, ring_y0, 0]) rotate([-90,0,0]) cylinder(d = 49.6, h = 3); translate([0, ring_y0 - 1, 0]) rotate([-90,0,0]) cylinder(d = tube_id, h = 5); } }
// Capteur de passage : TON module TCRT5000, vissé sur le patin du manchon, à 60° de l'horizontale côté +X.
// Il voit la balle qui attend devant les roues ; quand elle disparaît, elle vient d'être prise -> tête à la position suivante.
module capteur_sortie() { translate([0, prox_dy, 0]) rotate([0,-60,0]) {
    translate([33, -64, -12]) cube([1.6, 14, 24]);          // carte (bleue)
    translate([25.5, -60.5, -5]) cube([7.5, 7, 10]);        // boîtier TCRT dans la fenêtre
    translate([34.6, -60, 8]) cube([8, 6, 4]);              // connecteur 3 broches
} }
