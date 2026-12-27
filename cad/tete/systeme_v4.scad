// =====================================================================
//  Robot ping-pong – v0.4 « colonne centrale » (CONCEPT)
//  Repère monde : table à z = 0, colonne sur l'axe Z, la balle part vers +Y.
//  Fixe   : socle, bac, colonne, goulotte, pousseur, moteurs du doseur et d'orientation
//  Tourne : couronne + coude + fourche (axe Z)      -> orientation gauche-droite
//  Bascule: tête + manchon arrière (axe X au bout du coude) -> inclinaison
// =====================================================================
include <tete_3roues.scad>
part = "none";
$fn = 56;

// ---------- Cotes générales (À CONFIRMER : bac, tube) ----------
base_h   = 80;                  // socle
bac_r1   = 125; bac_r2 = 145; bac_h = 150;   // bac tronconique (~150 balles)
floor_z  = base_h;              // fond du bac
col_od   = 50; col_id = 44;     // colonne : tube PVC Ø50
col_top  = 250;                 // haut de la partie fixe
cham_z   = 45;                  // centre de la balle dans la chambre du pousseur
hole_r   = 90;                  // rayon du trou de sortie (côté -Y)
// ---------- Partie tournante ----------
bear_z   = 236;                 // roulement 61810 (50x65x7) + couronne GT2 120 dents
elb_R    = 50;                  // rayon du coude
out_y    = 62;                  // sortie du coude = axe d'inclinaison
out_z    = col_top + 20 + elb_R; // 320
fork_x   = 86;                  // bras de fourche (à l'extérieur de la tête)
// tête : son y local -62 tombe sur l'axe d'inclinaison
head_y   = out_y + 62;

function arc_pts(c, R, a0, a1, n) = [for (i=[0:n]) let(a=a0+(a1-a0)*i/n) [c[0]+R*cos(a), c[1]+R*sin(a)]];
// tube creux le long d'une liste de points (plan YZ)
module tube_path(P, od, id) {
    difference() {
        union() for (i=[0:len(P)-2]) hull() { translate([0,P[i][0],P[i][1]]) sphere(d=od,$fn=24); translate([0,P[i+1][0],P[i+1][1]]) sphere(d=od,$fn=24); }
        // canal intérieur prolongé de 30 mm aux deux bouts : les extrémités du tube sont OUVERTES
        let(n = len(P), d0 = P[0] - P[1], d1 = P[n-1] - P[n-2],
            Q = concat([P[0] + d0/norm(d0)*30], P, [P[n-1] + d1/norm(d1)*30]))
        union() for (i=[0:len(Q)-2]) hull() { translate([0,Q[i][0],Q[i][1]]) sphere(d=id,$fn=24); translate([0,Q[i+1][0],Q[i+1][1]]) sphere(d=id,$fn=24); }
    }
}
ELB = concat([[0, col_top - 6], [0, col_top + 20]],
             arc_pts([elb_R, col_top + 20], elb_R, 180, 90, 10),
             [[out_y + 4, out_z]]);

