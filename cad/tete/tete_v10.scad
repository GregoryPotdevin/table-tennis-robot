// =====================================================================
//  Tête de lancement v0.10 « Micro-3R » – 3 roues Ø38 mm + 3× 2207 1500 KV (12 V)
//  - Moteurs : 2207 1500 KV (CW, arbre M5 intégré, Ø27,5 × 19,5 mm, ~33 g, entraxe 16×16 M3)
//  - Mini ESC 4-en-1 20×20 mm (HAKRC 15A/25A BLHeli_S, 31 × 30 × 5 mm) intégré dans le contour haut
//  - Plus d'adaptateur à pince : moyeu serré directement sur l'arbre M5 intégré (zéro balourd)
//  - Roues : Ø38 mm (jante Ø32, bande TPU 85A/95A 3 mm), écrasement 1,5 mm
//  - Encombrement : ~124 × 130 × 56 mm (contre 188 × 175 × 81 mm sur v0.9 → volume ÷ 2,7)
//  - NFC déplacé sur le socle : zéro fil NFC près des roues, zéro métal moteur derrière l'antenne
//  Convention : la balle sort vers +Y. Les 3 roues sont à 120° autour de Y.
// =====================================================================

part = "assembly";
$fn = 72;

// ---------- Balle & roues compactes ----------
ball_d     = 40;
squeeze    = 1.5;      // écrasement radial par chaque roue (mm)
tyre_od    = 38;       // Ø38 mm : adapté aux RS2205 2300 KV sous 12 V (v_max ~47 m/s utile)
tyre_id    = 32;
tyre_w     = 12;
rim_od     = 32;
rim_id     = 20;
flange_od  = 36;
flange_t   = 1.5;
clamp_t    = 2.2;
web_t      = 6.0;      // voile central serré directement par l'écrou nylstop M5
web_front  = 1.5;      // face avant du voile (côté écrou M5 ; laisse le flasque arrière dégagé devant la cloche Ø28)
bore_d     = 5.2;      // arbre M5 intégré du RS2205
adapter_h  = 1.0;      // dégagement entre le dos de la jante (z = 8,0) et le dessus de la cloche

// ---------- Moteur 2207 1500 KV (6S, arbre M5 CW intégré, ~33 g) ----------
motor_d    = 27.5;     // Ø27,5 mm nominal (EMAX ECO II 2207 / 2306)
motor_len  = 19.5;     // base -> dessus de la cloche (siège d'hélice/moyeu)
shaft_len  = 13.0;     // filetage M5 au-dessus de la cloche
mount_a    = 16;       // entraxe trous M3 standard 16 × 16 mm (2207 / 2306)
mount_b    = 16;

// ---------- Structure compacte ----------
wall       = 2.2;
plate_t    = 4.5;      // plaque arrière
front_t    = 3.5;      // plaque avant
inner_y    = 24;       // demi-espacement intérieur (48 mm entre plaques vs 72 mm en v0.9)
bracket_t  = 7.0;
bracket_w  = 34;
insert_d   = 4.0;      // inserts laiton M3 à chaud
m3         = 3.4;

// ---------- Dérivés ----------
rc         = ball_d/2 + tyre_od/2 - squeeze;   // 37,5 mm (vs 46,5 mm en v0.9)
web_back   = web_front + web_t;                // +7,5 mm
bell_top   = 9.0;                              // 1,0 mm derrière la collerette arrière de la roue (z = 8,0)
bracket_z0 = bell_top + motor_len;             // 27,5 mm (vs 42,5 mm en v0.9 !)
angles     = [90, 210, 330];
tube_id    = 41.6;
tube_od    = 46.4;
sleeve_end = -17;                              // nez du tube d'alimentation (dégage les roues Ø38)

// ---------- Réglage de l'écrasement par cales ----------
travel     = 2.0;
mplate_t   = 3.5;
shim_ref   = 2.0;
shim_t     = 2.0;
adj        = shim_ref - shim_t;
lip_x      = 14.5;

// ---------- Repères locaux de roue (z = axe vers le moteur, x = radial) ----------
module wheel_frame10(a) {
    c = cos(a); s = sin(a);
    multmatrix([[c,0,-s,rc*c],[0,1,0,0],[s,0,c,rc*s],[0,0,0,1]]) children();
}
module wheel_frame2d10(a) {
    c = cos(a); s = sin(a);
    multmatrix([[c,-s,0,rc*c],[s,c,0,rc*s],[0,0,1,0],[0,0,0,1]]) children();
}
module slab10(y0, y1) { translate([0,y1,0]) rotate([90,0,0]) linear_extrude(y1-y0) children(); }

