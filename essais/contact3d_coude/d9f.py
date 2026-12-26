"""Contact de vraies surfaces (STL) : balles poussées par la roue à 4 bras, prises par trois roues. Unités SI."""
import numpy as np, trimesh, igl, math, os, sys, json
from numba import njit
D=os.path.dirname(os.path.abspath(__file__))+'/stl9/'
H=0.5
PTS=np.array([(0,-81,z) for z in range(90,241,3)]+[(0,-81+33*q,96-30*q) for q in np.linspace(0,1,15)]+[(0,-48+48*q,66-21*q) for q in np.linspace(0,1,18)]+[(0,0,z) for z in range(42,183,3)]+[(0,50-50*math.cos(a),182+50*math.sin(a)) for a in np.linspace(0,1.57,24)]+[(0,y,232) for y in range(50,200,3)],float)
def grid(names,lo,hi):
    ax=[np.arange(lo[i],hi[i]+H/2,H) for i in range(3)]; Q=np.stack(np.meshgrid(*ax,indexing='ij'),-1).reshape(-1,3); S=np.full(len(Q),30.)
    from scipy.spatial import cKDTree
    prox=np.ones(len(Q),bool) if names==['crank'] else cKDTree(PTS).query(Q,distance_upper_bound=16)[0]<16
    for n in names:
        m=trimesh.load(D+n+'.stl'); a,b=m.bounds
        sel=prox&((Q>a-30)&(Q<b+30)).all(1)
        if sel.any():
            d=igl.signed_distance(Q[sel],m.vertices.astype(float),m.faces.astype(np.int64),sign_type=igl.SIGNED_DISTANCE_TYPE_FAST_WINDING_NUMBER)[0]; S[sel]=np.minimum(S[sel],d)
    return S.reshape([len(a) for a in ax]).astype(np.float64), np.array(lo,float)
def grids():
    f=os.path.dirname(D[:-1])+'/sdf9.npz'
    if os.path.exists(f): z=np.load(f); return [(z[f'g{i}'],z[f'o{i}']) for i in range(4)]
    G=[grid(['foot','bracket','base','ir','feedprox'],[-15,-62,28],[15,18,165]),grid(['chute','top','bowl','elbow','basevis','ptfe','fork'],[-15,-98,32],[15,62,262]),
       grid(['sleeve','ringn','frame','front','prox','proxtir','suptir','escsup','headvis','gate'],[-15,40,214],[15,205,250]),grid(['crank'],[-15,-40,-25],[15,105,115])]
    np.savez(f,**{f'g{i}':g for i,(g,o) in enumerate(G)},**{f'o{i}':o for i,(g,o) in enumerate(G)}); return G
@njit(cache=True)
def sd(S,o,p):
    q=np.empty(3); i=np.empty(3,np.int64)
    for k in range(3):
        u=(p[k]*1e3-o[k])/0.5; j=int(math.floor(u))
        if j<0 or j>=S.shape[k]-1: return 1.,0.,0.,0.
        i[k]=j; q[k]=u-j
    a,b,c=i; x,y,z=q
    c000=S[a,b,c];c100=S[a+1,b,c];c010=S[a,b+1,c];c110=S[a+1,b+1,c];c001=S[a,b,c+1];c101=S[a+1,b,c+1];c011=S[a,b+1,c+1];c111=S[a+1,b+1,c+1]
    f=lambda *_:0
    c00=c000*(1-x)+c100*x;c10=c010*(1-x)+c110*x;c01=c001*(1-x)+c101*x;c11=c011*(1-x)+c111*x
    c0=c00*(1-y)+c10*y;c1=c01*(1-y)+c11*y
    gz=c1-c0; gy=(c10-c00)*(1-z)+(c11-c01)*z
    gx=((c100-c000)*(1-y)+(c110-c010)*y)*(1-z)+((c101-c001)*(1-y)+(c111-c011)*y)*z
    n=math.sqrt(gx*gx+gy*gy+gz*gz)+1e-12
    return (c0*(1-z)+c1*z)*1e-3,gx/n,gy/n,gz/n
