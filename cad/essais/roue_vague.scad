// =====================================================================
//  ESSAI « roue en vague » : banc d'alimentation en balles de ping-pong
//  Une roue à plat, à 3 creux, pousse les balles dans un tube horizontal qui remonte (coude R45).
//  Repère : axe de la roue en (0,0), fond de la poche à z = 0, tube vers +X en y = 38, colonne en (87, 38).
//  La roue tourne dans le sens des aiguilles d'une montre vue de dessus.
//  Tout s'imprime sans support, dans l'orientation donnée par imp().
//  Export : openscad -D 'which="corps"' -D imp=1 -o corps.stl roue_vague.scad
// =====================================================================
which = "tout"; imp = 0; $fn = 72;
Rp = 59; ht = 42;                       // poche : rayon, hauteur sous toit
yb = 38; xb = 42; Rc = 45; rt = 21.5;   // tube : axe, début du coude, rayon du coude, rayon intérieur
xc = xb + Rc; zc = rt + Rc;             // colonne : x = 87, début à z = 66,5
ep = 2; fond = 3;
pt = 1.6;                               // paroi des tubes
La = [130, 130];                        // tronçons de colonne
am = 295.3;                             // direction de la paroi amovible / bouche de gouttière
gz = 70; pz0 = 55; pz1 = 98;           // dessus de la chambre ; bas et haut du puits de chargement
pu = [-8.7, -32.6];                     // axe du puits de chargement (direction 255°)
ro = 13.4;                              // recul du mur au-dessus de la rampe
// ---- STS3215 (cotes de systeme_v10.scad) et disque alu Ø24 ----
sL = 45.2; sW = 24.7; sH = 35; sA = 10.1; dg = 2; dh = 3;
zs = -fond;                             // dessus du servo contre le dessous du fond
zd = zs + dg + dh;                      // dessus du disque : z = 2
// ---- bossages : 7 vis de toit, 4 pieds ----
function P(a, r = 65) = [r*cos(a), r*sin(a)];
bos = [P(345), P(240), P(175), P(120), [40, yb + 27.3], [xc + 19.3, yb + 19.3], [76, yb - 27.3]];
pieds = [0, 1, 3, 5];
vf = [[-17, 17], [-17, -17], [42, 17], [42, -17]];   // vis du berceau (ou du palier), par le dessus

// ---------- veine de passage des balles ----------
module dq(a, r = rt) translate([xb + Rc*sin(a), yb, rt + Rc*(1 - cos(a))]) rotate([0, 90 - a, 0]) cylinder(r = r, h = 0.02, center = true);
module dr(r = rt) translate([0, yb, rt]) rotate([0, 90, 0]) cylinder(r = r, h = 0.02, center = true);
da = 7.5;
module tore() { hull() { dr(); dq(0); } for (a = [0:da:89]) hull() { dq(a); dq(a + da); } }
module leve() {                          // la même veine prolongée vers le haut (aucun surplomb à l'impression)
    hull() { dr(); dq(0); translate([0, 0, 60]) { dr(); dq(0); } }
    for (a = [0:da:89]) hull() { dq(a); dq(a + da); translate([0, 0, 60]) { dq(a); dq(a + da); } }
}
module biais(d = 0) translate([0, yb + 50, 0]) rotate([90, 0, 0]) linear_extrude(100) polygon([[40.8 - d, ht - 0.2], [100.8 - d, ht + 59.8], [200, ht + 59.8], [200, ht - 0.2]]);
module veine_haut() {
    tore();
    intersection() { leve(); biais(); translate([-100, -100, ht - 0.2]) cube([400, 400, zc - ht + 0.2]); }
    intersection() { leve(); biais(); translate([xc, yb, zc - 7]) cylinder(r1 = rt + 9, r2 = rt - 0.01, h = 9); }
    translate([xc, yb, zc - 0.01]) cylinder(r = rt, h = 1);
}
module contour(d) { hull() { translate([20, yb]) circle(rt + d); translate([xc, yb]) circle(rt + d); } }

// ---------- ouverture du dessus (demi-poche, côté 225°). Bord mince puis rampe à 45° : il SOULÈVE la balle du dessus ;
// une première version penchée dans l'autre sens la rabattait et la coinçait contre la balle poussée (simulation) ----------
module dessus_ouvert(d) rotate([0, 0, 45]) translate([0, 100, 0]) rotate([90, 0, 0]) linear_extrude(200)
    polygon([[d, ht - 2], [d, ht + 0.6], [d + ro, ht + 0.6 + ro], [d + ro, 300], [-300, 300], [-300, ht - 2]]);

