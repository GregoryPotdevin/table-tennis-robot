// =====================================================================
//  v0.9 « cardan » = v0.8 (caisse, seau, plateau, roue à 4 bras) mais la colonne et le coude sont FIXES.
//  Seule la tête bouge, sur un petit étrier :
//   - orientation : l'étrier pivote autour d'un axe vertical qui passe juste devant la sortie du coude (y = 40),
//     porté directement par le servo d'orientation (vissé en dessous, sur le support de colonne) ;
//   - inclinaison (9/12) : le servo est EMBARQUÉ sur la tête, coaxial à l'axe d'inclinaison, dans un berceau qui prolonge
//     la bride du manchon ; sa sortie est le pivot droit (palonnier alu disque vissé sur le bras droit de l'étrier).
//     À gauche, le pivot Ø8 habituel. Plus de palonnier imprimé, biellette, levier, pivot droit ni berceau sur l'étrier.
//  Plus de couronne, de roulement, de pignon, de fourche tournante. Course ±20° (±16° suffisent pour la largeur de table).
// =====================================================================
include <systeme_v8.scad>
pan_y = 40;                       // axe d'orientation (vertical) : x = 0, y = 40
// 12/12 : poteau du capteur Hall (vestige v0.4-v0.8) réduit à un MOIGNON de renfort entre le support moteur et le trou Ø16
// des fils : le moyeu frottait sur le poteau entier en vrai (2 mm de jeu dans le modèle seulement) et il barrait le trou.
// Il part maintenant 1 mm au-dessus du trou (z local 30 + 8 + 1 = 39) jusqu'au support (bracket_z0) : trou entièrement libre.
hp_z0 = 30 + 8 + 1;
module hall_post() translate([-3, -inner_y, hp_z0]) cube([6, inner_y - 19, bracket_z0 - hp_z0 + 0.01]);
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
    for (x0 = [-19, 30]) translate([x0, pan_y - 10, bear_z - 12]) cube([7, 20, pan_pattes_z - bear_z + 12]);        // piliers jusqu'aux pattes du servo
}
module servo_pan9() { translate([0, pan_y, 0]) {   // même format que le servo d'inclinaison (srv_*, voir plus bas)
    translate([-10, -10, bear_z - 12]) cube([40, 20, 38]);                                  // corps, axe à 10 mm du bout
    translate([10 - srv_pL/2, -10, pan_pattes_z]) difference() { cube([srv_pL, 20, srv_pt]);    // pattes (54,5 : x -17,25..37,25)
        for (x = [2.5, srv_pL - 2.5], y = [5, 15]) translate([x, y, -1]) cylinder(d = srv_pd, h = 5, $fn = 16); }   // 4 trous (11/12)
    translate([0,0,bear_z + 26]) cylinder(d = 6, h = 8);
    translate([0,0,bear_z + 32]) difference() { cylinder(d = 24, h = 3);                     // palonnier alu Ø24 (4 trous taraudés M3 à r = 8)
        for (a = [0:90:270]) rotate(a) translate([8, 0, -1]) cylinder(d = 3, h = 5, $fn = 16); }
} }
yb = bear_z + 35;                 // dessous de l'étrier = 183 (bear_z vaut 148)
// ---------- inclinaison (9/12) : servo embarqué sur la tête, en prise directe ----------
// Avant le 9/12 : servo sur un berceau de 3 mm en porte-à-faux à droite de l'étrier (x 50..88, 22 mm derrière l'axe)
// + parallélogramme palonnier/biellette/levier. Maintenant le servo (DS3218, 20 kg) est coaxial à l'axe (y 62, z 232) :
// corps x 44..82, y 52..72, z 202..242 (sortie à 10 mm du HAUT, corps vers le bas : retourné le 9/12 au soir), collé contre le dos de la tête ; il bascule avec elle.
// Il est tenu par le berceau du manchon (même pièce que l'oreille gauche : coaxialité garantie), pattes vissées sur 2 bossages.
// Sa sortie EST le pivot droit : le palonnier alu disque Ø20 (25 dents) est vissé par 4 vis M3 sur le disque du bras droit
// de l'étrier. Couple nécessaire ≈ 4 kg·cm (tête ≈ 0,55 kg, centre de gravité 56 mm devant l'axe) : marge ×5.
// Servo d'inclinaison au format standard 20 kg (DS3218, ZHITING...). COTES DU COMMERCE (10/12), À VÉRIFIER au pied à coulisse
// sur TON servo : tout le berceau du manchon (poche du corps, poche des pattes, 4 trous) et le modèle servo_tilt9 en découlent.
srv_L   = 40;                    // longueur du corps (dans le sens des pattes)
srv_W   = 20;                    // largeur du corps
srv_ax  = 10;                    // axe de sortie à 10 mm d'un bout du corps
srv_pL  = 54.5;                  // pattes, longueur hors-tout
srv_pt  = 2.5;                   // épaisseur des pattes
srv_e   = 49.5;                  // entraxe des trous d'une patte à l'autre
srv_e2  = 10;                    // écart des 2 trous d'une même patte
srv_pd  = 4;                     // Ø des trous des pattes (servo)
srv_poche = 55.5;                // poche des pattes dans le berceau (srv_pL + 1)
srv_x0 = 44; srv_x1 = 82;        // corps du servo (face du palonnier côté -x ; 38 mm sous la cannelure)
// ===== HAUTEUR DES PATTES : À MESURER (étape « Mesures avant d'imprimer »), valeurs actuelles NON vérifiées =====
// Pour chaque servo : distance de la face des pattes CÔTÉ CANNELURE au haut du boîtier (face d'où sort la cannelure).
// Les 3 modèles ne sont PAS d'accord entre eux (25 / 5,5 / 7,5 pour des servos du même format) : au moins deux sont
// faux. On ne corrige pas sans mesure : mets ta cote ici, relance outils/verifier.py et réimprime les pièces concernées
// (inclinaison : manchon ; orientation : coude_support ; treuil : rien, il est vissé sous la planche).
mes_tilt_pattes_haut = 8.5;      // À MESURER · servo d'inclinaison (manchon : poche et bossages des pattes) ; 8,5 = cote standard DS3218 (25 avant : inversé, PR Gemini)
mes_pan_pattes_haut  = 5.5;      // À MESURER · servo d'orientation (coude : hauteur des 2 piliers)
mes_treuil_pattes_haut = 7.5;    // À MESURER · servo treuil 35 kg (pattes sous la planche : hauteur du plateau)
srv_tab = srv_x0 + mes_tilt_pattes_haut;   // face -x des pattes (69), côté palonnier
// 9/12 (soir) : servo RETOURNÉ, sortie en haut, corps vers le bas (z 202..242) : il se cache derrière le bas de la tête
srv_cz = out_z - (srv_L/2 - srv_ax);   // centre du corps (z 222)
pan_pattes_z = bear_z + 26 - mes_pan_pattes_haut - srv_pt;   // dessous des pattes du servo d'orientation = haut des piliers (bear_z + 18)
srv_vis = [for (sz = [-1, 1], sy = [-1, 1]) [out_y + sy*srv_e2/2, srv_cz + sz*srv_e/2]];   // 10/12 : 4 trous (y, z), (±5 ; ±24,75) autour du centre du corps
srv_bh = srv_e/2 + 3.75 - srv_L/2;     // hauteur des 2 bossages du berceau (8,5) : 3,75 mm de matière autour des trous
srv_tete = true;                 // voir systeme_v4 (manchon_v4)
// ---------- étrier (10/12) : traverse de 10 mm (au lieu de 6), 20 mm de profondeur, bossage Ø26 sous les 4 vis du palonnier
// d'orientation (à r = 8 elles tombaient à moitié hors de la traverse de 16 mm) ; bras droit DÉMONTABLE (etrier9_bras) :
// entre lui et le tube du manchon il n'y a que 4 mm, ses vis ne se posent qu'à l'établi. Il se pose sur la traverse
// (tenon dans une mortaise) et s'y visse par 2 vis M3×10 verticales dans 2 inserts à chaud, accessibles par le dessus tête montée.
trav_h = 10;                     // hauteur de la traverse ; 12 toucherait le coude (bas du virage à z 195 au bord du bossage)
trav_y0 = pan_y - 10;            // traverse : y 30..50
zt = yb + trav_h;                // dessus de la traverse (193)
bd_x0 = 34;                      // face intérieure du bras droit (bras x 34..40)
bd_px = 48;                      // bout de la semelle du bras droit et de la traverse (11/12 : 48, dégage les vis des pattes du servo d'inclinaison à -15°)
bd_vis = [[44, pan_y - 5], [44, pan_y + 5]];   // 2 vis M3×10 verticales du bras droit (inserts M3 dans la traverse)
bd_ten = [34, pan_y - 6, 5, 12, 3];            // tenon sous la semelle : x, y, longueur, largeur, hauteur (11/12 : part de x 34, la face posée sur le plateau ; avant x 35 : 3 mm imprimés dans le vide)
bd_disc = 22;                                   // Ø du disque du bras droit (11/12 : 22 au lieu de 20, 2,4 mm de matière autour des 4 trous Ø3,2 à r 7 au lieu de 1,4)
module etrier9() { difference() { etrier9_plein();
    translate([-43, out_y, out_z]) rotate([0,90,0]) cylinder(d = 8.3, h = 20, center = true, $fn = 40);   // palier gauche Ø8,3 : le pivot y est BLOQUÉ par la vis sans tête ; c'est l'oreille du manchon qui tourne dessus
    translate([-43, out_y, out_z + 3]) cylinder(d = 2.5, h = 10, $fn = 16);                                 // 10/12 : vis sans tête M3×5 qui bloque le pivot gauche (tarauder M3)
} }
module etrier9_plein() {
    difference() {
        union() { translate([-48, trav_y0, yb]) cube([bd_px + 48, 20, trav_h]);                // traverse (sur le palonnier du servo d'orientation)
                  translate([0, pan_y, yb]) cylinder(d = 26, h = trav_h - 3, $fn = 64);               // bossage Ø26 : les 4 trous à r = 8 sont entiers (3,4 mm de matière)
                  translate([0, pan_y, zt - 3]) cylinder(d1 = 26, d2 = 22, h = 3, $fn = 64); }    // chanfrein 2 × 3 : le bas du virage du coude passe à plus de 2 mm du bord
        translate([0, pan_y, yb - 1]) cylinder(d = 7, h = trav_h + 2);                          // accès à la vis centrale du servo d'orientation
        for (a = [0:90:270]) translate([0, pan_y, yb - 1]) rotate(a) translate([8, 0, 0]) cylinder(d = 3.2, h = trav_h + 2, $fn = 16);   // 4 vis M3×12 dans le palonnier alu
        translate([bd_ten[0] - 0.15, bd_ten[1] - 0.15, zt - bd_ten[4]]) cube([bd_ten[2] + 0.3, bd_ten[3] + 0.3, bd_ten[4] + 0.01]);   // mortaise du tenon du bras droit
        for (p = bd_vis) translate([p[0], p[1], zt - 6]) cylinder(d = 4, h = 6.01, $fn = 24);   // 2 inserts M3 à chaud (6 mm de profondeur)
    }
    translate([0, pan_y, yb]) arc9(11, pt_r1 + 0.5, pt_a + 22, 4);                               // languette d'appui (9/12) : arc qui passe 0,5 mm au-dessus du patin PTFE du coude
    hull() { translate([-47, trav_y0, yb]) cube([8, 20, trav_h]); translate([-47, out_y - 8, out_z - 12]) cube([8, 8, 4]); }   // bras gauche (20 mm de profondeur à la base)
    translate([-43, out_y, out_z]) rotate([0,90,0]) cylinder(d = 18, h = 8, center = true);     // palier du pivot gauche
}
// bras droit démontable (10/12) : semelle x 34..54 posée sur la traverse (tenon 8 × 12 × 3 dans la mortaise), 2 vis M3×10
// verticales à x 48 (têtes en haut, accessibles tête montée : rien au-dessus à y 35..45) ; disque Ø20 sous le palonnier alu.
// Sous z 199 (haut de la semelle) le bras reste à y < 50 : les vis basses des pattes du servo (y 57 et 67, z 197) restent accessibles.
module etrier9_bras() difference() {
    union() {
        translate([bd_x0, trav_y0, zt]) cube([bd_px - bd_x0, 20, 6]);                          // semelle
        translate([bd_ten[0], bd_ten[1], zt - bd_ten[4]]) cube([bd_ten[2], bd_ten[3], bd_ten[4] + 0.01]);   // tenon
        hull() { translate([bd_x0, trav_y0, zt]) cube([6, 20, 6]); translate([bd_x0, out_y, out_z]) rotate([0,90,0]) cylinder(d = bd_disc, h = 6, $fn = 48); }   // bras x 34..40, disque Ø22
    }
    for (a = [45:90:315]) translate([bd_x0 - 1, out_y + 7*cos(a), out_z + 7*sin(a)]) rotate([0,90,0]) cylinder(d = 3.2, h = 8, $fn = 16);   // 4 vis du palonnier alu
    translate([bd_x0 - 1, out_y, out_z]) rotate([0,90,0]) cylinder(d = 6, h = 8, $fn = 24);     // tête de la vis centrale du servo
    for (p = bd_vis) translate([p[0], p[1], zt - 1]) cylinder(d = 3.4, h = 8, $fn = 20);        // 2 vis M3×10 vers les inserts de la traverse
}
module etrier9_bras_imp() translate([out_z, -out_y, -bd_x0]) rotate([0, -90, 0]) etrier9_bras();   // couché sur sa face intérieure (x 34) : tenon et semelle de côté, sans supports
module servo_tilt9() difference() {   // repère monde, tête à 0° (il bascule avec la tête)
    union() { translate([srv_x0, out_y - srv_W/2, srv_cz - srv_L/2]) cube([srv_x1 - srv_x0, srv_W, srv_L]);        // corps
              translate([srv_tab, out_y - srv_W/2, srv_cz - srv_pL/2]) cube([srv_pt, srv_W, srv_pL]); }            // pattes
    for (v = srv_vis) translate([srv_tab - 1, v[0], v[1]]) rotate([0,90,0]) cylinder(d = srv_pd, h = srv_pt + 2, $fn = 16);
}
module palonnier9() difference() {    // palonnier alu disque Ø20, 25 dents (achat) : vissé sur le bras droit de l'étrier
    union() { translate([40, out_y, out_z]) rotate([0,90,0]) cylinder(d = 20, h = 2.5, $fn = 48);
              translate([42.5, out_y, out_z]) rotate([0,90,0]) cylinder(d = 6, h = 1.5, $fn = 24); }   // moyeu cannelé
    for (a = [45:90:315]) translate([39, out_y + 7*cos(a), out_z + 7*sin(a)]) rotate([0,90,0]) cylinder(d = 3, h = 5, $fn = 16);
}
module axe9() translate([-40, out_y, out_z]) rotate([0,90,0]) cylinder(d = 8, h = 18, center = true);   // pivot gauche seul
// berceau du servo, partie du manchon (repère tête : y_tête = y - 124, z_tête = z - 232). Plaque plaquée contre la
// plaque arrière, qui prolonge la bride vers la droite (x 41..82, z -38..18 ; 5 mm d'épaisseur, 6,5 derrière le servo), + 2 bossages au-dessus et au-dessous du corps.
// 10/12 : 4 trous Ø2,6 (2 par patte, M3 autotaraudeuses) au lieu de 2, poche des pattes de 55,5 ; bossages de 8,5 centrés sur les trous.
// Une goulotte (16 × 5,5) dans la plaque laisse monter les 3 phases du moteur bas droit depuis leur trou Ø16 (x 55,3, z 2,7).
module berceau9() {
    translate([41, -49, -38]) cube([srv_x1 - 41, 5, 56]);                                    // prolonge la bride (même épaisseur)
    translate([srv_x0, -50.5, -38]) cube([srv_x1 - srv_x0, 6.5, 56]);                        // 1,5 mm de plus derrière le servo (le palonnier passe à 2 mm)
    for (z = [srv_cz - out_z - srv_L/2 - srv_bh, srv_cz - out_z + srv_L/2]) translate([srv_tab + srv_pt, -72, z]) cube([7, 28, srv_bh]);   // bossages des pattes
}
module berceau9_vide() {
    translate([srv_x0 - 0.3, out_y - srv_W/2 - 0.3 - head_y, srv_cz - out_z - srv_L/2 - 0.3]) cube([srv_x1 - srv_x0 + 0.6, srv_W + 0.6, srv_L + 0.6]);
    translate([srv_tab - 0.2, out_y - srv_W/2 - 0.3 - head_y, srv_cz - out_z - srv_poche/2]) cube([srv_pt + 0.4, srv_W + 0.6, srv_poche]);
    for (v = srv_vis) translate([srv_tab + 2, v[0] - head_y, v[1] - out_z]) rotate([0,90,0]) cylinder(d = 2.6, h = 10, $fn = 16);   // M3 autotaraudeuses
    translate([55.27 - 8, -49.1, 2.73 - 8]) cube([16, 5.2, 50]);                                 // goulotte des phases du moteur bas droit (11/12 : 5,2 de profondeur, peau de 1,4 mm côté servo au lieu de 1)
}
// ---------- vis factices (11/12) : TOUTES par vis_m3, qui dessine la vis (tige + tête) ET l'annonce (echo « VIS; ») ----------
// p = point d'appui sous la tête (pour une fraisée : la face affleurante), u = sens tête -> pointe, L = longueur nominale
// (fraisée : tête comprise, comme dans le commerce). outils/ctrl_vis.py relit ces échos : longueur en prise, marge en fond de trou,
// matière autour du trou, accès de la clé, et cohérence avec les « M3×NN » de la notice. Coordonnées MONDE (tête au neutre).
function vis_rot(u) = [0, acos(u[2] / norm(u)), atan2(u[1], u[0])];
module vis_m3(nom, p, u, L, tete = "cyl", d = 2.9) {
    echo(str("VIS;", nom, ";", p[0], ",", p[1], ",", p[2], ";", u[0], ",", u[1], ",", u[2], ";", L, ";", tete));
    translate(p) rotate(vis_rot(u)) {
        if (tete == "fraisee") { cylinder(d1 = 6, d2 = 2.9, h = 1.65, $fn = 24); cylinder(d = d, h = L, $fn = 16); }
        else {
            cylinder(d = d, h = L, $fn = 16);
            if (tete == "cyl") translate([0, 0, -3]) cylinder(d = 5.5, h = 3, $fn = 20);          // ISO 4762 (BTR)
            if (tete == "bombee") translate([0, 0, -1.65]) cylinder(d = 5.7, h = 1.65, $fn = 20); // ISO 7380
        }
    }
}
function en_t(q) = [q[0], head_y + q[1], out_z + q[2]];          // repère tête -> monde (tête au neutre)
function rot_y(q, a) = [q[0]*cos(a) + q[2]*sin(a), q[1], -q[0]*sin(a) + q[2]*cos(a)];
// palonnier alu Ø20 du servo d'inclinaison : 4 × M3×10 tête bombée (11/12 ; M3×8 avant : 2 mm de filet), têtes côté manchon (x 34),
// à travers le bras droit (6) dans le palonnier (2,5, taraudé). Pointe à x 44 = boîtier du servo : à mesurer (épaisseur du
// palonnier, trous débouchants ou non ; s'ils sont borgnes ou si la vis touche le servo, raccourcir).
vis_palonnier_L = 10;
module vis9_palonnier() for (a = [45:90:315]) vis_m3("palonnier inclinaison", [bd_x0, out_y + 7*cos(a), out_z + 7*sin(a)], [1, 0, 0], vis_palonnier_L, "bombee");
// pattes du servo d'inclinaison : 4 × M3×10 autotaraudeuses (tête cylindrique), têtes côté palonnier (x srv_tab)
module vis9_servo() for (v = srv_vis) vis_m3("pattes servo inclinaison", [srv_tab, v[0], v[1]], [1, 0, 0], 10, "cyl", 2.5);
// vis de l'étrier : 4 × M3×14 tête bombée (11/12 ; M3×12 avant : 2 mm de filet) à travers le bossage (10) dans le palonnier
// alu Ø24 (3, taraudé) : pointe 1 mm sous le palonnier, 5 mm au-dessus du boîtier du servo ; 2 × M3×10 du bras droit dans les inserts.
module vis9_etrier() {
    for (a = [0:90:270]) vis_m3("etrier sur palonnier orientation", [8*cos(a), pan_y + 8*sin(a), zt], [0, 0, -1], 14, "bombee");
    for (p = bd_vis) vis_m3("bras droit sur traverse", [p[0], p[1], zt + 6], [0, 0, -1], 10, "cyl");
}
// ---------- v0.9 simplifiée : 2 pièces seulement pour toute la partie fixe ----------
// 1) pied-colonne imprimé d'un bloc (plus de tube PVC) ; 2) coude + support du servo d'orientation d'un bloc.
colp_top = col_top - 6;          // haut de la colonne imprimée = début du canal du coude (196)
skirt_z = bear_z - 16;           // bas de la jupe = niveau de la plaque du servo (172)
pied_pattes = [150, 210, 300];
// 11/12 : entrée de la balle dans le pied OBLONGUE vers le haut (Ø43 de z 45 à z 45 + pied_ent_dz). Avant : Ø43 centré à z 45 seulement,
// alors que l'axe de la goulotte arrive à z 55,5 sur la face du pied (y -29,3) : une balle de r 20,3 ne passait pas (espace libre
// maxi 15,7 mm entre y -45 et -18, contrôle « passage de balle », ctrl_balle.py). L'oblong garde la goulotte telle quelle (la balle
// du trou reste au-dessus de la paroi des alvéoles) et absorbe ±2 mm de position de la goulotte ; la balle retombe à z 45 dans le pied.
pied_ent_dz = 15;
// 26/12 : pied9(crochet = true) = pied de la v0.9 pour la roue à crochets (roue9). Sans paramètre = ancien pied, gardé pour v0.9g et v0.10, où la
// roue à crochets ne passe pas encore ctrl_montee.py ; leur ancienne roue (roue8) n'y monte PAS les balles : ne pas imprimer leur roue ni leur pied.
pied_ent_bas = 1.5;              // bas de l'entrée au ras du fond de la chambre (z 25 ; 23,5 avant : la balle se calait dans ce creux, loin de la roue)
// 27/12 : rampe plus haute et plus large (z 60 à 126). Une balle prise en route par le bout d'un bras (centre y -16) monte avec lui : avant, elle
// se coinçait sous le bord de l'entrée, hors du plan x = 0 (calcul 3D, outils/ctrl_file3d.py). Il faut AUSSI dégager la goulotte (bouche9) et la planche (dessus9).
rp_y = -16; rp_z = 60; rp_d = 46; rp_h = 126; rp_e = 32; rp_r = 30.4; rp_z0 = 74; rp_z1 = 122;
// 29/12 : réglages d'essai (essais/contact3d_coude/crible.py). Valeurs ci-dessous = forme du 27/12 inchangée ; aucune variante essayée ne passe les deux contrôles.
// rp_sx : rampe élargie de côté ; rp_L, rp_w : fenêtre droite (haut, demi-largeur ; 0 = sans) ; rp_h = 0 : pas de rampe
rp_sx = 1; rp_L = 0; rp_w = 16;
pc_d = 44;                      // alésage du pied (chambre et colonne)
fe_y = -5; fe_z = 3;             // fente des bras : bout côté goulotte, bas
module rampe9() hull() { translate([0, rp_y, rp_z]) scale([rp_sx, 1, 1]) sphere(d = rp_d, $fn = 96); translate([0, 0, rp_h]) sphere(d = pc_d - 0.5, $fn = 96); }
// surépaisseur au dos de la rampe (r 29 -> 32, chanfreins à 45°) : la paroi y serait trop mince ; elle passe dans la fente de la planche
module renfort9() intersection() { translate([-24, -40, rp_z0]) cube([48, 40, rp_z1 - rp_z0]);
    union() { translate([0, 0, rp_z0]) cylinder(r1 = 28, r2 = rp_e, h = rp_e - 28, $fn = 96); translate([0, 0, rp_z0 + rp_e - 28]) cylinder(r = rp_e, h = rp_z1 - rp_z0 - 2*(rp_e - 28), $fn = 96);
              translate([0, 0, rp_z1 - rp_e + 28]) cylinder(r1 = rp_e, r2 = 28, h = rp_e - 28, $fn = 96); } }
