// =====================================================================
//  Tête de lancement 3 roues – robot de tennis de table
//  Moteurs : A2212 1000KV (Ø27.5, axe 3.17 mm, fixation M3 16/19 mm)
//  Roue = moyeu rigide (PETG/ASA) + bande TPU 95A + bague de serrage
//  Convention : la balle sort vers +Y. Les 3 roues sont à 120° autour de Y.
//  Usage : changer "part" (ou openscad -D 'part="hub"')
// =====================================================================

part = "assembly"; // assembly | exploded | frame | front_plate | rear_module | hub | tyre | clamp | wheel_set
$fn = 96;

// ---------- Balle & roues ----------
ball_d     = 40;
squeeze    = 1.5;    // écrasement radial de la balle par chaque roue (mm)
tyre_od    = 56;
tyre_id    = 50;
tyre_w     = 12;
rim_od     = 50;
rim_id     = 38;
flange_od  = 54;
flange_t   = 1.5;
clamp_t    = 2.5;
web_t      = 7.5;    // voile central serré par l'adaptateur d'hélice (affleure la face avant : impression sans support)
web_front  = -5.5;   // face avant du voile = face avant de la jante (z local)
bore_d     = 5.2;    // filetage de l'adaptateur à pince : M5 -> 5.2 ; M6 -> 6.2  (À VÉRIFIER)
adapter_h  = 12.5;   // mesuré : face avant du moteur -> face crantée de la bague, cône enfoncé au maximum (12-13 mm)
magnet_d   = 5.2;    // aimants Ø5x2 pour capteur à effet Hall
magnet_h   = 2.2;

// ---------- Moteur A2212 ----------
motor_d    = 27.5;
motor_len  = 28;     // corps (cloche + base) sans l'axe
mount_a    = 16;     // entraxe trous M3
mount_b    = 19;

// ---------- Structure ----------
wall       = 2.4;
plate_t    = 5;      // plaque arrière
front_t    = 4;      // plaque avant
inner_y    = 36;     // demi-espacement intérieur entre plaques
bracket_t  = 8;
bracket_w  = 36;
insert_d   = 4.0;    // inserts laiton M3 à chaud
m3         = 3.4;

// ---------- Dérivés ----------
rc         = ball_d/2 + tyre_od/2 - squeeze;     // rayon des axes de roue
web_back   = web_front + web_t;
bell_top   = web_back + adapter_h;
bracket_z0 = bell_top + motor_len;
angles     = [90, 210, 330];
tube_id    = 41.6;
tube_od    = 46.4;
sleeve_end = -21;    // nez du tube d'alimentation (jeu gardé même roue rentrée de 2 mm)

// ---------- Réglage de l'écrasement de la balle ----------
// Le moteur glisse radialement dans des lumières (±travel). Une cale entre la butée
// et la plaque moteur fixe la position : cale plus épaisse = balle plus serrée.
// cale 2.0 = position nominale (squeeze ci-dessus) ; 0 = +2 mm de jeu ; 4.0 = 2 mm plus serré
travel   = 2;
mplate_t = 4;        // plaque moteur (contre-plaque extérieure)
shim_ref = 2;        // épaisseur de cale nominale
shim_t   = 2;        // cale utilisée pour le rendu de l'assemblage
adj      = shim_ref - shim_t;   // décalage radial du moteur (+ = vers l'extérieur)
lip_x    = 16;       // face de butée

// ---------------------------------------------------------------------
// Repères : repère local de roue -> x = radial, y = Y monde, z = axe de roue
module wheel_frame(a) {
    c = cos(a); s = sin(a);
    multmatrix([[c,0,-s,rc*c],[0,1,0,0],[s,0,c,rc*s],[0,0,0,1]]) children();
}
module wheel_frame2d(a) {   // 2D : plan XZ monde dessiné dans le plan XY
    c = cos(a); s = sin(a);
    multmatrix([[c,-s,0,rc*c],[s,c,0,rc*s],[0,0,1,0],[0,0,0,1]]) children();
}
// extrude un profil 2D (plan XZ monde) entre y0 et y1
module slab(y0, y1) { translate([0,y1,0]) rotate([90,0,0]) linear_extrude(y1-y0) children(); }

