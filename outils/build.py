import trimesh, glob, json, base64, numpy as np
GR5={'static':'base cover bowl column foot pawls chute feedmotor shaft bevel panmotor support belt ir elec battery cradle hatch usbc tclamp hall level estop'.split(),'pan':'panring elbow fork axle servo esc'.split()}
GR6={'static':'base rods ring tclamp reservoir droptube platine panmotor feedmotor belt ir elec support battery cradle batbox hall level estop'.split(),'pan':'panring elbow fork axle servo esc'.split()}
WA=[90,210,330]; RAD={'tyre':25,'hub':45,'clamp':65,'mplate':85,'motor':105}
PAN={'panring','elbow','fork','axle','servo','esc','clippan'}
TILT={'frame','front','sleeve','gate','ringn','prox','proxtir','suptir','hub','tyre','clamp','mplate','motor','cliptilt','nfc','nfcclip'}
def build(d,GR,head,tag,PAN=PAN,TILT=TILT):
  sc=trimesh.Scene(); meta={}
  ms={f.split('/')[-1][:-4]:trimesh.load(f) for f in glob.glob(d+'/*.stl')}
  allb=np.vstack([m.bounds for m in ms.values() if m.extents.max()<1000]); C=(allb.min(0)+allb.max(0))/2
  for n,m in ms.items():
    t,i=n.rsplit('_',1); i=int(i)
    g='pan' if t in PAN else 'tilt' if t in TILT else t if t in ('plate','crank','piston') else 'plate' if t=='star' else 'static'   # étoile de l'agitateur (v0.9g) : tourne comme le plateau
    if t in RAD: a=np.radians(WA[i]); f=-1 if tag=='6' else 1; ex=[f*RAD[t]*np.cos(a),0,f*RAD[t]*np.sin(a)]
    elif t=='front': ex=[0,70,0]
    elif t=='sleeve': ex=[0,-50,0]
    elif t in ('frame','base','top','clip','clipfix','clippan','cliptilt','grommet'): ex=[0,0,0]
    else:
      c=m.bounds.mean(0)-C; nrm=np.linalg.norm(c) or 1; ex=list(c/nrm*min(140,nrm*0.6))
    m=m.copy(); m.merge_vertices()
    sc.add_geometry(m,node_name=n,geom_name=n)
    meta[n]={'type':t,'g':g,'i':i,'ex':[round(float(v),1) for v in ex]}
  glb=sc.export(file_type='glb')
  json.dump({'glb':base64.b64encode(glb).decode()},open(f'site/model{tag}.json','w'))
  print(tag,len(glb)//1024,'kB',len(meta)); return meta
M5=build('parts',GR5,None,'5'); M6=build('parts6',GR6,None,'6'); M7=build('parts7',GR5,None,'7'); M8=build('parts8',GR5,None,'8')
PAN9={'fork','forkr','forkvis','axle','axlevis','horn','hornvis','clippan'}; TILT9=TILT|{'servo','srvvis','esc','escsup','escvis','escnut','headvis'}   # 9/12 : servo d'inclinaison embarqué sur la tête   # v0.9 : l'ESC et son support basculent avec la tête
M9=build('parts9',GR5,None,'9',PAN=PAN9,TILT=TILT9)
M9g=build('parts9g',GR5,None,'9g',PAN=PAN9,TILT=TILT9)   # variante gouttière : tête de la v0.9
json.dump({'v5':M5,'v6':M6,'v7':M7,'v8':M8,'v9':M9,'v9g':M9g},open('meta.json','w'))