// bord franc : partout où la rampe laisserait moins de rp_e - rp_r = 1,6 mm de paroi, la paroi est enlevée (sinon arête fine, refusée par ctrl_impression)
module bouche_pied9() rotate([90, 0, 0]) translate([0, 0, 14]) linear_extrude(40) offset(delta = 0.2) projection() rotate([-90, 0, 0]) intersection() { rampe9();
    translate([-40, -40, 40]) cube([80, 40, 90]); difference() { cylinder(d = 2*rp_r + 0.4, h = 200, $fn = 128); translate([0, 0, -1]) cylinder(d = 2*rp_r, h = 202, $fn = 128); } }
fd_z = 25;                       // fond de la chambre
fl_t = 0; fl_z = 21;             // fond en pente continue (tangente) vers la roue, hauteur du fond en y = 0
module fond_pied9() intersection() {
    union() { translate([0, 0, 8]) cylinder(d = pc_d, h = 60); translate([-22, -35, 8]) cube([44, 31, cham_z + pied_ent_dz - 8]); }
    union() { a = atan(fl_t); translate([0, 0, fl_z + 21.5/cos(a)]) rotate([-a, 0, 0]) hull() for (z = [0, 60]) translate([0, 0, z]) rotate([90, 0, 0]) cylinder(d = 43, h = 100, center = true, $fn = 96); }
    translate([-40, -60, 0]) cube([80, 100, cham_z + pied_ent_dz]);
}
module pied9(crochet = false) { difference() {
    union() { if (crochet && rp_h > 0) renfort9(); translate([0,0,foot_bot]) cylinder(d = 58, h = min(foot_top, skirt_z - 1) - foot_bot); cylinder(d = 52, h = colp_top);
        for (a = pied_pattes) hull() { cylinder(d = 52, h = 5); rotate(a) translate([40, 0, 0]) cylinder(d = 14, h = 5); }   // 3 pattes vissées au fond de la caisse
        translate([25, -3, skirt_z + 2]) cube([3, 6, colp_top - skirt_z - 2]); }          // languette : le coude ne peut se monter que dans un sens et ne tourne jamais
    if (crochet && fl_t > 0) fond_pied9();
    translate([0,0,crochet && fl_t > 0 ? cham_z : crochet ? fd_z : floor8]) cylinder(d = crochet ? pc_d : col_id, h = colp_top);                            // chambre + pile, d'un seul trait
    for (y = [-8, 8]) translate([-20, y, skirt_z + 12]) rotate([0,-90,0]) cylinder(d = 2.6, h = 10, $fn = 16);   // 2 vis M3 de blocage (taraudées)
    hull() for (dz = [crochet ? (fl_t > 0 ? pied_ent_dz - 0.01 : pied_ent_bas) : 0, pied_ent_dz]) translate([0,-19.5,cham_z + dz]) rotate([90,0,0]) cylinder(d = 43, h = 31, center = true);   // entrée de la balle : oblong Ø43 de z 45 (46,5 avec crochet) à 60 (11/12) ; jusqu'à y -4 : plus de voile de 1 mm contre la fente des bras
    if (crochet && rp_h > 0) rampe9();
    if (crochet && rp_L > 0) translate([-rp_w, -45, cham_z + 15]) cube([2*rp_w, 45, rp_L - cham_z - 15]);
    if (crochet && rp_h > 0) bouche_pied9();
    translate([-4.5, crochet ? fe_y : -4, crochet ? fe_z : 3]) cube([9, crochet ? 36 - fe_y : 40, 100]);                                             // fente des bras (la roue descend jusqu'à z 5)
    translate([-10, wh_c[0], wh_c[1]]) rotate([0,90,0]) cylinder(d = 16, h = 60);
    translate([eq_x0 - 0.3, eq_y0 - 0.3, -1]) cube([30 - eq_x0 + 0.3, eq_y1 - eq_y0 + 0.6, 5.3]);   // logement du tenon de l'équerre (fermé côté -x : butée)
    translate([-1, eq_y1 - 0.3, -1]) cube([26, 32, 5.3]);                                     // dégagement pour la semelle de l'équerre
    for (a = pied_pattes) rotate(a) translate([40, 0, -1]) { cylinder(d = 4.5, h = 10, $fn = 20); translate([0, 0, 4.2]) cylinder(d1 = 4.5, d2 = 9, h = 2.3, $fn = 20); }   // vis à bois 4×12 (4×15 max) fraisées
} }
// coude (10/12) : canal Ø43 (41,6 avant ; le tube droit de la tête reste à 41,6) pour que la plus grosse balle passe le virage sans
// frotter ; paroi 2,2 mm (Ø ext. 47,4). Pilier droit soudé à la paroi droite : le trou Ø2,6 de la patte du servo (x 34,75)
// a 4,45 mm de matière côté +x (0,95 avant) ; paroi droite reculée de 1 mm (x 38,5..40,5) : 1,25 mm de jeu au bout des pattes.
coude_id = 43; coude_od = 47.4;
pd_x1 = 40.5;                    // face extérieure de la paroi droite du servo d'orientation
module coude9b() { difference() {
    union() {
        tube_path(ELB, coude_od, coude_id);
        translate([0,0,skirt_z]) cylinder(d = 60, h = col_top + 6 - skirt_z);             // jupe emboîtée sur le haut de la colonne
        translate([0,0,skirt_z]) hull() { cylinder(d = 60, h = 4); translate([-21.5, pan_y - 12, 0]) cube([62, 26, 4]); }   // plaque du servo (x -21,5..40,5)
        translate([-19, pan_y - 10, skirt_z + 4]) cube([8, 20, pan_pattes_z - skirt_z - 4]);                              // pilier gauche (11/12 : x -19..-11, 2,45 mm de matière côté servo autour du trou Ø2,6 ; 1,45 avant)
        translate([31, pan_y - 10, skirt_z + 4]) cube([pd_x1 - 31, 20, pan_pattes_z - skirt_z - 4]);                     // pilier droit soudé à la paroi droite (10/12 : 0,95 mm de paroi avant ; 11/12 : face à x 31, +1 mm de jeu côté corps du servo)
        parois9_pan();                                                                      // ex-capot du servo d'orientation, d'un bloc avec le coude (9/12)
        patin9();
        intersection() { translate([0, pan_y - 12, out_z - 2]) rotate([-90,0,0]) cylinder(d = 54, h = 10); translate([-100, -100, 0]) cube([200, pan_y - 4 + 100, 400]); }
    }
    translate([0,0,skirt_z - 1]) cylinder(d = 52.4, h = colp_top - skirt_z + 1);          // la colonne s'emboîte sur 24 mm
    translate([24.5, -3.4, skirt_z - 1]) cube([4, 6.8, colp_top - skirt_z + 1]);           // rainure de la languette
    for (x = [-14.75, 34.75], y = [pan_y - 5, pan_y + 5]) translate([x, y, pan_pattes_z - 14]) cylinder(d = 2.6, h = 20, $fn = 16);   // vis des pattes du servo (M3 autotaraudeuses)
    for (y = [-8, 8]) translate([-24, y, skirt_z + 12]) rotate([0,-90,0]) cylinder(d = 3.4, h = 10, $fn = 16);   // passage des 2 vis M3
    translate([-30, pan_y - 8, skirt_z + 4 - 1]) cube([11, 16, 12]);                                // sortie du câble du servo (paroi gauche) ; 11/12 : jusqu'au bord de la plaque (plus d'ailette de 1 mm)
    translate([0,0,colp_top - 0.01]) cylinder(d1 = col_id, d2 = coude_id, h = 3);
    for (i = [0:len(ELB)-2]) hull() { translate([0, ELB[i][0], ELB[i][1]]) sphere(d = coude_id, $fn = 32); translate([0, ELB[i+1][0], ELB[i+1][1]]) sphere(d = coude_id, $fn = 32); }
    translate([0, pan_y - 13, out_z - 3]) rotate([-90,0,0]) cylinder(d1 = coude_id, d2 = 50, h = 11.1);
    translate([-100, pan_y - 2, out_z - 34]) cube([200, 200, 200]);                                  // le coude s'arrête avant l'axe d'orientation
} }

