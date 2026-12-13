"""Contrôle des pièces tournantes et mobiles internes non balayées par sweep9 :
 1. Roues (bande TPU, moyeu, bague) + cloches moteurs 2207 contre cadre, plaque avant, capteur de tir,
    manchon et entre roues sur TOUTE la course des cales (adj = -2, 0, +2 mm) :
    seuil >= 3,0 mm en nominal (adj = 0) et >= 2,5 mm en extrême (adj = ±2 mm).
 2. Cales montées (shim_0/1/2) : 0,0 mm³ d'interférence avec cadre, plaque avant, plaques moteurs, moteurs, ESC, manchon.
 3. Roue élévatrice à 4 bras (crank_0) en rotation 360° contre pied, goulotte, équerre, base, plateau : jeu >= 1,0 mm.
 4. Distributeur rotatif (plate_0 ou star_0) en rotation 360° contre seau/trémie, goulotte, pied : jeu >= 1,0 mm.
Usage : cd outils && PARTS=parts10 python3 ctrl_mobiles.py   (sortie : OK / AVERT / ECHEC)."""
import warnings; warnings.filterwarnings("ignore")
import math, os, sys
import numpy as np
import trimesh
import manifold3d as mf
from scipy.spatial import cKDTree

PDIR = os.environ.get("PARTS", "parts10")
BASE_TAG = os.path.basename(PDIR)

JEU_ROUE_NOM = 3.0    # mm mini en position nominale (adj = 0)
JEU_ROUE_EXT = 2.5    # mm mini en bout de course cales (adj = ±2 mm)
JEU_LENT     = 1.0    # mm mini pour les pièces lentes (roue 4 bras, plateau / étoile TPU)

def load_pts(name, n=20000):
    p = os.path.join(PDIR, name + ".stl")
    if not os.path.exists(p): return None, None
    m = trimesh.load(p)
    k = min(n, max(4000, int(m.area * 2.0)))
    pts, _ = trimesh.sample.sample_surface(m, k, seed=0)
    return m, np.vstack([m.vertices, pts])

def to_man(m):
    return mf.Manifold(mf.Mesh(vert_properties=m.vertices.astype("float32"), tri_verts=m.faces.astype("uint32")))

def rot_pts(pts, center, axis, deg):
    a = math.radians(deg)
    u = np.asarray(axis, float); u /= np.linalg.norm(u)
    p = pts - np.asarray(center, float)
    c, s = math.cos(a), math.sin(a)
    return p * c + np.cross(u, p) * s + np.outer(p @ u, u) * (1.0 - c) + np.asarray(center, float)

bad = 0

# 1. Roues & cloches moteurs sur toute la course des cales (-2, 0, +2 mm)
u_w = [np.array([math.cos(math.radians(a)), 0.0, math.sin(math.radians(a))]) for a in (90, 210, 330)]
stat_head = {}
for nm in ("frame_0", "front_0", "suptir_0", "proxtir_0", "sleeve_0"):
    _, pts = load_pts(nm, 35000 if nm == "frame_0" else 15000)
    if pts is not None:
        stat_head[nm] = cKDTree(pts)

wheels = {}
for k in ("tyre", "hub", "clamp", "motor"):
    wheels[k] = [load_pts(f"{k}_{i}", 15000)[1] for i in range(3)]

# Cloche tournante du moteur 0 (a = 90°) : face moteur fixée en X = -28,5, cloche tournante en X > -23,5
bell0 = wheels["motor"][0][wheels["motor"][0][:, 0] > -23.5] if wheels["motor"][0] is not None else None

worst_nom = (999.0, "")
worst_ext = (999.0, "")
for adj in (-2.0, 0.0, +2.0):
    for i in range(3):
        for k in ("tyre", "hub", "clamp"):
            pts = wheels[k][i]
            if pts is None: continue
            sh = pts + adj * u_w[i]
            for sn, tr in stat_head.items():
                d = float(tr.query(sh)[0].min())
                tag = f"{k}_{i}/{sn} (adj={adj:+.0f})"
                if adj == 0.0:
                    if d < worst_nom[0]: worst_nom = (d, tag)
                else:
                    if d < worst_ext[0]: worst_ext = (d, tag)
    if bell0 is not None:
        sh = bell0 + adj * u_w[0]
        for sn in ("frame_0", "front_0", "proxtir_0", "suptir_0"):
            if sn not in stat_head: continue
            d = float(stat_head[sn].query(sh)[0].min())
            tag = f"cloche_0/{sn} (adj={adj:+.0f})"
            if adj == 0.0:
                if d < worst_nom[0]: worst_nom = (d, tag)
            else:
                if d < worst_ext[0]: worst_ext = (d, tag)
    if wheels["tyre"][0] is not None and wheels["tyre"][1] is not None:
        d_ww = float(cKDTree(wheels["tyre"][1] + adj * u_w[1]).query(wheels["tyre"][0] + adj * u_w[0])[0].min())
        tag = f"tyre_0/tyre_1 (adj={adj:+.0f})"
        if adj == 0.0 and d_ww < worst_nom[0]: worst_nom = (d_ww, tag)
        if adj != 0.0 and d_ww < worst_ext[0]: worst_ext = (d_ww, tag)

