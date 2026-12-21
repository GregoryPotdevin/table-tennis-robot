// =====================================================================
//  v0.10 « Micro-Cardan 12 V » : tête Micro-3R (3× 2207 1500 KV + Ø38 mm)
//  + cardan symétrique 2× Feetech STS3215 12 V (bus série TTL demi-duplex).
//  Se monte DIRECTEMENT sur le pied-colonne et le socle v0.9 existants
//  (pied9, caisse, dessus9, seau9, goulotte9 : 100 % inchangés).
//  - Orientation (pan) : STS3215 vertical dans coude10 (posé à plat à z = skirt_z = 132)
//    + piste annulaire PTFE (0,5 mm sous la traverse : reprend le basculement sur ±20°).
//  - Inclinaison (tilt) : STS3215 couché horizontalement AU CENTRE (X = 0) sur la traverse
//    de l'étrier symétrique (largeur 90 mm) + parallélogramme 1:1 à bielles quasi-verticales
//    (manivelles horizontales r = 14 mm vers -Y, angle de transmission ≈ 84°).
//  - NFC déplacé hors de la tête (0 fil NFC dans le cardan ni près des roues).
// =====================================================================
include <tete_v10.scad>
part10 = "none";

// ---------- Cotes matérielles STS3215 À MESURER (cotes datasheet ST-3215-C018) ----------
mes_sts_L      = 45.2;   // À MESURER · longueur boîtier Feetech STS3215
mes_sts_W      = 24.7;   // À MESURER · largeur boîtier Feetech STS3215
mes_sts_H      = 35.0;   // À MESURER · hauteur boîtier (hors cannelure)
mes_sts_ax     = 10.1;   // À MESURER · distance axe de sortie -> face avant boîtier
mes_sts_horn_h = 3.0;    // À MESURER · épaisseur palonnier alu disque Ø24 (4× M3 à r = 8)
mes_sts_horn_g = 2.0;    // À MESURER · dessus du boîtier -> dessous du disque alu serré sur la cannelure (pan ET tilt)
mes_sts_spl    = 4.5;    // À MESURER · longueur de la cannelure 25 dents au-dessus du boîtier (>= 2 mm en prise dans le disque)

// Disque alu cannelé 25 dents Ø24 (achat, le même pour les 2 servos) : dessous à z = 0, axe Z, a0 = angle du 1er trou.
// C'est LUI qui transmet le couple : aucune pièce imprimée ne se monte directement sur la cannelure (contrôlé par ctrl_liaison.py).
module disque_sts10(a0 = 0) difference() {
    cylinder(d = 24.0, h = mes_sts_horn_h, $fn = 48);
    translate([0, 0, -1]) cylinder(d = 6.0, h = mes_sts_horn_h + 2, $fn = 24);
    for (a = [0:90:270]) rotate(a0 + a) translate([8, 0, -1]) cylinder(d = 3.0, h = mes_sts_horn_h + 2, $fn = 16);
}

// ---------- Repère monde (colonne en x = 0, y = 0 ; compatible 100 % pied9 v0.9) ----------
col_od10   = 52.0;                 // haut de colonne pied9 (Ø52 de z = 131 à 156)
col_id10   = 44.0;                 // alésage pied9
colp_top10 = 156.0;                // sommet pied9 (identique v0.9)
skirt_z10  = 132.0;                // bas jupe coude10 = face d'impression à plat (+1 mm au-dessus collerette Ø58 pied9)
coude_id10 = 43.0;                 // canal coude Ø43 (identique coude9b)
coude_od10 = 47.6;                 // paroi 2,3 mm

out_z10    = 244.0;                // axe de tir / axe d'inclinaison Z (+12 mm vs v0.9 pour loger tilt centré à plat)
pan_y10    = 50.0;                 // axe vertical d'orientation Y
out_y10    = 74.0;                 // axe horizontal d'inclinaison Y (+24 mm devant pan)
head_y10   = out_y10 - piv10_y;    // 128,0 mm (dégage cadre/servo > 2,5 mm à tilt -15°)

pan_deg10  = 0;                    // ±20°
tilt_deg10 = 0;                    // -15°..+20°

