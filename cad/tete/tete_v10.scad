// =====================================================================
//  Tête de lancement v0.10 « Micro-3R » – 3 roues Ø38 mm + 3× 2207 1500 KV (12 V)
//  - Moteurs : 3× 2207 1500 KV (CW, arbre M5 intégré, Ø27,5 × 19,5 mm, ~33 g, 16×16 M3)
//  - Mini ESC 4-en-1 20×20 mm (HAKRC 15A/25A BLHeli_S, 31 × 30 × 5 mm) intégré
//    dans le contour haut (z = 26,5..56,5 < sommet tête 64,2 mm) : rien ne dépasse.
//  - Moyeu serré directement sur l'arbre M5 intégré (plus d'adaptateur à pince).
//  - Roues : Ø38 mm (jante Ø32, bande TPU 95A 3 mm), écrasement radial 1,5 mm.
//  - Encombrement tête : ~124 × 131 × 60 mm (vs 188 × 175 × 81 mm en v0.9).
//  - Lecteur NFC : déplacé sur le socle (0 fil NFC dans le cardan ni près des roues).
//  Convention : repère tête, balle sort vers +Y, 3 roues à 120° autour de Y.
// =====================================================================

part10 = "assembly";
$fn = 72;

// ---------- Cotes matérielles À MESURER (cotes du commerce non encore vérifiées au pied à coulisse) ----------
mes_2207_d      = 27.5;   // À MESURER · diamètre cloche moteur 2207 1500 KV (nominal 27,5 mm)
mes_2207_len    = 19.5;   // À MESURER · base moteur -> siège moyeu sur dessus de cloche
mes_2207_shaft  = 13.0;   // À MESURER · longueur arbre fileté M5 au-dessus de la cloche
mes_esc20_w     = 31.0;   // À MESURER · largeur mini ESC 4-en-1 20×20 (HAKRC 15A/25A)
mes_esc20_h     = 30.0;   // À MESURER · hauteur mini ESC 4-en-1 20×20
mes_esc20_t     = 5.0;    // À MESURER · épaisseur mini ESC 4-en-1 avec composants

// ---------- Balle & roues compactes Ø38 mm ----------
ball_d10     = 40.0;
squeeze10    = 1.5;       // écrasement radial par chaque roue (mm)
tyre_od10    = 38.0;      // Ø38 mm (adapté 2207 1500 KV sous 12 V : 18 000 tr/min à vide, ~15 000 en charge)
tyre_id10    = 32.0;
tyre_w10     = 12.0;
rim_od10     = 32.0;
rim_id10     = 20.0;
flange_od10  = 36.0;
flange_t10   = 1.5;
clamp_t10    = 2.2;
web_t10      = 6.0;       // voile central serré directement par l'écrou nylstop M5
web_front10  = 1.5;       // face avant du voile (côté écrou M5 ; dégage la cloche Ø27,5)
bore_d10     = 5.2;       // arbre M5 intégré du 2207
adapter_h10  = 1.0;       // dégagement entre dos de jante (z = 8,0) et dessus de cloche

// ---------- Moteur 2207 1500 KV (arbre M5 CW intégré, entraxe 16×16 M3) ----------
motor_d10    = mes_2207_d;
motor_len10  = mes_2207_len;
shaft_len10  = mes_2207_shaft;
mount_a10    = 16.0;
mount_b10    = 16.0;

// ---------- Structure compacte ----------
wall10       = 2.4;       // paroi carter >= 1,2 mm partout
plate_t10    = 7.5;       // plaque arrière (inserts M3 borgnes prof. 5,5 mm + fond plein 2,0 mm >= 1,2 mm)
front_t10    = 4.0;       // plaque avant (vis M3×8 fraisées affleurantes)
inner_y10    = 24.0;      // demi-espacement intérieur (48 mm entre plaques vs 72 mm en v0.9)
bracket_t10  = 8.2;       // épaisseur support moteur : (8,2 - 4,0)/2 = 2,1 mm >= 2,0 mm autour des inserts M3
bracket_w10  = 34.0;
insert_d10   = 4.0;       // inserts laiton M3 à chaud
m3_10        = 3.4;

