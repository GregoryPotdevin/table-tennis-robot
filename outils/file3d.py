"""Solveur de contact 3D (numba) de ctrl_file3d.py : file de balles du trou du seau aux trois roues de tir, contre les vraies pièces.
Contact ressort-amortisseur (restitution 0,75), frottement de Coulomb à mémoire, balles creuses qui roulent, moteur de la roue à droite
couple-vitesse plafonnée, firmware (1,5 s sans tir -> recul -> pause -> avance)."""
import math, numpy as np
from numba import njit
@njit(cache=True, fastmath=True, inline='always')
def sd(S, ox, oy, oz, x, y, z):
    u = (x - ox) * 2.; v = (y - oy) * 2.; w = (z - oz) * 2.; i = int(math.floor(u)); j = int(math.floor(v)); k = int(math.floor(w))
    if i < 0 or j < 0 or k < 0 or i >= S.shape[0] - 1 or j >= S.shape[1] - 1 or k >= S.shape[2] - 1: return 1e3, 0., 0., 0.
    u -= i; v -= j; w -= k
    a = float(S[i, j, k]); b = float(S[i + 1, j, k]); c = float(S[i, j + 1, k]); d = float(S[i + 1, j + 1, k]); e = float(S[i, j, k + 1]); f = float(S[i + 1, j, k + 1]); g = float(S[i, j + 1, k + 1]); h = float(S[i + 1, j + 1, k + 1])
    p = a + (b - a) * u; q = c + (d - c) * u; r = e + (f - e) * u; s = g + (h - g) * u; m = p + (q - p) * v; n = r + (s - r) * v
    gz = n - m; gy = (q - p) * (1 - w) + (s - r) * w; gx = ((b - a) * (1 - v) + (d - c) * v) * (1 - w) + ((f - e) * (1 - v) + (h - g) * v) * w
    l = 1. / math.sqrt(gx * gx + gy * gy + gz * gz + 1e-24)
    return m + (n - m) * w, gx * l, gy * l, gz * l
@njit(cache=True, fastmath=True, inline='always')
def force(nx, ny, nz, pen, vx, vy, vz, xi, k, c, mu, dt):
    vn = vx * nx + vy * ny + vz * nz; N = k * pen - c * vn
    if N <= 0: xi[0] = 0.; xi[1] = 0.; xi[2] = 0.; return 0., 0., 0., 0.
    vx -= vn * nx; vy -= vn * ny; vz -= vn * nz; q = xi[0] * nx + xi[1] * ny + xi[2] * nz; kt = .8 * k
    a = xi[0] - q * nx + vx * dt; b = xi[1] - q * ny + vy * dt; e = xi[2] - q * nz + vz * dt
    fx = -kt * a - .8 * c * vx; fy = -kt * b - .8 * c * vy; fz = -kt * e - .8 * c * vz; f = math.sqrt(fx * fx + fy * fy + fz * fz); m = mu * N
    if f > m: s = m / f; fx *= s; fy *= s; fz *= s; a = -fx / kt; b = -fy / kt; e = -fz / kt
    xi[0] = a; xi[1] = b; xi[2] = e
    return fx + N * nx, fy + N * ny, fz + N * nz, N
