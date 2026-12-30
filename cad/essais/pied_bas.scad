// =====================================================================
//  ESSAI « pied du bas » : le pied-colonne, la goulotte et la roue de la v0.9 (branche coude-fix), tournés à la main.
//  Le pied, la goulotte et la roue sont les modules du robot, appelés tels quels : aucune surface de passage n'est redessinée ici.
//  Seule différence : un trou de goupille Ø2,8 en travers du moyeu de la roue (hors contact, hors portée de l'axe du JGA25).
//  Repère = celui du robot : colonne en (0, 0), fond de caisse à z = 0, axe de la roue en y 32, z 45, moteur ou manivelle vers +x.
//  Export : openscad -D 'which="socle"' -D imp=1 -o socle.stl pied_bas.scad      (imp = 1 : posé pour l'impression)
//  Matière : PETG pour pied, goulotte, roue, rallonge, arbre ; PLA pour le reste.
// =====================================================================
include <../tete/systeme_v9.scad>
which = "tout"; imp = 0;                // ne pas fixer $fn ici : les facettes des pièces du robot changeraient
wy = wh_c[0]; wz = wh_c[1];
gy = bowl_y + pocket_r;                  // trou du seau, sommet de la goulotte (y -81)
tz = -40;                                // dessous des pieds du socle : la main passe sous la poignée
se = 9;                                  // épaisseur du socle aux bossages
H = 285;                                 // haut de la rallonge
// vis dans le socle
vp = [for (a = pied_pattes) [40*cos(a), 40*sin(a)]];                       // pied : 3 M3×14 fraisées
va = [[34, 12.5], [46.5, 12.5], [34, 51.5], [46.5, 51.5]];                 // palier : 4 M3×10
vt = [[-36, gy - 6], [36, gy - 6], [0, gy - 36]];                          // tour : 3 M3×10
vr = [for (a = [222, 318]) [32.4*cos(a), gy + 32.4*sin(a)]];               // réserve sur la tour : 2 M3×10
pz = [[-98, 56], [-98, -108], [50, 60], [50, -108]];                       // 4 pieds
// arbre : positions en x
xg = 8;                                  // goupilles dans le moyeu (l'axe du JGA25 s'arrête vers x 10)
xp0 = 28.3; xp1 = 52.3; xe = 28; xm = 52.65; xh = 65.35;                    // palier ; épaulement ; face du bras ; bout du six-pans
dp = 14.3; da = 13.9; hx = 11.8;

module ax(x, h, d, d2 = undef) translate([x, wy, wz]) rotate([0, 90, 0]) cylinder(d1 = d, d2 = d2 == undef ? d : d2, h = h);
module visT(d = 3.4, h = 20) translate([0, 0, -1]) cylinder(d = d, h = h, $fn = 24);

// ---------- pièces du robot ----------
module goupille(d) translate([xg, wy, wz]) rotate([90, 0, 0]) cylinder(d = d, h = 30, center = true, $fn = 24);
module roue_essai() difference() { roue9_imp(); goupille(2.8); }

