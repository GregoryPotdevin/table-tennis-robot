"""Vérification géométrique complète de la v0.10g (tête RS2205 Ø38, cardan STS3215, gouttières pliables).
Usage : cd outils && python3 verif10.py"""
import os, sys, json, math, subprocess
from concurrent.futures import ThreadPoolExecutor
import numpy as np
import trimesh

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..'))
SCAD = os.path.join(ROOT, 'cad', 'assemblage', 'ex10g.scad')
OUT = os.path.join(ROOT, 'outils', 'parts10g')
os.makedirs(OUT, exist_ok=True)

PARTS = [
    ('frame', {}), ('front', {}), ('sleeve', {}), ('ringn', {}), ('escsup', {}), ('esc', {}),
    ('prox', {}), ('proxtir', {}), ('suptir', {}),
    ('hub_0', {'which': 'hub', 'ai': 0}), ('hub_1', {'which': 'hub', 'ai': 1}), ('hub_2', {'which': 'hub', 'ai': 2}),
    ('tyre_0', {'which': 'tyre', 'ai': 0}), ('tyre_1', {'which': 'tyre', 'ai': 1}), ('tyre_2', {'which': 'tyre', 'ai': 2}),
    ('clamp_0', {'which': 'clamp', 'ai': 0}), ('clamp_1', {'which': 'clamp', 'ai': 1}), ('clamp_2', {'which': 'clamp', 'ai': 2}),
    ('mplate_0', {'which': 'mplate', 'ai': 0}), ('mplate_1', {'which': 'mplate', 'ai': 1}), ('mplate_2', {'which': 'mplate', 'ai': 2}),
    ('motor_0', {'which': 'motor', 'ai': 0}), ('motor_1', {'which': 'motor', 'ai': 1}), ('motor_2', {'which': 'motor', 'ai': 2}),
    ('fork', {}), ('servo', {}), ('horn', {}), ('link', {}), ('axle', {}),
    ('elbow', {}), ('panmotor', {}), ('ptfe', {}),
    ('foot', {}), ('crank', {}), ('liftmotor', {}), ('chute', {}),
    ('junction', {}), ('star', {}), ('feedmotor', {}),
    ('gutter_open', {'which': 'gutter', 'fold': 0}),
    ('gutter_fold', {'which': 'gutter', 'fold': 1}),
    ('gclamp', {'which': 'gclamp', 'fold': 0}),
    ('base', {}), ('box', {}), ('battery', {}), ('elec', {}), ('nfc', {}),
]

def export_one(item):
    name, opts = item
    w = opts.get('which', name)
    dst = os.path.join(OUT, f'{name}.stl')
    cmd = ['openscad', '-o', dst, '-D', f'which="{w}"']
    for k, v in opts.items():
        if k != 'which':
            cmd += ['-D', f'{k}={v}']
    cmd.append(SCAD)
    p = subprocess.run(cmd, capture_output=True, text=True)
    if p.returncode != 0 or not os.path.exists(dst) or os.path.getsize(dst) < 100:
        return (name, False, (p.stderr or p.stdout)[-200:])
    return (name, True, '')

print(f'Exporting {len(PARTS)} parts from ex10g.scad...', flush=True)
with ThreadPoolExecutor(max_workers=os.cpu_count() or 4) as ex:
    res = list(ex.map(export_one, PARTS))
errs = [r for r in res if not r[1]]
if errs:
    print('EXPORT ERRORS:', errs)
    sys.exit(1)
print(f'Export OK ({len(PARTS)} parts)', flush=True)

meshes = {}
for name, _ in PARTS:
    m = trimesh.load(os.path.join(OUT, f'{name}.stl'), force='mesh')
    meshes[name] = m

# 1. Interférences statiques tête + cardan + coude + socle (hors gutter_fold)
HEAD_PARTS = ['frame', 'front', 'sleeve', 'ringn', 'escsup', 'esc', 'prox', 'proxtir', 'suptir',
              'hub_0', 'hub_1', 'hub_2', 'tyre_0', 'tyre_1', 'tyre_2',
              'clamp_0', 'clamp_1', 'clamp_2', 'mplate_0', 'mplate_1', 'mplate_2',
              'motor_0', 'motor_1', 'motor_2']
FORK_PARTS = ['fork', 'servo', 'horn', 'axle']
FIX_GIMBAL = ['elbow', 'panmotor', 'ptfe']

def overlap_vol(a, b):
    if (a.bounds[1] < b.bounds[0]).any() or (b.bounds[1] < a.bounds[0]).any():
        return 0.0
    try:
        inter = trimesh.boolean.intersection([a, b], engine='manifold')
        return float(abs(inter.volume)) if inter and len(inter.faces) else 0.0
    except Exception:
        return -1.0