// ---------- secteur d'anneau ----------
module sect(r1, r2, a, h) rotate([0, 0, am]) linear_extrude(h) intersection() {
    difference() { circle(r2); circle(r1); }
    polygon([[0, 0], [200*cos(a), -200*sin(a)], [200, -120*sin(a)], [200, 120*sin(a)], [200*cos(a), 200*sin(a)]]);
}
module sect2(r1, r2, a1, a2, h) for (s = [0, 1]) rotate([0, 0, am]) mirror([0, s, 0]) linear_extrude(h) intersection() {
    difference() { circle(r2); circle(r1); }
    polygon([[0, 0], [200*cos(a1), 200*sin(a1)], [200*cos(a2), 200*sin(a2)]]);
}

module lucarne(d) rotate([0, 0, am]) translate([50, 0, 0]) rotate([90, 0, 90]) linear_extrude(30)   // passage au-dessus de la bouche
    polygon([[-23 + d, ht - 1], [-23 + d, ht + 1], [-2 + d, 64 - d], [2 - d, 64 - d], [23 - d, ht + 1], [23 - d, ht - 1]]);
// ---------- pièces ----------
module corps() difference() {
    union() {
        translate([0, 0, -fond]) cylinder(r = Rp + ep, h = ht + fond);
        translate([0, 0, -fond]) linear_extrude(ht + fond) contour(ep);
        for (b = bos) translate([b[0], b[1], -fond]) cylinder(d = 9, h = ht + fond, $fn = 32);
        translate([0, 0, -fond]) sect2(Rp + 1, 70, 32.2, 36, ht + fond);     // crochets de la paroi amovible
        translate([0, 0, -fond]) sect2(67.4, 70, 28, 36, ht + fond);
        translate([0, 0, -fond]) sect(Rp, 70, 36, fond);
    }
    translate([0, 0, 0]) cylinder(r = Rp, h = 100);
    intersection() { leve(); translate([-50, -100, -1]) cube([300, 300, 100]); }
    translate([0, 0, -10]) cylinder(d = 26, h = 20);                       // disque alu
    for (v = vf) translate([v[0], v[1], -fond - 1]) { cylinder(d = 3.4, h = 10, $fn = 24); translate([0, 0, 1 + fond - 2]) cylinder(d1 = 3.2, d2 = 6.8, h = 2.01, $fn = 32); }
    for (b = bos) translate([b[0], b[1], ht - 14]) cylinder(d = 2.6, h = 20, $fn = 20);
    for (i = pieds) translate([bos[i][0], bos[i][1], -fond - 1]) cylinder(d = 2.6, h = 15, $fn = 20);
    translate([0, 0, 0]) sect(Rp - 5, 67.4, 26, 100);                         // fenêtre
    translate([0, 0, 0]) sect(Rp + ep, 67.4, 32.2, 100);
}
module toit() difference() {
    union() {
        translate([0, 0, ht]) linear_extrude(3) { circle(Rp + ep); contour(ep); }
        for (b = bos) hull() { translate([b[0], b[1], ht]) cylinder(d = 9, h = 3, $fn = 32); translate([b[0] - 4*sign(b[0])*(abs(b[0]) > 30 ? 1 : 0), b[1] - 5*sign(b[1] - (b[0] > 30 && b[1] > 0 ? yb : 0)), ht]) cylinder(d = 9, h = 3, $fn = 32); }
        translate([0, 0, ht]) sect2(Rp, 70, 27.5, 36, 3);                     // ferme le haut des crochets
        intersection() { translate([0, 0, ht]) cylinder(r = Rp + ep, h = gz - ht); dessus_ouvert(ep + 0.6); }   // garde-corps
        translate([0, 0, ht]) cylinder(r = 11, h = 3);
        translate([0, 0, ht]) cylinder(r1 = 13, r2 = 8.6, h = 8);
        for (p = vt) rotate(45) translate([p[0], p[1], ht]) cylinder(d = 8, h = gz - ht, $fn = 32);
        intersection() { translate([0, 0, ht]) linear_extrude(zc - ht) contour(ep); biais(3); }                 // haut du coude
        translate([xc, yb, zc - 6]) cylinder(d1 = 2*(rt + ep), d2 = 50.6, h = 4);
        translate([xc, yb, zc - 2.01]) cylinder(d = 50.6, h = 12);
        translate([17, yb - 10, ht]) cube([21, 20, 51 - ht]);                       // assise de la languette
    }
    difference() { intersection() { cylinder(r = Rp, h = 300); dessus_ouvert(0); } translate([0, 0, ht]) cylinder(r1 = 13, r2 = 8.6, h = 8); }
    for (p = vt) rotate(45) translate([p[0], p[1], gz - 12]) cylinder(d = 2.6, h = 20, $fn = 20);
    veine_haut();
    lucarne(0);
    translate([0, 0, 0]) cylinder(r = Rp, h = ht);
    translate([xc, yb, zc]) cylinder(d = 2*(rt + pt) + 0.4, h = 30);
    translate([0, 0, 40]) cylinder(d = 14.4, h = 20);
    translate([39, yb - 8.7, ht - 1]) cube([21, 17.4, 15]);                   // passage de la languette
    for (x = [22, 32]) translate([x, yb, ht + 0.8]) cylinder(d = 2.6, h = 10, $fn = 20);
    for (b = bos) translate([b[0], b[1], ht - 1]) cylinder(d = 3.4, h = 6, $fn = 24);
}
// languette TPU : 2 raideurs selon l'épaisseur. Elle se lève quand la balle avance et bute contre elle si la pile recule
module languette(t = 3.4) translate([0, yb + 8, 0]) rotate([90, 0, 0]) difference() {
    linear_extrude(16) { translate([17, 51]) square([22, t]);
        hull() { translate([39, 51 + t/2]) circle(d = t, $fn = 24); translate([62 - t/2*0.55, 36 + t/2]) circle(d = t, $fn = 24); } }
    for (x = [22, 32]) translate([x, 45, 8]) rotate([-90, 0, 0]) cylinder(d = 3.4, h = 20, $fn = 24);
}
vt = [[ro + 6.4, 50], [ro + 6.4, -50], [ro + 6.4, -6]];   // vis du couvercle (repère tourné de 45°)
module couvercle() difference() {       // ferme la chambre : les doigts n'atteignent pas la roue ; les balles entrent une par une
    union() {
        intersection() { translate([0, 0, gz]) cylinder(r = Rp + ep, h = 2.4); dessus_ouvert(ep + 0.6); }
        for (p = vt) rotate(45) translate([0, 0, gz]) hull() { translate([p[0], p[1]]) cylinder(d = 8, h = 2.4, $fn = 32); translate([p[0] - 9, p[1]*0.9]) cylinder(d = 8, h = 2.4, $fn = 32); }
    }
    translate([pu[0], pu[1], gz - 1]) cylinder(d = 49.4, h = 100);
    translate([0, 0, gz - 1]) cylinder(d = 14.6, h = 20);
    for (p = vt) rotate(45) translate([p[0], p[1], gz - 1]) cylinder(d = 3.4, h = 10, $fn = 24);
}
module puits() translate([pu[0], pu[1], 0]) difference() {   // posé dans le trou du couvercle : une balle dessous arrête la file
    union() { translate([0, 0, pz0]) cylinder(d = 48.8, h = pz1 - pz0); translate([0, 0, gz + 2.3]) cylinder(d1 = 48.8, d2 = 52, h = 1.6); translate([0, 0, gz + 3.89]) cylinder(d = 52, h = 1.5); }
    translate([0, 0, pz0 - 1]) cylinder(d = 46, h = 100);
}
module paroi_fermee(haut = true) { if (haut) intersection() { lucarne(0.3); difference() { cylinder(r = Rp + ep, h = 80); cylinder(r = Rp, h = 200, center = true); } }
    translate([0, 0, 0.2]) { sect(Rp, Rp + ep + 0.4, 25.6, ht - 0.5); sect(Rp + ep + 0.2, 66.9, 31.6, ht - 0.5); } }