// ---------- Profil extérieur de la tête ----------
module outline10() {
    hull() for (a = angles) wheel_frame2d10(a) {
        circle(r = tyre_od/2 + 3.5 + wall);
        translate([-bracket_w/2 - 1.5, bracket_z0 - 3]) square([bracket_w + 3, bracket_t + 5]);
    }
}
module wall_ring10() {
    intersection() {
        difference() { outline10(); offset(delta = -wall) outline10(); }
        union() for (a = angles) wheel_frame2d10(a) circle(r = 31);
    }
}

rear_screws10 = [[28, 17], [-28, 17], [28, -17], [-28, -17]];
function front_pts10() = [ for (a = angles) for (sx = [-10, 10])
    [rc*cos(a) + sx*cos(a) - (bracket_z0 + bracket_t/2)*sin(a),
     rc*sin(a) + sx*sin(a) + (bracket_z0 + bracket_t/2)*cos(a)] ];
function wire_pts10() = [ for (a = angles)
    [rc*cos(a) - 22*sin(a), rc*sin(a) + 22*cos(a)] ];

module slot10(x, y, d, h) { hull() for (dx = [-travel, travel]) translate([x+dx, y, 0]) cylinder(d=d, h=h, $fn=20); }

module bracket10() {
    difference() {
        union() {
            translate([-bracket_w/2, -inner_y, bracket_z0]) cube([bracket_w, 2*inner_y, bracket_t]);
            translate([lip_x, -14, bracket_z0 + bracket_t - 0.01]) cube([bracket_w/2 - lip_x, 28, mplate_t]);
        }
        for (p = [[mount_a/2,0],[-mount_a/2,0],[0,mount_b/2],[0,-mount_b/2]])
            translate([0,0,bracket_z0 - 1]) slot10(p[0], p[1], m3, bracket_t + 2);
        translate([0,0,bracket_z0 - 1]) slot10(0, 0, 9, bracket_t + 2);
        for (sx = [-10, 10]) translate([sx, inner_y - 6, bracket_z0 + bracket_t/2])
            rotate([-90,0,0]) cylinder(d = insert_d, h = 7, $fn = 20);
    }
}

module motor_plate10() {
    difference() {
        translate([-12.5, -14, bracket_z0 + bracket_t]) cube([25, 28, mplate_t]);
        for (p = [[mount_a/2,0],[-mount_a/2,0],[0,mount_b/2],[0,-mount_b/2]])
            translate([p[0], p[1], bracket_z0 + bracket_t - 1]) cylinder(d = m3, h = mplate_t + 2, $fn = 20);
        translate([0, 0, bracket_z0 + bracket_t - 1]) cylinder(d = 9, h = mplate_t + 2);
    }
}

module frame10() {
    difference() {
        union() {
            slab10(-inner_y - plate_t, -inner_y) outline10();
            slab10(-inner_y, sleeve_end) circle(d = tube_od);
            slab10(-inner_y, inner_y) wall_ring10();
            for (a = angles) wheel_frame10(a) bracket10();
        }
        slab10(-inner_y - plate_t - 1, sleeve_end + 1) circle(d = tube_id);
        translate([0, sleeve_end, 0]) rotate([90,0,0]) cylinder(d1 = tube_id + 3, d2 = tube_id, h = 1.5);
        for (p = rear_screws10) translate([p[0], -inner_y - plate_t - 0.01, p[1]])
            rotate([-90,0,0]) cylinder(d = insert_d, h = 6, $fn = 20);
        for (p = wire_pts10()) translate([p[0], -inner_y + 1, p[1]]) rotate([90,0,0]) cylinder(d = 12, h = plate_t + 2, $fn = 24);
    }
}

// ---------- Plaque avant (avec logement capteur de tir TCRT5000, sans NFC) ----------
tir10_a = 150;     // créneau haut-gauche entre roue haut (90°) et roue bas-gauche (210°)
tir10_r = 28.0;
module front_plate10() {
    difference() {
        slab10(inner_y, inner_y + front_t) outline10();
        slab10(inner_y - 1, inner_y + front_t + 1) circle(r = 25);   // sortie balle Ø50 mm
        for (p = front_pts10()) translate([p[0], inner_y - 1, p[1]]) rotate([-90,0,0]) {
            cylinder(d = m3, h = front_t + 2, $fn = 20);
            translate([0, 0, front_t + 1 - 1.7]) cylinder(d1 = m3, d2 = 6.4, h = 1.71, $fn = 20);
        }
        rotate([0, tir10_a, 0]) {
            translate([0, inner_y - 1, tir10_r + 8]) rotate([-90,0,0]) {
                cylinder(d = m3, h = front_t + 2, $fn = 20);
                translate([0, 0, front_t + 1 - 1.7]) cylinder(d1 = m3, d2 = 6.4, h = 1.71, $fn = 20);
            }
            translate([0, inner_y - 0.01, tir10_r + 14]) rotate([-90,0,0]) cylinder(d = 3.2, h = 2, $fn = 16);
        }
    }
}

