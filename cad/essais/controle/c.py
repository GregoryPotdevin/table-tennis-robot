"""Alimentation compacte : rotor horizontal à bras courbés -> tube tangent -> coude -> colonne -> coude de tête. SI en interne, mm en entrée."""
import numpy as np, math, trimesh, igl, manifold3d as mf, os, hashlib, sys, json
from numba import njit
def tube_mesh(P,r,n=48):
    P=np.array(P,float); parts=[]; an=np.linspace(0,2*np.pi,n,endpoint=False); u=np.array([0,1.,0])
    T=[(P[min(i+1,len(P)-1)]-P[max(i-1,0)]) for i in range(len(P))]; T=[t/np.linalg.norm(t) for t in T]
    d=lambda i,e: P[i]+e*T[i]+r*(np.outer(np.cos(an),u)+np.outer(np.sin(an),np.cross(T[i],u)))
    for i in range(len(P)-1): parts.append(mf.Manifold.hull_points(np.vstack([d(i,-.4),d(i+1,.4)])))   # recouvrement : pas de cloison interne
    return mf.Manifold.batch_boolean(parts,mf.OpType.Add)
MD=np.array([-.427,.904])   # bouche +X (repère local : tube vers +x, tangence en +y)
ESS=os.path.join(os.path.dirname(os.path.abspath(__file__)),'ess','')
def pieces(g): return ['corps','toit','tube','couvercle','puits',{'b':'paroi_fermee','g':'paroi_gouttiere'}[g['mode']]]
def static(g):
    f='grille_'+g['mode']+'.npz'
    if os.path.exists(f): z=np.load(f); return z['S'],z['o']
    M=trimesh.util.concatenate([trimesh.load(ESS+n+'.stl') for n in pieces(g)]); V=M.vertices.astype(float); F=M.faces.astype(np.int64)
    ax=[np.arange(-72,115,1.),np.arange(-150,75,1.),np.arange(-2,144,1.)]
    Q=np.stack(np.meshgrid(*ax,indexing='ij'),-1).reshape(-1,3); S=igl.signed_distance(Q,V,F,sign_type=igl.SIGNED_DISTANCE_TYPE_FAST_WINDING_NUMBER)[0]
    S=S.reshape([len(a) for a in ax]); o=np.array([a[0] for a in ax]); np.savez(f,S=S,o=o); return S,o
@njit(cache=True)
def sd(S,o,p):
    q=np.empty(3); i=np.empty(3,np.int64)
    for k in range(3):
        u=p[k]*1e3-o[k]; j=int(math.floor(u))
        if j<0 or j>=S.shape[k]-1: return 1.,0.,0.,1.
        i[k]=j; q[k]=u-j
    a,b,c=i; x,y,z=q
    c00=S[a,b,c]*(1-x)+S[a+1,b,c]*x;c10=S[a,b+1,c]*(1-x)+S[a+1,b+1,c]*x;c01=S[a,b,c+1]*(1-x)+S[a+1,b,c+1]*x;c11=S[a,b+1,c+1]*(1-x)+S[a+1,b+1,c+1]*x
    c0=c00*(1-y)+c10*y;c1=c01*(1-y)+c11*y; gz=c1-c0; gy=(c10-c00)*(1-z)+(c11-c01)*z
    gx=((S[a+1,b,c]-S[a,b,c])*(1-y)+(S[a+1,b+1,c]-S[a,b+1,c])*y)*(1-z)+((S[a+1,b,c+1]-S[a,b,c+1])*(1-y)+(S[a+1,b+1,c+1]-S[a,b+1,c+1])*y)*z
    n=math.sqrt(gx*gx+gy*gy+gz*gz)+1e-12
    return (c0*(1-z)+c1*z)*1e-3,gx/n,gy/n,gz/n
@njit(cache=True)
def force(n,pen,v,xi,k,c,mu,dt):
    vn=v@n; N=k*pen-c*vn
    if N<=0: xi[:]=0; return np.zeros(3),0.
    vt=v-vn*n; xi-=(xi@n)*n; xi+=vt*dt; kt=.8*k; F=-kt*xi-.8*c*vt; f=math.sqrt(F@F); m=mu*N
    if f>m: F*=m/f; xi[:]=-F/kt
    return F+N*n,N