// Cinématique de la tête v0.10
module en_pan10() translate([0, pan_y10, 0]) rotate([0, 0, pan_deg10]) translate([0, -pan_y10, 0]) children();
module en_tete10()
    en_pan10()
    translate([0, out_y10, out_z10]) rotate([tilt_deg10, 0, 0])
    translate([0, head_y10 - out_y10, 0]) children();

// Helpers coordonnées monde (tête au neutre)
function en_t10(q) = [q[0], head_y10 + q[1], out_z10 + q[2]];
function rot_y10(q, a) = [q[0]*cos(a) + q[2]*sin(a), q[1], -q[0]*sin(a) + q[2]*cos(a)];

// ---------- Trajectoire du coude (vertical 156..202 puis arc R = 42 mm vers y = 42, z = 244) ----------
elb10_z0 = 202.0;
elb10_R  = out_z10 - elb10_z0;     // 42,0 mm
ELB10 = concat([[0, colp_top10]], [for (i = [0:12]) let(a = i * 90 / 12) [elb10_R * (1 - cos(a)), elb10_z0 + elb10_R * sin(a)]]);

// ---------- Coude + logement STS3215 Pan + piste annulaire PTFE ----------
// Posé 100 % à plat sur le plateau à z = skirt_z10 = 132,0 mm (comme coude9b).
pan10_z0    = skirt_z10 + 3.5;     // 135,5 mm (semelle 3,5 mm)
pan10_z1    = pan10_z0 + mes_sts_H;// 170,5 mm (haut boîtier servo Pan)
pan10_hz0   = pan10_z1 + mes_sts_horn_g;      // 172,5 mm (bas palonnier alu Ø24)
yb10        = pan10_hz0 + mes_sts_horn_h;  // 175,5 mm (dessous traverse étrier)
trav_h10    = 8.0;                 // épaisseur traverse étrier
zt10        = yb10 + trav_h10;     // 183,5 mm (dessus traverse étrier)
ptfe10_z0   = yb10 - 2.5;          // 173,0 mm (dessus étagère PTFE = 172,95 ; bande PTFE 2 mm -> 175,0 = 0,5 mm sous étrier)

// Pince latérale (+X) de serrage du STS3215 Pan dans coude10 (1× M3×20 + écrou nylstop M3, 0 surplomb)
pc10_x0 = mes_sts_L - mes_sts_ax + 0.4;    // 35,5 (paroi intérieure +X poche)
pc10_x1 = pc10_x0 + 4.5;                   // 40,0 (paroi extérieure cage)
pc10_ex = pc10_x1 + 8.0;                   // 48,0 (bout oreilles de pince)
pc10_vx = pc10_x1 + 4.0;                   // 44,0 (axe X vis M3×20)
pc10_vz = pan10_z0 + 16.0;                 // 151,5 (axe Z vis M3×20)

module servo_pan10() {
    translate([-mes_sts_ax, pan_y10 - mes_sts_W/2, pan10_z0]) cube([mes_sts_L, mes_sts_W, mes_sts_H]);
    translate([0, pan_y10, pan10_z1]) cylinder(d = 5.9, h = mes_sts_spl, $fn = 24);
    translate([0, pan_y10, pan10_hz0]) disque_sts10();
}

module ecrou10_pan() {
    // Écrou nylstop M3 derrière l'oreille -Y de la pince du servo Pan (serrage métal/métal)
    translate([pc10_vx, pan_y10 - 7.5, pc10_vz]) rotate([90, 0, 0]) difference() {
        cylinder(d = 6.4, h = 4.0, $fn = 6);
        translate([0, 0, -1]) cylinder(d = 3.0, h = 6.0, $fn = 16);
    }
}

module ptfe10() {
    // Piste annulaire PTFE Ø40 / Ø28 ép. 2 mm (z = 173,0..175,0 : 0,5 mm sous l'étrier, 0,05 mm au-dessus du plateau coude10)
    translate([0, pan_y10, ptfe10_z0]) difference() {
        cylinder(d = 40.0, h = 2.0, $fn = 64);
        translate([0, 0, -0.5]) cylinder(d = 28.0, h = 3.0, $fn = 64);
    }
}