// ---------- Roue compacte Ø38 mm (moyeu M5 + bande TPU + bague serrage) ----------
tz0_10 = -tyre_w/2 + 0.5;   // -5,5
tz1_10 =  tyre_w/2 + 0.5;   // +6,5

module hub10() {
    difference() {
        union() {
            translate([0, 0, tz0_10]) cylinder(d = rim_od, h = tz1_10 - tz0_10 + flange_t);
            translate([0, 0, tz1_10]) cylinder(d = rim_od + 2.0, h = flange_t);
            translate([0, 0, tz1_10]) cylinder(d1 = rim_od + 2.0, d2 = flange_od, h = 0.7);
            translate([0, 0, tz1_10 + 0.7]) cylinder(d = flange_od, h = flange_t - 0.7);
            translate([0, 0, web_front]) cylinder(d = rim_id + 1, h = web_t);
            // petit bossage central arrière jusqu'à z = 8,8 (appui direct sur la cloche du RS2205)
            translate([0, 0, web_back]) cylinder(d = 12, h = bell_top - web_back - 0.2, $fn = 28);
            for (i = [0:5]) rotate(i*60) translate([rim_od/2 - 0.5, -0.9, tz0_10]) cube([1.5, 1.8, tz1_10 - tz0_10]);
        }
        translate([0, 0, tz0_10 - 1]) cylinder(d = rim_id, h = web_front - tz0_10 + 1);
        translate([0, 0, -15]) cylinder(d = bore_d, h = 30, $fn = 28);
        for (a = [90, 210, 330]) rotate(a) translate([13.2, 0, tz0_10 - 0.01]) cylinder(d = 2.1, h = 7, $fn = 16);
    }
}

module tyre10() {
    difference() {
        translate([0, 0, tz0_10]) cylinder(d = tyre_od, h = tz1_10 - tz0_10);
        translate([0, 0, tz0_10 - 1]) cylinder(d = tyre_id, h = tyre_w + 2);
        for (i = [0:5]) rotate(i*60) translate([tyre_id/2 - 0.8, -1.05, tz0_10 - 1]) cube([2.1, 2.1, tyre_w + 2]);
    }
}

module clamp10() {
    difference() {
        translate([0, 0, tz0_10 - clamp_t]) cylinder(d = flange_od, h = clamp_t);
        translate([0, 0, tz0_10 - clamp_t - 1]) cylinder(d = rim_id, h = clamp_t + 2);
        for (a = [90, 210, 330]) rotate(a) translate([13.2, 0, tz0_10 - clamp_t - 1]) cylinder(d = 2.8, h = clamp_t + 2, $fn = 16);
    }
}

module bague_neutre10() {
    difference() {
        slab10(-inner_y - plate_t - 3.0, -inner_y - plate_t) circle(d = tube_id + 4.4);
        slab10(-inner_y - plate_t - 3.5, -inner_y - plate_t + 0.5) circle(d = tube_id);
    }
}

// ---------- Moteur factice RS2205 2300 KV ----------
module motor_rs2205() {
    color("Crimson") translate([0, 0, bell_top]) cylinder(d = motor_d, h = motor_len - 4.5, $fn = 36);
    color("DimGray") translate([0, 0, bell_top + motor_len - 4.5]) cylinder(d = 25.5, h = 4.5, $fn = 36);
    color("Silver")  translate([0, 0, bell_top - shaft_len]) cylinder(d = 4.9, h = shaft_len, $fn = 24);
    color("Silver")  translate([0, 0, web_front - 4.5]) cylinder(d = 8.6, h = 4.2, $fn = 6);   // écrou nylstop M5 (dans le creux avant du moyeu)
}