print('\n=== 1. INTERFÉRENCES STATIQUES (tête / cardan / coude) ===')
CHECK_NAMES = HEAD_PARTS + FORK_PARTS + FIX_GIMBAL
interfs = []
for i, n1 in enumerate(CHECK_NAMES):
    for n2 in CHECK_NAMES[i+1:]:
        v = overlap_vol(meshes[n1], meshes[n2])
        if v > 5.0:   # > 5 mm³ (tolère les contacts de surface et l'insertion d'axe/pion)
            interfs.append((n1, n2, round(v, 1)))
if not interfs:
    print('AUCUNE interférence (> 5 mm³) !')
else:
    for a, b, v in interfs:
        print(f'  INTERF: {a} <-> {b} : {v} mm³')

# 2. Balayage pan [-20..20] × tilt [-15..20] (72 poses)
print('\n=== 2. BALAYAGE PAN × TILT (72 poses) ===')
PAN_Y, OUT_Y, OUT_Z = 38.0, 60.0, 212.0

def rot_z(deg, cy):
    r = math.radians(deg); c, s = math.cos(r), math.sin(r)
    T1 = np.eye(4); T1[1, 3] = -cy
    R = np.eye(4); R[0, 0] = c; R[0, 1] = -s; R[1, 0] = s; R[1, 1] = c
    T2 = np.eye(4); T2[1, 3] = cy
    return T2 @ R @ T1

def rot_x(deg, cy, cz):
    r = math.radians(deg); c, s = math.cos(r), math.sin(r)
    T1 = np.eye(4); T1[1, 3] = -cy; T1[2, 3] = -cz
    R = np.eye(4); R[1, 1] = c; R[1, 2] = -s; R[2, 1] = s; R[2, 2] = c
    T2 = np.eye(4); T2[1, 3] = cy; T2[2, 3] = cz
    return T2 @ R @ T1

HEAD_SWEEP = ['frame', 'front', 'sleeve', 'escsup', 'esc', 'prox']
FORK_SWEEP = ['fork', 'servo']
FIX_SWEEP  = ['elbow', 'panmotor', 'ptfe']

def aabb_dist(a, b):
    d = np.maximum(0.0, np.maximum(a.bounds[0] - b.bounds[1], b.bounds[0] - a.bounds[1]))
    return float(np.linalg.norm(d))

def min_dist_pair(m1, m2):
    ad = aabb_dist(m1, m2)
    if ad > 6.0:
        return ad
    v = overlap_vol(m1, m2)
    if v > 2.0:
        return -v
    pts = m1.sample(200)
    _, d, _ = m2.nearest.on_surface(pts)
    pts2 = m2.sample(200)
    _, d2, _ = m1.nearest.on_surface(pts2)
    return float(min(d.min(), d2.min()))

collisions = []
tight = []
for pan in [-20, -15, -10, -5, 0, 5, 10, 15, 20]:
    Mp = rot_z(pan, PAN_Y)
    for tilt in [-15, -10, -5, 0, 5, 10, 15, 20]:
        Mt = Mp @ rot_x(tilt, OUT_Y, OUT_Z)
        # Head vs Fix
        for h in HEAD_SWEEP:
            mh = meshes[h].copy(); mh.apply_transform(Mt)
            for f in FIX_SWEEP:
                d = min_dist_pair(mh, meshes[f])
                if d < 0: collisions.append((h, f, round(-d, 1), pan, tilt))
                elif d < 4.0: tight.append((h, f, round(d, 2), pan, tilt))
            # Head vs Fork (excluding sleeve/fork intentional pivot & horn contact)
            for fk in FORK_SWEEP:
                if h == 'sleeve' and fk == 'fork': continue
                mfk = meshes[fk].copy(); mfk.apply_transform(Mp)
                d = min_dist_pair(mh, mfk)
                if d < 0: collisions.append((h, fk, round(-d, 1), pan, tilt))
                elif d < 4.0: tight.append((h, fk, round(d, 2), pan, tilt))
        # Fork vs Fix (excluding ptfe intentional 0.4 mm thrust gap)
        for fk in FORK_SWEEP:
            mfk = meshes[fk].copy(); mfk.apply_transform(Mp)
            for f in FIX_SWEEP:
                if fk == 'fork' and f == 'ptfe': continue
                d = min_dist_pair(mfk, meshes[f])
                if d < 0: collisions.append((fk, f, round(-d, 1), pan, tilt))
                elif d < 4.0: tight.append((fk, f, round(d, 2), pan, tilt))

print(f'Collisions (72 poses): {len(collisions)}')
for c in collisions[:10]: print('  COLLISION:', c)
tight.sort(key=lambda x: x[2])
seen = set()
print('Jeux les plus serrés (top 8):')
for t in tight:
    k = (t[0], t[1])
    if k in seen: continue
    seen.add(k)
    print(f'  {t[0]:8s} <-> {t[1]:8s} : {t[2]:.2f} mm (pan {t[3]}°, tilt {t[4]}°)')
    if len(seen) >= 8: break