// ---------- Dérivés ----------
rc10         = ball_d10/2 + tyre_od10/2 - squeeze10;   // 37,5 mm (vs 46,5 mm en v0.9)
web_back10   = web_front10 + web_t10;                  // 7,5 mm
bell_top10   = 9.0;                                    // 1,0 mm derrière collerette arrière (z = 8,0)
bracket_z010 = bell_top10 + motor_len10;               // 28,5 mm (vs 42,5 mm en v0.9)
angles10     = [90, 210, 330];
tube_id10    = 41.6;
tube_od10    = 46.4;                                   // paroi 2,4 mm
sleeve_end10 = -18.5;                                  // nez du tube d'alimentation (jeu > 3,2 mm sur roues Ø38 même avec cale 4,0 mm)

// ---------- Réglage de l'écrasement par cales ----------
travel10     = 2.0;
mplate_t10   = 3.5;
shim_ref10   = 2.0;
shim_t10     = 2.0;
adj10        = shim_ref10 - shim_t10;
lip_x10      = 14.5;

// ---------- Repères locaux de roue (z = axe vers moteur, x = radial) ----------
module wheel_frame10(a) {
    c = cos(a); s = sin(a);
    multmatrix([[c,0,-s,rc10*c],[0,1,0,0],[s,0,c,rc10*s],[0,0,0,1]]) children();
}
module wheel_frame2d10(a) {
    c = cos(a); s = sin(a);
    multmatrix([[c,-s,0,rc10*c],[s,c,0,rc10*s],[0,0,1,0],[0,0,0,1]]) children();
}
module slab10(y0, y1) { translate([0,y1,0]) rotate([90,0,0]) linear_extrude(y1-y0) children(); }

// ---------- Profil extérieur de la tête ----------
module outline10() {
    hull() for (a = angles10) wheel_frame2d10(a) {
        circle(r = tyre_od10/2 + 5.5 + wall10);
        translate([-bracket_w10/2 - 1.5, bracket_z010 - 3]) square([bracket_w10 + 3, bracket_t10 + 5]);
    }
}
module wall_ring10() {
    intersection() {
        difference() { outline10(); offset(delta = -wall10) outline10(); }
        union() for (a = angles10) wheel_frame2d10(a) circle(r = 33);
    }
}

rear_screws10 = [[28, 17], [-28, 17], [28, -17], [-28, -17]];
function front_pts10() = [ for (a = angles10) for (sx = [-10, 10])
    [rc10*cos(a) + sx*cos(a) - (bracket_z010 + bracket_t10/2)*sin(a),
     rc10*sin(a) + sx*sin(a) + (bracket_z010 + bracket_t10/2)*cos(a)] ];
function wire_pts10() = [ for (a = angles10)
    [rc10*cos(a) - 22*sin(a), rc10*sin(a) + 22*cos(a)] ];

module slot10(x, y, d, h) { hull() for (dx = [-travel10, travel10]) translate([x+dx, y, 0]) cylinder(d=d, h=h, $fn=20); }

module bracket10() {
    difference() {
        union() {
            translate([-bracket_w10/2, -inner_y10 - 0.1, bracket_z010]) cube([bracket_w10, 2*inner_y10 + 0.1, bracket_t10]);
            translate([lip_x10, -14, bracket_z010 + bracket_t10 - 0.1]) cube([bracket_w10/2 - lip_x10, 28, mplate_t10 + 0.1]);
        }
        for (p = [[mount_a10/2,0],[-mount_a10/2,0],[0,mount_b10/2],[0,-mount_b10/2]])
            translate([0,0,bracket_z010 - 1]) slot10(p[0], p[1], m3_10, bracket_t10 + 2);
        translate([0,0,bracket_z010 - 1]) slot10(0, 0, 9, bracket_t10 + 2);
        for (sx = [-10, 10]) translate([sx, inner_y10 - 6.0, bracket_z010 + bracket_t10/2])
            rotate([-90,0,0]) cylinder(d = insert_d10, h = 7.0, $fn = 24);
    }
}

module motor_plate10() {
    difference() {
        translate([-12.5, -14, bracket_z010 + bracket_t10]) cube([25, 28, mplate_t10]);
        for (p = [[mount_a10/2,0],[-mount_a10/2,0],[0,mount_b10/2],[0,-mount_b10/2]])
            translate([p[0], p[1], bracket_z010 + bracket_t10 - 1]) cylinder(d = m3_10, h = mplate_t10 + 2, $fn = 20);
        translate([0, 0, bracket_z010 + bracket_t10 - 1]) cylinder(d = 9, h = mplate_t10 + 2);
    }
}

