"""Les pièces du banc sont-elles celles du robot ? Différence booléenne (mm³) et distance des sommets, dans les deux sens. Usage : python3 pied_bas_formes.py A"""
import sys, os, numpy as np, trimesh, igl
R = os.path.abspath(os.path.dirname(__file__) + '/../../..'); A = sys.argv[1]; I = R + '/stl/essais/pied_bas/'
def pr(m): m.merge_vertices(); m.apply_translation([-m.bounds[:, 0].mean(), -m.bounds[:, 1].mean(), -m.bounds[0][2]]); return m
for t, a, b, p in (('pied, assemblé', f'{A}/pied_colonne.stl', R + '/outils/parts9/foot_0.stl', 0), ('goulotte, assemblée', f'{A}/goulotte.stl', R + '/outils/parts9/chute_0.stl', 0),
                ('pied, à imprimer', I + 'pied_colonne.stl', R + '/stl/v0.9/pied_colonne.stl', 1), ('goulotte, à imprimer', I + 'goulotte.stl', R + '/stl/v0.9/goulotte.stl', 1), ('roue, à imprimer', I + 'roue_4bras.stl', R + '/stl/v0.9/roue_4bras.stl', 1)):
    x, y = trimesh.load(a), trimesh.load(b)
    if p: pr(x); pr(y)
    if 'roue' in t: q = x.vertices[x.vertices[:, 2] < 6.01]; q2 = y.vertices[y.vertices[:, 2] < 6.01]
    else: q, q2 = x.vertices, y.vertices
    e = max(np.abs(igl.signed_distance(np.asarray(u, float), np.asarray(m.vertices, float), np.asarray(m.faces, np.int64))[0]).max() for u, m in ((q, y), (q2, x)))
    print(f'{t:22s} banc - robot {x.difference(y, engine="manifold").volume:.2f} mm³, robot - banc {y.difference(x, engine="manifold").volume:.2f} mm³, écart max {e:.4f} mm' + (' (disque et bras)' if 'roue' in t else ''))