// ---------------------------------------------------------------------
module outline() {
    hull() for (a = angles) wheel_frame2d(a) {
        circle(r = tyre_od/2 + 4 + wall);
        translate([-bracket_w/2-2, bracket_z0 - 4]) square([bracket_w+4, bracket_t+6]);
    }
}
module wall_ring() {
    intersection() {
        difference() { outline(); offset(delta=-wall) outline(); }
        union() for (a = angles) wheel_frame2d(a) circle(r = 40);
    }
}
rear_screws = [[34,20],[-34,20],[34,-20],[-34,-20]];
function front_pts() = [ for (a = angles) for (sx = [-11, 11])
    [rc*cos(a) + sx*cos(a) - (bracket_z0+bracket_t/2)*sin(a),
     rc*sin(a) + sx*sin(a) + (bracket_z0+bracket_t/2)*cos(a)] ];
function wire_pts() = [ for (a = angles)
    [rc*cos(a) - 30*sin(a), rc*sin(a) + 30*cos(a)] ];

// ---------------------------------------------------------------------
module slot(x, y, d, h) { hull() for (dx = [-travel, travel]) translate([x+dx, y, 0]) cylinder(d=d, h=h, $fn=24); }
module bracket() {
    difference() {
        union() {
            translate([-bracket_w/2, -inner_y, bracket_z0]) cube([bracket_w, 2*inner_y, bracket_t]);
            // butée pour les cales, côté extérieur (la balle repousse le moteur vers elle)
            translate([lip_x, -16, bracket_z0 + bracket_t - 0.01]) cube([bracket_w/2 - lip_x, 32, mplate_t]);
        }
        // fixation moteur M3 16/19 en lumières radiales
        for (p = [[mount_a/2,0],[-mount_a/2,0],[0,mount_b/2],[0,-mount_b/2]])
            translate([0,0,bracket_z0-1]) slot(p[0], p[1], m3, bracket_t+2);
        translate([0,0,bracket_z0-1]) slot(0, 0, 10, bracket_t+2);
        // inserts pour la plaque avant
        for (sx = [-11,11]) translate([sx, inner_y-6, bracket_z0+bracket_t/2])
            rotate([-90,0,0]) cylinder(d=insert_d, h=7, $fn=24);
    }
}
// plaque moteur : prise en sandwich entre le support et le moteur par les 4 vis
module motor_plate() {
    difference() {
        translate([-14, -16, bracket_z0 + bracket_t]) cube([28, 32, mplate_t]);
        for (p = [[mount_a/2,0],[-mount_a/2,0],[0,mount_b/2],[0,-mount_b/2]])
            translate([p[0],p[1],bracket_z0+bracket_t-1]) cylinder(d=m3, h=mplate_t+2, $fn=24);
        translate([0,0,bracket_z0+bracket_t-1]) cylinder(d=10, h=mplate_t+2);
    }
}
// cale d'épaisseur t (mm) : lame de 30 mm (entre la butée et la plaque moteur) + languette pour la tenir.
// 12/12 : languette au ras de la lame côté support (avant : elle débordait de 3 mm DANS le support, la cale ne
// pouvait pas descendre dans la fente) et plus de chiffres en relief (plus hauts que les cales fines) : la cale est
// plate des 2 côtés. Épaisseur codée par des crans sur le bord libre de la languette :
// cran LARGE (3 mm) = 2,0 mm, cran ÉTROIT (1 mm) = 0,4 mm.  0,4 = |  ·  2,0 = ▭  ·  2,8 = ▭||  ·  4,0 = ▭▭
module shim(t) {
    n = round(t / 0.4);                       // 1..10
    L = floor(n / 5); S = n - 5 * L;          // crans larges, crans étroits
    if (t > 0) difference() {
        union() {
            cube([30, mplate_t - 0.3, t]);
            translate([30, 0, 0]) cube([14, mplate_t + 6, t]);
        }
        for (i = [0 : L + S - 1])
            translate([31.5 + (i < L ? i * 4.5 : L * 4.5 + (i - L) * 2.2), mplate_t + 6 - 2, -1])
                cube([i < L ? 3 : 1, 3, t + 2]);
    }
}
// support du capteur Hall (A3144, boîtier TO-92 plat) face aux aimants du moyeu
module hall_post() {
    difference() {
        translate([-3, -inner_y, web_back + 8]) cube([6, inner_y - 19, bracket_z0 - web_back - 8 + 0.01]);
        // logement capteur (face sensible vers la roue)
        translate([-2.1, -23.6, web_back + 8 - 0.01]) cube([4.2, 3.2, 1.8]);
        // passage des fils vers l'arrière
        translate([-1.2, -inner_y - plate_t - 1, web_back + 8.5]) cube([2.4, inner_y - 21 + plate_t + 1, 2.5]);
    }
}
module frame() {
    difference() {
        union() {
            slab(-inner_y - plate_t, -inner_y) outline();                       // plaque arrière
            slab(-inner_y, sleeve_end) circle(d = tube_od);                      // nez du tube
            slab(-inner_y, inner_y) wall_ring();                                 // carters de roue
            for (a = angles) wheel_frame(a) { bracket(); hall_post(); }
        }
        slab(-inner_y - plate_t - 1, sleeve_end + 1) circle(d = tube_id);        // passage balle
        translate([0, sleeve_end, 0]) rotate([90,0,0]) cylinder(d1=tube_id+3, d2=tube_id, h=1.5); // chanfrein sortie
        for (p = rear_screws) translate([p[0], -inner_y - plate_t - 0.01, p[1]])
            rotate([-90,0,0]) cylinder(d=insert_d, h=6, $fn=24);   // 10/12 : 6 mm (inserts de 5 mm ; plaque de 8 : 2 mm de peau)
        for (p = wire_pts()) translate([p[0], -inner_y + 1, p[1]]) rotate([90,0,0]) cylinder(d=16, h=plate_t+2);   // Ø16 : fils moteur à côté du support Hall
    }
}
module front_plate() {
    difference() {
        slab(inner_y, inner_y + front_t) outline();
        slab(inner_y - 1, inner_y + front_t + 1) circle(r = 30);
        for (p = front_pts()) translate([p[0], inner_y - 1, p[1]]) rotate([-90,0,0]) {
            cylinder(d=m3, h=front_t+2, $fn=24);
            translate([0,0,front_t+1-1.8]) cylinder(d1=m3, d2=6.6, h=1.81, $fn=24);
        }
    }
}
module rear_module() {
    y0 = -inner_y - plate_t;         // contact avec la plaque arrière
    yf = y0 - 5;                     // face arrière de la bride
    difference() {
        union() {
            slab(yf, y0) offset(r=6) square([100-12, 56-12], center=true);  // bride
            slab(-120, yf) circle(d = tube_od);                              // tube
            for (sx = [-1,1]) translate([sx*46 - 4, -82, -20]) cube([8, 82 + yf + 0.01, 40]); // oreilles
        }
        slab(-121, y0 + 1) circle(d = tube_id);
        // ouverture de chargement sur le dessus
        translate([-tube_od/2-1, -112, 0]) cube([tube_od+2, 40, 30]);
        for (p = rear_screws) translate([p[0], y0 + 1, p[1]]) rotate([90,0,0]) {
            cylinder(d=m3, h=8, $fn=24);
            translate([0,0,6]) cylinder(d=6.5, h=10, $fn=24);
        }
        // axe d'inclinaison Ø8 (tige acier + roulements 608 dans la fourche)
        translate([-60, -70, 0]) rotate([0,90,0]) cylinder(d=8.2, h=120, $fn=48);
    }
}