module coude10() {
    difference() {
        union() {
            // Canal coudé (sphères chaînées sans faces coplanaires)
            for (i = [0:len(ELB10)-2]) hull() {
                translate([0, ELB10[i][0], ELB10[i][1]]) sphere(d = coude_od10, $fn = 36);
                translate([0, ELB10[i+1][0], ELB10[i+1][1]]) sphere(d = coude_od10, $fn = 36);
            }
            // Bec évasé en sortie (paroi >= 2,2 mm partout, coupé net à y = 40,0)
            intersection() {
                translate([0, 23.0, out_z10]) rotate([-90, 0, 0]) cylinder(d = 54.0, h = 18.0, $fn = 48);
                translate([-60, -10, out_z10 - 35]) cube([120, 50.0, 70]);
            }
            // Jupe sur colonne pied9 (z = 132..162, Ø60 : s'arrête 13,5 mm sous la traverse)
            translate([0, 0, skirt_z10]) cylinder(d = 60.0, h = colp_top10 - skirt_z10 + 6.0, $fn = 64);
            // Semelle plate commune (z = 132..135,5) reliant jupe et cage du servo Pan
            hull() {
                translate([0, 0, skirt_z10]) cylinder(d = 60.0, h = 3.6, $fn = 64);
                translate([-mes_sts_ax - 4.4, pan_y10 - mes_sts_W/2 - 4.4, skirt_z10])
                    cube([mes_sts_L + 8.8, mes_sts_W + 8.8, 3.6]);
            }
            // Cage verticale du STS3215 Pan (z = 132..172,95) + plateau PTFE Ø42
            translate([-mes_sts_ax - 4.4, pan_y10 - mes_sts_W/2 - 4.4, skirt_z10])
                cube([mes_sts_L + 8.8, mes_sts_W + 8.8, ptfe10_z0 - 0.05 - skirt_z10]);
            // Plateau circulaire d'appui PTFE (z = 166..172,95, Ø42 : y = 29..71, +5,2 mm devant tube vertical Ø47,6)
            translate([0, pan_y10, ptfe10_z0 - 6.05]) cylinder(d = 42.0, h = 6.0, $fn = 64);
            // Oreilles de pince latérale (+X, extrudées depuis z = 132 : 0 surplomb)
            translate([pc10_x1 - 1.0, pan_y10 - 7.5, skirt_z10]) cube([pc10_ex - pc10_x1 + 1.0, 15.0, pan10_z1 - skirt_z10]);
        }
        // Emboîtement colonne Ø52,4 + rainure de languette pied9
        translate([0, 0, skirt_z10 - 1.0]) cylinder(d = col_od10 + 0.4, h = colp_top10 - skirt_z10 + 1.0, $fn = 64);
        translate([24.5, -3.4, skirt_z10 - 1.0]) cube([4.0, 6.8, colp_top10 - skirt_z10 + 1.0]);
        // Passage des 2 vis M3×8 de blocage coude/colonne (identique coude9b : z = 144, y = ±8)
        for (y = [-8, 8]) translate([-24, y, skirt_z10 + 12]) rotate([0, -90, 0]) cylinder(d = 3.4, h = 10, $fn = 20);
        // Alésage passage de balle (Ø44 -> Ø43 -> arc -> évasement Ø49, coupé net à y = 40)
        translate([0, 0, colp_top10 - 1.0]) cylinder(d1 = col_id10, d2 = coude_id10, h = 4.0, $fn = 48);
        for (i = [0:len(ELB10)-2]) hull() {
            translate([0, ELB10[i][0], ELB10[i][1]]) sphere(d = coude_id10, $fn = 36);
            translate([0, ELB10[i+1][0], ELB10[i+1][1]]) sphere(d = coude_id10, $fn = 36);
        }
        translate([0, 28.5, out_z10]) rotate([-90, 0, 0]) cylinder(d1 = coude_id10, d2 = 49.0, h = 12.5, $fn = 48);
        translate([-60, 40.0, out_z10 - 35]) cube([120, 40.0, 70.0]);
        // Poche du STS3215 Pan (ouverte vers le haut) + dégagement palonnier Ø27,6
        translate([-mes_sts_ax - 0.35, pan_y10 - mes_sts_W/2 - 0.35, pan10_z0])
            cube([mes_sts_L + 0.7, mes_sts_W + 0.7, ptfe10_z0 - pan10_z0 + 2.0]);
        translate([0, pan_y10, pan10_z1 - 1.0]) cylinder(d = 27.6, h = 10.0, $fn = 48);
        // Fente de serrage de la pince +X (largeur 2,0 mm, y = pan_y10 ± 1)
        translate([pc10_x0 - 1.0, pan_y10 - 1.0, pan10_z0 + 1.0]) cube([pc10_ex - pc10_x0 + 3.0, 2.0, 40.0]);
        // Trou passage Ø3,4 traversant les 2 oreilles (vis M3×20 + écrou nylstop M3 ; paroi >= 2,3 mm)
        translate([pc10_vx, pan_y10 - 9.0, pc10_vz]) rotate([-90, 0, 0]) cylinder(d = 3.4, h = 18.0, $fn = 20);
        // Passage câble bus série STS3215 sous l'arrière +X de la cage
        translate([mes_sts_L - mes_sts_ax - 12.0, pan_y10 - 6.0, skirt_z10 - 1.0]) cube([11.0, 12.0, 6.0]);
    }
}

