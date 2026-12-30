"""Banc « pied du bas » : range les STL sur deux plateaux 256 × 256 (PETG, PLA) et écrit les 3MF avec murs et remplissage. Usage : python3 pied_bas_plateaux.py"""
import os, zipfile, numpy as np, trimesh
from scipy.ndimage import distance_transform_edt
from scipy.signal import fftconvolve
from xml.sax.saxutils import escape
I = os.path.abspath(os.path.dirname(__file__) + '/../../../stl/essais/pied_bas') + '/'
# pièce : murs, remplissage, supports, bordure
PL = {'plateau-1-petg': [('goulotte', 3, 20, 1, 5), ('pied_colonne', 4, 30, 0, 0), ('roue_4bras', 4, 60, 0, 0), ('rallonge', 4, 15, 0, 3), ('arbre', 4, 40, 0, 5), ('godet', 2, 15, 0, 0)],
      'plateau-2-pla': [('socle', 3, 15, 0, 0), ('reserve', 3, 15, 0, 0), ('tour', 3, 15, 0, 3), ('palier', 3, 20, 0, 0), ('bras', 3, 25, 0, 0), ('poignee', 3, 15, 0, 0)]}
N = 246                                                  # zone utile, 5 mm de marge au bord
def ombre(m):                                            # empreinte vue de dessus, cases de 1 mm
    s = np.ceil(m.extents[:2]).astype(int) + 2; g = np.zeros(s, bool); p = trimesh.sample.sample_surface(m, 200000, seed=1)[0]; p = np.r_[p, m.vertices]
    q = (p[:, :2] - m.bounds[0][:2] + 1).astype(int); g[q[:, 0], q[:, 1]] = True; return g
for nom, L in PL.items():
    oc = np.zeros((N, N), bool); E = []; K = []
    for n, mu, re, su, br in L:
        m = trimesh.load(I + n + '.stl'); m.merge_vertices(); pose = None
        for a in (0, 90):
            q = m.copy(); q.apply_transform(trimesh.transformations.rotation_matrix(np.radians(a), [0, 0, 1])); g = ombre(q)
            ecart = 5 + br; pad = np.pad(oc, 0); occ = distance_transform_edt(~pad) < ecart if pad.any() else pad
            lib = fftconvolve(occ.astype(float), g[::-1, ::-1].astype(float), 'valid') < .5; ij = np.argwhere(lib)
            if len(ij): i = ij[np.lexsort((ij[:, 1], ij.sum(1)))[0]]; pose = (q, g, i); break
        assert pose, f'{n} ne tient pas sur {nom}'
        q, g, i = pose; oc[i[0]:i[0] + g.shape[0], i[1]:i[1] + g.shape[1]] |= g; q.apply_translation([5 + i[0] + 1 - q.bounds[0][0], 5 + i[1] + 1 - q.bounds[0][1], -q.bounds[0][2]]); E.append((n, mu, re, su, br, q))
    c = 128 - np.mean([np.min([e[-1].bounds[0] for e in E], 0), np.max([e[-1].bounds[1] for e in E], 0)], 0)[:2]
    for e in E: e[-1].apply_translation([*c, 0])            # plateau centré
    P = trimesh.util.concatenate([e[-1] for e in E]); assert (P.bounds[0] > -1e-6).all() and (P.bounds[1] < 256).all()
    ob = ''.join(f'<object id="{k+1}" name="{e[0]}" type="model"><mesh><vertices>' + ''.join('<vertex x="%.4f" y="%.4f" z="%.4f"/>' % tuple(v) for v in e[-1].vertices) + '</vertices><triangles>' + ''.join('<triangle v1="%d" v2="%d" v3="%d"/>' % tuple(f) for f in e[-1].faces) + '</triangles></mesh></object>' for k, e in enumerate(E))
    mod = '<?xml version="1.0" encoding="UTF-8"?><model unit="millimeter" xml:lang="fr" xmlns="http://schemas.microsoft.com/3dmanufacturing/core/2015/02"><resources>' + ob + '</resources><build>' + ''.join(f'<item objectid="{k+1}"/>' for k in range(len(E))) + '</build></model>'
    md = lambda k, v: f'<metadata key="{k}" value="{escape(str(v))}"/>'
    cfg = '<?xml version="1.0" encoding="UTF-8"?><config>' + ''.join(f'<object id="{k+1}">' + md('name', e[0]) + md('layer_height', .2) + md('wall_loops', e[1]) + md('sparse_infill_density', f'{e[2]}%') + (md('enable_support', 1) + md('support_type', 'tree(auto)') + md('support_on_build_plate_only', 1) if e[3] else md('enable_support', 0)) + (md('brim_type', 'outer_only') + md('brim_width', e[4]) if e[4] else '') + f'<part id="{k+1}" subtype="normal_part">' + md('name', e[0]) + '</part></object>' for k, e in enumerate(E)) + '</config>'
    with zipfile.ZipFile(I + nom + '.3mf', 'w', zipfile.ZIP_DEFLATED) as z:
        z.writestr('[Content_Types].xml', '<?xml version="1.0" encoding="UTF-8"?><Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types"><Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/><Default Extension="model" ContentType="application/vnd.ms-package.3dmanufacturing-3dmodel+xml"/><Default Extension="config" ContentType="application/xml"/></Types>')
        z.writestr('_rels/.rels', '<?xml version="1.0" encoding="UTF-8"?><Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="model" Target="/3D/3dmodel.model" Type="http://schemas.microsoft.com/3dmanufacturing/2013/01/3dmodel"/></Relationships>')
        z.writestr('3D/3dmodel.model', mod); z.writestr('Metadata/model_settings.config', cfg)
    r = trimesh.load(I + nom + '.3mf'); r = r.to_geometry() if hasattr(r, 'to_geometry') else r
    print(nom, len(E), 'pièces, encombrement', P.extents.round(0), 'relu :', r.bounds.round(0).tolist(), 'volume identique', abs(r.volume - P.volume) < 1)
    if os.environ.get('CARTE'): from PIL import Image; Image.fromarray((~oc.T[::-1] * 255).astype('uint8')).save(f"{os.environ['CARTE']}/{nom}.png")