// Cale plate d'épaisseur t (mm) : lame de 28 mm (entre butée lip_x10 et plaque moteur, y = -14..+14) + languette
// crantée sur le bord EXTÉRIEUR (radial) pour dégager de 10 mm la plaque avant et la plaque arrière (inner_y10 = 24)
// tout en permettant la prise aux doigts sans démonter la façade. Plate des 2 côtés ; épaisseur codée par crans :
// cran LARGE (3 mm) = 2,0 mm, cran ÉTROIT (1 mm) = 0,4 mm.  0,4 = | · 2,0 = ▭ · 2,8 = ▭|| · 4,0 = ▭▭
module shim10(t) {
    n = round(t / 0.4);                       // 1..10
    L = floor(n / 5); S = n - 5 * L;          // crans larges (2,0 mm), crans étroits (0,4 mm)
    bh = mplate_t10 - 0.3;                    // hauteur lame dans la fente (3,2 mm)
    th = 7.5;                                 // hauteur languette extérieure (prise aux doigts)
    if (t > 0) difference() {
        union() {
            cube([28, bh, t]);
            translate([4, bh - 0.01, 0]) cube([20, th + 0.01, t]);
        }
        for (i = [0 : L + S - 1])
            translate([6.0 + (i < L ? i * 4.5 : L * 4.5 + (i - L) * 2.2), bh + th - 2.0, -1])
                cube([i < L ? 3 : 1, 3, t + 2]);
    }
}
module shim10_montee(t = shim_t10) {
    if (t > 0)
        translate([lip_x10 - t, -14, bracket_z010 + bracket_t10])
            rotate([0, 0, 90]) rotate([90, 0, 0]) shim10(t);
}
module cales_v10() { for (i = [1:10]) translate([0, (i - 1) * 13, 0]) shim10(i * 0.4); }

module frame10() {
    difference() {
        union() {
            slab10(-inner_y10 - plate_t10, -inner_y10) outline10();
            slab10(-inner_y10 - 0.1, sleeve_end10) circle(d = tube_od10);
            slab10(-inner_y10 - 0.1, inner_y10) wall_ring10();
            for (a = angles10) wheel_frame10(a) bracket10();
        }
        slab10(-inner_y10 - plate_t10 - 1, sleeve_end10 + 1) circle(d = tube_id10);
        translate([0, sleeve_end10 + 0.01, 0]) rotate([90,0,0]) cylinder(d1 = tube_id10 + 3, d2 = tube_id10, h = 1.6);
        // 4 inserts M3 borgnes (prof. 5,5 mm dans plaque de 7,5 mm : fond plein 2,0 mm >= 1,2 mm)
        for (p = rear_screws10) translate([p[0], -inner_y10 - plate_t10 - 0.5, p[1]])
            rotate([-90,0,0]) cylinder(d = insert_d10, h = 6.0, $fn = 24);
        // 3 passages fils moteurs Ø12
        for (p = wire_pts10()) translate([p[0], -inner_y10 + 1, p[1]]) rotate([90,0,0]) cylinder(d = 12, h = plate_t10 + 2, $fn = 24);
    }
}

// ---------- Plaque avant (avec capteur de tir TCRT5000, sans NFC) ----------
// Créneau libre haut-gauche à 165° (rotation -75° autour de Y) : > 4 mm de jeu sur cadre, roues et vis avant
tir10_a   = -75;
tir10_r   = 24.5;
tir10_y0  = 16.0;
tir10_pin = [5.2, tir10_r + 10.5];   // paroi >= 2,1 mm entre trou vis et pion