// pièces d'impression supplémentaires
// Goulotte (10/12) : coude haut remonté (z 77 -> 96) et coude bas (58 -> 66), arasée sous le fond du seau (z 99,5).
// But : file pleine au repos, la balle du trou dépasse assez dans le seau pour que la paroi d'une alvéole (z 109,5..117,5)
// la prenne SOUS son équateur : elle est soulevée et repart dans le seau au lieu d'être coincée.
// Calcul (outils/file_balles.py, file posée au plus bas, sans frottement = pire cas) : centre de la balle du trou
// à z 120,2 (balle Ø40) / 122,0 (Ø40,5), soit 2,7 / 4,5 mm au-dessus du haut de la paroi (avant : 110,3 / 111,7 : coincée).
// Pentes : 42° (haut) et 29° (bas, 21° avant).
// OPTION capteur « goulotte pleine » (TCRT5000) : patin + fenêtre + trou de vis toujours imprimés sur le flanc +x,
// face à la 3e balle de la file (celle qui est juste sous la balle du trou) ; le capteur lui-même est facultatif.
fp_c = [0, -66.6, 80.4]; fp_a = -42;           // point visé (4 mm sous le centre de la 3e balle, le long de la goulotte : la carte reste sous la planche) ; pente du tronçon
module fp_frame() translate(fp_c) rotate([fp_a, 0, 0]) children();   // repère : x = visée (vers -x), y le long de la goulotte (vers le bas, côté colonne), z normal
// 11/12 : béquille sous le bout bas de la goulotte, posée sur le fond de la caisse (z 0, comme les pattes du pied) : la goulotte
// est tenue en hauteur (avant : rien ne la portait, elle pouvait descendre de ≈ 2 mm jusqu'à l'arête de la fente de la planche).
goul_beq = [-5, -46, 10, 8];     // x, y, largeur (x), profondeur (y) ; de z 0 jusque dans le tube
CHb = CH;                         // axe de la goulotte de la v0.9
module goulotte9b() { tube3(CHb, 50, 44); }
module goulotte9(bouche = false) { C = bouche ? CHb : CH; difference() { union() { if (bouche) flancs9(); if (bouche && CHb != CH) goulotte9b(); else goulotte5();
        fp_frame() translate([19, -5.5, -9]) cube([11, 25.5, 18]);                  // patin du capteur (option)
        translate([goul_beq[0], goul_beq[1], 0]) cube([goul_beq[2], goul_beq[3], 42]);     // béquille (11/12)
        translate([0, bowl_y + pocket_r, floor_z - 30]) cylinder(d = 50, h = 26.5); }   // 11/12 : manchon Ø50 autour de l'ouverture Ø44 (le coude haut n'y laissait que 0,75 mm de paroi)
    translate([0, bowl_y + pocket_r, floor_z - 30]) cylinder(d = 44, h = 40);      // ouverture sous le trou du seau (refaite après le manchon)
    translate([0, 0, -1]) cylinder(d = 58.6, h = 160);
    translate([-50, -130, 99.5]) cube([100, 120, 40]);                         // arasée sous le fond du seau
    translate([25.5, -90, 89.5]) cube([20, 40, 20]);                           // le patin s'arrête sous la planche
    for (i = [0:len(C)-2]) hull() { translate(C[i]) sphere(d = 44, $fn = 24); translate(C[i+1]) sphere(d = 44, $fn = 24); }   // le patin ne mord pas dans l'alésage
    fp_frame() { translate([20, -4, -5.5]) cube([10.5, 8, 11]);               // fenêtre du TCRT5000 (sa face affleure l'alésage : 2 mm de la balle)
                 translate([21, 14, 0]) rotate([0, 90, 0]) cylinder(d = 2.6, h = 12, $fn = 16); }   // vis M3 du module (autotaraudeuse)
    translate([0, 0, col_bot - 1]) cylinder(d = col_id, h = 100);
    if (bouche) bouche9();
} }
// 27/12 : toit de la goulotte enlevé côté pied (le fond et les flancs ne changent pas) ; à limer sur une goulotte déjà imprimée. v0.9 seulement : goulotte9(bouche = true), dessus9(bouche = true)
// Le tronçon bas devient une gouttière en U : fond rond d'origine, flancs droits (44 mm entre eux, 3 mm d'épaisseur) jusqu'à 14 mm au-dessus de
// l'axe. Pas de flancs arrondis plus courts : une balle soulevée s'y posait sur les deux lèvres (41 mm) et la file s'arrêtait sans effort.
// Le toit s'arrête à y ≈ -40 (bo_y) : 15 mm plus en arrière, la balle suivante montait et la file faisait un arc-boutant à frottement 0,5.
bo_y = -3; bo_h = 14;
module en_bouche9() translate(CHb[1]) rotate([CHb == CH ? -29.4 : -atan((CHb[1][2] - CHb[2][2])/32), 0, 0]) children();
module bouche9() en_bouche9() { translate([-22, bo_y, 0]) cube([44, 90, 60]); translate([-30, bo_y, bo_h]) cube([60, 90, 60]); }
module flancs9() en_bouche9() translate([-25, bo_y, -4]) cube([50, 60, bo_h + 4]);
module capteur_goulotte9() fp_frame() {                                          // module TCRT5000 (carte 14 x 32, TCRT à un bout) : OPTION
    translate([30, -6, -7]) cube([1.6, 32, 14]);                                 // carte, le long de la goulotte vers le bas (côté colonne)
    translate([22.5, -3.5, -5]) cube([7.5, 7, 10]);                              // TCRT
    translate([31.6, 20, -4]) cube([8, 6, 8]);                                   // connecteur
    translate([22, 14, 0]) rotate([0, 90, 0]) cylinder(d = 2.5, h = 11.5, $fn = 16);   // vis M3 x 10 (pièce factice)
}
// équerre du moteur (9/12) : plus de vis à bois ; son tenon (4 mm) se glisse dans le logement sous le pied (fermé côté -x),
// le pied vissé au fond le serre, la roue engagée dans la fente du pied l'empêche de ressortir côté +x.
// Repère de la pièce : posée en (20, 22, 0) dans l'assemblage.
eq_x0 = -12; eq_y0 = 8; eq_y1 = 22;            // tenon (repère monde) : x -12..24, y 8..22, z 0..4
module equerre9() { difference() { union() { cube([4, 30, wh_c[1] + 12]); translate([-15.5, 0, 0]) cube([19.5, 30, 4]);   // semelle (s'arrête à 4,5 mm de la roue)
        translate([eq_x0 - 20, eq_y0 - 22, 0]) cube([24 - eq_x0, eq_y1 - eq_y0, 4]); }      // tenon
    translate([-1, wh_c[0] - 22, wh_c[1]]) rotate([0,90,0]) cylinder(d = 11, h = 6);
    for (dz = [-8.5, 8.5]) translate([-1, wh_c[0] - 22, wh_c[1] + dz]) rotate([0,90,0]) cylinder(d = 3.2, h = 6, $fn = 16); } }
