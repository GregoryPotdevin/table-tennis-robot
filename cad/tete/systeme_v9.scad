// =====================================================================
//  v0.9 « cardan » = v0.8 (caisse, seau, plateau, roue à 4 bras) mais la colonne et le coude sont FIXES.
//  Seule la tête bouge, sur un petit étrier :
//   - orientation : l'étrier pivote autour d'un axe vertical qui passe par la SORTIE DU COUDE (y = 46),
//     porté directement par le servo d'orientation (vissé en dessous, sur le support de colonne) ;
//   - inclinaison : la tête pivote dans l'étrier sur ses 2 pivots Ø8 habituels ; le servo est fixé sur l'étrier
//     et entraîne la tête par un petit parallélogramme (palonnier + biellette + levier sur le pivot droit).
//  Plus de couronne, de roulement, de pignon, de fourche tournante. Course ±20° (±16° suffisent pour la largeur de table).
// =====================================================================
include <systeme_v8.scad>
pan_y = 40;                       // axe d'orientation (vertical) : x = 0, y = 46
module coude9() { difference() {
    union() {
        intersection() { coude_brut(); translate([-100, -100, col_top - 8]) cube([200, pan_y - 2 + 100, 200]); }
        intersection() { translate([0, pan_y - 12, out_z - 2]) rotate([-90,0,0]) cylinder(d = 54, h = 10); translate([-100, -100, 0]) cube([200, pan_y - 4 + 100, 400]); }   // bec évasé
    }
    translate([0,0,col_top - 0.01]) cylinder(d1 = col_id, d2 = tube_id, h = 3);
    for (i = [0:len(ELB)-2]) hull() { translate([0, ELB[i][0], ELB[i][1]]) sphere(d = tube_id, $fn = 32); translate([0, ELB[i+1][0], ELB[i+1][1]]) sphere(d = tube_id, $fn = 32); }   // canal intérieur
    translate([0, pan_y - 13, out_z - 3]) rotate([-90,0,0]) cylinder(d1 = tube_id, d2 = 50, h = 11.1);   // la balle peut sortir de travers (±20°)
} }
module support9() {
    translate([0,0,bear_z-26]) difference() { cylinder(d = 60, h = 20); translate([0,0,-1]) cylinder(d = col_od + 0.4, h = 22); }
    translate([0,0,bear_z-16]) difference() {
        hull() { cylinder(d = 60, h = 4); translate([-20, pan_y - 12, 0]) cube([60, 24, 4]); }
        translate([0,0,-1]) cylinder(d = col_od + 0.4, h = 6);
    }
    for (x0 = [-19, 30]) translate([x0, pan_y - 10, bear_z - 12]) cube([7, 20, 30]);        // piliers jusqu'aux pattes du servo
}
module servo_pan9() { translate([0, pan_y, 0]) {
    translate([-10, -10, bear_z - 12]) cube([40, 20, 38]);                                  // corps, axe à 10 mm du bout
    translate([-17, -10, bear_z + 18]) cube([54, 20, 2.5]);                                // pattes
    translate([0,0,bear_z + 26]) cylinder(d = 6, h = 8);
    translate([0,0,bear_z + 32]) cylinder(d = 24, h = 3);                                  // palonnier alu
} }
yb = bear_z + 35;                 // dessous de l'étrier = 223
module etrier9() { difference() { etrier9_plein();                                     // alésages des paliers : l'axe Ø8 y tourne (jeu 0,3)
    for (s = [-1, 1]) translate([s*43, out_y, out_z]) rotate([0,90,0]) cylinder(d = 8.3, h = 20, center = true, $fn = 40); } }
