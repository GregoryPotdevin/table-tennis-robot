import json
s=open('index.tpl.html').read()
s=s.replace('__META__',open('meta.json').read()).replace('__SIM__',open('site/sim.json').read()).replace('__SWEEP__',open('sweep_all.json').read())
open('site/index.html','w').write(s); print(len(s))
