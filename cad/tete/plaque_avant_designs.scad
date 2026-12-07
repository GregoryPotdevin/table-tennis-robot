// =====================================================================
//  Plaque avant de la tête : 3 propositions de décor (étude, la plaque d'origine ne change pas).
//  Décor en relief de 0,8 mm sur la face avant -> 2 couleurs SANS AMS : imprimer la plaque face avant en haut,
//  pause / changement de filament à 4,0 mm (dernière couche de la plaque), le relief sort dans la 2e couleur.
//  Usage : openscad -D 'style=1' -D 'quoi="relief"' plaque_avant_designs.scad   (quoi = plaque | relief)
//  1 = TRISPIN (vortex 3 pales)   2 = PING KONG (arcade pixel)   3 = EFFET BŒUF (bande dessinée)
//  4 = ONDE DE CHOC (ondes)       5 = RAFALE (nid d'abeille)     6 = CRACHOU (monstre cracheur)
// =====================================================================
include <tete_3roues.scad>
part = "none";
style = 1; quoi = "relief";
relief = 0.8;
yf = inner_y + front_t;                       // face avant
module zone() { difference() {               // où l'on a le droit de décorer
    offset(r = -5) outline();
    circle(r = 33);
    for (p = front_pts()) translate(p) circle(r = 6.5);
} }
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
    translate([0, 49]) mirror([1, 0]) text("PING", size = 15, font = "Unifont", halign = "center", valign = "center");
    translate([0, -46]) mirror([1, 0]) text("KONG", size = 10.5, font = "Unifont", halign = "center", valign = "center");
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
module deco6() {                             // CRACHOU : un petit monstre qui crache les balles
    for (s = [-1, 1]) translate([s * 22, 56]) difference() { circle(r = 11); translate([-s * 3, -2]) circle(r = 5); }   // yeux (pupilles = couleur de la plaque)
    for (s = [-1, 1]) translate([s * 22, 72]) rotate(s * -12) translate([-9, 0]) square([18, 3]);                      // sourcils
    difference() { circle(r = 41); circle(r = 38.5); }                                                                  // lèvres
    for (a = [60:20:120], b = [0, 180]) rotate(a + b) polygon([[38.6, -3.6], [33.6, 0], [38.6, 3.6]]);               // crocs
    nom("CRACHOU", 9.5);
}
if (quoi == "plaque") front_plate();
if (quoi == "relief") slab(yf - 0.01, yf + relief) intersection() { zone();
    if (style == 1) deco1(); if (style == 2) deco2(); if (style == 3) deco3();
    if (style == 4) deco4(); if (style == 5) deco5(); if (style == 6) deco6(); }
