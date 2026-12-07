// Roues du robot (moyeu, bande TPU, bague de serrage, variante chambre à air, guide de coupe)
// Mesures à reporter AVANT d'imprimer les moyeux : bore_d et adapter_h (voir LISEZMOI)
include <tete_3roues.scad>   // garder les deux fichiers dans le même dossier
part = "none";     // désactive le sélecteur du fichier inclus
piece = "hub";     // hub | tyre | clamp | hub_ct | clamp_ct | guide
ct = 1.0;          // épaisseur de la chambre à air une fois tendue
module hub_ct() {  // jante plus grosse : diamètre extérieur final = tyre_od avec la chambre à air
    rim2 = tyre_od - 2*ct - 0.4;
    difference() {
        union() { hub(); translate([0,0,tz0]) cylinder(d = rim2, h = tz1 - tz0); translate([0,0,tz1]) cylinder(d = rim2 + 1.6, h = flange_t); }   // débord de 0,8 mm seulement : plat, imprimable sans support
        translate([0,0,web_back]) cylinder(d = rim_id, h = 20);
        translate([0,0,tz0 - 1]) cylinder(d = rim_id, h = web_front - tz0 + 1);
        translate([0,0,-20]) cylinder(d = bore_d, h = 40, $fn = 32);
        for (a = [90,210,330]) rotate(a) translate([22,0,tz0-0.01]) cylinder(d=2.2, h=8, $fn=16);
    }
}
module clamp_ct() { rim2 = tyre_od - 2*ct - 0.4; difference() { translate([0,0,tz0 - clamp_t]) cylinder(d = rim2 + 1.6, h = clamp_t); translate([0,0,tz0 - clamp_t - 1]) cylinder(d = rim_id, h = clamp_t + 2); for (a = [90,210,330]) rotate(a) translate([22,0,tz0-clamp_t-1]) cylinder(d=2.8, h=clamp_t+2, $fn=16); } }
module guide() {   // le bout de la chambre aplatie bute contre le mur ; on coupe au cutter le long du bord avant -> anneau de 13 mm
    cube([80, 30, 3]);
    translate([0, 13, 3]) cube([80, 4, 10]);
}
// toutes les pièces posées à plat sur le plateau (z = 0)
if (piece == "hub")      translate([0,0,-tz0]) hub();        // voile à plat, sans support
if (piece == "tyre")     translate([0,0,-tz0]) tyre();
if (piece == "clamp")    translate([0,0,-(tz0 - clamp_t)]) clamp();
if (piece == "hub_ct")   translate([0,0,-tz0]) hub_ct();     // voile à plat, sans support
if (piece == "clamp_ct") translate([0,0,-(tz0 - clamp_t)]) clamp_ct();
if (piece == "guide")    guide();
