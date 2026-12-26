from c import *
from multiprocessing import Process
import glob
[os.remove(q) for q in glob.glob('grille_*')]
P=[Process(target=static,args=({**G0,'mode':m},)) for m in 'bg']
[p.start() for p in P];[p.join() for p in P]