module etrier9_plein() {
    difference() { translate([-48, pan_y - 8, yb]) cube([96, 16, 6]);                    // traverse basse (sur le palonnier)
        translate([0, pan_y, yb - 1]) cylinder(d = 7, h = 8);
        for (a = [0:90:270]) translate([0, pan_y, yb - 1]) rotate(a) translate([8, 0, 0]) cylinder(d = 3.2, h = 8, $fn = 16); }
    for (s = [-1, 1]) {
        hull() { translate([s*43 - 4, pan_y - 2, yb]) cube([8, 10, 6]); translate([s*43 - 4, out_y - 8, out_z - 12]) cube([8, 8, 4]); }
        translate([s*43, out_y, out_z]) rotate([0,90,0]) cylinder(d = 18, h = 8, center = true);   // palier du pivot
    }
    difference() {                                                                         // berceau du servo d'inclinaison (ses pattes s'y vissent)
        union() {
            translate([72, 26, out_z - 20]) cube([3, 28, 60]);
            hull() { translate([39, pan_y + 1, yb]) cube([8, 7, 6]); translate([72, 26, out_z - 20]) cube([3, 28, 4]); }
        }
        translate([71, 29.6, out_z - 10.4]) cube([5, 20.8, 40.8]);                         // passage du corps
        for (y = [35, 45], z = [out_z - 15, out_z + 35]) translate([71, y, z]) rotate([0,90,0]) cylinder(d = 2.6, h = 5, $fn = 16);
    }
    // (v0.9 du 8/12 : plus de tablette ni de capot de l'ESC sur l'étrier : l'ESC est passé derrière la tête, voir boitier9_esc)
}
module servo_tilt9() {
    translate([50, 30, out_z - 10]) cube([38, 20, 40]);                                     // corps (axe x, à y 40 z 272... voir palonnier)
    translate([75, 30, out_z - 17]) cube([2.5, 20, 54]);   // pattes, vissées sur le berceau (x 72-75)
}
// palonnier du servo d'inclinaison (pièce à part : il tourne autour de l'axe du servo, y 40, z out_z, du même angle que la tête)
module palonnier9() {
    translate([48.5, 40, out_z]) rotate([0,90,0]) cylinder(d = 6, h = 1.5);                   // cannelures
    hull() { translate([48, 40, out_z]) rotate([0,90,0]) cylinder(d = 8, h = 2); translate([48, 40, out_z + 18]) rotate([0,90,0]) cylinder(d = 5, h = 2); }   // bras de 18 mm
}
module biellette9() { translate([45, 40, out_z + 18]) rotate([0,0,0]) hull() { rotate([0,90,0]) cylinder(d = 4, h = 1.5); translate([0, out_y - 40, 0]) rotate([0,90,0]) cylinder(d = 4, h = 1.5); } }
module levier9() { difference() { hull() { translate([47.5, out_y, out_z]) rotate([0,90,0]) cylinder(d = 14, h = 4); translate([47.5, out_y, out_z + 18]) rotate([0,90,0]) cylinder(d = 7, h = 4); }
    translate([47, out_y, out_z]) rotate([0,90,0]) cylinder(d = 8.2, h = 5, $fn = 32); translate([47, out_y, out_z + 18]) rotate([0,90,0]) cylinder(d = 3.2, h = 5, $fn = 16);
    translate([47, out_y - 0.5, out_z]) cube([5, 1, 10]); translate([49.5, out_y - 6, out_z + 6]) rotate([-90,0,0]) cylinder(d = 2.6, h = 12, $fn = 16); } }   // tourne avec la tête : serrage par fente + vis M3
