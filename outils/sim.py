"""Simulations : masses / couples (servo, NEMA, gyroscope), volume d'impression, trajectoires de balle."""
import os, trimesh, numpy as np, glob, math, json
from trimesh.transformations import rotation_matrix as R
g = 9.81
# ---------------- masses ----------------
PRINT = {'frame', 'front', 'sleeve', 'hub', 'clamp', 'mplate', 'shim', 'fork', 'elbow', 'panring', 'gate', 'support', 'foot', 'pawls', 'chute', 'plate', 'piston', 'crank', 'capot', 'cradle', 'eplate', 'ring', 'platine', 'batbox', 'bowl', 'base', 'hatch', 'tclamp', 'clip', 'clipfix', 'clippan', 'cliptilt', 'grommet', 'escsup', 'suptir', 'forkr', 'tiltclamp', 'link'}
FIXED_G = {'escvis': 7, 'motor': 49, 'servo': 60, 'horn': 5, 'horndisc': 5, 'hornvis': 2, 'srvvis': 2, 'esc': 16, 'axle': 25, 'axlevis': 1, 'forkvis': 4, 'linkvis': 2, 'pannut': 1, 'headvis': 4, 'basevis': 3, 'escnut': 2, 'proxtir': 3, 'feedprox': 3, 'panmotor': 280, 'feedmotor': 90, 'liftmotor': 90, 'battery': 420,
           'esp': 10, 'tmc': 4, 'drv': 4, 'buck': 4, 'wago': 7, 'pd': 5, 'fuse': 6, 'switch': 8, 'ir': 3, 'hall': 2, 'level': 3, 'estop': 40,
           'column': 160, 'droptube': 60, 'rods': 0, 'reservoir': 450, 'usbc': 15, 'belt': 8}
WOOD = {'base', 'top', 'riser'}; V7 = {'bowl': 0.35, 'plate': 0.15}
def mass_of(t, m, ver='v5'):
    if ver in ('v7', 'v8', 'v9', 'v10') and t in WOOD: return m.volume / 1e9 * 600
    if ver in ('v7', 'v8', 'v9', 'v10') and t in V7: return V7[t]
    if ver in ('v8', 'v9') and t == 'panmotor': return 0.060
    if ver == 'v10':
        if t == 'motor': return 0.033
        if t in ('servo', 'panmotor'): return 0.055
        if t == 'esc': return 0.006
        if t == 'horn': return m.volume / 1e9 * 1270 * 0.55
    if t in FIXED_G: return FIXED_G[t] / 1000
    if t == 'rods': return m.volume / 1e9 * 2700 * 0.35          # tube alu (paroi ~1/3)
    rho = 1200 if t == 'tyre' else 1270
    fill = 0.55 if t in ('hub', 'clamp', 'mplate', 'shim', 'pawls', 'piston', 'crank', 'link') else 0.42
    return m.volume / 1e9 * rho * fill
PAN = {'panring', 'elbow', 'fork', 'axle', 'servo', 'esc', 'clippan'}
TILT = {'frame', 'front', 'sleeve', 'gate', 'ringn', 'prox', 'proxtir', 'suptir', 'hub', 'tyre', 'clamp', 'mplate', 'shim', 'motor', 'cliptilt', 'nfc', 'nfcclip'}
HEAD_GIMBAL_PETG = {'frame', 'front', 'sleeve', 'hub', 'clamp', 'mplate', 'shim', 'fork', 'forkr', 'elbow', 'escsup', 'suptir', 'ringn', 'nfcclip', 'tiltclamp', 'link'}
res = {}
VERS = [('v5', 'parts', 272), ('v6', 'parts6', 200), ('v7', 'parts7', 272), ('v8', 'parts8', 272), ('v9', 'parts9', 232)]
if os.environ.get('V10') == '1' and glob.glob('parts10/*.stl'):   # sinon sim.json de la page v0.9 dépend de l'ordre des vérifications
    VERS.append(('v10', 'parts10', 244))