module front_plate10() {
    difference() {
        slab10(inner_y10, inner_y10 + front_t10) outline10();
        slab10(inner_y10 - 1, inner_y10 + front_t10 + 1) circle(r = 25);   // sortie balle Ø50 mm
        for (p = front_pts10()) translate([p[0], inner_y10 - 1, p[1]]) rotate([-90,0,0]) {
            cylinder(d = m3_10, h = front_t10 + 2, $fn = 24);
            translate([0, 0, front_t10 + 1 - 1.75]) cylinder(d1 = m3_10, d2 = 6.6, h = 1.76, $fn = 24);
        }
        rotate([0, tir10_a, 0]) {
            translate([0, inner_y10 - 1, tir10_r + 12.5]) rotate([-90,0,0]) {
                cylinder(d = m3_10, h = front_t10 + 2, $fn = 24);
                translate([0, 0, front_t10 + 1 - 1.75]) cylinder(d1 = m3_10, d2 = 6.6, h = 1.76, $fn = 24);
            }
            translate([tir10_pin[0], inner_y10 - 0.1, tir10_pin[1]]) rotate([-90,0,0]) cylinder(d = 3.4, h = 2.1, $fn = 20);
        }
    }
}

// ---------- Roue compacte Ø38 mm (moyeu M5 + bande TPU 95A + bague serrage) ----------
tz0_10 = -tyre_w10/2 + 0.5;   // -5,5
tz1_10 =  tyre_w10/2 + 0.5;   // +6,5

module hub10() {
    difference() {
        union() {
            translate([0, 0, tz0_10]) cylinder(d = rim_od10, h = tz1_10 - tz0_10 + 2.0);
            // Collerette arrière chanfreinée à 45° au-dessus de la bande TPU (z = 6,5..8,5 ; 0,5 mm devant cloche à 9,0)
            translate([0, 0, tz1_10]) cylinder(d1 = rim_od10, d2 = flange_od10, h = 2.0);
            translate([0, 0, web_front10]) cylinder(d = rim_id10 + 1, h = web_t10 + 0.5);
            for (i = [0:5]) rotate(i*60) translate([rim_od10/2 - 0.5, -0.9, tz0_10]) cube([1.5, 1.8, tz1_10 - tz0_10]);
        }
        translate([0, 0, tz0_10 - 1]) cylinder(d = rim_id10, h = web_front10 - tz0_10 + 1);
        translate([0, 0, -15]) cylinder(d = bore_d10, h = 30, $fn = 28);
        for (a = [90, 210, 330]) rotate(a) translate([13.2, 0, tz0_10 - 0.1]) cylinder(d = 2.1, h = 7.1, $fn = 16);
    }
}

module tyre10() {
    difference() {
        translate([0, 0, tz0_10]) cylinder(d = tyre_od10, h = tz1_10 - tz0_10);
        translate([0, 0, tz0_10 - 1]) cylinder(d = tyre_id10, h = tyre_w10 + 2);
        for (i = [0:5]) rotate(i*60) translate([tyre_id10/2 - 0.8, -1.05, tz0_10 - 1]) cube([2.1, 2.1, tyre_w10 + 2]);
    }
}

module clamp10() {
    difference() {
        translate([0, 0, tz0_10 - clamp_t10]) cylinder(d = flange_od10, h = clamp_t10);
        translate([0, 0, tz0_10 - clamp_t10 - 1]) cylinder(d = rim_id10, h = clamp_t10 + 2);
        for (a = [90, 210, 330]) rotate(a) translate([13.2, 0, tz0_10 - clamp_t10 - 1]) cylinder(d = 2.8, h = clamp_t10 + 2, $fn = 16);
    }
}

module bague_neutre10() {
    difference() {
        slab10(-inner_y10 - plate_t10 - 3.0, -inner_y10 - plate_t10) circle(d = tube_id10 + 4.4);
        slab10(-inner_y10 - plate_t10 - 3.5, -inner_y10 - plate_t10 + 0.5) circle(d = tube_id10);
    }
}

// ---------- Moteur factice 2207 1500 KV ----------
module motor_2207() {
    color("Crimson") translate([0, 0, bell_top10]) cylinder(d = motor_d10, h = motor_len10 - 4.5, $fn = 36);
    color("DimGray") translate([0, 0, bell_top10 + motor_len10 - 4.5]) cylinder(d = 25.5, h = 4.5, $fn = 36);
    color("Silver")  translate([0, 0, bell_top10 - shaft_len10]) cylinder(d = 4.9, h = shaft_len10, $fn = 24);
    color("Silver")  translate([0, 0, web_front10 - 4.5]) cylinder(d = 8.6, h = 4.2, $fn = 6);   // écrou nylstop M5
}

