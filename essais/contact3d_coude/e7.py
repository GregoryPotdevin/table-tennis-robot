# jeu de réserve : graines jamais utilisées pour le réglage
import sys; from lot import *; from pf import V
if __name__=='__main__':
    g=int(sys.argv[1]); n=int(sys.argv[2]); T=float(sys.argv[3]); mus=eval(sys.argv[4]) if len(sys.argv)>4 else MUS; k=eval(sys.argv[5]) if len(sys.argv)>5 else {}
    A=go(tirage(g,n,mus),V,T=T,**k); bilan(A,f'corrigé graine {g}',8); s=sum(x['tirs'] for x in A)
    print('   plus long effort > 0,3 N·m : %.2f s |'%max(x['arr'] for x in A),'tirs',s,'| reculs à vide',sum(len([e for e in x['ev'] if e[1]<=.2]) for x in A),'| essais <10 tirs',sum(x['tirs']<10 for x in A),'| vitesse mini/méd/max',min(x['v'] for x in A),np.median([x['v'] for x in A]),max(x['v'] for x in A))