module axe9() { translate([-40, out_y, out_z]) rotate([0,90,0]) cylinder(d = 8, h = 18, center = true); translate([42, out_y, out_z]) rotate([0,90,0]) cylinder(d = 8, h = 22, center = true); }
// ---------- v0.9 simplifiée : 2 pièces seulement pour toute la partie fixe ----------
// 1) pied-colonne imprimé d'un bloc (plus de tube PVC) ; 2) coude + support du servo d'orientation d'un bloc.
colp_top = col_top - 6;          // haut de la colonne imprimée = début du canal du coude (196)
skirt_z = bear_z - 16;           // bas de la jupe = niveau de la plaque du servo (172)
pied_pattes = [150, 210, 300];
module pied9() { difference() {
    union() { translate([0,0,foot_bot]) cylinder(d = 58, h = min(foot_top, skirt_z - 1) - foot_bot); cylinder(d = 52, h = colp_top);
        for (a = pied_pattes) hull() { cylinder(d = 52, h = 5); rotate(a) translate([40, 0, 0]) cylinder(d = 14, h = 5); }   // 3 pattes vissées au fond de la caisse
        translate([25, -3, skirt_z + 2]) cube([3, 6, colp_top - skirt_z - 2]); }          // languette : le coude ne peut se monter que dans un sens et ne tourne jamais
    translate([0,0,floor8]) cylinder(d = col_id, h = colp_top);                            // chambre + pile, d'un seul trait
    for (y = [-8, 8]) translate([-20, y, skirt_z + 12]) rotate([0,-90,0]) cylinder(d = 2.6, h = 10, $fn = 16);   // 2 vis M3 de blocage (taraudées)
    translate([0,-20,cham_z]) rotate([90,0,0]) cylinder(d = 43, h = 30, center = true);
    translate([-4.5, -4, 30]) cube([9, 40, 100]);
    translate([-10, wh_c[0], wh_c[1]]) rotate([0,90,0]) cylinder(d = 16, h = 60);
    translate([-1, 21, -1]) cube([26, 32, 6]);                                               // dégagement pour la semelle de l'équerre du moteur
    for (a = pied_pattes) rotate(a) translate([40, 0, -1]) { cylinder(d = 4.5, h = 10, $fn = 20); translate([0, 0, 4.2]) cylinder(d1 = 4.5, d2 = 9, h = 2.3, $fn = 20); }   // vis à bois 4×20 fraisées
} }
module coude9b() { difference() {
    union() {
        tube_path(ELB, 46.4, 41.6);
        translate([0,0,skirt_z]) cylinder(d = 60, h = col_top + 6 - skirt_z);             // jupe emboîtée sur le haut de la colonne
        translate([0,0,skirt_z]) hull() { cylinder(d = 60, h = 4); translate([-20, pan_y - 12, 0]) cube([60, 24, 4]); }   // plaque du servo
        for (x0 = [-19, 30]) translate([x0, pan_y - 10, skirt_z + 4]) cube([7, 20, 30]);   // piliers jusqu'aux pattes
        intersection() { translate([0, pan_y - 12, out_z - 2]) rotate([-90,0,0]) cylinder(d = 54, h = 10); translate([-100, -100, 0]) cube([200, pan_y - 4 + 100, 400]); }
    }
    translate([0,0,skirt_z - 1]) cylinder(d = 52.4, h = colp_top - skirt_z + 1);          // la colonne s'emboîte sur 24 mm
    translate([24.5, -3.4, skirt_z - 1]) cube([4, 6.8, colp_top - skirt_z + 1]);           // rainure de la languette
    for (x = [-14.75, 34.75], y = [pan_y - 5, pan_y + 5]) translate([x, y, skirt_z + 20]) cylinder(d = 2.6, h = 20, $fn = 16);   // vis des pattes du servo (M3 autotaraudeuses)
    for (y = [-8, 8]) translate([-24, y, skirt_z + 12]) rotate([0,-90,0]) cylinder(d = 3.4, h = 10, $fn = 16);   // passage des 2 vis M3
    for (x = [-20, 31]) translate([x, pan_y, skirt_z + 20]) rotate([0,90,0]) cylinder(d = 2.6, h = 7, $fn = 16);   // vis du capot du servo
    translate([0,0,colp_top - 0.01]) cylinder(d1 = col_id, d2 = tube_id, h = 3);
    for (i = [0:len(ELB)-2]) hull() { translate([0, ELB[i][0], ELB[i][1]]) sphere(d = tube_id, $fn = 32); translate([0, ELB[i+1][0], ELB[i+1][1]]) sphere(d = tube_id, $fn = 32); }
    translate([0, pan_y - 13, out_z - 3]) rotate([-90,0,0]) cylinder(d1 = tube_id, d2 = 50, h = 11.1);
    translate([-100, pan_y - 2, out_z - 34]) cube([200, 200, 200]);                                  // le coude s'arrête avant l'axe d'orientation
} }