for ver, d, oz in VERS:
    if not os.path.isdir(d) or not glob.glob(d + '/*.stl'): continue
    M = {f.split('/')[-1][:-4]: trimesh.load(f) for f in glob.glob(d + '/*.stl')}
    typ = lambda n: n.rsplit('_', 1)[0]
    tot = 0; tilt_m = 0; tilt_mc = np.zeros(3); Iz = 0; Ix = 0; parts = {}; petg_hg = 0.0
    piv = np.array([0, 74 if ver == 'v10' else 62, oz]) / 1000
    if ver == 'v9': TL = TILT | {'esc', 'escsup', 'escvis', 'servo', 'srvvis'}
    elif ver == 'v10': TL = TILT | {'esc', 'escsup', 'escvis', 'escnut', 'headvis'}
    else: TL = TILT
    for n, m in M.items():
        t = typ(n); ms = mass_of(t, m, ver); tot += ms; c = m.center_mass / 1000 if m.is_watertight else m.bounds.mean(0) / 1000
        parts[t] = parts.get(t, 0) + ms
        if t in HEAD_GIMBAL_PETG or (ver == 'v10' and t == 'horn'):
            petg_hg += ms * 1000
        if t in TL:
            tilt_m += ms; tilt_mc += ms * c
            r2 = (c[1] - piv[1]) ** 2 + (c[2] - piv[2]) ** 2; Ix += ms * r2
        if ver == 'v9': pans = {'fork', 'forkr', 'forkvis', 'axle', 'axlevis', 'horn', 'hornvis'}
        elif ver == 'v10': pans = {'fork', 'forkvis', 'tiltclamp', 'servo', 'horn', 'horndisc', 'hornvis', 'link', 'linkvis', 'axle', 'axlevis'}
        else: pans = PAN
        if t in TL or t in pans:
            py = 0.050 if ver == 'v10' else (0.040 if ver == 'v9' else 0)
            Iz += ms * (c[0] ** 2 + (c[1] - py) ** 2)
    cg = tilt_mc / tilt_m; arm = cg - piv
    # moment statique max sur l'axe d'inclinaison (selon l'angle, le bras horizontal change)
    tq = []
    for a in range(-15, 21, 5):
        Rr = R(math.radians(a), [1, 0, 0])[:3, :3]; v = Rr @ arm; tq.append(abs(v[1]) * tilt_m * g)
    tq_static = max(tq)
    # dynamique : 20° en 0,25 s (accélération puis freinage)
    alpha_t = 4 * math.radians(20) / 0.25 ** 2; tq_dyn = Ix * alpha_t
    # gyroscope : roue (moyeu+bande+bague) + cloche du moteur
    hubm = (parts.get('hub', 0) + parts.get('tyre', 0) + parts.get('clamp', 0)) / 3
    if ver == 'v10':
        Iw = 0.5 * hubm * (0.019 ** 2 + 0.016 ** 2) + 0.018 * 0.012 ** 2
        w_wheel = 10000 * 2 * math.pi / 60   # ~19,9 m/s surface (Ø38), ~8300 rpm à 14 m/s
        servo_cap = 30 * g / 100             # STS3215 à 12 V : 30 kg·cm
    else:
        Iw = 0.5 * hubm * (0.026 ** 2 + 0.019 ** 2) + 0.025 * 0.012 ** 2
        w_wheel = 8000 * 2 * math.pi / 60
        servo_cap = 18 * g / 100             # DS3218 à 5 V : 18 kg·cm
    Omega = math.radians(40) / 0.25 * 2   # pointe de vitesse d'orientation (profil triangle)
    gyro = Iw * w_wheel * Omega            # pire cas pour une roue (axe perpendiculaire)
    # orientation : 40° en 0,25 s
    alpha_p = 4 * math.radians(40) / 0.25 ** 2; tq_pan = Iz * alpha_p; nema_ring = 0.25 * 120 / 20   # 0,25 N·m dispo à vitesse × 6
    if ver == 'v8': nema_ring = 1.5 * 80 / 44
    if ver == 'v9': nema_ring = 1.5      # v0.8 : servo DS3218 (≈1,5 N·m utile) × couronne 80 / pignon 44
    if ver == 'v10': nema_ring = 2.94    # STS3215 12 V : 30 kg·cm
    res[ver] = dict(masse_totale_kg=round(tot, 2), masse_tete_kg=round(tilt_m, 3), masse_petg_tete_cardan_g=round(petg_hg, 1),
                    bras_cg_mm=[round(x * 1000, 1) for x in arm],
                    couple_servo_statique_Nm=round(tq_static, 3), couple_servo_dyn_Nm=round(tq_dyn, 3), couple_gyro_Nm=round(gyro, 3),
                    couple_servo_total_Nm=round(tq_static + tq_dyn + gyro, 3), servo_dispo_Nm=round(servo_cap, 2),
                    inertie_orientation_kgm2=round(Iz, 5), couple_orientation_Nm=round(tq_pan, 3), nema_dispo_couronne_Nm=round(nema_ring, 2))
    # volume d'impression P2S 256³
    big = []
    for n, m in M.items():
        t = typ(n)
        if t in PRINT and not (ver in ('v7', 'v8', 'v9', 'v10') and t in WOOD | set(V7)):
            ext = sorted(m.extents, reverse=True)
            if ext[0] > 256 or ext[1] > 256: big.append([t, [round(x) for x in ext]])
    res[ver]['trop_grand_pour_P2S'] = sorted(big)