// ---------- Capteur de tir (TCRT5000 n°2 dans le créneau libre haut-gauche à 165°, devant les roues) ----------
module support_tir10_local() difference() {
    union() {
        translate([-7, 5.0, tir10_r + 8.6]) cube([14, inner_y10 - 5.0, 7.6]);
        translate([-7, inner_y10 - 1.6, tir10_r + 0.8]) cube([14, 1.6, 8.0]);
        translate([tir10_pin[0], inner_y10 - 0.1, tir10_pin[1]]) rotate([-90,0,0]) cylinder(d = 3.0, h = 1.7, $fn = 20);
    }
    translate([0, 10.0, tir10_r + 2.0]) cylinder(d = 2.6, h = 15.0, $fn = 16);
    translate([0, inner_y10 - 8.5, tir10_r + 12.5]) rotate([-90,0,0]) cylinder(d = 2.6, h = 9.5, $fn = 16);
}
module tcrt_tir10_local() {
    translate([-5.1, tir10_y0, tir10_r]) cube([10.2, 5.8, 7.0]);
    difference() {
        translate([-7, -6.0, tir10_r + 7.0]) cube([14, 28.0, 1.6]);
        translate([0, 10.0, tir10_r + 6.0]) cylinder(d = 3.2, h = 4.0, $fn = 16);
    }
    translate([-4, -6.0, tir10_r + 8.6]) cube([8, 6.0, 6.0]);
}
module support_tir10() rotate([0, tir10_a, 0]) support_tir10_local();
module tcrt_tir10()    rotate([0, tir10_a, 0]) tcrt_tir10_local();
module support_tir10_imp() translate([0, 0, tir10_r + 16.2]) rotate([180, 0, 0]) support_tir10_local();

// ---------- Manchon arrière compact v0.10 ----------
// Deux oreilles symétriques Ø8,3 (x = ±28,0..±36,2) + guignol horizontal -Y (r = 14 mm) sur l'oreille droite.
// Entonnoir d'entrée évasé Ø52 ext / Ø47,2 int sur l'arrière du manchon : la balle passe à ±20°/-15..+20° sans frotter !
// Patin TCRT5000 « balle prête » sur le dessus du tube (y = -62..-49) : dégagé des écrous de l'ESC (y = -43,5).
y_man10   = -inner_y10 - plate_t10;    // -31,5 (contact plaque arrière)
yf_man10  = y_man10 - 5.0;             // -36,5 (face arrière bride)
man10_end = -68.0;                     // bout arrière du manchon (y monde = 60,0 : +20 mm devant sortie coude y = 40)
piv10_y   = -54.0;                     // axe d'inclinaison dans repère tête (y monde = 74,0 -> head_y10 = 128,0)
ear10_x0  = 28.0;                      // face interne oreille manchon (+2,0 mm hors entonnoir Ø52)
ear10_x1  = 36.2;                      // face externe oreille manchon (+1,8 mm de jeu dans bras étrier à x = 38,0)
lug10_x0  = 32.2;                      // face interne guignol droit (épaisseur 4,0 mm : x = 32,2..36,2)
link10_r  = 14.0;                      // rayon du parallélogramme 1:1 (vers -Y, horizontal)
bell10_od = 52.0;                      // entonnoir d'entrée arrière (paroi 2,4 mm)
bell10_id = 47.2;