// roue d'alimentation (26/12) : bout de bras en crochet relevé. L'ancien bras droit (roue8, gardé pour la v0.8) poussait la balle à 45°
// vers la goulotte : elle se coinçait entre le bras et le haut de l'entrée du pied. Ici la balle est portée par le bout du crochet, presque
// à la verticale, sur toute la montée. v0.9 seulement, avec pied9(crochet = true) :
// passe ctrl_montee.py (coude 38 / +1,5, bout 37,5 / +6,8, rayon hors tout 40,8). Ne pas retoucher sans relancer ce contrôle.
br_n = 4; br_c = [38, 1.5]; br_b = [37.5, 6.8];   // coude et bout du bras (rayon, hauteur)
module bras9() { rb = 2.8; rc = 2.5;
    module c(y, z, r) translate([0, y, z]) rotate([0,90,0]) cylinder(r = r, h = 6, center = true, $fn = 48);
    hull() { c(0, 0, 5); c(-br_c[0], br_c[1], rb); }
    hull() { c(-br_c[0], br_c[1], rb); c(-br_b[0], br_b[1], rc); } }
module roue9(a = 0) { translate([0, wh_c[0], wh_c[1]]) rotate([a,0,0]) {
    rotate([0,90,0]) cylinder(d = 14, h = 6, center = true);
    rotate([0,90,0]) cylinder(d = 9, h = 24);                                                // moyeu jusqu'au moteur
    for (k = [0:br_n-1]) rotate([k*360/br_n,0,0]) bras9(); } }