// ---------- socle (imprimé à l'envers, dessus sur le plateau) ----------
module barre(a, b, d) hull() for (p = [a, b]) translate(p) circle(d = d, $fn = 32);
qa = [14, 18]; qb = [14, 46]; qc = [0, -42];          // appuis de l'équerre moteur (option) et de la béquille de la goulotte
module socle() difference() {
    union() {
        for (e = [[7, 1.6], [2, 8]]) translate([0, 0, -e[1]]) linear_extrude(e[1]) for (p = [[pz[0], pz[1]], [pz[1], pz[3]], [pz[3], pz[2]], [pz[2], pz[0]], [pz[0], vp[0]], [pz[1], vp[1]], [vp[0], vp[1]], [vp[1], qc], [qc, vp[2]], [vp[2], va[0]],
                  [vp[0], qa], [qa, va[0]], [qa, qb], [qb, va[2]], [va[0], va[1]], [va[2], va[3]], [va[1], va[3]], [va[3], pz[2]], [vp[2], pz[3]], [qc, vt[2]], [vt[0], vt[1]]]) barre(p[0], p[1], e[0]);
        for (p = concat(vp, va, vt, [[0, -42]])) translate([p[0], p[1], -se]) cylinder(d = 9, h = se, $fn = 32);
        for (p = pz) translate([p[0], p[1], tz]) cylinder(d1 = 11, d2 = 15, h = -tz, $fn = 40);
    }
    for (p = concat(vp, va, vt)) translate([p[0], p[1], -se]) visT(2.6);
}
// ---------- palier de la manivelle (imprimé couché, trou vertical) ----------
module palier() difference() {
    translate([xp0, 0, 0]) rotate([90, 0, 90]) linear_extrude(xp1 - xp0) difference() {
        union() { hull() { translate([wy, wz]) circle(d = 23); translate([wy - 15, 0]) square([30, 1]); } translate([wy - 24, 0]) square([48, 5]); }
        translate([wy, wz]) circle(d = dp);
        hull() { translate([wy - 5, 28]) square([10, 0.1]); translate([wy - 10, 5]) square([20, 0.1]); }
    }
    for (p = va) translate([p[0], p[1], 0]) visT();
}
// ---------- arbre : fourreau sur le moyeu, épaulement, portée, six-pans ----------
module arbre() difference() {
    union() { ax(4, 24, 13.8); ax(xe - 5.2, 2.21, 13.8, 18); ax(xe - 3, 3, 18); ax(xe - 0.01, xm - xe + 0.01, da);
        translate([xm - 0.01, wy, wz]) rotate([0, 90, 0]) cylinder(d = hx/cos(30), h = xh - xm + 0.01, $fn = 6); }
    ax(3, 21.3, 9.25); ax(24.29, 4, 9.25, 1.25);
    ax(xh - 14, 20, 2.6);
    goupille(2.6);
}
module bras() difference() {
    union() { ax(xm, xh - xm + 4, 24); hull() { ax(xh - 4, 8, 24); translate([0, 0, -50]) ax(xh - 4, 8, 14); } }
    translate([xm - 1, wy, wz]) rotate([0, 90, 0]) cylinder(d = 12.1/cos(30), h = xh - xm + 1, $fn = 6);
    ax(xm, 40, 3.4);
    translate([0, 0, -50]) ax(xm, 40, 2.6);
}
module poignee() translate([xh + 4, wy, wz - 50]) rotate([0, 90, 0]) difference() {    // même pièce que stl/essais/poignee.stl
    cylinder(d1 = 15, d2 = 18, h = 26); translate([0, 0, -1]) cylinder(d = 3.6, h = 40, $fn = 24); translate([0, 0, 4]) cylinder(d = 6.6, h = 40, $fn = 32); }