module manchon_v10() {
    difference() {
        union() {
            // Bride arrière 68 × 50 × 5 mm (x = -34..+34, z = -25..+25 -> paroi >= 1,8 mm autour gorge bague neutre)
            slab10(yf_man10, y_man10) offset(r = 5) square([68 - 10, 50 - 10], center = true);
            // Tube droit Ø46,4 puis cône d'entrée doux vers entonnoir Ø52 (sans surplomb > 45° imprimé bride à plat)
            slab10(-54.0, yf_man10 + 0.2) circle(d = tube_od10);
            translate([0, -54.0, 0]) rotate([90, 0, 0]) cylinder(d1 = tube_od10, d2 = bell10_od, h = 6.0, $fn = 64);
            slab10(man10_end, -59.9) circle(d = bell10_od);
            // 2 oreilles symétriques Ø17 (pivots Ø8,3 gauche & droite : x = ±28,0..±36,2)
            for (sx = [-1, 1]) mirror([sx < 0 ? 1 : 0, 0, 0]) hull() {
                translate([ear10_x0, yf_man10, -13]) cube([ear10_x1 - ear10_x0, 4.5, 26]);
                translate([ear10_x0, piv10_y, 0]) rotate([0, 90, 0]) cylinder(d = 17, h = ear10_x1 - ear10_x0, $fn = 40);
            }
            // Guignol d'inclinaison 1:1 (r = 14 mm vers -Y, x = 32,2..36,2, ép. 4,0 mm)
            hull() {
                translate([lug10_x0, piv10_y, 0]) rotate([0, 90, 0]) cylinder(d = 12, h = ear10_x1 - lug10_x0, $fn = 28);
                translate([lug10_x0, piv10_y - link10_r, 0]) rotate([0, 90, 0]) cylinder(d = 10, h = ear10_x1 - lug10_x0, $fn = 28);
            }
            // Patin TCRT5000 « balle prête » sur le dessus du tube (y = -61..-48, derrière écrous ESC à y = -43,5)
            translate([-14, -61.0, 19.0]) cube([23, 13, 10.0]);
        }
        // Alésage passage de balle + cône évasé progressif Ø41,6 -> Ø47,2 -> chanfrein Ø50
        slab10(-54.0, y_man10 + 1) circle(d = tube_id10);
        translate([0, -53.9, 0]) rotate([90, 0, 0]) cylinder(d1 = tube_id10, d2 = bell10_id, h = 6.2, $fn = 64);
        slab10(man10_end - 1, -59.9) circle(d = bell10_id);
        translate([0, man10_end - 0.05, 0]) rotate([-90, 0, 0]) cylinder(d1 = bell10_id + 2.4, d2 = bell10_id, h = 1.6, $fn = 64);
        // Logement bague neutre
        slab10(y_man10 - 3.3, y_man10 + 0.5) circle(d = tube_id10 + 4.8);
        // 4 trous passage M3 de la bride (têtes côté -Y)
        for (p = rear_screws10) translate([p[0], y_man10 + 1, p[1]]) rotate([90, 0, 0]) {
            cylinder(d = m3_10, h = 8, $fn = 20);
        }
        // 2 alésages Ø8,3 des pivots symétriques
        for (sx = [-1, 1])
            translate([sx * (ear10_x0 + ear10_x1)/2, piv10_y, 0]) rotate([0, 90, 0])
                cylinder(d = 8.3, h = ear10_x1 - ear10_x0 + 4, center = true, $fn = 36);
        // Alésage Ø3,4 passage vis M3×8 de la biellette (tête côté +X, vissée dans la biellette)
        translate([lug10_x0 - 1, piv10_y - link10_r, 0]) rotate([0, 90, 0])
            cylinder(d = m3_10, h = ear10_x1 - lug10_x0 + 2, $fn = 20);
        // Fenêtre TCRT5000 centrée x = 0 + trou vis M3 autotaraudeuse à x = -10,5
        translate([-5.5, -59.5, 17.5]) cube([11, 10, 13]);
        translate([-10.5, -54.5, 20.0]) cylinder(d = 2.6, h = 10, $fn = 16);
    }
}

module capteur_manchon10() {
    translate([-24, -61.0, 29.2]) cube([30, 13, 1.6]);
    translate([-4.5, -58.5, 22.2]) cube([9, 8, 7.0]);
}

// ---------- Mini ESC 4-en-1 20×20 mm (31 × 30 × 5 mm) INTÉGRÉ DANS LE LOBE HAUT ----------
// 100 % dans le contour du lobe haut (z = 26,5..56,5 < 56,7 à x = ±15,5) : zéro dépassement.
// Support ouvert (convection libre) repris sous les 2 vis hautes de la bride (M3×12) ;
// ESC fixé par 4× M3×12 fraisées (têtes côté plaque) + 4 écrous nylstop derrière l'ESC.
esc10_w     = mes_esc20_w;
esc10_h     = mes_esc20_h;
esc10_t     = mes_esc20_t;
esc10_g     = 3.0;                       // jeu d'air entre plaque arrière et ESC
esc10_y1    = y_man10 - esc10_g;         // face avant ESC (-34,5)
esc10_y0    = esc10_y1 - esc10_t;        // face arrière ESC (-39,5)
esc10_z0    = 26.5;                      // bas ESC (1,5 mm au-dessus bride z = 25,0)
esc10_zc    = esc10_z0 + esc10_h/2;      // 41,5 mm
esc10_zb    = 25.4;                      // bas barre horizontale du support (+0,4 mm au-dessus bride)
esc10_holes = [for (sx = [-10, 10], sz = [-10, 10]) [sx, esc10_zc + sz]];

