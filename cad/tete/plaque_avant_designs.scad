// =====================================================================
//  Plaque avant de la tête : 3 propositions de décor (étude, la plaque d'origine ne change pas).
//  Face déco COULISSANTE : la plaque avant (PETG, vissée) porte 2 rails en queue d'aronde (systeme_v9.scad) ;
//  la face déco (3,6 mm, n'importe quel filament) a 2 rainures au dos : on l'enfile par le haut, elle descend
//  jusqu'à la butée et un cran la retient. Sans déco, on peut remonter l'embout de vitesse.
//  Décor en relief de 0,8 mm -> 2 couleurs SANS AMS : imprimer la face déco face avant en haut (rainures sur le plateau),
//  pause / changement de filament à 3,6 mm, le relief sort dans la 2e couleur.
//  Usage : openscad -D 'style=1' -D 'quoi="relief"' plaque_avant_designs.scad   (quoi = plaque | relief | support)
//  1 = TRISPIN (vortex 3 pales)   2 = PING KONG (arcade pixel)   3 = EFFET BŒUF (bande dessinée)
//  4 = ONDE DE CHOC (ondes)       5 = RAFALE (nid d'abeille)     6 = PINGY (frimousse kawaii)
//  7 = SAKURA (fleurs)            8 = ARC-EN-PING (arc-en-ciel)  9 = MIAOU (chat)
// 10 = PAILLETTES (étoiles)      11 = PAPILLONG (papillon)      12 = BOBA (bulles)
// 13-24 = EXERCICES : 13 TOUT DROIT, 14 REVERS ZEN, 15 ÇA COUPE !, 16 POUSSETTE, 17 TIC-TAC, 18 ESSUIE-GLACE,
//         19 DEUX-UN, 20 FALKENBERG, 21 OUVERTURE, 22 SURPRISE, 23 DEVINE !, 24 SMASH (voir plus bas)
// =====================================================================
include <systeme_v9.scad>
use <polices/Fredoka-Bold.ttf>              // police ronde (SIL OFL, voir polices/OFL-Fredoka.txt)
part = "none";
style = 1; quoi = "relief";
relief = 0.8; deco_t = 3.6;
yp = inner_y + front_t;                       // face avant de la plaque vissée
yf = yp + deco_t;                             // face avant de la déco
module face_deco() difference() {             // la pièce déco (sans le relief)
    slab(yp, yf) offset(r = -0.6) outline();
    slab(yp - 1, yf + 1) circle(r = 32);
    for (s = [-1, 1]) {
        rail_queue(s * rail_x, 0.25, -100, rail_z1 + 0.3);                                  // rainure ouverte en bas, butée en haut
        translate([s * rail_x, yp + rail_h + 0.25, rail_z0 + 7]) sphere(r = 1.05, $fn = 16);  // logement du cran
    }
    translate([nfc_tag[0], yp + 0.6, nfc_tag[1]]) rotate([-90,0,0]) cylinder(d = 26, h = 0.8, $fn = 64);   // logement FERMÉ de la pastille NFC NTAG215 Ø25 :
    // fond de 0,6 mm côté plaque ; pause à 1,4 mm, on pose la pastille, l'impression la recouvre (invisible des 2 côtés, pas de pont)
}
module zone() { difference() {               // où l'on a le droit de décorer
    offset(r = -5) outline();
    circle(r = 33);
} }                                           // (les vis de la plaque sont cachées sous la déco)
module pale(a0) {                            // pale courbe du vortex, de r 36 à r 74, s'affine
    N = 24;
    pts = concat([for (i = [0:N]) let(r = 36 + 38*i/N, t = a0 + 55*i/N) [ (r) * cos(t), (r) * sin(t)]],
                 [for (i = [N:-1:0]) let(r = 36 + 38*i/N, t = a0 + 55*i/N - (14 - 11*i/N)) [ r * cos(t), r * sin(t)]]);
    polygon(pts);
}
module deco1() {                             // TRISPIN : 3 pales en vortex + anneau + nom
    for (a = [62, 182, 302]) pale(a);
    difference() { circle(r = 36.5); circle(r = 34.2); }
    translate([0, -47]) mirror([1, 0]) text("TRISPIN", size = 8.5, font = "Inter:style=Bold", halign = "center", valign = "center", spacing = 1.15);
}
module px(x, y, s = 3.6) translate([x*s, y*s]) square(s - 0.5);
// (vue de face = depuis +y : l'axe x part vers la gauche, d'où les textes en miroir dans le plan 2D)
module deco2() {                             // PING KONG : lettres pixel (Unifont), 2 balles pixel, anneau en pointillés
    translate([0, 49]) mirror([1, 0]) offset(delta = 0.02) text("PING", size = 15, font = "Unifont", halign = "center", valign = "center");
    translate([0, -46]) mirror([1, 0]) offset(delta = 0.02) text("KONG", size = 10.5, font = "Unifont", halign = "center", valign = "center");
    for (s = [-1, 1]) translate([s * 50 - 6.4, -6.4])                   // 2 balles pixel
        for (x = [0:3], y = [0:3]) if (!((x == 0 || x == 3) && (y == 0 || y == 3))) px(x, y, 3.2);
    for (a = [0:15:359]) rotate(a) translate([35.5, -1.2]) square([2.4, 2.4]);   // anneau en pointillés
}
module deco3() {                             // EFFET BŒUF : éclat de BD autour de la sortie
    difference() {
        for (i = [0:17]) let(a = i * 20 + 10, L = i % 2 ? 58 : 80) if (a < 245 || a > 295)
            polygon([[36 * cos(a - 5), 36 * sin(a - 5)], [L * cos(a), L * sin(a)], [36 * cos(a + 5), 36 * sin(a + 5)]]);
        circle(r = 36);
    }
    difference() { circle(r = 38.5); circle(r = 35.5); }
    translate([0, -47]) mirror([1, 0]) text("EFFET BŒUF", size = 7.2, font = "Inter:style=Black", halign = "center", valign = "center");
}
module bandeau() translate([-40, -53]) square([80, 12]);          // réserve pour le nom, en bas
module nom(t, sz, f = "Inter:style=Black") translate([0, -47]) mirror([1, 0]) text(t, size = sz, font = f, halign = "center", valign = "center");
module deco4() {                             // ONDE DE CHOC : ondes concentriques qui partent de la sortie
    difference() { for (i = [0:6]) difference() { circle(r = 37 + 7*i + 1.8); circle(r = 37 + 7*i); } bandeau(); }
    nom("ONDE DE CHOC", 6.6);
}
module hexa(r) circle(r = r, $fn = 6);
module deco5() {                             // RAFALE : nid d'abeille façon carbone/course
    difference() {
        square(200, center = true);
        for (i = [-12:12], j = [-12:12]) translate([i * 10.4 + (j % 2) * 5.2, j * 9]) rotate(30) hexa(5.1);
        circle(r = 40); bandeau();
    }
    difference() { circle(r = 38.2); circle(r = 36); }
    nom("RAFALE", 9);
}
FR = "Fredoka Light:style=Bold";
module coeur(t) scale(t / 10) translate([0, 2]) { rotate(45) square(7.07, center = true); for (s = [-1, 1]) translate([s * 2.5, 2.5]) circle(r = 3.54, $fn = 32); }
module etoile(r, n = 5, k = 0.45) polygon([for (i = [0:2*n-1]) let(a = 90 + i * 180 / n, q = i % 2 ? r * k : r) [q * cos(a), q * sin(a)]]);
module scintille(r) etoile(r, 4, 0.28);
module fleur(r) difference() { union() { for (i = [0:4]) rotate(i * 72 + 18) translate([r * 0.52, 0]) circle(r = r * 0.48, $fn = 32); } circle(r = r * 0.22, $fn = 24); }
module nuage(t) scale(t / 10) { translate([-6, 0]) circle(r = 4.2, $fn = 32); circle(r = 6, $fn = 32); translate([6, -0.5]) circle(r = 4.4, $fn = 32); translate([-9, -4.5]) square([18, 4.5]); }
module deco6() {                             // PINGY : frimousse kawaii (yeux brillants, joues « /// », petit croc)
    for (s = [-1, 1]) translate([s * 20, 50]) difference() { circle(r = 9.5); translate([s * 2.8, 3.2]) circle(r = 3.3); translate([-s * 3.2, -3.2]) circle(r = 1.5); }   // yeux + reflets
    for (s = [-1, 1], i = [-1:1]) translate([s * 44 + i * 4.5, 17]) rotate(-25) square([2.2, 8], center = true);   // joues
    difference() { circle(r = 38.6); circle(r = 36.4); }
    translate([9, 36]) polygon([[-4, 0], [4, 0], [0, -5.2]]);                                                          // petit croc
    nom("PINGY", 10, FR);
}
module deco7() {                             // SAKURA : fleurs de cerisier + pétales qui volent
    for (f = [[-25, 60, 8], [8, 62, 9], [-28, 45, 5], [55, -8, 10], [44, -26, 6], [-50, -12, 10], [-57, 10, 6], [-38, -32, 5], [40, 30, 5]]) translate([f[0], f[1]]) rotate(f[2] * 13) fleur(f[2]);
    for (q = [[-10, 70, 30], [24, 48, 140], [62, 6, 10], [-60, -28, 70], [-12, 48, -20]]) translate([q[0], q[1]]) rotate(q[2]) scale([1, 0.55]) circle(r = 3, $fn = 24);
    nom("SAKURA", 10, FR);
}
module deco8() {                             // ARC-EN-PING : arc-en-ciel au-dessus de la sortie, 2 nuages
    intersection() { for (i = [0:4]) difference() { circle(r = 40 + 6.5*i + 3.8); circle(r = 40 + 6.5*i); } translate([-100, 0]) square([200, 100]); }
    for (s = [-1, 1]) translate([s * 58, -6]) nuage(13);
    nom("ARC-EN-PING", 7.2, FR);
}
module deco9() {                             // MIAOU : chat (oreilles, yeux « ^ ^ », moustaches, truffe) ; visage centré sur le lobe du haut
    cx = -7;
    for (e = [[cx - 19, 61, 14], [cx + 19, 61, -14]]) translate([e[0], e[1]]) rotate(e[2]) offset(r = 1.5) polygon([[-7, -5], [7, -5], [0, 8]]);   // oreilles
    for (s = [-1, 1]) translate([cx + s * 17, 44]) difference() { circle(r = 6, $fn = 40); circle(r = 4, $fn = 40); translate([-7, -7]) square([14, 7]); }   // yeux fermés ^ ^
    translate([cx, 40]) rotate(180) coeur(6);                                                                            // truffe (cœur à l'envers)
    for (s = [-1, 1], a = [-12, 0, 12]) translate([s * 40, 0]) rotate(s < 0 ? 180 - a : a) translate([0, -1]) square([22, 2]);   // moustaches
    nom("MIAOU", 10, FR);
}
module deco10() {                            // PAILLETTES : étoiles, scintillements et cœurs
    for (e = [[-24, 60, 8], [10, 66, 6], [56, -2, 8], [-52, -12, 8], [42, -28, 5], [-36, -34, 5]]) translate([e[0], e[1]]) rotate(e[2] * 7) etoile(e[2]);
    for (e = [[-6, 48, 4], [26, 50, 5], [66, -14, 4], [-60, 10, 4], [38, 26, 4], [-28, 44, 3.5]]) translate([e[0], e[1]]) scintille(e[2]);
    for (e = [[48, -14, 6], [-46, 12, 6], [-12, 72, 5]]) translate([e[0], e[1]]) coeur(e[2]);
    nom("PAILLETTES", 7, FR);
}
module aile(rx, ry) difference() { scale([rx, ry]) circle(r = 1, $fn = 48); scale([rx - 2.4, ry - 2.4]) circle(r = 1, $fn = 48); }
module deco11() {                            // PAPILLONG : papillon dont le corps est la sortie (ailes dans les lobes gauche et droit)
    for (w = [[-49, 8, 14, 18, 20], [50, 3, 13, 14, -20]]) translate([w[0], w[1]]) rotate(w[4]) { aile(w[2], w[3]); translate([0, 3]) circle(r = 3.6); translate([2, -7]) circle(r = 2.4); }
    for (w = [[-44, -27, 11, 8, -25], [45, -24, 10, 8, 25]]) translate([w[0], w[1]]) rotate(w[4]) { aile(w[2], w[3]); circle(r = 2.6); }
    for (s = [-1, 1]) { hull() { translate([s * 5 - 3, 40]) circle(r = 1); translate([s * 12 - 3, 64]) circle(r = 1); } translate([s * 12 - 3, 64]) circle(r = 3); }   // antennes
    difference() { circle(r = 38.5); circle(r = 36.2); }
    nom("PAPILLONG", 7.6, FR);
}
module deco12() {                            // BOBA : bulles de bubble tea qui montent + cœurs
    for (b = [[-25, 60, 7, 0], [6, 64, 5, 1], [-10, 48, 4, 0], [24, 50, 4, 1], [52, -4, 8, 0], [62, -22, 4, 1], [42, 20, 4, 0], [-50, -14, 7, 1], [-58, 8, 5, 0], [-40, -33, 4, 0]])
        translate([b[0], b[1]]) difference() { circle(r = b[2], $fn = 40); if (b[3]) circle(r = b[2] - 1.8, $fn = 40); else translate([-b[2] * 0.35, b[2] * 0.35]) circle(r = b[2] * 0.25, $fn = 20); }
    for (c = [[-32, 44, 6], [40, 32, 5], [-46, 14, 5]]) translate([c[0], c[1]]) coeur(c[2]);
    nom("BOBA", 11, FR);
}
// ======================= 13-24 : plaques EXERCICES (une puce NFC = un exercice du robot) =======================
// Dessinées vue du JOUEUR (droitier) : en haut, sa demi-table (filet en haut), les points où la balle rebondit,
// numérotés dans l'ordre ; rond = balle liftée, losange = balle coupée, étoile = balle haute, « ? » = au hasard.
// Lobe gauche : l'effet. Lobe droit : le numéro et le niveau (1 à 3 étoiles). En bas : le nom.
// Le programme correspondant est dans programmes/exercices.json (même numéro, même nom).
EX = [   // nom, taille du nom, effet (lift | coupe | mixte | haute), niveau, points [x, y, forme, étiquette] (x > 0 = coup droit)
    ["TOUT DROIT",   8.0, "lift",  1, [[11, 42, "o", ""]]],
    ["REVERS ZEN",   8.0, "lift",  1, [[-11, 42, "o", ""]]],
    ["ÇA COUPE !",   8.0, "coupe", 1, [[11, 42, "d", ""]]],
    ["POUSSETTE",    8.4, "coupe", 1, [[-10, 52, "d", ""]]],
    ["TIC-TAC",      9.5, "lift",  2, [[11, 42, "o", "1"], [-11, 42, "o", "2"]]],
    ["ESSUIE-GLACE", 6.6, "lift",  2, [[13, 42, "o", "1"], [0, 50, "o", "2"], [-13, 42, "o", "3"]]],
    ["DEUX-UN",      9.0, "lift",  2, [[-12, 41, "o", "1"], [-8, 52, "o", "2"], [12, 44, "o", "3"]]],
    ["FALKENBERG",   7.4, "lift",  3, [[-12, 41, "o", "1"], [-4, 52, "o", "2"], [13, 43, "o", "3"]]],
    ["OUVERTURE",    7.8, "mixte", 2, [[11, 41, "d", "1"], [-11, 44, "o", "2"], [5, 53, "o", "3"]]],
    ["SURPRISE",     8.6, "lift",  3, [[13, 43, "o", "?"], [-13, 43, "o", "?"]]],
    ["DEVINE !",     9.0, "mixte", 3, [[11, 44, "o", "?"]]],
    ["SMASH",       10.0, "haute", 2, [[6, 46, "s", ""]]],
];
module arc(r, w, a0, a1) polygon(concat([for (i = [0:24]) let(a = a0 + (a1 - a0) * i / 24) (r + w/2) * [cos(a), sin(a)]],
                                         [for (i = [24:-1:0]) let(a = a0 + (a1 - a0) * i / 24) (r - w/2) * [cos(a), sin(a)]]));