module roue9_imp() { difference() { roue9(0); translate([-5, wh_c[0], wh_c[1]]) rotate([0,90,0]) difference() { cylinder(d = 4.2, h = 40, $fn = 24); translate([1.6, -3, 0]) cube([3, 6, 40]); } } }

// v0.9 abaissée d'une balle : la colonne imprimée n'a plus de contrainte de PVC ; limite = capot de la roue à 4 bras sous la plaque du servo
col_top = 162;

// ---------- socle v0.9 du 9/12 : chambre et roue 32 mm plus bas, plus de cales, seau avancé de 25 mm ----------
// - Chambre (centre de la balle) à z 45 au lieu de 77, roue à 4 bras centrée à z 45 : elle passe sous la planche
//   (haut à z 85, planche à 90) -> plus de fente dans la planche ni de capot de roue. Le bloc plein sous la chambre fond de 32 mm.
// - Plus de cales : le seau est posé sur la planche (fond à 100, intérieur à 103), 32 mm plus bas ; la goulotte aussi.
// - Seau avancé de 25 mm (centre y -153 au lieu de -178) : 8 mm devant la jupe du coude ; planche 380 au lieu de 405.
// - Servo treuil vissé SOUS la planche (pattes contre le dessous, 4 vis), le plateau posé sur son palonnier, 6,5 mm au-dessus du fond du seau.
// Valeurs écrites en dur (voir le piège des variables redéfinies, systeme_v7).
cham_z = 45; floor8 = 25; wh_c = [32, 45];
riser = 0; bowl_y = -153; floor_z = 103; top_y0 = -275;
plat9_z = 109.5;                                  // dessous du plateau = haut du palonnier du servo treuil
CH = [[0, -81, 96], [0, -48, 66], [0, -16, 48]];  // goulotte (10/12, coudes remontés) : sous le trou du seau (y = bowl_y + 72) -> entrée de la chambre
// seau (le tien) : comme en v0.7, + chanfrein de 2 mm × 45° sur le bord du trou Ø44, côté dessus (fraise conique ou cutter) :
// la balle soulevée par la paroi d'une alvéole remonte sans accrocher l'arête.
// 11/12 : + cône de seau_ch_bas × 45° sous le trou Ø44 (Ø52 dessous, Ø46 au ras du dessus ; même fraise conique, par-dessous). Sans lui, la balle
// qui quitte le trou pour la pente à 42° de la goulotte (coude haut à z 96, 4 mm sous le fond du seau) touche l'arête avant du dessous
// du trou : passage libre maxi r 19,7 pour une balle de r 20,3 (contrôle « passage de balle » à vraies parois, ctrl_balle.py).
seau_ch_bas = 4;
module seau9() { difference() { seau(); translate([0, bowl_y + pocket_r, ch + top_t + riser + 1]) cylinder(d1 = 44, d2 = 48.02, h = 2.01, $fn = 64);
    translate([0, bowl_y + pocket_r, ch + top_t + riser - 0.01]) cylinder(d1 = 44 + 2*seau_ch_bas + 0.02, d2 = 44, h = seau_ch_bas + 0.01, $fn = 64); } }