module support_esc10() difference() {
    union() {
        // 4 bossages Ø8 × 3 mm contre la plaque arrière (paroi >= 2,3 mm autour Ø3,4)
        for (h = esc10_holes) translate([h[0], esc10_y1, h[1]]) rotate([-90, 0, 0]) cylinder(d = 8.0, h = esc10_g, $fn = 32);
        // 2 montants verticaux reliant les bossages à la barre basse
        for (x = [-10, 10]) translate([x - 2.5, esc10_y1, esc10_zb]) cube([5.0, esc10_g, esc10_zc + 10 - esc10_zb]);
        // Barre horizontale basse posée au-dessus de la bride (x = -32..+32)
        translate([-32, esc10_y1, esc10_zb]) cube([64, esc10_g, 5.2]);
        // 2 pattes reprises sous les vis hautes de la bride (x = ±28, z = 17 ; ép. 3,5 mm en y = -40,0..-36,5)
        for (sx = [-1, 1]) {
            translate([sx*28 - 4.0, yf_man10 - 3.5, esc10_zb]) cube([8.0, y_man10 - (yf_man10 - 3.5), 5.2]);
            translate([sx*28 - 4.0, yf_man10 - 3.5, 13.0]) cube([8.0, 3.5, esc10_zb - 13.0 + 0.1]);
        }
    }
    // 4 trous fraisés M3×12 (têtes affleurantes côté plaque arrière y = -31,5)
    for (h = esc10_holes) translate([h[0], y_man10 + 0.05, h[1]]) rotate([90, 0, 0]) {
        cylinder(d = m3_10, h = esc10_g + 1.0, $fn = 20);
        cylinder(d1 = 6.4, d2 = m3_10, h = 1.65, $fn = 24);
    }
    // 2 trous passage M3×12 pour vis hautes de bride
    for (sx = [-1, 1]) translate([sx*28, yf_man10 - 4.5, 17]) rotate([-90, 0, 0]) cylinder(d = m3_10, h = 6.0, $fn = 20);
}

module esc10() difference() {
    translate([-esc10_w/2, esc10_y0, esc10_z0]) cube([esc10_w, esc10_t, esc10_h]);
    for (h = esc10_holes) translate([h[0], esc10_y0 - 1, h[1]]) rotate([-90, 0, 0]) cylinder(d = 3.6, h = esc10_t + 2, $fn = 20);
}

module ecrous10_esc() for (h = esc10_holes)
    translate([h[0], esc10_y0, h[1]]) rotate([90, 0, 0]) difference() {
        cylinder(d = 6.4, h = 4.0, $fn = 6);
        translate([0, 0, -1]) cylinder(d = 3.0, h = 6.0, $fn = 16);
    }

// ---------- Aperçu autonome ----------
if (part10 == "assembly") {
    color("Gainsboro") frame10();
    color([0.55, 0.75, 0.95, 0.45]) front_plate10();
    color("LightSteelBlue") manchon_v10();
    color("SlateGray") support_esc10();
    color("ForestGreen") esc10();
    color("Silver") ecrous10_esc();
    color("DimGray") support_tir10();
    color("ForestGreen") tcrt_tir10();
    for (a = angles10) wheel_frame10(a) translate([adj10, 0, 0]) {
        color("DarkOrange") hub10();
        color([0.15, 0.15, 0.15]) tyre10();
        color("DarkOrange") clamp10();
        motor_2207();
        color("SteelBlue") motor_plate10();
    }
    if (shim_t10 > 0) for (a = angles10) wheel_frame10(a) color("OrangeRed") shim10_montee();
    color("White") sphere(d = ball_d10);
}