@njit(cache=True)
def rotor(p,th,A,N,rh,zr,hr,zh):
    """distance au rotor. A : polyligne d'un bras (r, angle, rayon) dans son repère ; bras tournant de +y vers +x (th croissant)."""
    x=p[0]*1e3;y=p[1]*1e3;z=p[2]*1e3; best=1e9; nx=ny=nz=0.
    dz=max(abs(z-zr)-hr,0.); sg=1. if z>zr else -1.
    for k in range(N):
        a=th+2*math.pi*k/N; s=math.sin(a);c=math.cos(a)
        for j in range(len(A)-1):   # points (u : radial, w : tangentiel vers l'avant)
            ax=A[j,0]*s+A[j,1]*c; ay=A[j,0]*c-A[j,1]*s; bx=A[j+1,0]*s+A[j+1,1]*c; by=A[j+1,0]*c-A[j+1,1]*s
            ex=bx-ax;ey=by-ay; t=min(max(((x-ax)*ex+(y-ay)*ey)/(ex*ex+ey*ey),0.),1.); qx=x-ax-t*ex; qy=y-ay-t*ey; d=math.sqrt(qx*qx+qy*qy)+1e-9; rr=A[j,2]*(1-t)+A[j+1,2]*t
            e=max(d-rr,0.); D=math.sqrt(e*e+dz*dz)
            if D<best: best=D; 
            if D==best: 
                if D>1e-9: nx=qx/d*e/D; ny=qy/d*e/D; nz=sg*dz/D
                else: nx=qx/d;ny=qy/d;nz=0.
    d=math.sqrt(x*x+y*y)+1e-9; e=max(d-rh,0.); w=max(z-zh,0.); D=math.sqrt(e*e+w*w)   # moyeu
    if D<best: best=D; nx=x/d*e/(D+1e-9);ny=y/d*e/(D+1e-9);nz=w/(D+1e-9)
    return best*1e-3,nx,ny,nz