// pièces d'impression supplémentaires
module goulotte9() { difference() { goulotte5(); translate([0, 0, -1]) cylinder(d = 58.6, h = 160); } }
module equerre9() { difference() { union() { cube([4, 30, wh_c[1] + 12]); translate([-20, 0, 0]) cube([24, 30, 4]); }
    translate([-1, wh_c[0] - 22, wh_c[1]]) rotate([0,90,0]) cylinder(d = 11, h = 6);
    for (dz = [-8.5, 8.5]) translate([-1, wh_c[0] - 22, wh_c[1] + dz]) rotate([0,90,0]) cylinder(d = 3.2, h = 6, $fn = 16);
    for (y = [8, 22]) translate([-12, y, -1]) cylinder(d = 3.5, h = 6, $fn = 16); } }
module roue9_imp() { difference() { roue8(0); translate([-5, wh_c[0], wh_c[1]]) rotate([0,90,0]) difference() { cylinder(d = 4.2, h = 40, $fn = 24); translate([1.6, -3, 0]) cube([3, 6, 40]); } } }

// v0.9 abaissée d'une balle : la colonne imprimée n'a plus de contrainte de PVC ; limite = capot de la roue à 4 bras sous la plaque du servo
col_top = 162;

// v0.9 : pas d'arrêt d'urgence, donc pas de trou Ø23 dans la planche
module dessus9() { dessus8(); translate([-100, 60, ch]) cylinder(d = 23.2, h = top_t); }

// ---------- capots (v0.9) : propres, et les câbles ne pendent plus ----------
// ---------- ESC derrière la tête (v0.9 du 8/12) ----------
// L'ESC 4-en-1 (MicoAir AM32 55A : 44 × 43,5 × 5,2 mm, 14 g, trous 30,5 × 30,5 avec silentblocs M3) bascule avec la tête :
// il est posé à plat AU-DESSUS du manchon et déborde vers l'arrière, au-dessus du coude (contrepoids derrière l'axe d'inclinaison).
// Les 9 phases vont directement aux 3 trous de la plaque arrière du cadre ; seuls 15 V + masse + 3 DShot passent la boucle d'inclinaison.
// Berceau : plancher + 2 pattes vissées par les 2 vis HAUTES de la bride du manchon (M3×12 au lieu de M3×8 : la patte de 4 mm
// se serre entre la tête de vis et la bride). Rien ne change sur la tête. Trou Ø5 au-dessus de la vis sans tête du pivot droit.
// Couvercle : dessus ajouré + côtés + arrière ajouré, ouvert à l'avant (sortie des fils vers les trous du cadre).
// 4 vis M3×18 autotaraudeuses traversent couvercle, silentblocs de l'ESC et entretoises du berceau : une seule visserie pour tout.
esc_w = 44; esc_l = 43.5; esc_t = 5.2;          // carte (x, y, épaisseur avec composants)
eb_y0 = 21; eb_y1 = 75;                         // berceau : de l'arrière (au-dessus du coude) jusqu'au plan de la bride du manchon (y 75) ; couvercle jusqu'à y 79
eb_z0 = 279;                                    // dessous du plancher (au-dessus du capteur TCRT5000, haut à z 275)
eb_x = 26;                                      // demi-largeur
esc_c = [0, eb_y0 + 4.2 + esc_l/2];             // centre de l'ESC (x, y) : y 46,95 -> 15 mm derrière l'axe
esc_z0 = eb_z0 + 2 + 5;                         // dessous de la carte (entretoises de 5 mm)
eb_ztop = esc_z0 + esc_t + 0.2 + 5.6;           // dessous du dessus du couvercle
esc_holes = [for (sx = [-1, 1], sy = [-1, 1]) [esc_c[0] + sx*15.25, esc_c[1] + sy*15.25]];
module esc9() { translate([esc_c[0] - esc_w/2, esc_c[1] - esc_l/2, esc_z0]) difference() {
    cube([esc_w, esc_l, esc_t]);
    for (h = esc_holes) translate([h[0] - esc_c[0] + esc_w/2, h[1] - esc_c[1] + esc_l/2, -1]) cylinder(d = 4, h = esc_t + 2, $fn = 20); } }