// ---------------------------------------------------------------------
// Roue (repère local : z vers le moteur, z = 0 au plan médian)
tz0 = -tyre_w/2 + 0.5;          // -5.5
tz1 =  tyre_w/2 + 0.5;          //  6.5
module hub() {
    difference() {
        union() {
            translate([0,0,tz0]) cylinder(d = rim_od, h = tz1 - tz0 + flange_t);
            // collerette : épaulement PLAT de 1,2 mm où la bande TPU s'appuie, puis petit chanfrein à 45° (imprimable sans support)
            translate([0,0,tz1]) cylinder(d = rim_od + 2.4, h = flange_t);
            translate([0,0,tz1]) cylinder(d1 = rim_od + 2.4, d2 = flange_od, h = 0.8);
            translate([0,0,tz1 + 0.8]) cylinder(d = flange_od, h = flange_t - 0.8);
            translate([0,0,web_front]) cylinder(d = rim_id + 1, h = web_t);
            for (i = [0:5]) rotate(i*60) translate([rim_od/2 - 0.5, -1, tz0]) cube([1.7, 2, tz1 - tz0]);
        }
        // creux arrière (allège tout en gardant la jante)
        translate([0,0,web_back]) cylinder(d = rim_id, h = 20);
        translate([0,0,tz0 - 1]) cylinder(d = rim_id, h = web_front - tz0 + 1);
        translate([0,0,-20]) cylinder(d = bore_d, h = 40, $fn=32);
        // vis de la bague (M2.5 autotaraudeuses)
        for (a = [90,210,330]) rotate(a) translate([22,0,tz0-0.01]) cylinder(d=2.2, h=8, $fn=16);
        // aimants (2, opposés = équilibré), face arrière
        for (a = [0,180]) rotate(a) translate([22,0,tz1 + flange_t - magnet_h]) cylinder(d=magnet_d, h=magnet_h+0.01, $fn=24);
    }
}
module tyre() {
    difference() {
        translate([0,0,tz0]) cylinder(d = tyre_od, h = tz1 - tz0);
        translate([0,0,tz0-1]) cylinder(d = tyre_id, h = tyre_w + 2);
        for (i = [0:5]) rotate(i*60) translate([tyre_id/2 - 1, -1.15, tz0 - 1]) cube([2.4, 2.3, tyre_w + 2]);
    }
}
module clamp() {
    difference() {
        translate([0,0,tz0 - clamp_t]) cylinder(d = flange_od, h = clamp_t);
        translate([0,0,tz0 - clamp_t - 1]) cylinder(d = rim_id, h = clamp_t + 2);
        for (a = [90,210,330]) rotate(a) translate([22,0,tz0-clamp_t-1]) cylinder(d=2.8, h=clamp_t+2, $fn=16);
    }
}

