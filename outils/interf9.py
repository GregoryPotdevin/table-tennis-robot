import trimesh, glob, os, itertools, sys
import manifold3d as mf
d = sys.argv[1] if len(sys.argv) > 1 else 'parts9'
skip = {'clip', 'clipfix', 'clippan', 'cliptilt', 'grommet'}
M = {}
for f in sorted(glob.glob(d + '/*.stl')):
    n = os.path.basename(f)[:-4]
    if n.rsplit('_', 1)[0] in skip: continue
    m = trimesh.load(f)
    M[n] = m
def man(m):
    return mf.Manifold(mf.Mesh(vert_properties=m.vertices.astype('float32'), tri_verts=m.faces.astype('uint32')))
MF = {}
for n, m in M.items():
    try: MF[n] = man(m)
    except Exception as e: print('non manifold', n, e)
res = []
for a, b in itertools.combinations(MF, 2):
    A, B = M[a].bounds, M[b].bounds
    if (A[1] < B[0]).any() or (B[1] < A[0]).any(): continue
    v = (MF[a] ^ MF[b]).volume()
    if v > 0.5:
        bb = (MF[a] ^ MF[b]).bounding_box()
        res.append((v, a, b, [round(x) for x in bb]))
for r in sorted(res, reverse=True): print(round(r[0], 1), r[1], r[2], r[3])