// ---------- tour : tient le haut de la goulotte comme le fait la planche du robot ----------
module tour() difference() {
    union() {
        translate([0, gy, 0]) cylinder(d = 56, h = 100);
        for (p = vt) hull() { translate([p[0], p[1], 0]) cylinder(d = 11, h = 5, $fn = 32); translate([p[0]*0.6, gy + (p[1] - gy)*0.6, 0]) cylinder(d = 14, h = 5); }
        for (p = vr) { hull() { translate([p[0], p[1], 88]) cylinder(d = 8, h = 12, $fn = 32); translate([p[0]*0.8, gy + (p[1] - gy)*0.8, 78]) cylinder(d = 4, h = 22, $fn = 32); } }
    }
    difference() { translate([0, gy, -1]) cylinder(d = 50.8, h = 102);
        translate([0, gy, 0]) difference() { cylinder(d = 52, h = 72.8); translate([0, 0, -1]) cylinder(d = 50.8, h = 70.2); translate([0, 0, 69.19]) cylinder(d1 = 50.8, d2 = 44, h = 3.4); translate([0, 0, 72.5]) cylinder(d = 44, h = 1); } }
    translate([-60, gy + 2, -1]) cube([120, 100, 120]);
    for (p = vt) translate([p[0], p[1], 0]) { visT(); translate([0, 0, 5]) cylinder(d = 6.6, h = 30, $fn = 32); }
    for (p = vr) translate([p[0], p[1], 90]) cylinder(d = 2.6, h = 12, $fn = 20);
}
// ---------- réserve : le vrai trou du seau (seau9), puis une gouttière à deux rails, pente 8°, 4 balles ----------
rx0 = -21; rx1 = -192; rp = tan(8);
function zr(x) = 108.4 + (rx0 - x)*rp;    // arête des rails (écartés de 27 mm)
module paroi_r(s) translate([0, gy, 0]) mirror([0, s, 0]) difference() {
    union() {
        translate([0, 23.1, 0]) rotate([90, 0, 0]) linear_extrude(1.6) polygon([[-12, 100], [rx1, 100], [rx1, zr(rx1) + 7], [rx0, zr(rx0) + 7], [-12, 114]]);
        hull() for (x = [rx0, rx1]) translate([x, 0, zr(x)]) rotate([90, 0, 90]) linear_extrude(0.01) polygon([[13.5, 0], [13.5, -0.8], [22, -9.6], [22, 0]]);
    }
    translate([0, 40, 0]) rotate([90, 0, 0]) linear_extrude(40) for (i = [0:2]) let(a = -72 - 40*i, b = a - 32) polygon([[a, 102.4], [b, 102.4], [(a + b)/2 - 6, min(zr(a) - 11.5, 118)], [(a + b)/2 + 6, min(zr(a) - 11.5, 118)]]);
}
module reserve() difference() {
    union() {
        intersection() { seau9(); translate([0, gy, 100]) cylinder(d = 62, h = 3); }           // fond du seau, trou et chanfreins du robot
        for (p = vr) hull() { translate([p[0], p[1], 100]) cylinder(d = 9, h = 3, $fn = 32); translate([p[0]*0.8, gy + (p[1] - gy)*0.8, 100]) cylinder(d = 6, h = 3); }
        difference() { union() { translate([0, gy, 102.99]) cylinder(d = 52.2, h = 1.01); translate([0, gy, 103.99]) cylinder(d1 = 52.2, d2 = 49.2, h = 3); translate([0, gy, 106]) cylinder(d = 49.2, h = 52); }   // cheminée haute : une balle repoussée vers le haut ne peut pas se percher sur le bord
            translate([0, gy, 99]) cylinder(d = 48.4, h = 7); translate([0, gy, 105.99]) cylinder(d1 = 48.4, d2 = 46, h = 3); translate([0, gy, 108]) cylinder(d = 46, h = 60); translate([-60, gy - 21.5, 99]) cube([60, 43, 70]); }
        intersection() { union() { paroi_r(0); paroi_r(1); } translate([-250, gy - 50, 100]) cube([260, 100, 80]); }
        translate([rx1 - 1.6, gy - 23.1, 100]) cube([1.6, 46.2, zr(rx1) + 12 - 100]);
        for (x = [-68, -108, -148]) translate([x - 3, gy - 23, 100]) cube([6, 46, 2.4]);
    }
    translate([0, gy, 90]) cylinder(d = 44, h = 30);
    translate([0, gy, 99.99]) cylinder(d1 = 44 + 2*seau_ch_bas + 0.02, d2 = 44, h = seau_ch_bas + 0.01, $fn = 64);      // chanfrein du dessous, comme seau9
    for (p = vr) translate([p[0], p[1], 100]) { visT(); translate([0, 0, 3]) cylinder(d = 6.6, h = 30, $fn = 32); }
}
// ---------- rallonge : à la place du coude, même emboîture et même passage (cône Ø44 -> Ø43, puis Ø43) ----------
module rallonge() difference() {
    union() { translate([0, 0, skirt_z]) cylinder(d = 57.2, h = colp_top + 1 - skirt_z); translate([0, 0, colp_top + 0.99]) cylinder(d1 = 57.2, d2 = 46.6, h = 6); translate([0, 0, colp_top]) cylinder(d = 46.6, h = H - colp_top);
        intersection() { translate([20, -5.6, skirt_z]) cube([10.6, 11.2, 40]); translate([0, 0, skirt_z]) { cylinder(d = 61.2, h = 25); translate([0, 0, 24.99]) cylinder(d1 = 61.2, d2 = 45, h = 9); } } }
    translate([0, 0, skirt_z - 1]) cylinder(d = 52.4, h = colp_top - skirt_z + 1);
    translate([22, -3.4, skirt_z - 1]) cube([6.6, 6.8, colp_top - skirt_z + 1]);
    translate([0, 0, colp_top - 0.01]) cylinder(d1 = col_id, d2 = coude_id, h = 3);
    translate([0, 0, colp_top]) cylinder(d = coude_id, h = 200, $fn = 128);
    for (a = [0, 180]) rotate([0, 0, a]) translate([10, 0, 0]) rotate([90, 0, 90]) linear_extrude(30) polygon([[0, 184], [12, 196], [12, 260], [0, 272], [-12, 260], [-12, 196]]);
}
// ---------- godet : à vide il pèse environ 5 g ; on y met des pièces de monnaie ----------
module godet(z = 185) translate([0, 0, z]) difference() { cylinder(d = 41.4, h = 30); translate([0, 0, 1]) cylinder(d = 39.8, h = 40); }