// ---------- Étrier SYMÉTRIQUE (90 mm) + STS3215 Tilt COUCHÉ AU CENTRE (X = 0) + parallélogramme 1:1 ----------
// Largeur totale de l'étrier : x = -45..+45 (90 mm, 34 mm plus étroit que la tête Ø124 mm).
// Tilt STS3215 couché horizontalement sur la traverse (X = 0) :
//   x = -17,5..+17,5 (sortie en +X), y = 33,5..78,7 (dégage coude et tête > 2,5 mm), z = 183,6..208,3.
//   Axe de sortie en (x = 17,5, y = 68,6, z = 195,95).
// Parallélogramme 1:1 à manivelles horizontales vers -Y (r = 14 mm) et biellette quasi-verticale (angle ≈ 7°, rendement 99 %).
fork10_x0 = 38.0;                  // face interne bras étrier (+1,8 mm >= 1,5 mm des oreilles manchon à 36,2)
fork10_x1 = 45.0;                  // face externe bras étrier (épaisseur 7,0 mm)
tilt10_y0 = 33.5;                  // arrière boîtier STS3215 Tilt (+3,5 mm devant coude à pan ±20°)
tilt10_y1 = tilt10_y0 + mes_sts_L; // 78,7 mm (+2,8 mm derrière cadre tête à tilt -15°)
tilt10_z0 = zt10 + 0.1;            // 183,6 mm (+0,1 mm au-dessus des 4 vis fraisées affleurantes à zt10 = 183,5)
tilt10_z1 = tilt10_z0 + mes_sts_W; // 208,3 mm (+12,5 mm sous manchon Ø46,4)
tilt10_sy = tilt10_y1 - mes_sts_ax;// 68,6 mm (axe Y sortie servo Tilt)
tilt10_sz = tilt10_z0 + mes_sts_W/2;// 195,95 mm (axe Z sortie servo Tilt)

disc10_x0 = mes_sts_H/2 + mes_sts_horn_g;   // 19,5 mm (dessous du disque alu cannelé)
horn10_x0 = disc10_x0 + mes_sts_horn_h;     // 22,5 mm (manivelle imprimée plaquée sur la face du disque)
horn10_x1 = 27.6;                  // face +X de la manivelle (ép. 5,1 mm)
link10_x0 = 28.0;                  // +2,0 mm hors entonnoir Ø52 (r = 26,0) et +0,4 mm devant palonnier
link10_x1 = 32.0;                  // épaisseur biellette 4,0 mm (+0,2 mm derrière guignol manchon à 32,2)

// Colonnettes + bride plate de maintien du STS3215 Tilt : y = 43,8 (+3,8 mm DEVANT bec coude -> accès clé vertical >= 60 mm et jeu palonnier > 2 mm !)
bt10_y    = 43.8;
bt10_x    = 21.5;                  // entraxe 43,0 mm (±21,5 ; corps servo à ±17,5)
bt10_z0   = tilt10_z1 + 0.3;       // 208,6 mm (dessus colonnettes = dessous bride)
bt10_h    = 4.0;                   // épaisseur bride plate (haut 212,6 mm)