@njit(cache=True)
def sim(S,o,X,T,dt,par,A,N,seed,mode,every):
    kw,kr,mu,mur,mub,cw,cr,r,xc,yc,zc,ze,Rt,Lt,om,Tmax,Fh,rh,zr,hr,zh,th0,rev,lth,klip,xl,tstart,pe,une=par
    np.random.seed(int(seed)); n=len(X); m=2.7e-3*(r/.02)**2; I=2/3*m*r*r*.96; V=np.zeros((n,3)); W=np.zeros((n,3)); ns=int(T/dt)
    xs=np.zeros((n,3)); xr=np.zeros((n,3)); xh=np.zeros((n,3)); xb=np.zeros((n,n,3)); w=0.; th=th0; J=1e-3
    rec=np.zeros((ns//every+1,n,3)); tr=np.zeros((ns//every+1,4)); out=np.zeros(200); no=0; Qf=0.; stall=0.; nst=0; back=0.; Qmax=0.; tp=0.; stlog=np.zeros((60,3)); fb=0.; perdu=0; lL=math.hypot(.023-lth*.55,.015); ph0=math.atan2(-.015,.023-lth*.55); phi=ph0; wl=0.; xl_=np.zeros((n,3)); Il=4e-7; phm=0.
    for s in range(ns):
        t=s*dt; Ml=0.; F=np.zeros((n,3)); M=np.zeros((n,3)); F[:,2]-=m*9.81; Q=0.
        for b in range(n):
            p=X[b]
            if p[2]<-.5: continue
            if p[2]>.11 and p[0]>xc-.027:   # colonne et coude du haut (analytique), départ de tête vers +x
                if p[2]<ze: qx=xc;qz=p[2]
                else:
                    ex=p[0]-xc-Rt; ez=p[2]-ze
                    if ex<0: e=math.sqrt(ex*ex+ez*ez)+1e-12; qx=xc+Rt+ex/e*Rt; qz=ze+ez/e*Rt
                    else: qx=p[0]; qz=ze+Rt
                e1=qx-p[0]; e2=yc-p[1]; e3=qz-p[2]; dd=math.sqrt(e1*e1+e2*e2+e3*e3)+1e-12; d=.022-dd; nn=np.array([e1/dd,e2/dd,e3/dd])
                if p[0]>xc+Rt+Lt-.04 and p[2]>ze and Fh>0: F[b,0]-=Fh*math.tanh(V[b,0]/.005)
            else: d,a1,a2,a3=sd(S,o,p); nn=np.array([a1,a2,a3])
            pen=r-d
            if pen>0:
                f,_=force(nn,pen,V[b]+np.cross(W[b],-r*nn),xs[b],kw,cw,mu,dt); F[b]+=f; M[b]+=np.cross(-r*nn,f)
            else: xs[b]=0
            if p[2]<.075 and p[0]*p[0]+p[1]*p[1]<.0064:
                d,a1,a2,a3=rotor(p,th,A,N,rh,zr,hr,zh); pen=r-d
                if pen>0:
                    nn=np.array([a1,a2,a3]); pc=p-r*nn; vs=np.array([w*pc[1],-w*pc[0],0.])   # th croissant : +y vers +x
                    f,_=force(nn,pen,V[b]+np.cross(W[b],-r*nn)-vs,xr[b],kr,cr,mur,dt); F[b]+=f; M[b]+=np.cross(-r*nn,f); Q+=(pc[1]*f[0]-pc[0]*f[1])
                else: xr[b]=0
            qh=math.hypot(p[0],p[1])   # moyeu rigide, pleine hauteur
            if qh<rh*1e-3+r and p[2]<.075:
                nn=np.array([p[0]/(qh+1e-9),p[1]/(qh+1e-9),0.]); f,_=force(nn,rh*1e-3+r-qh,V[b],xh[b],2e4,1.5*cr,mur,dt); F[b]+=f
            else: xh[b]=0
            if klip>0 and abs(p[1]-yc)<.015 and abs(p[0]-.06)<.05 and p[2]<.09:
                ca=math.cos(phi);sa=math.sin(phi); ex=p[0]-.039; ez=p[2]-(.051+lth); t_=min(max((ex*ca+ez*sa)/lL,0.),1.); qx=ex-t_*lL*ca; qz=ez-t_*lL*sa; dd=math.sqrt(qx*qx+qz*qz)+1e-12; pen=r+lth-dd
                if pen>0:
                    nn=np.array([qx/dd,0.,qz/dd]); ax_=t_*lL*ca+lth*nn[0]; az_=t_*lL*sa+lth*nn[2]
                    vs=np.array([-wl*az_,0.,wl*ax_]); f,_=force(nn,pen,V[b]+np.cross(W[b],-r*nn)-vs,xl_[b],1e4,2.,mu,dt); F[b]+=f; M[b]+=np.cross(-r*nn,f); Ml-=ax_*f[2]-az_*f[0]
                else: xl_[b]=0
        for a in range(n):
            if X[a,2]<-.5: continue
            for b in range(a+1,n):
                e=X[a]-X[b]; q2=e@e
                if q2<4*r*r:
                    dist=math.sqrt(q2); nn=e/dist; f,_=force(nn,2*r-dist,V[a]-V[b]-np.cross(W[a]+W[b],r*nn),xb[a,b],kw/2,cw/2,mub,dt); F[a]+=f;F[b]-=f; cc=np.cross(-r*nn,f); M[a]+=cc;M[b]+=cc
                else: xb[a,b]=0
        for b in range(n):
            if X[b,2]<-.5: V[b]=0;W[b]=0; continue
            V[b]+=F[b]/m*dt; W[b]+=M[b]/I*dt; X[b]+=V[b]*dt; W[b]*=1-.5*dt
        Mk=-klip*lL*lL*(phi-ph0)-2*.3*math.sqrt(klip*lL*lL*Il)*wl; wl+=(Ml+Mk)/Il*dt; phi+=wl*dt; phm=max(phm,phi-ph0)
        if phi<ph0-.6: phi=ph0-.6; wl=0.
        cmd=0. if t<tstart else (-om if back>0 else om)
        tm=min(max(8.*(cmd-w)/abs(om)*2.94,-Tmax),Tmax); tm=min(tm,2.94*(1-w/4.71)); tm=max(tm,-2.94*(1+w/4.71))   # couple-vitesse 45 tr/min à vide, 2,94 N·m à l'arrêt
        w+=(tm-Q)/J*dt; th+=w*dt; back=max(back-abs(w)*dt,0.) if back>0 else 0.
        if back>0: tp+=dt
        if back>0 and tp>1.5: back=0.
        Qf+=(Q-Qf)*dt/.004
        if t>tstart+.1 and abs(Qf)>Qmax: Qmax=abs(Qf)
        if cmd!=0 and abs(w)<.15*abs(om): stall+=dt
        else: stall=0.
        if stall>.25 and rev>0:   # le firmware recule puis repart
            if nst<60: stlog[nst,0]=t; stlog[nst,1]=th; stlog[nst,2]=1. if back>0 else 0.
            nst+=1; stall=0.; tp=0.; back=rev if back<=0 else 0.
        if s%200==0:
            for b in range(n):
                if X[b,2]>ze and X[b,0]>xc+Rt+Lt and abs(X[b,1]-yc)<.02 and no<200: out[no]=t; no+=1; X[b]=np.array([0.,0.,-1.]); V[b]=0
                elif X[b,2]>-.5 and (X[b,2]<.0 or abs(X[b,1])>.16 or abs(X[b,0])>.4): X[b]=np.array([0.,0.,-1.]); V[b]=0; perdu+=1
            for b in range(n):
                if X[b,2]<-.5 and np.random.random()<.12:
                    if mode==0:
                        sg=1. if (np.random.random()<.5 if une==0 else une==1) else -1.; q=.105; p=np.array([.427*q,-.904*q,.0355]); v0=np.array([-.427*.1,.904*.1,0.])
                    elif mode==2: a=-math.pi*(.25+.55*np.random.random()); q=.038; p=np.array([q*math.sin(a),q*math.cos(a),.0215]); v0=np.zeros(3)
                    else: p=np.array([-.0087+.002*(np.random.random()-.5),-.0326+.002*(np.random.random()-.5),.094]); v0=np.array([0.,0.,-.2])
                    ok=True
                    if mode==2 and rotor(p,th,A,N,rh,zr,hr,zh)[0]<r: ok=False
                    for a in range(n):
                        if a!=b and ((X[a]-p)@(X[a]-p))<(.054 if mode==2 and X[a,0]<.045 else 2*r+.002)**2: ok=False
                    if ok: X[b]=p; V[b]=v0; W[b]=0; xs[b]=0; xr[b]=0; xb[b]=0; xb[:,b]=0
                    break
        if s%every==0: rec[s//every]=X; tr[s//every,0]=t;tr[s//every,1]=th;tr[s//every,2]=Qf;tr[s//every,3]=w
    return out[:no],rec,tr,nst,Qmax,stlog,perdu,phm
G0=dict(Rp=59.,Rb=38.,Ls=42.,R=45.,rt=21.5,mode='g')
def run(g={},N=5,arm=((12,0,6),(30,0,5),(46,0,4)),mu=.25,mub=.25,mur=None,D=40.,seed=0,cps=2.,Tmax=.9,Fh=0.,T=8.,kr=8e3,H=274.,phase=0.,rev=math.radians(50),lip=0.,klip=300.,xl=66.,nb=None,fill=True,dt=4e-5,rh=14.,zh=None,hr=11.,zr=21.,Lt=60.,pe=.04,tstart=.4,every=500):
    g={**G0,**g}; S,o=static(g); xc=(g['Ls']+g['R'])/1e3; r=D/2e3; m=2.7e-3
    zc=g['rt']/1e3; ze=(zc*1e3+H-50)/1e3
    z=lambda e:-math.log(e)/math.sqrt(math.pi**2+math.log(e)**2); c=lambda k,e:2*z(e)*math.sqrt(k*m)
    # pile initiale le long de la ligne moyenne
    R=g['R']; Ls=g['Ls']; Hh=H-50-R; L=[Ls,Ls+R*math.pi/2,Ls+R*math.pi/2+Hh,Ls+R*math.pi/2+Hh+50*math.pi/2]
    def pt(s):
        if s<L[0]: return (s,g['Rb'],20.2)
        if s<L[1]: a=(s-L[0])/R; return (Ls+R*math.sin(a),g['Rb'],g['rt']+R*(1-math.cos(a)))
        if s<L[2]: return (xc*1e3,g['Rb'],g['rt']+R+s-L[1])
        if s<L[3]: a=(s-L[2])/50; return (xc*1e3+50*(1-math.cos(a)),g['Rb'],ze*1e3+50*math.sin(a))
        return (xc*1e3+50+s-L[3],g['Rb'],ze*1e3+50)
    end=L[3]+Lt; X=[]; s=60.
    while fill and s<end-30: X.append(pt(s)); s+=D*1.006
    ns=len(X); extra=nb if nb else 10; X+= [(0,0,-1000)]*extra; X=np.array(X,float)/1e3
    par=(3e4,kr,mu,mu if mur is None else mur,mub,c(3e4,.7),c(kr,.4),r,xc,g['Rb']/1e3,zc,ze,.05,Lt/1e3,cps*2*math.pi/N,Tmax,Fh,rh,zr,hr,zh if zh else 42.,math.radians(phase),rev,lip/2e3,klip,xl/1e3,tstart,pe,g.get('une',0))
    out,rec,tr,nst,Qm,sl,per,phm=sim(S,o,X,T,dt,par,np.array(arm,float),N,seed,0 if g['mode'][0]=='g' else 1,every)
    return dict(out=out,rec=rec,tr=tr,nst=nst,Q=Qm,nstack=ns,sl=sl,perdu=per,phm=phm)
def res(r,T=8.,cps=2.): return f"sorties {len(r['out'])}/{int((T-.4)*cps)} blocages {r['nst']} couple max {r['Q']:.2f} N·m"