# 3. Vérification gouttières repliées (fold = 1) vs tête / servo / coude / coffret
print('\n=== 3. GOUTTIÈRES REPLIÉES (fold = 1) ===')
gf = meshes['gutter_fold']
for target in ['frame', 'front', 'sleeve', 'fork', 'servo', 'elbow', 'box', 'foot']:
    d = min_dist_pair(gf, meshes[target])
    print(f'  gutter_fold <-> {target:8s} : {"COLLISION " + str(round(-d,1)) + " mm³" if d < 0 else f"{d:.2f} mm"}')

# 4. Encombrements & bilan masses comparatif
def bbox_of(names):
    lo = np.min([meshes[n].bounds[0] for n in names], axis=0)
    hi = np.max([meshes[n].bounds[1] for n in names], axis=0)
    return hi - lo, lo, hi

ALL_OPEN = [n for n, _ in PARTS if n != 'gutter_fold']
ALL_FOLD = [n for n, _ in PARTS if n not in ('gutter_open', 'gclamp')]
sz_head, _, _ = bbox_of(HEAD_PARTS)
sz_open, _, _ = bbox_of(ALL_OPEN)
sz_fold, _, _ = bbox_of(ALL_FOLD)

# Masses (PETG 1.27 g/cm³ × 0.55 effective infill/walls, TPU 1.21 × 1.0)
PETG_HEAD = ['frame', 'front', 'sleeve', 'ringn', 'escsup', 'suptir', 'hub_0', 'hub_1', 'hub_2',
             'clamp_0', 'clamp_1', 'clamp_2', 'mplate_0', 'mplate_1', 'mplate_2']
TPU_HEAD = ['tyre_0', 'tyre_1', 'tyre_2']
m_petg_head = sum(meshes[n].volume for n in PETG_HEAD) * 1e-3 * 1.27 * 0.55
m_tpu_head  = sum(meshes[n].volume for n in TPU_HEAD) * 1e-3 * 1.21
m_hw_head   = 3 * 30.0 + 7.0 + 12.0   # 3× RS2205 (90 g) + ESC 20×20 (7 g) + vis/TCRT (12 g)
m_head_tot  = m_petg_head + m_tpu_head + m_hw_head

PETG_ALL = PETG_HEAD + ['fork', 'elbow', 'foot', 'crank', 'chute', 'junction', 'box', 'gutter_open', 'gclamp', 'base']
m_petg_tot = sum(meshes[n].volume for n in PETG_ALL) * 1e-3 * 1.27 * 0.45

print('\n=== 4. BILAN ENCOMBREMENT & MASSES v0.10g ===')
print(f'Tête Micro-3R : {sz_head[0]:.1f} × {sz_head[1]:.1f} × {sz_head[2]:.1f} mm  (v0.9 : 188 × 175 × 81 mm)')
print(f'Masse tête    : {m_head_tot:.0f} g (PETG {m_petg_head:.0f} g + TPU {m_tpu_head:.0f} g + 3×RS2205/ESC {m_hw_head:.0f} g)  (v0.9 : 510 g)')
print(f'Ouvert (jeu)  : {sz_open[0]:.0f} × {sz_open[1]:.0f} × {sz_open[2]:.0f} mm')
print(f'Replié (sac)  : {sz_fold[0]:.0f} × {sz_fold[1]:.0f} × {sz_fold[2]:.0f} mm')
print(f'PETG total est: ~{m_petg_tot:.0f} g (hors gouttières PVC si tube commerce)')

# 5. Vérification trajet balle Ø40,5 dans colonne + coude + manchon
print('\n=== 5. TRAJET BALLE (Ø40,5 mm) ===')
BALL_R = 20.25
path_pts = (
    [(0, 0, z) for z in range(-110, 180, 15)] +
    [(0, 32 * (1 - math.cos(math.radians(a))), 180 + 32 * math.sin(math.radians(a))) for a in range(0, 91, 10)] +
    [(0, y, 212) for y in range(36, 90, 6)]
)
min_ball_clr = 999.0
worst_part = ''
for nm in ['foot', 'elbow', 'sleeve', 'ringn']:
    m = meshes[nm]
    _, dists, _ = m.nearest.on_surface(np.array(path_pts))
    clr = float(dists.min() - BALL_R)
    print(f'  balle Ø40,5 <-> {nm:8s} : jeu mini {clr:.2f} mm')
    if clr < min_ball_clr:
        min_ball_clr = clr; worst_part = nm
print(f'VERDICT BALLE : {"OK" if min_ball_clr > 0.3 else "TROP SERRÉ"} (jeu mini {min_ball_clr:.2f} mm sur {worst_part})')

summary = dict(
    interfs=interfs, collisions=collisions,
    tight=tight[:10],
    head_mm=[round(float(x), 1) for x in sz_head],
    open_mm=[round(float(x), 0) for x in sz_open],
    fold_mm=[round(float(x), 0) for x in sz_fold],
    head_g=round(m_head_tot, 1),
    ball_clr_mm=round(min_ball_clr, 2),
)
json.dump(summary, open(os.path.join(ROOT, 'outils', 'verif10.json'), 'w'), indent=2)