module moteur_alim9() servo_treuil([0, bowl_y, ch + mes_treuil_pattes_haut]);   // pattes (2,5 mm) contre le dessous de la planche
// planche du dessus : 264 × 380 ; trous : pied Ø62, goulotte, servo treuil 21 × 41, passe-fil Ø16 À DROITE (côté platine)
pf9 = [45, 40];                                   // passe-fil du faisceau
module dessus9(bouche = false) { translate([0,0,ch]) difference() {
    translate([-cx-cw, top_y0, 0]) cube([2*(cx+cw), cy1+cw-top_y0, top_t]);
    translate([0,0,-1]) cylinder(d = 62, h = top_t+2);                                   // pied-colonne
    hull() { translate([0, bowl_y + 72, -1]) cylinder(d = 54, h = top_t+2); translate([0, bouche ? -20 : -62, -1]) cylinder(d = 54, h = top_t+2); }   // départ de la goulotte ; 27/12 : le pont de 4 mm entre les deux trous disparaît (une balle qui monte s'y coinçait)
    translate([-10.5, bowl_y-30.5, -1]) cube([21, 41, top_t+2]);                          // servo treuil (vissé dessous)
    translate([pf9[0], pf9[1], -1]) cylinder(d = 16, h = top_t+2);                        // passe-fil du faisceau
} }
// tiroir de la batterie (9/12) : la façade pleine de 15 mm devient une plaque de 3 mm à fleur de la paroi
// + un rebord de 2 mm qui la centre dans l'ouverture (152 × 87,5, jeu 0,5) ; même berceau, même languette.
module tiroir9() { translate(bat7_p + [-3, -3, -3]) difference() {
    union() {
        cube([26.5+6, 145, 30]);                                                         // berceau
        translate([26.5+6, 0, 0]) cube([cw - 3, 145, 3]);                                 // fond prolongé jusqu'à la façade
        translate([26.5+6, -1.5, 0]) difference() { cube([cw - 3, 151, 86.5]); translate([-1, 2, 2]) cube([cw, 147, 82.5]); }   // rebord de centrage
        translate([26.5+3+cw, -1.5, 0]) cube([3, 151, 86.5]);                               // façade 3 mm
        translate([26.5+3+cw, 60, 40]) cube([8, 25, 12]);                                 // languette
    }
    translate([3, 3, 3]) cube([26.5, 139, 40]);
    translate([-1, 8, 10]) cube([10, 129, 30]);          // fenêtre : câble USB-C côté intérieur
    for (i=[0:6]) translate([26, 14 + i*18, 20]) cube([30, 6, 50]);   // aération
} }