@njit(cache=True)
def force(n,pen,v,xi,k,c,mu,dt):
    """n : normale vers la balle ; v : vitesse de la balle par rapport à l'autre surface au contact."""
    vn=v@n; N=k*pen-c*vn
    if N<=0: xi[:]=0; return np.zeros(3),0.
    vt=v-vn*n; xi-=(xi@n)*n; xi+=vt*dt; kt=0.8*k; F=-kt*xi-0.8*c*vt; f=math.sqrt(F@F); m=mu*N
    if f>m: F*=m/f; xi[:]=-F/kt
    return F+N*n,N
@njit(cache=True)
def sim(S0,o0,S1,o1,S2,o2,S3,o3,X,T,dt,par,Rh,ph,P,w0,phase0,every,vb0=0.):
    # par: k_mur,k_roue,mu_mur,mu_roue,mu_balle,c_mur,c_roue,Jroue,Kmot,Tmax,rpm_alim,hw,t_alim,Rr
    kw,kr,muw,mur,mub,cw,cr,J,Km,Tm,om,hw,ta,Rr,Tst,REC,PAU=par; oc=0.; et=0; te=-1.; nr=0; ok=0; EV=np.zeros((40,3)); nq=0; tir=-1.; ev=np.zeros((60,17)); ne=0; tout=np.zeros(len(X))
    n=len(X); r=0.02; m=2.7e-3; I=2/3*m*r*r*0.96; V=np.zeros((n,3)); W=np.zeros((n,3)); w=w0.copy()
    xs=np.zeros((n,4,3)); xr=np.zeros((n,3,3)); xb=np.zeros((n,n,3)); ns=int(T/dt); V[:,1]=vb0
    rec=np.zeros((ns//every+1,n,3)); wr=np.zeros((ns//every+1,3)); wm=w.copy(); Tc=np.zeros(ns//every+1); th=phase0; pk=np.zeros(3); 
    out=np.zeros((n,16)); out[:,0]=-1; Fmax=0.; tin=np.full(n,-1.); Nmax=np.zeros((n,3)); pushmax=np.zeros(n); wb=np.zeros((n,3))
    Ax=np.zeros((3,3)); C=np.zeros((3,3)); rho=np.zeros((3,3))
    for i in range(3):
        a=[0.,-math.sqrt(3)/2,math.sqrt(3)/2][i]; c=[1.,-.5,-.5][i]
        rho[i]=Rh@np.array([a,0.,c]); Ax[i]=Rh@np.array([c,0.,-a]); C[i]=Rh@np.array([a*.0465,.124,.232+c*.0465])+ph
    fwd=Rh@np.array([0.,1.,0.]); O=Rh@np.array([0.,.124,.232])+ph
    for s in range(ns):
        t=s*dt; th+=oc*dt; ct=math.cos(th); st=math.sin(th); Q=0.
        F=np.zeros((n,3)); M=np.zeros((n,3)); F[:,2]-=m*9.81; Tq=np.zeros(3)
        for b in range(n):
            p=X[b]
            for g in range(4):
                sc=1.
                if g==0: d,a1,a2,a3=sd(S0,o0,p); nn=np.array([a1,a2,a3])
                elif g==1: d,a1,a2,a3=sd(S1,o1,p); nn=np.array([a1,a2,a3])
                elif g==2:
                    q=Rh.T@(p-ph); d,a1,a2,a3=sd(S2,o2,q); nn=Rh@np.array([a1,a2,a3])
                else:   # roue à 4 bras : tourne autour de -x, centre y 32 z 45
                    y=p[1]-.032; z=p[2]-.045   # retour dans le repère de la pièce
                    q=np.array([p[0],.032+ct*y-st*z,.045+st*y+ct*z]); d,a1,a2,a3=sd(S3,o3,q); nn=np.array([a1,ct*a2+st*a3,-st*a2+ct*a3])
                pen=r-d
                if g==3 and Tst<0: nn=np.array([0.,0.,1.]); zp=.062+(.08*(t-ta) if t>ta else 0.); pen=(zp+r-p[2]) if (p[2]<zp+r and p[2]>zp-.03) else -1.
                if pen>0:
                    v=V[b]+np.cross(W[b],-r*nn); pc=p-r*nn
                    if g==3 and Tst<0: v[2]-=.08 if t>ta else 0.
                    elif g==3: v-=np.cross(np.array([-oc,0.,0.]),pc-np.array([0.,.032,.045]))
                    f,N=force(nn,pen,v,xs[b,g],kw,cw,muw,dt); F[b]+=f; M[b]+=np.cross(-r*nn,f)
                    if g==3: Q+=np.cross(pc-np.array([0.,.032,.045]),f)[0]
                else: xs[b,g]=0
            u=p-O; ax=u@fwd
            if abs(ax)<.012 and math.sqrt(u@u-ax*ax)<.02:
                if tin[b]<0: tin[b]=t; wb[b]=w
                for i in range(3):
                    e=p-C[i]; h=e@Ax[i]; e=e-h*Ax[i]; dist=math.sqrt(e@e); nn=e/dist
                    hx=h-min(max(h,-hw),hw); pen=r+Rr-dist
                    if pen>0:
                        pc=-r*nn; v=V[b]+np.cross(W[b],pc)-np.cross(w[i]*Ax[i],Rr*nn)
                        f,N=force(nn,pen,v,xr[b,i],kr,cr,mur,dt); F[b]+=f; M[b]+=np.cross(pc,f); Tq[i]-=np.cross(Rr*nn,f)@Ax[i]
                        if N>Nmax[b,i]: Nmax[b,i]=N
                    else: xr[b,i]=0
            if ax>.012 and out[b,0]<0:
                out[b,0]=t; out[b,1:4]=Rh.T@V[b]; out[b,4:7]=Rh.T@W[b]; out[b,7]=t-tin[b]; out[b,8:11]=Nmax[b]; out[b,11:14]=wb[b]-w; out[b,14]=wb[b].mean(); tout[b]=t; tir=t
                if ne<60: ev[ne,0]=b; ev[ne,1:]=out[b]; ne+=1
        if t>ta:   # Q : couple des balles sur la roue autour de -x ; moteur : droite vitesse-couple
            if Tst<0: oc=0.
            elif Tst>0:   # firmware : avance ; 1,5 s sans tir -> recul REC s -> arret PAU s (pas de plateau) -> avance
                if te<0: te=t
                if et==0:
                    oc=max(oc+(min(Tst*(1-oc/om),Tst)+Q)/2e-4*dt,0.)
                    if tir>te: te=tir
                    if t-te>1.5:
                        et=1; te=t; nr+=1
                        if nq<40: EV[nq,0]=t; EV[nq,1]=1; nq+=1
                elif et==1:
                    oc=min(oc+(-Tst*(1+oc/om)+Q)/2e-4*dt,0.)
                    if t-te>REC: et=2; te=t
                else:
                    oc=0.
                    if t-te>PAU: et=0; te=t
            else: oc=om
        for a in range(n):
            for b in range(a+1,n):
                e=X[a]-X[b]; q2=e@e
                if q2<.0016:
                    dist=math.sqrt(q2); nn=e/dist; v=V[a]-V[b]-np.cross(W[a]+W[b],r*nn)
                    f,N=force(nn,.04-dist,v,xb[a,b],kw/2,cw/2,mub,dt); F[a]+=f;F[b]-=f; cc=np.cross(-r*nn,f); M[a]+=cc; M[b]+=cc
                    if N>pushmax[a] and t>ta: pushmax[a]=N
                else: xb[a,b]=0
        for b in range(n):
            if out[b,0]>=0:   # en vol : traînée Cd 0,5 + Magnus Cl ~ 0,6 r w / v
                sp=math.sqrt(V[b]@V[b]); A=.5*1.2*math.pi*r*r; F[b]-=A*.5*sp*V[b]; F[b]+=A*.6*r*np.cross(W[b],V[b])
            if X[b,2]<-1.: V[b]=0.; W[b]=0.; continue
            V[b]+=F[b]/m*dt; W[b]+=M[b]/I*dt; X[b]+=V[b]*dt
            if X[b,2]<.02-0.01 and out[b,0]>=0 and V[b,2]<0 and abs(X[b,1]-1.146)<1.37 and abs(X[b,0])<.7625: 
                V[b,2]*=-.89
        for i in range(3):
            tm=min(max(Km*(w0[i]-w[i]),-Tm),Tm); w[i]+=(Tq[i]+tm)/J*dt
        if s%2000==0 and Tst>=0:   # le plateau du seau dépose une balle dans la goulotte quand la place est libre
            best=-1
            for b in range(n):
                if (out[b,0]>=0 and t-tout[b]>.4) or X[b,2]<-1.: best=b
                if abs(X[b,1]+.081)<.04 and abs(X[b,2]-.108)<.042: best=-2; break
            if best>=0:
                b=best; X[b]=np.array([0.,-.081,.106]); V[b]=0.; W[b]=0.; out[b,:]=0; out[b,0]=-1; tin[b]=-1; Nmax[b]=0
        if abs(Q)>Fmax: Fmax=abs(Q)
        if s%every==0: rec[s//every]=X; wr[s//every]=w; Tc[s//every]=Q
    return ev[:ne],rec,wr,Tc,pushmax,Fmax,EV[:nq]
def chemin(s):
    a=85.; b=a+50*math.pi/2
    if s<a: return (0,0,97+s)
    if s<b: q=(s-a)/50; return (0,50-50*math.cos(q),182+50*math.sin(q))
    return (0,50+s-b,232)
def tete(pan,tilt):
    P=trimesh.transformations.rotation_matrix(math.radians(pan),[0,0,1],[0,.04,0])@trimesh.transformations.rotation_matrix(math.radians(tilt),[1,0,0],[0,.062,.232]); return P[:3,:3].copy(),P[:3,3].copy()
def inertie():
    J=4.2e-6  # cloche du moteur 2207 : ~17 g à 12,5 mm (estimation)
    M=0
    for n in('tyre_0','hub_0','clamp_0'):
        m=trimesh.load(D+n+'.stl'); m.apply_translation([0,-124,-278.5]); m.density=1.25e-6*.6 # kg/mm3, impression ~60 %
        if n=='tyre_0': m.density=1.21e-6*.8
        J+=m.moment_inertia_frame(np.eye(4))[0,0]*1e-6 if hasattr(m,'moment_inertia_frame') else m.moment_inertia[0,0]*1e-6; M+=m.mass
    return J,M
def lance(rpm=(7000,7000,7000),k=5e4,mu=.7,pan=0,tilt=0,T=4.,n_haut=6,e_r=.7,dt=4e-6,phase=-45,Km=6e-4,Tm=.2,Rr=.028,mur=.35,seul=None,every=250,ta=.2,alim=30,Tst=0.,kw=3e4,mub=.3,vb0=0.,REC=.3,PAU=1.05,de=0.):
    G=[x for g in grids() for x in (g[0]-de/2,g[1])]; J,_=inertie(); m=2.7e-3
    z=lambda e:-math.log(e)/math.sqrt(math.pi**2+math.log(e)**2)
    c=lambda k,e:2*z(e)*math.sqrt(k*m)
    X=[chemin(40.4*i) for i in range(n_haut)][::-1]+[(0,-4.5,45),(0,-42,63),(0,-81,105),(0,-81,145.5)][:3]+[(0,3000+500*i,-1500) for i in range(3)]
    if Tst<0:
        a=lambda q:(0,0,82+q) if q<100 else chemin(q-15)
        X=[a(40.3*i) for i in range(8)][::-1]
    if seul is not None: X=[(0,seul,232)]
    X=np.array(X,float)/1e3; R,p=tete(pan,tilt)
    if seul is not None: X=X@R.T+p
    par=(kw,k,mur,mu,mub,c(kw,.75),c(k,e_r),J,Km,Tm,alim*2*math.pi/60,.006,ta,Rr,Tst,REC,PAU)
    return sim(*G,X,T,dt,par,R,p,X,np.array(rpm,float)*2*math.pi/60,math.radians(phase),every,vb0)
