from c import *
def inv(a=28.,tip=48.,h=4.,n=9):
    S=math.sqrt((tip-h)**2-a*a); P=[(10.,0.,7.)]
    for s in np.linspace(0,S,n): q=-s/a; P.append((a*math.cos(q)-s*math.sin(q), a*math.sin(q)+s*math.cos(q), h))
    return P
