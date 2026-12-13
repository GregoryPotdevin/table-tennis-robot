from oscad import OPENSCAD
import subprocess, sys, re, os
from concurrent.futures import ThreadPoolExecutor
ver=sys.argv[1]; only=sys.argv[2:] 
src={'5':'ex.scad','6':'ex6.scad','7':'ex7.scad','8':'ex8.scad','9':'ex9.scad','9d':'ex9d.scad','9e':'ex9e.scad','9g':'ex9g.scad','10':'ex10.scad','10g':'ex10g.scad','10b':'ex10b.scad'}[ver]; src='../cad/assemblage/'+src; out={'5':'parts','6':'parts6','7':'parts7','8':'parts8','9':'parts9','9d':'parts9d','9e':'parts9e','9g':'parts9g','10':'parts10','10g':'parts10g','10b':'parts10b'}[ver]
os.makedirs(out,exist_ok=True)
names=re.findall(r'which=="(\w+)"',open(src).read())
multi={'hub','tyre','clamp','mplate','motor','shim'}
jobs=[(n,i) for n in names for i in (range(3) if n in multi else [0]) if not only or n in only]
def run(j):
  n,i=j; f=f'{out}/{n}_{i}.stl'
  r=subprocess.run([*OPENSCAD(),'-o',f,'-D',f'which="{n}"','-D',f'ai={i}',src],capture_output=True,text=True)
  return n,i,r.returncode, (r.stderr.splitlines()[-1] if r.returncode else '')
with ThreadPoolExecutor(8) as ex:
  for n,i,rc,e in ex.map(run,jobs):
    if rc: print('ERR',n,i,e)
print('done',len(jobs))