module servo_tilt10() en_pan10() {
    translate([-mes_sts_H/2, tilt10_y0, tilt10_z0]) cube([mes_sts_H, mes_sts_L, mes_sts_W]);
    translate([mes_sts_H/2, tilt10_sy, tilt10_sz]) rotate([0, 90, 0]) cylinder(d = 5.9, h = mes_sts_spl, $fn = 24);
}

module disque_tilt10() en_pan10()   // disque alu cannelé du STS3215 Tilt (trous à 45°, dégage la vis de biellette)
    translate([disc10_x0, tilt10_sy, tilt10_sz]) rotate([tilt_deg10, 0, 0]) rotate([0, 90, 0]) disque_sts10(45);

module palonnier_servo10() en_pan10() {
    // Manivelle imprimée vissée sur le disque alu par 4× M3×8 fraisées (r = 14 mm vers -Y ; face +X à 27,6)
    translate([horn10_x0, tilt10_sy, tilt10_sz]) rotate([tilt_deg10, 0, 0]) difference() {
        hull() {
            rotate([0, 90, 0]) cylinder(d = 24.0, h = horn10_x1 - horn10_x0, $fn = 48);
            translate([0, -link10_r, 0]) rotate([0, 90, 0]) cylinder(d = 9.2, h = horn10_x1 - horn10_x0, $fn = 28);
        }
        // Accès Ø7 à la vis centrale du disque + 4 passages M3 fraisés affleurants + trou Ø2,6 de la vis M3×8 de biellette
        translate([-1, 0, 0]) rotate([0, 90, 0]) cylinder(d = 7.0, h = horn10_x1 - horn10_x0 + 2, $fn = 24);
        for (a = [45:90:315]) translate([0, 8*cos(a), 8*sin(a)]) rotate([0, 90, 0]) {
            translate([0, 0, -1]) cylinder(d = 3.4, h = horn10_x1 - horn10_x0 + 2, $fn = 20);
            translate([0, 0, horn10_x1 - horn10_x0 - 1.75]) cylinder(d1 = 3.4, d2 = 6.6, h = 1.76, $fn = 24);
        }
        translate([-1, -link10_r, 0]) rotate([0, 90, 0]) cylinder(d = 2.6, h = horn10_x1 - horn10_x0 + 2, $fn = 20);
    }
}

module biellette_tilt10() en_pan10() {
    // Biellette rigide parallélogramme 1:1 (x = 28,0..32,0 ; ép. 4,0 mm)
    p_srv  = [link10_x0, tilt10_sy - link10_r * cos(tilt_deg10), tilt10_sz - link10_r * sin(tilt_deg10)];
    p_head = [link10_x0, out_y10   - link10_r * cos(tilt_deg10), out_z10   - link10_r * sin(tilt_deg10)];
    difference() {
        hull() {
            translate(p_srv)  rotate([0, 90, 0]) cylinder(d = 9.0, h = link10_x1 - link10_x0, $fn = 24);
            translate(p_head) rotate([0, 90, 0]) cylinder(d = 9.0, h = link10_x1 - link10_x0, $fn = 24);
        }
        // Pied de biellette : passage Ø3,4 (vis M3×8 vers palonnier)
        translate([p_srv[0] - 1, p_srv[1], p_srv[2]]) rotate([0, 90, 0])
            cylinder(d = 3.4, h = link10_x1 - link10_x0 + 2, $fn = 20);
        // Tête de biellette : filet Ø2,6 (vis M3×8 depuis le guignol du manchon)
        translate([p_head[0] - 1, p_head[1], p_head[2]]) rotate([0, 90, 0])
            cylinder(d = 2.6, h = link10_x1 - link10_x0 + 2, $fn = 20);
    }
}

module bride_tilt10() en_pan10() {
    // Bride plate de maintien supérieur du STS3215 Tilt (z = 208,6..212,6 ; 2× M3×10 verticales)
    difference() {
        translate([-bt10_x - 4.0, bt10_y - 4.0, bt10_z0]) cube([2 * (bt10_x + 4.0), 8.0, bt10_h]);
        for (sx = [-1, 1]) translate([sx * bt10_x, bt10_y, bt10_z0 - 1.0]) cylinder(d = 3.4, h = bt10_h + 2.0, $fn = 20);
    }
}

