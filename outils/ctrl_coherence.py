"""Contrôle g : cohérence firmware ↔ notice ↔ modèle.
 - broches : chaque PIN_* de firmware/include/config.h utilisée en v0.9 figure dans le tableau des broches de la notice
   (partie v0.9) avec le bon rôle, et chaque « G<n> » cité par la notice v0.9 (tableau, BUY, STEPS) est une broche de config.h ;
 - options : CAPTEUR_TIR_ACTIF = 1 exige l'étape du capteur de tir ; la notice parle bien de la réinitialisation des réglages
   enregistrés (NVS) quand on change SERVO_COURSE_DEG ;
 - modèles des servos : les cotes « À MESURER » de cad/tete/systeme_v9.scad sont listées en ⚠️ (en attente de mesure),
   avec un avertissement si des servos du même format ont des cotes différentes ; chacune doit être demandée par l'étape
   « Mesures avant d'imprimer » de la notice (sinon ❌).
Sortie : OK / AVERT / ECHEC par ligne ; code 1 s'il y a un ECHEC."""
import os, re, sys
ICI = os.path.dirname(os.path.abspath(__file__))
RACINE = os.environ.get('RACINE', os.path.join(ICI, '..'))
CONFIG = os.path.join(RACINE, 'firmware', 'include', 'config.h')
NOTICE = os.path.join(RACINE, 'notice', 'index.html')
SCAD = os.path.join(RACINE, 'cad', 'tete', 'systeme_v9.scad')
R = []
cfg = open(CONFIG, encoding='utf-8').read(); html = open(NOTICE, encoding='utf-8').read(); scad = open(SCAD, encoding='utf-8').read()

# --- broches
pins = {m.group(1): int(m.group(2)) for m in re.finditer(r'constexpr int (PIN_\w+) = (\d+);', cfg)}
# liste blanche : broches sans rôle en v0.9 dans le tableau (bouton BOOT de la carte, arrêt d'urgence des anciennes versions)
HORS_TABLEAU = {'PIN_BOUTON', 'PIN_ARRET_URGENCE'}
ROLE = {'PIN_ESC_M1': 'ESC M1', 'PIN_ESC_M2': 'ESC M2', 'PIN_ESC_M3': 'ESC M3', 'PIN_SERVO_TILT': 'inclinaison',
        'PIN_SERVO_PLATEAU': 'treuil', 'PIN_DRV_IN1': 'IN1', 'PIN_DRV_IN2': 'IN2', 'PIN_TCRT_GOULOTTE': 'goulotte',
        'PIN_TCRT_TIR': 'tir', 'PIN_IR_VITESSE_B': 'vitesse B', 'PIN_LIBRE_13': 'Libre', 'PIN_NIVEAU_BAS': 'Niveau bas',
        'PIN_SERVO_PAN': 'orientation', 'PIN_I2C_SDA': 'SDA', 'PIN_I2C_SCL': 'SCL', 'PIN_TCRT_PASSAGE': 'passage', 'PIN_LED': 'WS2812'}
i = html.index('<div class="pins">'); j = html.index('</div></div>', i)
tab = html[i:j]
tab_v9 = re.sub(r'<span class="only-old">.*?</span>', '', tab)
tab_v9 = re.sub(r'<div class="gp only-old">.*?<div class="t only-old">[^<]*</div>', '', tab_v9)
lignes = {}
for m in re.finditer(r'<div class="gp[^"]*">G(\d+)</div><div[^>]*>(.*?)</div><div class="t', tab_v9 + '<div class="t'):
    lignes[int(m.group(1))] = re.sub(r'<[^>]+>', '', m.group(2))
for n, g in sorted(pins.items(), key=lambda x: x[1]):
    if n in HORS_TABLEAU: continue
    if g not in lignes: R.append(('ECHEC', f'{n} = G{g} (config.h) absente du tableau des broches v0.9 de la notice')); continue
    if n in ROLE and ROLE[n].lower() not in lignes[g].lower():
        R.append(('ECHEC', f'G{g} : config.h dit {n}, la notice dit « {lignes[g][:70]} »'))
inv = {g: n for n, g in pins.items()}
for g in lignes:
    if g not in inv: R.append(('ECHEC', f'la notice (tableau v0.9) cite G{g}, inconnue de config.h'))
for nom in ('BUY', 'STEPS'):
    a = html.index(f'const {nom}='); b = html.index('];', a)
    for e in re.findall(r'\{[^{}]*\}', html[a:b]):
        if 'x:"old"' in e: continue
        for g in re.findall(r'\bG(\d{1,2})\b', re.sub(r'<span class=\\?"only-old\\?">.*?</span>', '', e)):
            if int(g) not in inv: R.append(('ECHEC', f'{nom} {re.search(r"id:\"([^\"]+)", e).group(1)} cite G{g}, inconnue de config.h'))

# --- options du firmware
def opt(n):
    m = re.search(rf'#define {n} (\d)', cfg); return int(m.group(1)) if m else None
if opt('CAPTEUR_TIR_ACTIF') == 1 and 'id:"v9-tir"' not in html:
    R.append(('ECHEC', 'CAPTEUR_TIR_ACTIF = 1 mais la notice n\'a pas d\'étape de pose du capteur de tir'))
if not re.search(r'SERVO_COURSE_DEG.{0,400}(usine|Valeurs d.usine)', html, re.S):
    R.append(('ECHEC', 'la notice ne dit pas de réinitialiser les réglages enregistrés (NVS) après un changement de SERVO_COURSE_DEG'))
if not re.search(r'(NVS|enregistr).{0,300}usine.{0,40}sauve', cfg, re.S):
    R.append(('ECHEC', 'config.h ne documente pas la réinitialisation NVS (« usine » puis « sauve ») près de SERVO_COURSE_DEG'))

# --- cotes des servos à mesurer
mes = {m.group(1): float(m.group(2)) for m in re.finditer(r'^(mes_\w+)\s*=\s*([\d.]+);\s*//\s*À MESURER', scad, re.M)}
if not mes: R.append(('ECHEC', 'systeme_v9.scad : aucune cote « À MESURER » (variables mes_*) pour la hauteur des pattes des servos'))
a = html.find("id:\"v9-mesures\""); etape = html[a:html.find('},', a)] if a >= 0 else ''
for n, v in sorted(mes.items()):
    if n not in etape: R.append(('ECHEC', f'{n} ({v:g}) : l\'étape « Mesures avant d\'imprimer » ne la demande pas'))
    else: R.append(('AVERT', f'EN ATTENTE DE MESURE : {n} = {v:g} mm (cote du commerce, non mesurée)'))
pattes = {n: v for n, v in mes.items() if n.endswith('_pattes_haut')}
if len(set(pattes.values())) > 1:
    R.append(('AVERT', 'EN ATTENTE DE MESURE : hauteur des pattes différente selon le servo (' +
              ', '.join(f'{n[4:].split("_")[0]} {v:g}' for n, v in sorted(pattes.items())) + ') pour des servos du même format'))
if not any(r[0] == 'ECHEC' for r in R):
    R.insert(0, ('OK', f'{len(pins)} broches de config.h ↔ tableau de la notice ; options et réglages NVS documentés'))
for r in R: print(*r)
sys.exit(1 if any(r[0] == 'ECHEC' for r in R) else 0)