@njit(cache=True, fastmath=True)
def sim(S0, S1, S2, S3, S4, O, r, X, T, dt, mu, mur, R, tr, w0, th, Tst, REC, Rr, J, kw, tours, every):
    """S : goulotte/seau, pied, coude, tête (repère tête), roue. Longueurs en mètres (grilles en mm), r rayon de balle. Rend tirs, reculs, trace, couple."""
    n = X.shape[0]; m = 2.7e-3 * (r / .02) ** 2; I = 2 / 3 * m * r * r * .96; cw = .1824 * math.sqrt(kw * m); kr = 5e4; cr = .2265 * math.sqrt(kr * m); ns = int(T / dt); ta = .5; om = tours * math.pi / 30
    V = np.zeros((n, 3)); W = np.zeros((n, 3)); F = np.zeros((n, 3)); M = np.zeros((n, 3)); xs = np.zeros((n, 5, 3)); xr = np.zeros((n, 3, 3)); xb = np.zeros((n, n, 3)); etat = np.zeros(n)
    tirs = np.zeros((40, 5)); nt = 0; rc = np.zeros(20); nr = 0; trace = np.zeros((ns // every + 1, n, 3)); Tc = np.zeros(ns // every + 1); TH = np.zeros(ns // every + 1); w = w0.copy(); Tq = np.zeros(3); oc = 0.; et = 0; te = ta; tir = -1.
    A = np.zeros((3, 3)); C = np.zeros((3, 3)); hx = R[0, 1]; hy = R[1, 1]; hz = R[2, 1]
    for i in range(3):
        a = (0., -math.sqrt(3) / 2, math.sqrt(3) / 2)[i]; c = (1., -.5, -.5)[i]
        for q in range(3): A[i, q] = R[q, 0] * c - R[q, 2] * a; C[i, q] = R[q, 0] * a * .0465 + R[q, 1] * .124 + R[q, 2] * (.232 + c * .0465) + tr[q]
    ux = R[0, 1] * .124 + R[0, 2] * .232 + tr[0]; uy = R[1, 1] * .124 + R[1, 2] * .232 + tr[1]; uz = R[2, 1] * .124 + R[2, 2] * .232 + tr[2]
    for s in range(ns):
        t = s * dt; th += oc * dt; ct = math.cos(th); st = math.sin(th); Q = 0.
        for b in range(n):
            for q in range(3): F[b, q] = 0.; M[b, q] = 0.
            F[b, 2] = -m * 9.81
        for i in range(3): Tq[i] = 0.
        for b in range(n):
            x = X[b, 0]; y = X[b, 1]; z = X[b, 2]
            if z < -1.: continue
            for g in range(5):
                if g == 0:
                    if y > -.005: continue
                    d, a1, a2, a3 = sd(S0, O[0, 0], O[0, 1], O[0, 2], x * 1e3, y * 1e3, z * 1e3)
                elif g == 1:
                    if z > .19: continue
                    d, a1, a2, a3 = sd(S1, O[1, 0], O[1, 1], O[1, 2], x * 1e3, y * 1e3, z * 1e3)
                elif g == 2:
                    if z < .125: continue
                    d, a1, a2, a3 = sd(S2, O[2, 0], O[2, 1], O[2, 2], x * 1e3, y * 1e3, z * 1e3)
                elif g == 3:
                    if y < .025: continue
                    px = x - tr[0]; py = y - tr[1]; pz = z - tr[2]
                    d, b1, b2, b3 = sd(S3, O[3, 0], O[3, 1], O[3, 2], (R[0, 0] * px + R[1, 0] * py + R[2, 0] * pz) * 1e3, (R[0, 1] * px + R[1, 1] * py + R[2, 1] * pz) * 1e3, (R[0, 2] * px + R[1, 2] * py + R[2, 2] * pz) * 1e3)
                    a1 = R[0, 0] * b1 + R[0, 1] * b2 + R[0, 2] * b3; a2 = R[1, 0] * b1 + R[1, 1] * b2 + R[1, 2] * b3; a3 = R[2, 0] * b1 + R[2, 1] * b2 + R[2, 2] * b3
                else:
                    if z > .12: continue
                    py = y - .032; pz = z - .045; d, a1, b2, b3 = sd(S4, O[4, 0], O[4, 1], O[4, 2], x * 1e3, 32. + (ct * py - st * pz) * 1e3, 45. + (st * py + ct * pz) * 1e3); a2 = ct * b2 + st * b3; a3 = -st * b2 + ct * b3
                pen = r - d * 1e-3
                if pen > 0:
                    rx = -r * a1; ry = -r * a2; rz = -r * a3
                    vx = V[b, 0] + W[b, 1] * rz - W[b, 2] * ry; vy = V[b, 1] + W[b, 2] * rx - W[b, 0] * rz; vz = V[b, 2] + W[b, 0] * ry - W[b, 1] * rx
                    if g == 4: ly = y + ry - .032; lz = z + rz - .045; vy -= oc * lz; vz += oc * ly
                    fx, fy, fz, N = force(a1, a2, a3, pen, vx, vy, vz, xs[b, g], kw, cw, mu, dt)
                    F[b, 0] += fx; F[b, 1] += fy; F[b, 2] += fz; M[b, 0] += ry * fz - rz * fy; M[b, 1] += rz * fx - rx * fz; M[b, 2] += rx * fy - ry * fx
                    if g == 4: Q += ly * fz - lz * fy
                else: xs[b, g, 0] = 0.; xs[b, g, 1] = 0.; xs[b, g, 2] = 0.
            if y > .08:
                ex = x - ux; ey = y - uy; ez = z - uz; ax = ex * hx + ey * hy + ez * hz
                if abs(ax) < .012 and ex * ex + ey * ey + ez * ez - ax * ax < 4e-4:
                    for i in range(3):
                        ex = x - C[i, 0]; ey = y - C[i, 1]; ez = z - C[i, 2]; h = ex * A[i, 0] + ey * A[i, 1] + ez * A[i, 2]; ex -= h * A[i, 0]; ey -= h * A[i, 1]; ez -= h * A[i, 2]
                        di = math.sqrt(ex * ex + ey * ey + ez * ez); ex /= di; ey /= di; ez /= di; pen = r + Rr - di
                        if pen > 0:
                            rx = -r * ex; ry = -r * ey; rz = -r * ez; vx = V[b, 0] + W[b, 1] * rz - W[b, 2] * ry; vy = V[b, 1] + W[b, 2] * rx - W[b, 0] * rz; vz = V[b, 2] + W[b, 0] * ry - W[b, 1] * rx
                            q = w[i] * Rr; cx = A[i, 1] * ez - A[i, 2] * ey; cy = A[i, 2] * ex - A[i, 0] * ez; cz = A[i, 0] * ey - A[i, 1] * ex
                            fx, fy, fz, N = force(ex, ey, ez, pen, vx - q * cx, vy - q * cy, vz - q * cz, xr[b, i], kr, cr, mur, dt)
                            F[b, 0] += fx; F[b, 1] += fy; F[b, 2] += fz; M[b, 0] += ry * fz - rz * fy; M[b, 1] += rz * fx - rx * fz; M[b, 2] += rx * fy - ry * fx; Tq[i] -= Rr * (fx * cx + fy * cy + fz * cz)
                        else: xr[b, i, 0] = 0.; xr[b, i, 1] = 0.; xr[b, i, 2] = 0.
                if ax > .012 and etat[b] == 0:
                    etat[b] = 1.; tir = t
                    if nt < 40: tirs[nt, 0] = t; tirs[nt, 1] = math.sqrt(V[b, 0] ** 2 + V[b, 1] ** 2 + V[b, 2] ** 2); nt += 1
                if ax > .05: X[b, 2] = -5.; V[b, 0] = 0.; V[b, 1] = 0.; V[b, 2] = 0.; W[b, 0] = 0.; W[b, 1] = 0.; W[b, 2] = 0.
        if t > ta:                       # firmware : 1,5 s sans tir -> recul REC -> arrêt 1,05 s -> avance
            if et == 0:
                oc = max(oc + (min(Tst * (1 - oc / om), Tst) + Q) / 2e-4 * dt, 0.); te = max(te, tir)
                if t - te > 1.5:
                    et = 1; te = t
                    if nr < 20: rc[nr] = t; nr += 1
            elif et == 1:
                oc = min(oc + (-Tst * (1 + oc / om) + Q) / 2e-4 * dt, 0.)
                if t - te > REC: et = 2; te = t
            else:
                oc = 0.
                if t - te > 1.05: et = 0; te = t
        for a in range(n):
            if X[a, 2] < -1.: continue
            for b in range(a + 1, n):
                ex = X[a, 0] - X[b, 0]; ey = X[a, 1] - X[b, 1]; ez = X[a, 2] - X[b, 2]; q = ex * ex + ey * ey + ez * ez
                if q < 4 * r * r:
                    di = math.sqrt(q); ex /= di; ey /= di; ez /= di; wx = W[a, 0] + W[b, 0]; wy = W[a, 1] + W[b, 1]; wz = W[a, 2] + W[b, 2]; rx = -r * ex; ry = -r * ey; rz = -r * ez
                    fx, fy, fz, N = force(ex, ey, ez, 2 * r - di, V[a, 0] - V[b, 0] + wy * rz - wz * ry, V[a, 1] - V[b, 1] + wz * rx - wx * rz, V[a, 2] - V[b, 2] + wx * ry - wy * rx, xb[a, b], kw / 2, cw / 2, mu, dt)
                    F[a, 0] += fx; F[a, 1] += fy; F[a, 2] += fz; F[b, 0] -= fx; F[b, 1] -= fy; F[b, 2] -= fz; cx = ry * fz - rz * fy; cy = rz * fx - rx * fz; cz = rx * fy - ry * fx
                    M[a, 0] += cx; M[a, 1] += cy; M[a, 2] += cz; M[b, 0] += cx; M[b, 1] += cy; M[b, 2] += cz
                else: xb[a, b, 0] = 0.; xb[a, b, 1] = 0.; xb[a, b, 2] = 0.
        for b in range(n):
            if X[b, 2] < -1.: continue
            for q in range(3): V[b, q] += F[b, q] / m * dt; W[b, q] += M[b, q] / I * dt; X[b, q] += V[b, q] * dt
        for i in range(3): w[i] += (Tq[i] + min(max(6e-4 * (w0[i] - w[i]), -.2), .2)) / J * dt
        if s % 2000 == 0:                # une balle tombe du seau quand la place est libre
            libre = -1; place = True
            for b in range(n):
                if X[b, 2] < -1.: libre = b
                elif abs(X[b, 1] + .081) < .04 and abs(X[b, 2] - .108) < .042: place = False
            if place and libre >= 0:
                b = libre; X[b, 0] = 0.; X[b, 1] = -.081; X[b, 2] = .106; etat[b] = 0.; xs[b] = 0.; xr[b] = 0.; xb[b] = 0.; xb[:, b] = 0.
        if s % every == 0: trace[s // every] = X; Tc[s // every] = -Q; TH[s // every] = th
    return tirs[:nt], rc[:nr], trace, Tc, TH
