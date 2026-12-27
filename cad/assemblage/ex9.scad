include <../tete/systeme_v9.scad>
which="x"; ai=0; a=angles[ai];
if (which=="chute") goulotte9(bouche = true);
if (which=="feedprox") capteur_goulotte9();   // OPTION : capteur « goulotte pleine »
if (which=="ir") ir5();
if (which=="plate") translate([0,bowl_y,plat9_z]) plateau();   // posé sur le palonnier du servo treuil
if (which=="frame") en_tete() frame();
if (which=="front") en_tete() front_plate();
if (which=="sleeve") en_tete() manchon_v4();
if (which=="hub") en_tete() wheel_frame(a) translate([adj,0,0]) hub();
if (which=="tyre") en_tete() wheel_frame(a) translate([adj,0,0]) tyre();
if (which=="clamp") en_tete() wheel_frame(a) translate([adj,0,0]) clamp();
if (which=="mplate") en_tete() wheel_frame(a) translate([adj,0,0]) motor_plate();
if (which=="motor") en_tete() wheel_frame(a) translate([adj,0,0]) { translate([0,0,bell_top]) cylinder(d=motor_d,h=motor_len); translate([0,0,web_back]) cylinder(d=10,h=adapter_h); }
if (which=="gate") en_tete() embout_vitesse();
if (which=="ringn") en_tete() bague_neutre();
if (which=="prox") en_tete() capteur_sortie();
if (which=="proxtir") en_tete() tcrt_tir();       // capteur de tir (10/12) : créneau haut gauche, juste devant les roues
if (which=="suptir") en_tete() support_tir();
if (which=="base") caisse();
if (which=="bowl") seau9();
if (which=="feedmotor") moteur_alim9();   // vissé sous la planche
if (which=="battery") batterie7();
if (which=="cradle") tiroir9();
if (which=="tclamp") pinces7();
if (which=="level") niveau7();
// v0.9 : pas d'arrêt d'urgence (l'interrupteur coupe tout)

if (which=="crank") roue9(0);
if (which=="liftmotor") translate([24, wh_c[0], wh_c[1]]) rotate([0,90,0]) cylinder(d = 25, h = 50);
if (which=="top") dessus9(bouche = true);
if (which=="fork") etrier9();
if (which=="forkr") etrier9_bras();     // bras droit démontable (10/12), vissé sur la traverse
if (which=="forkvis") vis9_etrier();   // 4 vis du palonnier d'orientation + 2 vis du bras droit
if (which=="panmotor") servo_pan9();
if (which=="servo") servo_tilt9();
if (which=="horn") palonnier9();       // palonnier alu disque, vissé sur le bras droit de l'étrier
if (which=="hornvis") vis9_palonnier();
if (which=="srvvis") vis9_servo();     // vis des pattes du servo d'inclinaison (il bascule avec la tête)
if (which=="escsup") support9_esc();     // ESC plaqué contre l'arrière de la tête (bascule avec elle)
if (which=="escvis") vis9_esc();
if (which=="ptfe") ptfe9();               // bande PTFE du patin anti-basculement (achat)
if (which=="nfc") en_tete() lecteur_nfc();
if (which=="nfcclip") en_tete() clips_nfc();
if (which=="axle") axe9();
if (which=="axlevis") vis9_pivot();   // vis sans tête M3×5 du pivot gauche (10/12)
if (which=="esc") esc9();
if (which=="escnut") ecrous9_esc();     // 11/12 : écrous nylstop de l'ESC (séparés des vis : contrôle des vis)
if (which=="headvis") vis9_tete();      // 11/12 : vis D de la plaque avant, E basses de la bride, clips NFC, capteur de tir
if (which=="basevis") vis9_socle();     // 11/12 : vis des pattes du servo d'orientation, 2 vis de blocage du coude
// échos « VIS; » de toutes les vis (outils/ctrl_vis.py) ; écrit avec des espaces : export.py ne l'exporte pas
if (which == "visall") { vis9_palonnier(); vis9_servo(); vis9_etrier(); vis9_esc(); vis9_pivot(); vis9_tete(); vis9_socle(); }

if (which=="foot") pied9(crochet = true);
if (which=="elbow") coude9b();
if (which=="bracket") translate([20, 22, 0]) equerre9();