module axes_pivots10() en_pan10() {
    // 2 pivots courts symétriques Ø8×16,8 mm (gauche & droite ; bloqués dans les bras de l'étrier par 2 vis sans tête M3×5)
    for (sx = [-1, 1])
        translate([sx * (ear10_x0 + fork10_x1)/2, out_y10, out_z10]) rotate([0, 90, 0])
            cylinder(d = 8.0, h = 16.8, center = true, $fn = 36);
}

module etrier10() en_pan10() {
    difference() {
        union() {
            // Traverse plate (posée à z = yb10 = 175,5..183,5) + disque d'appui PTFE Ø40
            translate([-fork10_x1, pan_y10 - 11.0, yb10]) cube([2 * fork10_x1, 22.0, trav_h10]);
            translate([0, pan_y10, yb10]) cylinder(d = 40.0, h = trav_h10, $fn = 64);
            // Semelle centrale sous le STS3215 Tilt (affleurante à zt10 = 183,5 ; jusqu'à y = 78,2)
            translate([-mes_sts_H/2 - 1.0, tilt10_y0 - 3.0, yb10]) cube([mes_sts_H + 2.0, mes_sts_L + 2.5, trav_h10]);
            // Butée arrière du STS3215 Tilt (y = 30,5..33,2 ; paroi 2,7 mm)
            translate([-mes_sts_H/2 - 1.0, tilt10_y0 - 3.0, zt10 - 0.5]) cube([mes_sts_H + 2.0, 2.8, 12.0]);
            // 2 colonnettes verticales de fixation de bride_tilt10 (x = ±21,5, y = 44,5 ± 4,0 ; 7 × 8 mm -> paroi >= 2,2 mm)
            for (sx = [-1, 1])
                translate([sx * bt10_x - 3.5, bt10_y - 4.0, yb10]) cube([7.0, 8.0, bt10_z0 - yb10]);
            // 2 bras latéraux SYMÉTRIQUES (x = ±38..±45 ; ép. 7,0 mm)
            for (sx = [-1, 1]) mirror([sx < 0 ? 1 : 0, 0, 0]) {
                hull() {
                    translate([fork10_x0, pan_y10 - 11.0, yb10]) cube([fork10_x1 - fork10_x0, 22.0, trav_h10]);
                    translate([fork10_x0, out_y10 - 7.0, out_z10 - 10.0]) cube([fork10_x1 - fork10_x0, 14.0, 8.0]);
                }
                translate([(fork10_x0 + fork10_x1)/2, out_y10, out_z10]) rotate([0, 90, 0])
                    cylinder(d = 17.5, h = fork10_x1 - fork10_x0, center = true, $fn = 40);
            }
        }
        // Trous de montage sur palonnier alu Ø24 du servo Pan (4× M3×12 fraisées affleurantes + accès vis centrale Ø7)
        translate([0, pan_y10, yb10 - 1.0]) cylinder(d = 7.0, h = trav_h10 + 3.0, $fn = 24);
        for (a = [0:90:270]) translate([0, pan_y10, yb10 - 1.0]) rotate(a) translate([8, 0, 0]) {
            cylinder(d = 3.2, h = trav_h10 + 3.0, $fn = 20);
            translate([0, 0, trav_h10 + 1.0 - 1.75]) cylinder(d1 = 3.2, d2 = 6.6, h = 1.76, $fn = 24);
        }
        // 2 paliers symétriques Ø8,3 + 2 trous taraudés M3 (Ø2,5) pour vis sans tête M3×5 par le dessus
        for (sx = [-1, 1]) {
            translate([sx * (fork10_x0 + fork10_x1)/2, out_y10, out_z10]) rotate([0, 90, 0])
                cylinder(d = 8.3, h = 14.0, center = true, $fn = 36);
            translate([sx * (fork10_x0 + fork10_x1)/2, out_y10, out_z10 + 2.0]) cylinder(d = 2.5, h = 10.0, $fn = 16);
        }
        // Dégagement net du STS3215 Tilt
        translate([-mes_sts_H/2 - 0.3, tilt10_y0 - 0.3, tilt10_z0])
            cube([mes_sts_H + 0.6, mes_sts_L + 0.6, mes_sts_W + 2.0]);
        // Bord +X de la semelle rogné sous le disque alu du servo Tilt (rayon 12 : passe 0,45 mm au-dessus de zt10)
        translate([mes_sts_H/2 + 0.3, pan_y10 + 11.5, yb10 - 1.0]) cube([3.0, 40.0, trav_h10 + 3.0]);
        // 2 trous filetés Ø2,6 dans les colonnettes pour vis M3×10 de bride_tilt10 (prof. 10 mm)
        for (sx = [-1, 1]) translate([sx * bt10_x, bt10_y, bt10_z0 - 10.0]) cylinder(d = 2.6, h = 11.0, $fn = 16);
    }
}