module boitier9_esc() { difference() {
    union() {
        translate([-eb_x, eb_y0, eb_z0]) cube([2*eb_x, eb_y1 - eb_y0, 2]);                               // plancher
        for (h = esc_holes) translate([h[0], h[1], eb_z0 + 1]) cylinder(d = 8, h = 6, $fn = 32);          // entretoises (5 mm au-dessus du plancher)
        for (s = [-1, 1]) {
            translate([s > 0 ? 29.5 : -37.3, 71, eb_z0 - 32]) cube([7.8, 4, 34]);                         // patte serrée sous la vis haute de la bride
            translate([s > 0 ? eb_x - 1 : -37.3, 40, eb_z0]) cube([37.3 - eb_x + 1, 35, 2]);              // bras de la patte
            hull() { translate([s > 0 ? 28.6 : -31, 71, eb_z0 - 23]) cube([2.4, 4, 1]);                   // voile de raidissement (au-dessus de la tête de vis)
                     translate([s > 0 ? 28.6 : -31, 44, eb_z0]) cube([2.4, 4, 2]); }
            translate([s*eb_x - (s > 0 ? 1.6 : 0), eb_y0, eb_z0 + 2]) cube([1.6, 46, 2]);                // rebord : guide le couvercle
        }
        translate([-eb_x, eb_y0, eb_z0 + 2]) cube([2*eb_x, 1.6, 2]);
    }
    for (h = esc_holes) translate([h[0], h[1], eb_z0 + 0.6]) cylinder(d = 2.6, h = 8, $fn = 16);       // M3 autotaraudeuses (borgnes)
    for (s = [-1, 1]) translate([s*34, 70, 252]) rotate([-90, 0, 0]) cylinder(d = 3.4, h = 6, $fn = 20);   // vis haute de la bride (M3×12)
    translate([34, 62, eb_z0 - 1]) cylinder(d = 5, h = 4, $fn = 20);                                  // accès à la vis sans tête du pivot droit
    for (i = [-1:1]) translate([i*8 - 2, eb_y0 + 6, eb_z0 - 1]) cube([4, 10, 4]);                     // aération par le dessous (arrière)
} }
module couvercle9_esc() { difference() {
    union() {
        translate([-eb_x, eb_y0, eb_ztop]) cube([2*eb_x, 79 - eb_y0, 2]);                                 // dessus (1 mm devant la plaque arrière du cadre)
        for (s = [-1, 1]) translate([s > 0 ? eb_x - 1.6 - 1.8 : -eb_x + 1.8, eb_y0 + 1.8, eb_z0 + 2.2]) cube([1.6, 66 - eb_y0 - 1.8, eb_ztop - eb_z0 - 2.2]);   // côtés (dans le rebord)
        translate([-eb_x + 1.8, eb_y0 + 1.8, eb_z0 + 2.2]) cube([2*eb_x - 3.6, 1.6, eb_ztop - eb_z0 - 2.2]);   // arrière
        for (h = esc_holes) translate([h[0], h[1], esc_z0 + esc_t + 0.2]) cylinder(d = 7, h = eb_ztop - esc_z0 - esc_t, $fn = 28);   // appuis sur les silentblocs
    }
    for (h = esc_holes) { translate([h[0], h[1], esc_z0]) cylinder(d = 3.4, h = 20, $fn = 16);
        translate([h[0], h[1], eb_ztop + 0.8]) cylinder(d = 6.4, h = 2, $fn = 24); }                    // vis M3×18, tête noyée de 1,2 mm
    for (i = [-2:2]) translate([i*8 - 1.5, esc_c[1] - 10, eb_ztop - 1]) cube([3, 20, 4]);             // fentes d'aération au-dessus des MOSFET
    for (k = [0:1]) translate([-14, eb_y0 + 1, eb_z0 + 5 + k*4]) cube([28, 4, 2]);                     // fentes arrière : l'air entre derrière, sort devant
} }
// vis du boîtier (pièce factice pour le contrôle d'interférences) : 2 × M3×12 dans les inserts de la plaque arrière, 4 × M3×18 autotaraudeuses
// (noyau Ø2,5 dans les avant-trous Ø2,6 des entretoises)
module vis9_esc() {
    for (s = [-1, 1]) translate([s*34, 0, 252]) rotate([-90, 0, 0]) { translate([0, 0, 68]) cylinder(d = 5.5, h = 3, $fn = 20); translate([0, 0, 71]) cylinder(d = 3, h = 12, $fn = 16); }
    for (h = esc_holes) translate([h[0], h[1], 0]) { translate([0, 0, eb_ztop + 0.8]) cylinder(d = 5.5, h = 1.2, $fn = 20); translate([0, 0, eb_ztop + 2 - 18]) cylinder(d = 2.5, h = 18, $fn = 16); }
}
// capot du servo d'orientation : fixe, posé sur la plaque du coude, 2 vis M3 dans les piliers ; le palonnier alu reste au-dessus.
// Ouvert côté colonne (la jupe du coude ferme l'avant).
module capot9_pan() { translate([0, pan_y, 0]) difference() {
    union() {
        translate([-21.5, -12, bear_z + 26.5]) cube([61, 26, 2]);                         // dessus
        for (x = [-21.5, 37.5]) translate([x, -12, skirt_z + 4]) cube([2, 26, bear_z + 28.5 - skirt_z - 4]);   // côtés
        translate([-21.5, 12, skirt_z + 4]) cube([61, 2, bear_z + 28.5 - skirt_z - 4]);   // arrière
    }
    translate([0, 0, bear_z + 25]) cylinder(d = 12, h = 5);                                // passage de l'axe
    for (x = [14, -48]) translate([x, 2, skirt_z]) cube([34, 20, 60]);                    // coins arrière ouverts : la tête y passe (orientation ±20°, inclinaison -15°)
    for (x = [-23, 36]) translate([x, 0, skirt_z + 20]) rotate([0, 90, 0]) cylinder(d = 3.4, h = 4, $fn = 16);   // vis M3
    translate([-23, -8, skirt_z + 4 - 1]) cube([4, 16, 12]);                               // sortie du câble du servo
} }