# ---------------- trajectoires ----------------
m_b, r_b, rho, Cd = 0.0027, 0.02, 1.2, 0.45
A = math.pi * r_b ** 2
def fly(h, y0, v, tilt, spin_rps):
    """2D (y avant, z haut). spin > 0 = lift (topspin) ; < 0 = coupé. Retourne (passe le filet, point de chute y, hauteur au filet)."""
    th = math.radians(tilt); vy, vz = v * math.cos(th), v * math.sin(th); y, z = y0, h; w = spin_rps * 2 * math.pi
    dt = 0.0005; net_h = None
    for _ in range(8000):
        sp = math.hypot(vy, vz); S = r_b * abs(w) / max(sp, .1); CL = S / (2 * S + 1) * (1 if w >= 0 else -1)
        Fd = .5 * rho * A * Cd * sp; Fl = .5 * rho * A * CL * sp
        az = (-Fd * vz - Fl * vy) / m_b - g
        ay = (-Fd * vy + Fl * vz) / m_b
        py = y; y += vy * dt; z += vz * dt; vy += ay * dt; vz += az * dt
        if py < 1.37 <= y: net_h = z
        if z <= r_b: return (net_h is not None and net_h > 0.1525 + r_b + 0.02), y, net_h
    return False, y, net_h
def grid(h, y0):
    out = {}
    for name, sp in (('lift', 60), ('sans', 0), ('coupe', -40)):
        ok = []
        for v in np.arange(4, 15, 1.0):
            row = []
            for t in range(-15, 21, 1):
                good, yl, nh = fly(h, y0, v, t, sp)
                row.append(1 if good and 1.37 < yl < 2.74 else 0)
            ok.append(row)
        out[name] = ok
    return out
traj = {'v8': grid(0.282, 0.436), 'v9': grid(0.242, 0.436), 'v5': grid(0.272, 0.50), 'v6': grid(0.20, 0.44), 'v7': grid(0.282, 0.436),
        'v9g': grid(0.242, 0.085)}   # variante gouttière : même tête à 242 mm au-dessus du plateau, sortie à 85 mm du bout de la table (y 212 / bord 127)
def summary(G):
    s = {}
    for k, rows in G.items():
        cnt = sum(map(sum, rows))
        rng = []
        for i, row in enumerate(rows):
            idx = [j for j, x in enumerate(row) if x]
            if idx: rng.append([4 + i, idx[0] - 15, idx[-1] - 15])
        s[k] = rng
    return s
for v in traj: res.setdefault(v, {})['zones_valides'] = summary(traj[v])
out_sim = 'sim_v10.json' if os.environ.get('V10') == '1' else 'site/sim.json'
json.dump(dict(res=res, traj=traj), open(out_sim, 'w'))
print(json.dumps(res, ensure_ascii=False, indent=1))