// ======================= PARTIE FIXE =======================
module socle()  { translate([-150,-150,0]) cube([300,300,base_h]); }
module bac() {
    translate([0,0,floor_z]) difference() {
        cylinder(r1=bac_r1, r2=bac_r2, h=bac_h);
        translate([0,0,3]) cylinder(r1=bac_r1-3, r2=bac_r2-3, h=bac_h);
        translate([0,0,-1]) cylinder(d=col_od+0.5, h=6);
        translate([0,-hole_r,-1]) cylinder(d=44, h=6);
    }
}
module colonne() {
    difference() {
        translate([0,0,cham_z-25]) cylinder(d=col_od, h=col_top-cham_z+25);
        translate([0,0,cham_z-26]) cylinder(d=col_id, h=col_top);
        translate([0,-30,cham_z]) rotate([90,0,0]) cylinder(d=43, h=40, center=true);   // entrée latérale
        translate([-5, 0, cham_z-30]) cube([10, 40, 40]);                               // fente des doigts
    }
}
module clapet() {   // deux languettes souples au-dessus de la chambre
    for (s=[-1,1]) translate([s*14, 0, cham_z+22]) rotate([0, s*-35, 0]) cube([12, 20, 1.2], center=true);
}
module goulotte() { tube_path([[-hole_r, floor_z-2], [-hole_r+20, floor_z-18], [-30, cham_z+2]], 50, 44); }
module pousseur() {  // roue à 3 doigts, axe X (tourne)
    rotate([0,90,0]) cylinder(d=16, h=8, center=true);
    for (a=[0,120,240]) rotate([a,0,0]) translate([-3,0,0]) hull() { cube([6,4,4],center=true); translate([0,0,36]) sphere(d=8); }
}
pous_c = [0, 30, cham_z - 22];
module moteur_pousseur() { translate([20, pous_c[1]-21, pous_c[2]-21]) cube([40,42.3,42.3]); }
module doseur() {    // anneau doseur, tourne autour de la colonne
    difference() {
        union() { cylinder(r=bac_r1-8, h=8); cylinder(r=40, h=16); }
        translate([0,0,-1]) cylinder(d=col_od+2, h=20);
        for (i=[0:5]) rotate(i*60) translate([hole_r,0,-1]) cylinder(d=43, h=12);
    }
    for (i=[0:5]) rotate(i*60+30) translate([70,0,8]) scale([1.6,0.6,0.5]) sphere(d=18);
}
module moteur_doseur() { translate([50, 40, floor_z-42]) cube([30, 30, 40]); translate([65,55,floor_z-2]) cylinder(d=14,h=14); }
module moteur_orient() { translate([-21.15, -62-21.15, bear_z-42]) cube([42.3,42.3,40]); translate([0,-62,bear_z-2]) cylinder(d=12.7,h=14); }
module support_moteur() { translate([-25,-62,bear_z-6]) cube([50, 40, 4]); }
module ir() { for (s=[-1,1]) translate([s*(col_od/2+5), 0, 214]) cube([10,16,14], center=true); }
module courroie() { hull() { translate([0,0,bear_z+3]) cylinder(d=78, h=8); translate([0,-62,bear_z+3]) cylinder(d=14, h=8); } }
module electronique() { translate([-120,-120,20]) cube([52,28,12]); translate([-50,-120,20]) cube([44,43,7]); }
module batterie() { translate([160,-80,0]) cube([75,155,26]); }

// ======================= PARTIE TOURNANTE (axe Z) =======================
module couronne() {
    translate([0,0,bear_z]) difference() { cylinder(d=78, h=14); translate([0,0,-1]) cylinder(d=65.2, h=16); }
    translate([0,0,bear_z]) difference() { cylinder(d=68, h=7); translate([0,0,-1]) cylinder(d=50.2, h=9); }  // roulement 61810 (factice)
}
module coude_brut() { tube_path(ELB, 46.4, 41.6); translate([0,0,col_top-8]) difference(){ cylinder(d=58,h=14); translate([0,0,-1]) cylinder(d=50.6,h=16);} }
// coude coupé net : entrée au ras du haut de colonne (chanfrein pour ne pas accrocher la balle),
// sortie sur le plan de l'axe d'inclinaison (le manchon de la tête prend le relais)
module coude() {
    difference() {
        intersection() { coude_brut(); translate([-100, -100, col_top - 8]) cube([200, out_y + 2 + 100, 200]); }
        translate([0,0,col_top - 0.01]) cylinder(d1 = col_id, d2 = tube_id, h = 3);
        translate([0, out_y - 12, out_z]) rotate([-90,0,0]) cylinder(d1 = tube_id, d2 = 45, h = 14.1);   // sortie évasée : la balle passe même tête inclinée
    }
}
module fourche() {
    // traverse autour de la couronne, puis deux bras qui montent jusqu'à l'axe d'inclinaison
    translate([0,0,bear_z+14]) difference() { hull() { cylinder(d=96, h=8); for (s=[-1,1]) translate([s*fork_x, 0, 0]) cylinder(d=24, h=8); } translate([0,0,-1]) cylinder(d=60, h=10); translate([55,20,-1]) cylinder(d=14, h=10); }   // trou Ø14 : passage du faisceau vers l ESC
    for (s=[-1,1]) hull() {
        translate([s*(fork_x+3), 0, bear_z+18]) cube([6, 22, 8], center=true);
        translate([s*(fork_x+3), out_y, out_z]) rotate([0,90,0]) cylinder(d=26, h=6, center=true);
    }
}
// 2 pivots courts (tige Ø8 × 66 ou vis épaulée M8) : un par côté, le centre reste libre pour la balle
pin_in = 31;   // le pivot s'arrête dans l'oreille, hors du passage (coude Ø46, douille Ø60)
module axe_inclinaison() { for (s=[-1,1]) translate([s*(pin_in + (fork_x+8-pin_in)/2), out_y, out_z]) rotate([0,90,0]) cylinder(d=8, h=fork_x+8-pin_in, center=true); }
module servo_ds3218() { translate([fork_x+6, out_y-20, out_z-10]) cube([20, 40.5, 20]); translate([fork_x+6, out_y-27, out_z-10]) cube([2.5, 54, 20]); }