// ---------- Capteur de tir (TCRT5000 n°2 devant les roues, dans le créneau libre) ----------
module support_tir10() rotate([0, tir10_a, 0]) difference() {
    union() {
        translate([-6, inner_y - 4.0, tir10_r + 5]) cube([12, 4.0, 11]);
        translate([0, inner_y - 0.01, tir10_r + 14]) rotate([-90,0,0]) cylinder(d = 2.9, h = 1.9, $fn = 16);
        translate([-6, inner_y - 11.5, tir10_r + 5]) cube([12, 7.5, 2.5]);
    }
    translate([0, inner_y - 5.0, tir10_r + 8]) rotate([-90,0,0]) cylinder(d = 2.6, h = 7, $fn = 16);
    translate([0, inner_y - 8.5, tir10_r + 4]) cylinder(d = 2.6, h = 5, $fn = 16);
}
module tcrt_tir10() rotate([0, tir10_a, 0]) {
    translate([-6, inner_y - 11.5, tir10_r + 3.2]) cube([12, 7.0, 1.6]);
    translate([-4.5, inner_y - 11.0, tir10_r - 2.0]) cube([9, 6.0, 5.2]);
}

// ---------- Manchon arrière compact v0.10 ----------
// Symétrique : oreille gauche Ø8,3 mm (pivot court) + flasque droit plat (palonnier alu Ø20 du STS3215)
// Patin TCRT5000 sur le dessus du tube (x = -11..+12, y = -54..-41) : dégagé des 2 bras de l'étrier et derrière l'ESC.
y_man10   = -inner_y - plate_t;        // -28,5 (contact plaque arrière)
yf_man10  = y_man10 - 5.0;             // -33,5 (face arrière de la bride)
man10_end = -57.0;                     // bout arrière du manchon
piv10_y   = -48.0;                     // axe d'inclinaison dans le repère tête (+3 mm de jeu frame/coude)
ear10_x   = 28.0;                      // demi-largeur des 2 oreilles symétriques (fourche ultra-fine sans bosse !)

module manchon_v10() {
    difference() {
        union() {
            slab10(yf_man10, y_man10) offset(r = 5) square([68 - 10, 48 - 10], center = true);
            slab10(man10_end, yf_man10) circle(d = tube_od);
            // 2 oreilles symétriques (pivots Ø8 gauche & droite : x = ±24..±31)
            for (sx = [-1, 1]) mirror([sx < 0 ? 1 : 0, 0, 0]) hull() {
                translate([ear10_x - 4, yf_man10, -13]) cube([7, 4, 26]);
                translate([ear10_x - 4, piv10_y, 0]) rotate([0, 90, 0]) cylinder(d = 17, h = 7, $fn = 40);
            }
            // Guignol d'inclinaison (r = 18 mm vers -Y sur la face interne de l'oreille droite, x = +24..+28)
            hull() {
                translate([ear10_x - 4, piv10_y, 0]) rotate([0, 90, 0]) cylinder(d = 12, h = 4, $fn = 24);
                translate([ear10_x - 4, piv10_y - 18, 0]) rotate([0, 90, 0]) cylinder(d = 10, h = 4, $fn = 24);
            }
            // patin TCRT5000 « balle prête » sur le dessus du tube (x = -14..+9, z = 19..28, y = -56..-43)
            translate([-14, man10_end + 1.0, 19]) cube([23, 13, 9]);
        }
        slab10(man10_end - 1, y_man10 + 1) circle(d = tube_id);
        slab10(y_man10 - 3.3, y_man10 + 0.5) circle(d = tube_id + 4.8);
        translate([0, man10_end - 0.01, 0]) rotate([-90, 0, 0]) cylinder(d1 = tube_id + 3, d2 = tube_id, h = 1.8);
        for (p = rear_screws10) translate([p[0], y_man10 + 1, p[1]]) rotate([90, 0, 0]) {
            cylinder(d = m3, h = 8, $fn = 20);
            translate([0, 0, 5.5]) cylinder(d = 6.4, h = 8, $fn = 20);
        }
        // Alésages Ø8,3 des 2 pivots symétriques
        for (sx = [-1, 1])
            translate([sx * (ear10_x - 0.5), piv10_y, 0]) rotate([0, 90, 0]) cylinder(d = 8.3, h = 14, center = true, $fn = 36);
        // Alésage Ø3,2 de l'axe de biellette (guignol à r = 18 mm)
        translate([ear10_x - 5, piv10_y - 18, 0]) rotate([0, 90, 0]) cylinder(d = 3.2, h = 8, $fn = 20);
        // fenêtre TCRT5000 centrée sur x = 0 + trou vis M3 à x = -10,5 (dans la matière du patin 23 mm)
        translate([-5.5, man10_end + 2.5, 18]) cube([11, 10, 11]);
        translate([-10.5, man10_end + 7.5, 19]) cylinder(d = 2.6, h = 10, $fn = 16);
    }
}