module paroi_gouttiere() rotate([0, 0, am]) difference() {
    union() {
        rotate([0, 0, -am]) paroi_fermee(false);
        translate([60, -26, 0.2]) cube([70, 52, 32.8]);
    }
    hull() for (x = [55, 135]) translate([x, 0, 1 + 23 + 0.2*(x - 59)]) rotate([0, 90, 0]) { cylinder(r = 23, h = 0.1); translate([-60, 0, 0]) cylinder(r = 23, h = 0.1); }
}
// ---- roue ----
module croix(d = 0) difference() { circle(11 + d); for (a = [0:90:270]) rotate(a) translate([8.5, 0]) circle(3.6 - d, $fn = 32); for (a = [0:90:270]) rotate(a) translate([8.5, -3.6 + d]) square([10, 7.2 - 2*d]); }
module moyeu() translate([0, 0, zd]) difference() {
    union() { cylinder(d = 28, h = 10 - zd); linear_extrude(38 - zd) croix(); }
    for (a = [0:90:270]) rotate(a) { translate([8, 0, -1]) cylinder(d = 3.4, h = 20, $fn = 24); translate([8, 0, 3.5]) cylinder(d = 6.2, h = 40, $fn = 32); }
    translate([0, 0, -1]) cylinder(d = 6.3, h = 9, $fn = 32);                 // vis du disque, ou pivot du palier
    translate([0, 0, 10]) cylinder(d = 2.6, h = 40, $fn = 20);
}
function inv(q, a = 30) = [a*cos(q) - a*(-q*PI/180)*sin(q), a*sin(q) + a*(-q*PI/180)*cos(q)];   // (radial, vers l'avant)
qm = -sqrt(51*51 - 900)/30*180/PI;
module bras2d() {   // repère : radial = +Y, avant = +X
    pts = concat([[10, 0, 7]], [for (i = [0:16]) let(p = inv(qm*i/16)) [p[0], p[1], 4]]);
    for (i = [0:len(pts) - 2]) hull() for (p = [pts[i], pts[i + 1]]) translate([p[1], p[0]]) circle(p[2], $fn = 40);
}
module roue_tpu() translate([0, 0, 10]) linear_extrude(22) difference() {
    union() { circle(14); for (a = [0:120:240]) rotate(-a) bras2d(); }
    croix(0.15);
}
module chapeau(L) translate([0, 0, 32.2]) difference() {   // L : haut de l'arbre
    union() { cylinder(d = 28, h = 9.1); cylinder(d = 13.8, h = L - 32.2); }
    translate([0, 0, -0.01]) linear_extrude(6) croix(0.2);
    cylinder(d = 3.4, h = 200, $fn = 24);
    translate([0, 0, 9.5]) cylinder(d = 6.4, h = 200, $fn = 32);
    if (L > 80) for (a = [0:60:300]) rotate(a) translate([5.9, -10, L - 32.2 - 14]) cube([10, 20, 20]);
}
module bras_manivelle() translate([0, 0, 145]) difference() {
    union() { hull() { cylinder(d = 24, h = 8); translate([50, 0, 0]) cylinder(d = 14, h = 8); } cylinder(d = 24, h = 14); }
    translate([0, 0, -1]) rotate(30) cylinder(d = 12.1/cos(30), h = 20, $fn = 6);
    translate([50, 0, -1]) cylinder(d = 2.6, h = 20, $fn = 20);
}
module poignee() translate([50, 0, 153.4]) difference() { cylinder(d1 = 15, d2 = 18, h = 26); translate([0, 0, -1]) cylinder(d = 3.6, h = 40, $fn = 24); translate([0, 0, 4]) cylinder(d = 6.6, h = 40, $fn = 32); }
// ---- dessous ----
module lugs(h) for (v = vf) translate([v[0], v[1], -fond - h]) cylinder(d = 9, h = h, $fn = 32);
module trous_lugs() for (v = vf) translate([v[0], v[1], -fond - 9]) cylinder(d = 2.6, h = 10, $fn = 20);
module berceau() difference() {
    union() {
        translate([-sA - 2.35, -sW/2 - 2.35, zs - sH - 2]) cube([sL + 4.7, sW + 4.7, sH + 2]);
        for (v = vf) hull() { translate([v[0], v[1], zs - 10]) cylinder(d = 9, h = 10, $fn = 32); translate([v[0] < 0 ? -9 : 33, v[1] < 0 ? -11 : 11, zs - 26]) cylinder(d = 5, h = 26, $fn = 24); }
    }
    translate([-sA - 0.35, -sW/2 - 0.35, zs - sH]) cube([sL + 0.7, sW + 0.7, sH + 1]);
    translate([10, -8, zs - sH - 9]) cube([40, 16, 30]);                      // connecteurs du bus
    trous_lugs();
}
module palier() difference() {                                              // à la place du servo, pour l'essai à la manivelle
    union() { translate([0, 0, zs - 5]) linear_extrude(5) { circle(14); for (v = vf) hull() { circle(4.5, $fn = 32); translate(v) circle(4.5, $fn = 32); } } translate([0, 0, zs - 0.01]) cylinder(d = 24, h = zd - 0.1 - zs); cylinder(d = 5.9, h = 9, $fn = 32); }
    trous_lugs();
}
module pied() translate([0, 0, -fond - 42]) difference() {
    union() { cylinder(d1 = 34, d2 = 30, h = 3); cylinder(d1 = 16, d2 = 11, h = 42); }
    translate([0, 0, -1]) cylinder(d = 6.6, h = 39, $fn = 32); cylinder(d = 3.4, h = 60, $fn = 24);
    for (a = [0, 180]) rotate(a) translate([11.6, 0, -1]) cylinder(d = 4, h = 9, $fn = 24);
}
// ---- colonne ----
module tube(L, fentes = true, manchon = true) difference() {
    union() { cylinder(r = rt + pt, h = L); if (manchon) { translate([0, 0, L - 6]) cylinder(r1 = rt + pt, r2 = 25.3, h = 4); translate([0, 0, L - 2.01]) cylinder(r = 25.3, h = 12); } }
    translate([0, 0, -1]) cylinder(r = rt, h = L + 20);
    translate([0, 0, -0.01]) cylinder(r1 = rt + 0.8, r2 = rt, h = 1.2);     // chanfrein : la balle qui monte n'accroche pas
    if (manchon) translate([0, 0, L]) cylinder(r = rt + pt + 0.2, h = 30);
    if (fentes) for (a = [60:120:300]) rotate(a) translate([0, 0, 15]) rotate([90, 0, 90]) linear_extrude(40) polygon([[0, 0], [7, 8], [7, L - 36], [0, L - 26], [-7, L - 36], [-7, 8]]);
}
module sortie() difference() { tube(75, false, false); translate([-rt - 5, -50, 75]) rotate([0, 35, 0]) translate([0, 0, 0]) cube([120, 100, 100]); }