module piece(n) {
    if (n == "pied_colonne") pied9(crochet = true);
    if (n == "goulotte") goulotte9(bouche = true);
    if (n == "roue_4bras") roue_essai();
    if (n == "socle") socle();
    if (n == "palier") palier();
    if (n == "arbre") arbre();
    if (n == "bras") bras();
    if (n == "poignee") poignee();
    if (n == "tour") tour();
    if (n == "reserve") reserve();
    if (n == "rallonge") rallonge();
    if (n == "godet") godet();
    // factices pour les contrôles (jamais imprimés)
    if (n == "equerre") translate([20, 22, 0]) equerre9();
    if (n == "moteur") translate([24, wy, wz]) rotate([0, 90, 0]) cylinder(d = 25, h = 50);
    if (n == "planche") dessus9(bouche = true);
    if (n == "vis_fixes") {
        for (p = vp) translate([p[0], p[1], 4 - 14]) { cylinder(d = 2.5, h = 13); translate([0, 0, 12.3]) cylinder(d1 = 2.9, d2 = 5.6, h = 1.7); }
        for (p = concat(va, vt)) translate([p[0], p[1], 5 - 10]) { cylinder(d = 2.5, h = 10); translate([0, 0, 10]) cylinder(d = 5.5, h = 3); }
        for (p = vr) translate([p[0], p[1], 103 - 10]) { cylinder(d = 2.5, h = 10); translate([0, 0, 10]) cylinder(d = 5.5, h = 3); } }
    if (n == "vis_mobiles") {
        for (s = [0, 1]) translate([xg, wy, wz]) rotate([s ? 90 : -90, 0, 0]) translate([0, 0, 1.7]) cylinder(d = 2.5, h = 5);
        ax(xh + 4 - 8, 8, 2.5); ax(xh + 4, 3, 5.5); translate([0, 0, -50]) { ax(xh - 4, 8, 2.5); ax(xh + 8, 3, 5.5); } }
    if (n == "outils") {                 // clé 2,5 à la verticale de chaque vis du socle (Ø6 : porte-embout), clé 1,5 vers la goupille
        for (p = concat(vp, va, vt)) translate([p[0], p[1], 8.05]) cylinder(d = 6, h = 60);
        for (p = vr) translate([p[0], p[1], 106.05]) cylinder(d = 6, h = 60);
        translate([xg, wy + 7.1, wz]) rotate([-90, 0, 0]) cylinder(d = 3, h = 40); }
}
module orient(n) {
    if (n == "goulotte") translate([0, 0, 99.5]) rotate([180, 0, 0]) piece(n);
    else if (n == "roue_4bras") rotate([0, -90, 0]) translate([3, -wy, -wz]) piece(n);
    else if (n == "socle") rotate([180, 0, 0]) piece(n);
    else if (n == "rallonge") translate([0, 0, H]) rotate([180, 0, 0]) piece(n);
    else if (n == "palier") rotate([0, -90, 0]) translate([-xp0, 0, 0]) piece(n);
    else if (n == "arbre") rotate([0, -90, 0]) translate([-4, -wy, -wz]) piece(n);
    else if (n == "poignee") rotate([0, -90, 0]) translate([-xh - 4, -wy, 50 - wz]) piece(n);
    else if (n == "bras") rotate([0, 90, 0]) translate([-xh - 4, -wy, -wz]) piece(n);
    else if (n == "tour") piece(n);
    else if (n == "reserve") translate([0, 0, -100]) piece(n);
    else if (n == "godet") translate([0, 0, -185]) piece(n);
    else piece(n);
}
if (which == "tout") for (n = ["pied_colonne", "goulotte", "roue_4bras", "socle", "palier", "arbre", "bras", "poignee", "tour", "reserve", "rallonge", "godet"]) piece(n);
else if (imp) orient(which); else piece(which);