module fleche_rond(r, w = 2) {               // flèche circulaire dans le sens horaire = lift (balle vue de côté, qui part à droite)
    arc(r, w, 150, -150);
    rotate(-150) translate([r, 0]) polygon([[-w * 1.5, 0], [w * 1.5, 0], [0, w * 2.2]]);
}
module effet(t) {
    if (t == "lift")  { fleche_rond(7.5); circle(r = 2.6); }
    if (t == "coupe") { mirror([1, 0]) fleche_rond(7.5); circle(r = 2.6); }
    if (t == "mixte") { translate([-6.5, 0]) { fleche_rond(4.8, 1.6); circle(r = 1.6); } translate([6.5, 0]) mirror([1, 0]) { fleche_rond(4.8, 1.6); circle(r = 1.6); } }
    if (t == "haute") { for (i = [0:15]) hull() for (j = [i, i + 1]) let(u = -11 + 22 * j / 16) translate([u, 6 - 0.1 * u * u]) circle(r = 0.9, $fn = 12);
                        translate([11, -6.1]) circle(r = 2.4); }
}
mot = function(t) t == "lift" ? "LIFT" : t == "coupe" ? "COUPÉ" : t == "mixte" ? "MIXTE" : "HAUTE";
module texte(t, sz) text(t, size = sz, font = FR, halign = "center", valign = "center");   // dans exo() on dessine déjà vu du joueur
module point(p) translate([p[0], p[1]]) difference() {
    if (p[2] == "o") circle(r = 5.2);
    else if (p[2] == "d") rotate(45) square(8.6, center = true);
    else etoile(7);
    if (p[3] != "") texte(p[3], 6.4);
}
module halo(e) for (p = e[4]) translate([p[0], p[1]]) circle(r = 6.8);
module demi_table(e) difference() {
    union() {
        difference() { translate([-20, 35]) square([40, 28]); translate([-18.6, 36.4]) square([37.2, 25.2]); }   // demi-table
        translate([-0.5, 36]) square([1, 26]);                                                                   // ligne médiane : revers | coup droit
        translate([-21.5, 62.4]) square([43, 2.8]);                                                              // filet
    }
    halo(e);
}
module exo(n) let(e = EX[n - 1]) {
    mirror([1, 0]) {                                      // dessin vu du joueur : x > 0 à SA droite
        demi_table(e);
        for (p = e[4]) point(p);
        translate([-45, -9]) effet(e[2]);
        translate([-45, -25]) texte(mot(e[2]), 4.6);
        translate([45, -9]) texte(str("N°", n), 8);
        for (i = [0:e[3] - 1]) translate([45 + (i - (e[3] - 1) / 2) * 9, -25]) etoile(4);
    }
    nom(e[0], e[1], FR);
}

if (quoi == "plaque") face_deco();
if (quoi == "support") front_plate();
module relief_deco() slab(yf - 0.01, yf + relief) intersection($fn = 40) { zone();
    if (style == 1) deco1(); if (style == 2) deco2(); if (style == 3) deco3();
    if (style == 4) deco4(); if (style == 5) deco5(); if (style == 6) deco6();
    if (style == 7) deco7(); if (style == 8) deco8(); if (style == 9) deco9();
    if (style == 10) deco10(); if (style == 11) deco11(); if (style == 12) deco12();
    if (style >= 13 && style <= 24) offset(delta = 0.02) exo(style - 12, $fn = 20); }   // offset : referme les contours de texte qui se touchent (CGAL)
if (quoi == "relief") relief_deco();
// pièce à imprimer (stl/deco/) : face avant en haut, rainures sur le plateau ; changement de couleur à 3,6 mm
if (quoi == "impression") rotate([90, 0, 0]) translate([0, -yp, 0]) { face_deco(); relief_deco(); }