module fantome_servo() { translate([-sA, -sW/2, zs - sH]) cube([sL, sW, sH]); translate([0, 0, zs]) cylinder(d = 5.9, h = 4.5); }
module disque() translate([0, 0, zs + dg]) difference() { cylinder(d = 24, h = dh); translate([0, 0, -1]) cylinder(d = 6, h = 9); for (a = [0:90:270]) rotate(a) translate([8, 0, -1]) cylinder(d = 3, h = 9, $fn = 16); }

module piece(n) {
    if (n == "corps") corps();
    if (n == "toit") toit();
    if (n == "roue_tpu") roue_tpu();
    if (n == "moyeu") moyeu();
    if (n == "languette_souple") languette(3.4);
    if (n == "languette_ferme") languette(4.2);
    if (n == "couvercle") couvercle();
    if (n == "puits") puits();
    if (n == "paroi_fermee") paroi_fermee();
    if (n == "paroi_gouttiere") paroi_gouttiere();
    if (n == "chapeau") chapeau(58);
    if (n == "arbre_manivelle") chapeau(159);
    if (n == "bras_manivelle") bras_manivelle();
    if (n == "poignee") poignee();
    if (n == "berceau_servo") berceau();
    if (n == "palier") palier();
    if (n == "pied") translate([bos[0][0], bos[0][1], 0]) pied();
    if (n == "tube") translate([xc, yb, zc]) tube(130);
    if (n == "sortie") translate([xc, yb, zc + 260]) sortie();
    if (n == "servo") fantome_servo();
    if (n == "disque") disque();
}
module orient(n) {
    if (n == "languette_souple" || n == "languette_ferme") rotate([-90, 0, 0]) piece(n);
    else piece(n);
}
if (which == "tout") { for (n = ["corps", "toit", "roue_tpu", "moyeu", "languette_souple", "paroi_fermee", "couvercle", "puits", "chapeau", "berceau_servo", "servo", "disque", "tube", "sortie"]) piece(n);
    translate([0, 0, 130]) piece("tube"); for (i = pieds) translate([bos[i][0], bos[i][1], 0]) pied(); }
else if (imp) orient(which); else piece(which);