// ---------- plaque avant v0.9 : + 2 rails en queue d'aronde pour une face déco coulissante (cad/tete/plaque_avant_designs.scad) ----------
// La déco s'enfile par le haut et descend jusqu'à la butée (haut des rails) ; un petit bossage fait « clic » en fin de course.
// Rails à x = ±52 : l'embout de vitesse (pattes à x = ±30..44) reste montable quand on n'a pas de déco.
rail_x = 52; rail_z0 = -25; rail_z1 = 10; rail_h = 2; rail_b = 6; rail_t = 9;   // hauteur, largeur au pied, largeur en tête
module rail_queue(x, jeu = 0, z0 = rail_z0, z1 = rail_z1) translate([x, inner_y + front_t, 0]) hull() {
    translate([-rail_b/2 - jeu, -0.01, z0]) cube([rail_b + 2*jeu, 0.01, z1 - z0]);
    translate([-rail_t/2 - jeu, rail_h + jeu - 0.01, z0]) cube([rail_t + 2*jeu, 0.01, z1 - z0]); }
module front_plate() {
    difference() {
        slab(inner_y, inner_y + front_t) outline();
        slab(inner_y - 1, inner_y + front_t + 1) circle(r = 30);
        for (p = front_pts()) translate([p[0], inner_y - 1, p[1]]) rotate([-90,0,0]) {
            cylinder(d=m3, h=front_t+2, $fn=24);
            translate([0,0,front_t+1-1.8]) cylinder(d1=m3, d2=6.6, h=1.81, $fn=24);
        }
        for (p = nfc_vis) translate([p[0], inner_y - 1, p[1]]) rotate([-90,0,0]) {   // 4 vis fraisées des clips NFC (à fleur sous la déco)
            cylinder(d=m3, h=front_t+2, $fn=24);
            translate([0,0,front_t+1-1.8]) cylinder(d1=m3, d2=6.6, h=1.81, $fn=24);
        }
    }
    for (s = [-1, 1]) {
        rail_queue(s * rail_x);
        translate([s * rail_x, inner_y + front_t + rail_h - 0.4, rail_z0 + 7]) sphere(r = 1, $fn = 16);   // cran
    }
}