// ---------- capots (v0.9) : propres, et les câbles ne pendent plus ----------
// ---------- ESC plaqué contre l'arrière de la tête (v0.9 du 8/12, 2e version ; recentré le 9/12) ----------
// L'ESC 4-en-1 (MicoAir AM32 55A : 44 × 43,5 × 5,2 mm, 14 g, trous 30,5 × 30,5 avec silentblocs M3) est DEBOUT,
// parallèle à la plaque arrière du cadre, dans le lobe du haut, juste au-dessus de la bride du manchon : il bascule avec la tête,
// les phases du moteur du haut entrent directement dans le trou Ø16 voisin (x -30, z 46,5). 3 mm d'air entre l'ESC et la plaque.
// Repère tête (en_tete) : face arrière de la plaque = y -44 (plate_t vaut 8 : voir le piège des variables redéfinies, systeme_v5).
// Position (9/12) : CENTRÉ sur l'axe (x -22..22), z 28,35..71,85 : 0,35 mm au-dessus de la bride, coin haut droit 1 mm sous le
// contour de la tête (le dôme du haut n'est large que de 44 mm à z 72,9). Avant le 9/12 il était en x -16..28, z 37,5..81 :
// ses 2 coins hauts sortaient du contour (jusqu'à 10 mm) et la vis haute droite était hors de la plaque.
// Pour descendre de 9 mm : le capteur TCRT5000 recule de 8 mm le long du manchon (prox_dy ; son patin arrive au bout du
// manchon) : sa carte et sa fiche passent derrière l'ESC (carte 1,7 mm derrière les écrous, fiche 4 mm derrière le bout des vis) ; le dessus du tube du
// manchon (Ø60) est arasé au niveau de la bride sur 4,2 mm (meplat_l : paroi de 2 mm au lieu de 4 à cet endroit).
// Support imprimé (support9_esc) : 2 montants + 4 bossages de 3 mm dans l'espace entre l'ESC et la plaque (l'air monte librement
// entre eux), une barre posée sur le haut de la bride du manchon et 2 pattes serrées sous les 2 vis HAUTES de la bride
// (M3×12 au lieu de M3×8). Aucun perçage : le cadre ne change pas (le manchon, si : TCRT reculé, méplat). Support symétrique, dans le contour.
// L'ESC tient par 4 vis M3×14 tête fraisée, prisonnières du support (têtes côté plaque) + 4 écrous M3 nylstop derrière l'ESC.
prox_dy = -8;                                   // recul du TCRT5000 (patin, fenêtre et vis du manchon, capteur)
meplat_l = 4.2;                                 // méplat du manchon : le dessus du tube (Ø60, haut à z 30) est arasé à z 28 (niveau de la bride) sur 4,2 mm derrière la bride
esc_w = 44; esc_l = 43.5; esc_t = 5.2;          // carte (x, z, épaisseur avec composants)
esc_yp = -44;                                   // face arrière de la plaque arrière du cadre (repère tête)
esc_g = 3;                                      // air entre l'ESC et la plaque = épaisseur des bossages
esc_y1 = esc_yp - esc_g;                        // face avant de l'ESC (-47)
esc_y0 = esc_y1 - esc_t;                        // face arrière de l'ESC (-52,2)
esc_c = [0, 50.1];                              // centre de l'ESC (x, z) dans le repère tête
esc_z0 = esc_c[1] - esc_l/2;                    // bas de l'ESC (28,35)
esc_holes = [for (sx = [-1, 1], sz = [-1, 1]) [esc_c[0] + sx*15.25, esc_c[1] + sz*15.25]];
esc_vis = 14;                                   // longueur des vis M3 fraisées
es_zb = 28.2;                                   // dessous de la barre basse = haut de la bride du manchon (28) + 0,2
es_px = 34; es_pz = 20;                         // vis hautes de la bride (rear_screws)
module esc9() en_tete() translate([esc_c[0] - esc_w/2, esc_y0, esc_z0]) difference() {
    cube([esc_w, esc_t, esc_l]);
    for (h = esc_holes) translate([h[0] - esc_c[0] + esc_w/2, -1, h[1] - esc_z0]) rotate([-90, 0, 0]) cylinder(d = 4, h = esc_t + 2, $fn = 20); }
module support9_esc() en_tete() difference() {
    union() {
        for (h = esc_holes) translate([h[0], esc_y1, h[1]]) rotate([-90, 0, 0]) cylinder(d = 8, h = esc_g, $fn = 32);   // bossages (appuis de l'ESC)
        for (x = [esc_holes[0][0], esc_holes[2][0]]) translate([x - 2.5, esc_y1, es_zb]) cube([5, esc_g, esc_holes[1][1] - es_zb]);   // 2 montants
        translate([-es_px - 4, esc_y1, es_zb]) cube([2*es_px + 8, esc_g, 5.8]);                                   // barre basse, posée sur la bride
        for (s = [-1, 1]) {
            translate([s*es_px - 4, esc_yp - 9, es_zb]) cube([8, 9, 5.8]);                                       // passage au-dessus de la bride
            translate([s*es_px - 4, esc_yp - 9, 15]) cube([8, 4, es_zb - 15 + 0.01]);                             // patte serrée sous la vis haute de la bride
        }
    }
    for (h = esc_holes) translate([h[0], esc_yp + 0.01, h[1]]) rotate([90, 0, 0]) {
        cylinder(d = 3.4, h = esc_g + 1, $fn = 20);
        cylinder(d1 = 6.4, d2 = 3.4, h = 1.5, $fn = 24); }                                                      // vis M3 tête fraisée, tête côté plaque
    for (s = [-1, 1]) translate([s*es_px, esc_yp - 10, es_pz]) rotate([-90, 0, 0]) cylinder(d = 3.4, h = 6, $fn = 20);   // vis haute de la bride (M3×12)
}
// vis et écrous du support (pièces factices pour le contrôle d'interférences) :
// 2 × M3×12 dans les inserts de la plaque arrière (à travers patte + bride), 4 × M3×14 fraisées + écrous nylstop (Ø6,4 × 4) derrière l'ESC
module vis9_esc() {
    for (sx = [-1, 1]) vis_m3("bride haute + support ESC", en_t([sx*es_px, esc_yp - 9, es_pz]), [0, 1, 0], 12, "cyl");
    for (h = esc_holes) vis_m3("ESC fraisee", en_t([h[0], esc_yp, h[1]]), [0, -1, 0], esc_vis, "fraisee");
}
module ecrous9_esc() en_tete() for (h = esc_holes) translate([h[0], esc_yp - esc_g - esc_t, h[1]]) rotate([90, 0, 0]) difference() {
    cylinder(d = 6.4, h = 4, $fn = 6); translate([0, 0, -1]) cylinder(d = 3, h = 6, $fn = 16); }   // nylstop (filet : trou Ø3)