// ---------------------------------------------------------------------
// Éléments factices pour le rendu
module motor_dummy() {
    color("DimGray") translate([0,0,bell_top]) cylinder(d = motor_d, h = motor_len - 4);
    color("Silver")  translate([0,0,bell_top + motor_len - 4]) cylinder(d = 24, h = 4);
    color("Silver")  translate([0,0,web_back]) cylinder(d = 10, h = adapter_h);     // adaptateur à pince
    color("Silver")  translate([0,0,web_front - 6]) cylinder(d = 5, h = 6.1);
    color("Silver")  translate([0,0,web_front - 5]) cylinder(d = 9, h = 4, $fn=6);
}
module wheel_dummy() {
    color("DarkOrange") hub();
    color([0.15,0.15,0.15]) tyre();
    color("DarkOrange") clamp();
}
module assembly(ex = 0) {
    color("Gainsboro") frame();
    color([0.55,0.75,0.95,0.45]) translate([0, ex*1.2, 0]) front_plate();
    color("LightSteelBlue") translate([0, -ex*0.8, 0]) rear_module();
    for (a = angles) wheel_frame(a) translate([adj,0,-ex*0.6]) { wheel_dummy(); motor_dummy(); }
    for (a = angles) wheel_frame(a) translate([adj,0,ex*0.3]) color("SteelBlue") motor_plate();
    if (shim_t > 0) for (a = angles) wheel_frame(a) translate([lip_x - shim_t, -15, bracket_z0 + bracket_t + ex*0.3]) color("OrangeRed") cube([shim_t, 30, mplate_t-0.3]);
    color("White") sphere(d = ball_d);
}

// ---------------------------------------------------------------------
// Sorties (pièces orientées pour l'impression)
if (part == "assembly")    assembly();
if (part == "exploded")    assembly(60);
if (part == "frame")       translate([0,0,inner_y + plate_t]) rotate([90,0,0]) frame();
if (part == "front_plate") translate([0,0,-inner_y]) rotate([90,0,0]) front_plate();
if (part == "rear_module") translate([0,0,-(inner_y + plate_t)]) rotate([-90,0,0]) rear_module();
if (part == "hub")         translate([0,0,-tz0]) hub();   // face avant (voile) à plat : aucun support
if (part == "tyre")        translate([0,0,-tz0]) tyre();
if (part == "clamp")       translate([0,0,-(tz0 - clamp_t)]) clamp();
if (part == "wheel_set")   for (i=[0:2]) translate([i*62,0,0]) {
                               translate([0,0,-tz0]) hub();
                               translate([0,62,-tz0]) tyre();
                               translate([0,124,-(tz0 - clamp_t)]) clamp(); }
if (part == "open") { color("Gainsboro") frame(); color("LightSteelBlue") rear_module();
    for (a = angles) wheel_frame(a) translate([adj,0,0]) { wheel_dummy(); motor_dummy(); color("SteelBlue") motor_plate(); } color("White") sphere(d = ball_d); }
if (part == "wheel_exploded") {
    color("DarkOrange") hub(); color([0.15,0.15,0.15]) translate([0,0,-22]) tyre();
    color("DarkOrange") translate([0,0,-40]) clamp(); motor_dummy(); }
if (part == "motor_plate") translate([0,0,-(bracket_z0 + bracket_t)]) motor_plate();
if (part == "shims")       for (i = [1:10]) translate([0, (i-1)*12, 0]) shim(i*0.4);