// ---------- lecteur NFC dans la tête : chaque face déco porte une pastille NTAG215 au dos -> programme d'entraînement ----------
// PN532 « V3 » (42,7 x 40,4 mm), à plat contre le dos de la plaque avant, dans le lobe de la roue du haut.
// Le dos de la carte (antenne) touche la plaque : pastille à ~8 mm (plaque 4 + déco 3,6 - creux), le PN532 lit à 3-5 cm.
// Tenu par 2 clips identiques (le même STL deux fois) vissés de face par 4 vis M3x8 tête fraisée, cachées sous la déco.
nfc_w = 42.7; nfc_h = 40.4; nfc_pcb = 1.6; nfc_z0 = 28.5;        // bas de la carte (z) : 8,5 mm au-dessus de la balle (le bord dépasse de 1,5 mm dans le trou)
nfc_tag = [0, nfc_z0 + 0.6 * nfc_h];                              // centre de l'antenne (moitié haute de la carte), = centre de la pastille
nfc_cx  = nfc_w/2 + 0.2;                                          // flanc intérieur des clips
nfc_cz  = rc;                                                     // clips centrés sur l'axe de la roue du haut (z = 46,5)
nfc_vis = [for (s = [-1, 1]) for (dz = [-9, 9]) [s * (nfc_cx + 3.3), nfc_cz + dz]];
module lecteur_nfc() {
    translate([-nfc_w/2, inner_y - nfc_pcb, nfc_z0]) cube([nfc_w, nfc_pcb, nfc_h]);               // carte, antenne contre la plaque
    translate([-16, inner_y - nfc_pcb - 2.6, nfc_z0 + 1.5]) cube([32, 2.61, 15]);                  // composants (moitié basse)
    translate([-10, inner_y - nfc_pcb - 1.2, nfc_z0 - 0.01]) cube([12, 1.21, 2]);                  // 4 fils soudés (3V3, GND, SDA, SCL)
}
module clip_nfc(s = 1) scale([s, 1, 1]) intersection() {
    difference() {
        union() {
            translate([nfc_cx, inner_y - 5.6, nfc_cz - 15]) cube([7, 5.6, 30]);                     // barre vissée sous la plaque
            translate([nfc_cx - 1.7, inner_y - 5.6, nfc_cz - 15]) cube([1.71, 3.8, 30]);            // lèvre qui plaque le bord de la carte
        }
        for (p = nfc_vis) if (p[0] > 0) translate([p[0], inner_y - 4.6, p[1]]) rotate([-90,0,0]) cylinder(d = 2.5, h = 5, $fn = 16);  // M3 autotaraudeuse, borgne côté dos
    }
    translate([0, inner_y - 7, nfc_cz]) rotate([-90,0,0]) cylinder(r = 30.8, h = 8, $fn = 96);    // suit la paroi du carter (rayon intérieur 32)
}
module clips_nfc() for (s = [-1, 1]) clip_nfc(s);
module clip_nfc_imp() rotate([90,0,0]) translate([0, -(inner_y - 5.6), 0]) clip_nfc();      // dos (y = 30,4) sur le plateau