// ex-capot du servo d'orientation (9/12) : ses côtés et son arrière sont des parois du coude, qui montent de la plaque ;
// dessus ouvert : le servo se glisse par le haut (pattes sur les piliers), la traverse de l'étrier le couvre.
// Coins arrière ouverts (la tête y passe : orientation ±20°, inclinaison -15°). Le clip fixe du faisceau (A9) reste derrière la paroi droite.
module parois9_pan() translate([0, pan_y, 0]) {
    for (x = [-21.5, pd_x1 - 2]) translate([x, -12, skirt_z + 4]) cube([2, 14, bear_z + 28.5 - skirt_z - 4]);   // côtés
    translate([-14, 12, skirt_z + 4]) cube([28, 2, bear_z + 28.5 - skirt_z - 4]);           // arrière
}
// patin anti-basculement (9/12) : un arc concentrique à l'axe d'orientation, entre le palonnier (r 12) et la zone balayée
// par le bas de la tête (inclinaison -15° : elle descend jusqu'à z 150 dès y > 60 et |x| > 16). Le dessus porte une bande de
// 5 × 16 mm découpée dans un patin glisseur PTFE autocollant de 2 mm ; elle affleure 0,5 mm sous l'arc de l'étrier
// (le PETG du patin reste à 2,5 mm) : aucun contact sur tout le débattement.
// Si la tête bascule vers l'avant (poids des roues), l'étrier se pose sur le PTFE au lieu de forcer le palier du servo.
// (Une pastille Ø16 ne tient nulle part : devant l'axe, la bande libre entre palonnier et tête ne fait que 6 mm.)
pt_r0 = 14; pt_r1 = 18.5;        // rayons du patin (autour de l'axe d'orientation)
pt_a = 25;                       // demi-angle du patin (la languette de l'étrier couvre ±(25 + 22)° : orientation ±20° + marge)
pt_z = yb - 2.5;                 // dessus du patin ; + bande PTFE de 2 mm = yb - 0,5
module arc9(r0, r1, a, h) rotate(90 - a) rotate_extrude(angle = 2*a, $fn = 96) translate([r0, 0]) square([r1 - r0, h]);
module patin9() translate([0, pan_y, 0]) {
    translate([0, 0, pt_z - 10]) arc9(pt_r0, pt_r1, pt_a, 10);
    hull() { translate([0, 0, pt_z - 10]) arc9(pt_r0, pt_r1, pt_a, 1); translate([-8, 12, pt_z - 26]) cube([16, 2, 1]); }   // jambe sur la paroi arrière
}
module ptfe9() translate([0, pan_y, pt_z]) arc9(pt_r0 + 0.25, pt_r1 - 0.25, pt_a - 2, 2);   // bande PTFE 5 × 16 × 2 mm (découpée dans un patin glisseur)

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
        rotate([0, tir_a, 0]) {                                                       // capteur de tir (10/12) : vis fraisée du support (à fleur sous la déco)
            translate([0, inner_y - 1, tir_r + 13]) rotate([-90,0,0]) {
                cylinder(d=m3, h=front_t+2, $fn=24);
                translate([0,0,front_t+1-1.8]) cylinder(d1=m3, d2=6.6, h=1.81, $fn=24);
            }
            translate([tir_pin[0], inner_y - 0.01, tir_pin[1]]) rotate([-90,0,0]) cylinder(d = 3.4, h = 2, $fn = 20);   // trou borgne (dos) du pion anti-rotation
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

// ---------- capteur de tir (10/12) : 2e TCRT5000 caché dans la tête, juste devant les roues ----------
// Il voit la balle SORTIR (le TCRT du manchon voit la balle prête) : comptage des tirs, détection d'un raté ou d'une balle coincée.
// Repère tête. Module TCRT5000 (carte 14 x 32, TCRT à un bout) dessiné « en haut » (regarde vers -z, la balle),
// puis tourné autour de l'axe de la balle de tir_a = -60° : créneau haut gauche du robot (150°, entre la roue du haut et la roue bas gauche).
// Face du TCRT à r = 25 (5 mm de la balle), à y 27..33 : les bandes ne vont pas au-delà de y 26 à cet endroit,
// la plaque avant commence à y 36. Support imprimé (PETG) vissé par 1 vis M3×12 fraisée à travers la plaque avant
// (cachée par la déco) + 1 pion Ø3 dans un trou borgne du dos de la plaque (il ne tourne pas autour de la vis).
// Câble : 3 fils Dupont, vers l'arrière le long du carter, sortie par le trou Ø16 des phases du moteur du haut.
tir_r = 25; tir_y0 = 27.1; tir_a = -60;
tir_pin = [5, tir_r + 11];                     // pion anti-rotation (x, z) dans le repère local, face contre la plaque
module tcrt_tir_local() {
    translate([-5.1, tir_y0, tir_r]) cube([10.2, 5.8, 7]);                    // TCRT5000 (10,2 x 5,8 x 7)
    difference() { translate([-7, 2.5, tir_r + 7]) cube([14, 32, 1.6]); translate([0, 18, tir_r + 6]) cylinder(d = 3.2, h = 4, $fn = 16); }   // carte (trou Ø3,2)
    translate([-4, 2.5, tir_r + 8.6]) cube([8, 6, 9]);                         // connecteur 3 broches (vers l'extérieur)
    // ses 2 vis (M3×8 de la carte, M3×12 fraisée à travers la plaque avant) : vis_m3, dans vis9_tete (11/12)
}
module support_tir_local() difference() {
    union() { translate([-7, 12, tir_r + 8.6]) cube([14, 24, 7.9]);            // semelle posée sur la carte, jusqu'à la plaque avant (11/12 : 7,9 au lieu de 7,4 : 2,2 mm de matière au-dessus du trou Ø2,6 de la vis de la plaque avant)
              translate([-7, 34.6, tir_r + 0.5]) cube([14, 1.4, 8.2]);         // visière devant le TCRT (côté sortie)
              translate([tir_pin[0], 35.9, tir_pin[1]]) rotate([-90, 0, 0]) cylinder(d = 3, h = 1.6, $fn = 20); }   // pion anti-rotation
    translate([0, 18, tir_r + 1]) cylinder(d = 2.6, h = 20, $fn = 16);          // vis de la carte (M3 autotaraudeuse)
    translate([0, 25, tir_r + 13]) rotate([-90, 0, 0]) cylinder(d = 2.6, h = 12, $fn = 16);   // vis de la plaque avant
}
module tcrt_tir() rotate([0, tir_a, 0]) tcrt_tir_local();
module support_tir() rotate([0, tir_a, 0]) support_tir_local();
module support_tir_imp() translate([0, 0, tir_r + 16.5]) rotate([180, 0, 0]) support_tir_local();   // à plat sur le dos de la semelle, visière vers le haut, sans supports
// pivot gauche (10/12) : retenu par 1 vis sans tête M3×5 (bout plat) radiale, par le dessus du palier de l'étrier (trou Ø2,5 taraudé M3)
module vis9_pivot() vis_m3("pivot sans tete", [-43, out_y, out_z + 9], [0, 0, -1], 4.9, "aucune", 2.4);
// 11/12 : vis de la tête (plaque avant D, bride basse E, clips NFC, capteur de tir) et du socle (servo d'orientation, coude)
module vis9_tete() {
    for (q = front_pts()) vis_m3("plaque avant D", en_t([q[0], inner_y + front_t, q[1]]), [0, -1, 0], 8, "fraisee");
    for (sx = [-1, 1]) vis_m3("bride basse E", en_t([sx*34, -inner_y - plate_t - 5, -20]), [0, 1, 0], 10, "cyl");
    for (q = nfc_vis) vis_m3("clip NFC", en_t([q[0], inner_y + front_t, q[1]]), [0, -1, 0], 8, "fraisee", 2.4);   // autotaraudeuse dans le clip
    vis_m3("capteur de tir", en_t(rot_y([0, inner_y + front_t, tir_r + 13], tir_a)), [0, -1, 0], 12, "fraisee", 2.5);
    vis_m3("carte capteur de tir", en_t(rot_y([0, 18, tir_r + 7], tir_a)), rot_y([0, 0, 1], tir_a), 8, "cyl", 2.4);   // autotaraudeuse
}
vis_pan_L = 10;                 // vis des pattes du servo d'orientation (autotaraudeuses, comme celles du servo d'inclinaison)
module vis9_socle() {
    for (x = [-14.75, 34.75], y = [pan_y - 5, pan_y + 5]) vis_m3("pattes servo orientation", [x, y, pan_pattes_z + srv_pt], [0, 0, -1], vis_pan_L, "cyl", 2.5);
    for (y = [-8, 8]) vis_m3("coude sur colonne", [-sqrt(30*30 - pow(abs(y) - 2.75, 2)), y, skirt_z + 12], [1, 0, 0], 8, "cyl", 2.5);   // la tête (Ø5,5) appuie sur la jupe courbe
}