ok_r = worst_nom[0] >= JEU_ROUE_NOM and worst_ext[0] >= JEU_ROUE_EXT
if not ok_r: bad += 1
print(f"{'OK' if ok_r else 'ECHEC'} roues & cloches (course cales ±2 mm) : "
      f"nominal {worst_nom[0]:.2f} mm ({worst_nom[1]}, min {JEU_ROUE_NOM}), "
      f"extrême {worst_ext[0]:.2f} mm ({worst_ext[1]}, min {JEU_ROUE_EXT})")

# 2. Cales montées (shim_0/1/2)
shim_files = [f"shim_{i}" for i in range(3) if os.path.exists(os.path.join(PDIR, f"shim_{i}.stl"))]
if shim_files:
    interfs = []
    targets = [n for n in ("frame_0", "front_0", "mplate_0", "mplate_1", "mplate_2",
                           "motor_0", "motor_1", "motor_2", "escsup_0", "esc_0", "sleeve_0")
               if os.path.exists(os.path.join(PDIR, n + ".stl"))]
    t_man = {n: to_man(trimesh.load(os.path.join(PDIR, n + ".stl"))) for n in targets}
    for sf in shim_files:
        sm = to_man(trimesh.load(os.path.join(PDIR, sf + ".stl")))
        for tn, tm in t_man.items():
            v = float((sm ^ tm).volume())
            if v > 0.05:
                interfs.append(f"{sf}/{tn} {v:.1f} mm³")
    if interfs:
        bad += 1
        print(f"ECHEC cales montées ({len(shim_files)}) : interférences " + ", ".join(interfs))
    else:
        print(f"OK cales montées ({len(shim_files)}) : 0,0 mm³ d'interférence avec cadre, plaque avant, moteurs, ESC")
else:
    bad += 1
    print("ECHEC cales montées : aucun shim_0..2.stl dans " + PDIR)

# 3. Roue élévatrice à 4 bras (crank_0) sur 360°
CRANK_CFG = {
    "parts10":  ([0, 32, 45],    ["foot_0", "chute_0", "bracket_0", "top_0", "base_0"]),
    "parts10g": ([0, -42, -114], ["foot_0", "chute_0", "base_0", "junction_0"]),
    "parts10b": ([0, 42, -114],  ["foot_0", "chute_0", "base_0", "junction_0"]),
}
if BASE_TAG in CRANK_CFG and os.path.exists(os.path.join(PDIR, "crank_0.stl")):
    cc, slist = CRANK_CFG[BASE_TAG]
    _, cp = load_pts("crank_0", 6000)
    trees = {s: cKDTree(load_pts(s, 20000)[1]) for s in slist if os.path.exists(os.path.join(PDIR, s + ".stl"))}
    w_c = (999.0, "")
    for deg in range(0, 360, 15):
        rp = rot_pts(cp, cc, [1, 0, 0], deg)
        for s, tr in trees.items():
            d = float(tr.query(rp)[0].min())
            if d < w_c[0]: w_c = (d, f"{s} à {deg}°")
    ok_c = w_c[0] >= JEU_LENT - 0.02
    if not ok_c: bad += 1
    print(f"{'OK' if ok_c else 'ECHEC'} roue 4 bras 360° ({BASE_TAG}) : jeu mini {w_c[0]:.2f} mm ({w_c[1]}, min {JEU_LENT})")

# 4. Distributeur rotatif (plate_0 ou star_0) sur 360°
FEED_CFG = {
    "parts10":  ("plate_0", [0, -153, 109.5], ["bowl_0", "chute_0", "top_0"]),
    "parts10g": ("star_0",  [0, 89, -54],     ["junction_0", "chute_0", "foot_0"]),
    "parts10b": ("star_0",  [0, -86, -54],    ["junction_0", "chute_0", "foot_0"]),
}
if BASE_TAG in FEED_CFG:
    rf, fc, slist = FEED_CFG[BASE_TAG]
    if os.path.exists(os.path.join(PDIR, rf + ".stl")):
        _, fp = load_pts(rf, 6000)
        trees = {s: cKDTree(load_pts(s, 20000)[1]) for s in slist if os.path.exists(os.path.join(PDIR, s + ".stl"))}
        w_f = (999.0, "")
        for deg in range(0, 360, 15):
            rp = rot_pts(fp, fc, [0, 0, 1], deg)
            for s, tr in trees.items():
                d = float(tr.query(rp)[0].min())
                if d < w_f[0]: w_f = (d, f"{s} à {deg}°")
        ok_f = w_f[0] >= JEU_LENT - 0.02
        if not ok_f: bad += 1
        print(f"{'OK' if ok_f else 'ECHEC'} distributeur {rf[:-2]} 360° ({BASE_TAG}) : jeu mini {w_f[0]:.2f} mm ({w_f[1]}, min {JEU_LENT})")

sys.exit(1 if bad else 0)
