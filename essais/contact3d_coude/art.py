# artefact du solveur ? mêmes cas avec dt/2, raideur x3, x1/3
from lot import *; import sys
W=dict(chute='var/chute_p.stl',sleeve='var/sleeve_n.stl',foot='var/foot_l.stl',top='var/top_k.stl')
if __name__=='__main__':
    T=[c for c in tirage(1,135) if c[0]>=.35][::2]
    for nom,k in (('réf',{}),('dt/2',dict(dt=3e-6,every=1000)),('raideur x3',dict(dt=3.5e-6,every=857,kw=9e4)),('raideur /3',dict(kw=1e4))):
        for n,v in (('actuel',{}),('corrigé',W)): bilan(go(T,v,**k),nom+' '+n,0)