// ======================= TÊTE (bascule, axe X) =======================
// manchon arrière v0.4 : reçoit la sortie du coude, oreilles de l'axe, entonnoir vers le tube de la tête
prox_dy = 0;                    // recul du capteur TCRT5000 le long du manchon (v0.9 : -6, voir systeme_v9)
meplat_l = 0;                   // méplat à z 28 sur le dessus du manchon, derrière la bride, sur cette longueur (v0.9 : ESC, voir systeme_v9)
srv_tete = false;               // v0.9 (9/12) : servo d'inclinaison embarqué sur la tête, porté par le manchon (berceau9 / berceau9_vide, voir systeme_v9) ; plus d'oreille droite
ent_long = true;
module manchon_v4() {
    y0 = -inner_y - plate_t; yf = y0 - 5;
    difference() {
        union() {
            slab(yf, y0) offset(r=6) square([84-12, 56-12], center=true);
            slab(-72, yf) circle(d=60);
            for (s = srv_tete ? [-1] : [-1,1]) translate([s*34 - 3, -72, -14]) cube([6, 26, 28]);
            if (srv_tete) berceau9();
            translate([0, prox_dy, 0]) rotate([0,-60,0]) translate([24, -64, -9]) cube([9, 14, 23]);   // patin du capteur de passage TCRT5000 (monte à z +14 pour loger la vis à z +11)
        }
        slab(-73, (srv_tete && ent_long) ? -71.99 : -54) circle(d=52);
        if (meplat_l > 0) translate([-31, yf - meplat_l, 28]) cube([62, meplat_l, 10]);   // méplat (v0.9 : passage du bas de l'ESC)
        translate([0, prox_dy, 0]) rotate([0,-60,0]) translate([18, -61, -6]) cube([16, 8, 12]);       // fenêtre du TCRT5000 (la balle passe à 1-8 mm)
        translate([0, prox_dy, 0]) rotate([0,-60,0]) translate([25, -57, 11]) rotate([0,90,0]) cylinder(d=2.6, h=10, $fn=16);   // vis M3 du module (taraudée dans le patin, 8 mm de prise)
        translate([0,-54,0]) rotate([90,0,0]) cylinder(d1=52, d2=tube_id, h=0.01);
        if (srv_tete && ent_long) hull() { translate([0,-72,0]) rotate([-90,0,0]) cylinder(d=52, h=0.01); translate([0,y0-3.3,0]) rotate([-90,0,0]) cylinder(d=tube_id, h=0.01); }   // entonnoir long
        else hull() { translate([0,-54.01,0]) rotate([-90,0,0]) cylinder(d=52, h=0.01); translate([0,y0,0]) rotate([-90,0,0]) cylinder(d=tube_id, h=0.01); }  // entonnoir
        slab(y0-1, y0+1) circle(d=tube_id);
        slab(y0-3.3, y0+0.01) circle(d=50);   // poche de la bague (neutre en v1, à lèvre TPU plus tard) : 3,3 mm pour une bague de 3 (10/12 : 0,3 de jeu axial)
        for (p = rear_screws) if (abs(p[0]) < 40) translate([p[0], y0 + 1, p[1]]) rotate([90,0,0]) cylinder(d=m3, h=8, $fn=24);
        for (s = srv_tete ? [-1] : [-1,1]) translate([s*34, -62, 0]) rotate([0,90,0]) cylinder(d=8.3, h=10, center=true, $fn=32);   // trous des pivots, dans les oreilles seulement (10/12 : Ø8,3, à repasser au foret de 8,3 : le pivot TOURNE dans l'oreille)
        if (!srv_tete) translate([34, -62, 2]) cylinder(d=2.6, h=14, $fn=16);   // vis sans tête M3 (oreille droite) : bloque le pivot droit
        if (srv_tete) berceau9_vide();
    }
}
module head_parts() { frame(); front_plate(); manchon_v4(); }

// ======================= Positions =======================
module en_tete() { translate([0, head_y, out_z]) children(); }   // repère tête -> monde