module capteur_manchon10() {
    // PCB TCRT5000 posé à plat sur le patin (z = 28,2..29,8, y = -56..-42), derrière l'ESC
    translate([-24, man10_end + 1.0, 28.2]) cube([30, 13, 1.6]);
    translate([-4.5, man10_end + 3.5, 21.2]) cube([9, 8, 7.0]);
}

// ---------- Mini ESC 4-en-1 20×20 mm (HAKRC 15A/25A BLHeli_S · 31 × 30 × 5 mm) INTÉGRÉ DANS LA TÊTE ----------
// 100 % dans le contour du lobe haut (z = 25,5..55,5 < sommet tête 65,5 mm) : RIEN ne dépasse !
// 4 colonnettes M3 (entraxe 20×20) + capot ventilé affleurant (y = -39..-28,5 : +4 mm devant le TCRT5000).
esc10_z0 = 25.5; esc10_w = 31.0; esc10_h = 30.0; esc10_t = 5.0;
esc10_zc = esc10_z0 + esc10_h / 2;   // 40,5 mm
module support_esc10() difference() {
    union() {
        // Capot périmétrique ventilé + 4 colonnettes 3 mm directement contre la plaque arrière (y_man10 = -28,5)
        translate([-esc10_w/2 - 2.2, y_man10 - 10.2, esc10_z0 - 1.0])
            cube([esc10_w + 4.4, 10.2, esc10_h + 2.5]);
        // 2 pattes basses reprises sous les vis hautes du manchon (z = 17, x = ±28) -> aucun perçage supplémentaire !
        for (sx = [-1, 1]) hull() {
            translate([sx * (esc10_w/2) - 2.5, yf_man10 - 2.2, esc10_z0]) cube([5, 2.2, 5]);
            translate([sx * 28 - 4.0, yf_man10 - 2.2, 14.5]) cube([8, 2.2, 6.5]);
        }
    }
    // Cavité interne pour le mini ESC 31 × 30 + dégagement air 3 mm devant et 2 mm derrière
    translate([-esc10_w/2 - 0.5, y_man10 - 8.5, esc10_z0 - 0.4])
        cube([esc10_w + 1.0, 9.0, esc10_h + 0.8]);
    // Grandes ouïes de ventilation arrière (convection libre sur les MOSFETs)
    for (dz = [-8, 0, 8])
        translate([-11, y_man10 - 11.5, esc10_zc + dz - 2.2]) cube([22, 4, 4.4]);
    // Ouvertures haut/bas de convection + passage fils moteurs côté gauche
    translate([-10, y_man10 - 8.5, esc10_z0 - 2.0]) cube([20, 6.5, 4.0]);
    translate([-10, y_man10 - 8.5, esc10_z0 + esc10_h - 0.5]) cube([20, 6.5, 4.0]);
    translate([-esc10_w/2 - 3.5, y_man10 - 8.0, esc10_zc - 7]) cube([4, 6.5, 14]);
    // 4 trous M3 entraxe 20 × 20 mm + 2 trous de reprise sur vis bride manchon
    for (sx = [-10, 10], sz = [-10, 10])
        translate([sx, y_man10 - 11.5, esc10_zc + sz]) rotate([-90, 0, 0]) cylinder(d = 3.2, h = 13, $fn = 16);
    for (sx = [-1, 1])
        translate([sx * 28, yf_man10 - 3.2, 17]) rotate([-90, 0, 0]) cylinder(d = 3.4, h = 6, $fn = 16);
}
module esc10() translate([-esc10_w/2, y_man10 - 3.0 - esc10_t, esc10_z0]) cube([esc10_w, esc10_t, esc10_h]);

// ---------- Aperçu autonome ----------
if (part == "assembly") {
    color("Gainsboro") frame10();
    color([0.55, 0.75, 0.95, 0.45]) front_plate10();
    color("LightSteelBlue") manchon_v10();
    color("DarkSlateGray") support_esc10();
    color("ForestGreen") esc10();
    for (a = angles) wheel_frame10(a) translate([adj, 0, 0]) {
        color("DarkOrange") hub10();
        color([0.15, 0.15, 0.15]) tyre10();
        color("DarkOrange") clamp10();
        motor_rs2205();
        color("SteelBlue") motor_plate10();
    }
    color("White") sphere(d = ball_d);
}