// ---------- Vis factices v0.10 (TOUTES par vis_m3 -> échos « VIS; » en coordonnées MONDE) ----------
module vis10_tete() {
    for (q = front_pts10()) vis_m3("plaque avant D v10", en_t10([q[0], inner_y10 + front_t10, q[1]]), [0, -1, 0], 8, "fraisee");
    for (sx = [-1, 1]) vis_m3("bride basse E v10", en_t10([sx*28, yf_man10, -17]), [0, 1, 0], 10, "cyl");
    vis_m3("capteur de tir v10", en_t10(rot_y10([0, inner_y10 + front_t10, tir10_r + 12.5], tir10_a)), [0, -1, 0], 10, "fraisee", 2.5);
    vis_m3("carte capteur de tir v10", en_t10(rot_y10([0, 10.0, tir10_r + 7.0], tir10_a)), rot_y10([0, 0, 1], tir10_a), 8, "cyl", 2.4);
}
module vis10_esc() {
    for (sx = [-1, 1]) vis_m3("bride haute + support ESC v10", en_t10([sx*28, yf_man10 - 3.5, 17]), [0, 1, 0], 12, "cyl");
    for (h = esc10_holes) vis_m3("ESC fraisee v10", en_t10([h[0], y_man10, h[1]]), [0, -1, 0], 12, "fraisee");
}
module vis10_etrier() {
    for (a = [0:90:270]) vis_m3("etrier sur palonnier orientation v10", [8*cos(a), pan_y10 + 8*sin(a), zt10], [0, 0, -1], 12, "fraisee");
    for (sx = [-1, 1]) vis_m3("bride servo inclinaison v10", [sx * bt10_x, bt10_y, bt10_z0 + bt10_h], [0, 0, -1], 10, "cyl", 2.5);
}
module vis10_manivelle() {   // 4× M3×8 fraisées : manivelle imprimée -> disque alu cannelé (à l'établi, avant de poser le servo)
    for (a = [45:90:315]) vis_m3("manivelle sur disque alu v10", [horn10_x1, tilt10_sy + 8*cos(a), tilt10_sz + 8*sin(a)], [-1, 0, 0], 8, "fraisee");
}
module vis10_biellette() {
    // 2× M3×8 tête bombée du parallélogramme 1:1 (têtes côté +X, vissées dans palonnier et biellette)
    vis_m3("biellette pied v10", [link10_x1, tilt10_sy - link10_r, tilt10_sz], [-1, 0, 0], 8, "bombee", 2.5);
    vis_m3("biellette tete v10", [ear10_x1, out_y10 - link10_r, out_z10], [-1, 0, 0], 8, "bombee", 2.5);
}
module vis10_pivots() {
    for (sx = [-1, 1]) vis_m3("pivots sans tete v10", [sx * (fork10_x0 + fork10_x1)/2, out_y10, out_z10 + 8.75], [0, 0, -1], 4.6, "aucune", 2.4);
}
module vis10_socle() {
    // Pince servo Pan : 1× M3×20 cyl + écrou nylstop M3 (serrage métal/métal, 15 mm oreilles + 4 mm nylstop + 1 mm)
    vis_m3("pince servo orientation v10", [pc10_vx, pan_y10 + 7.5, pc10_vz], [0, -1, 0], 20, "cyl");
    for (y = [-8, 8]) vis_m3("coude sur colonne v10", [-sqrt(30*30 - pow(abs(y) - 2.75, 2)), y, skirt_z10 + 12], [1, 0, 0], 8, "cyl", 2.5);
}
