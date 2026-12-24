"""Independent check of Theorem 2C of the MAIS-O47 bundle (MAIS pull request #105).

Claim: m=2, n=1, some S* in I_S=(.29359630,.29359631): L has two distinct orbits
of global minimisers, and L + R/1000 has exactly one.

Written from the problem statement. It shares no code with verify_o47.py and
excludes most of the space differently: sqrt(row loss) is a distance in L^2,
|sqrt(rho(p))-sqrt(rho(q))| <= sigma(|da|+|dc|)+|db|, sigma=||x||_2=sqrt((1-S)/3).
All arithmetic that decides anything is outward-rounded interval arithmetic
(numpy binary64 + nextafter; mpmath.iv for the crossing).
"""
import sys, time
import numpy as np, sympy as sp
from mpmath import mp, iv, mpf
np.seterr(all='ignore')
INF=np.inf
dn=lambda x: np.nextafter(x,-INF)
up=lambda x: np.nextafter(x,INF)

class I:
    __slots__=('l','h')
    __array_priority__=1000
    def __init__(s,l,h=None):
        s.l=np.asarray(l,float); s.h=s.l if h is None else np.asarray(h,float)
    def __add__(s,o): o=mk(o); return I(dn(s.l+o.l),up(s.h+o.h))
    __radd__=__add__
    def __neg__(s): return I(-s.h,-s.l)
    def __sub__(s,o): o=mk(o); return I(dn(s.l-o.h),up(s.h-o.l))
    def __rsub__(s,o): return mk(o)-s
    def __mul__(s,o):
        o=mk(o); p=(s.l*o.l,s.l*o.h,s.h*o.l,s.h*o.h)
        return I(dn(np.minimum(np.minimum(p[0],p[1]),np.minimum(p[2],p[3]))),
                 up(np.maximum(np.maximum(p[0],p[1]),np.maximum(p[2],p[3]))))
    __rmul__=__mul__
    def inv(s):
        assert np.all((s.l>0)|(s.h<0)),'division by zero'
        return I(dn(1/s.h),up(1/s.l))
    def __truediv__(s,o): return s*mk(o).inv()
    def __rtruediv__(s,o): return mk(o)*s.inv()
    def __pow__(s,n):
        n=int(n)
        if n<0: return (s**(-n)).inv()
        if n==0: return I(np.ones_like(s.l))
        if n==1: return s
        if n%2==0:
            lo=np.where((s.l<=0)&(s.h>=0),0.,np.minimum(abs(s.l),abs(s.h))); hi=np.maximum(abs(s.l),abs(s.h))
            r=I(lo,hi); q=r
            for _ in range(n-1): q=q*r
            return I(np.maximum(q.l,0),q.h)
        return s*(s**(n-1))
    def pos(s): return I(np.maximum(s.l,0),np.maximum(s.h,0))
    def neg(s): return I(np.minimum(s.l,0),np.minimum(s.h,0))
    def mag(s): return np.maximum(abs(s.l),abs(s.h))
    def __getitem__(s,k): return I(s.l[k],s.h[k])
def mk(o): return o if isinstance(o,I) else I(float(o))   # callers pass ints or exact floats only
def rat(p,q): return I(float(p))/I(float(q))

SLO,SHI=rat(29359630,10**8),rat(29359631,10**8)
S=I(SLO.l,SHI.h); T=1-S
def sq_hi(x): return up(np.sqrt(x))
def sq_lo(x): return np.maximum(dn(np.sqrt(np.maximum(x,0))),0)
SIG=float(sq_hi((T/3).h))
V=T*(1+3*S)/12

# ---- row loss for any signs, a>0, c!=0 -------------------------------------
def F(v,k): return v.pos()**k
def rho(a,c,b):
    ab,cb,acb=a+b,c+b,a+c+b
    one=F(b,2)*(S*S)
    ox=rat(1,3)+(F(ab,3)-F(b,3))/(3*a)-2*(F(ab,2)/(2*a)-(F(ab,3)-F(b,3))/(6*a*a))
    oy=(F(cb,3)-F(b,3))/(3*c)
    P=(F(acb,4)-F(ab,4)-F(cb,4)+F(b,4))/(12*a*c)
    g=lambda z:F(a+z,3)/(3*a)-(F(a+z,4)-F(z,4))/(12*a*a)
    Q=(g(cb)-g(b))/c              # 2 E[x (ax+cy+b)_+]
    return one+S*T*(ox+oy)+T*T*(rat(1,3)+P-Q)

# ---- smooth region 0<a, c<0, b>0, a+b+c>0: value, gradient, Hessian ---------
_a,_c,_b,_m=sp.symbols('a c b m')
I1=(1-_a)**2/3-(1-_a)*_b+2*_b**2+_c**2/3+_c*_b-_m**3/(3*_c)
I2=(1-_a)**2/3+_c**2/3+_b**2-(1-_a)*_c/2-(1-_a)*_b+_c*_b+(_a+1)*_m**4/(12*_a**2*_c)
def D(f,v): return sp.diff(f,v)+(sp.diff(f,_m) if v in(_c,_b) else 0)
def comp(f):
    r={q:sp.Symbol(f'R{abs(q.p)}_{q.q}_{int(q.p<0)}') for q in f.atoms(sp.Rational) if q.q!=1}
    vals=[(-rat(abs(q.p),q.q) if q.p<0 else rat(q.p,q.q)) for q in r]
    fn=sp.lambdify([_a,_c,_b,_m]+list(r.values()),f.xreplace(r),modules=[{}],cse=False)
    return lambda a,c,b,m:fn(a,c,b,m,*vals)
VS=(_a,_c,_b)
PAIRS=[(i,j) for i in range(3) for j in range(i,3)]
JV=[comp(I1),comp(I2)]
JG=[[comp(D(f,v)) for v in VS] for f in(I1,I2)]
JH=[{(i,j):comp(D(D(f,VS[i]),VS[j])) for i,j in PAIRS} for f in(I1,I2)]
def rowjet(a,c,b,hess=True,val=True,ST=None):
    s,t=ST or (S,T)
    m=(b+c).neg() if isinstance(b,I) else min(b+c,0)
    w1,w2=s*t,t*t
    v=s*s*b*b+w1*JV[0](a,c,b,m)+w2*JV[1](a,c,b,m) if val else None
    g=[w1*JG[0][i](a,c,b,m)+w2*JG[1][i](a,c,b,m)+(2*s*s*b if i==2 else 0) for i in range(3)]
    H={}
    if hess:
        for p in PAIRS: H[p]=H[p[::-1]]=w1*JH[0][p](a,c,b,m)+w2*JH[1][p](a,c,b,m)+(2*s*s if p==(2,2) else 0)
    return v,g,H
def jet(z,lam,hess=True,ST=None):
    """J(u,w,b1,b2) with derivatives, by the chain rule through a=u^2 (or w^2), c=uw."""
    u,w,b1,b2=z; c=u*w
    v1,g1,H1=rowjet(u*u,c,b1,hess,ST=ST); v2,g2,H2=rowjet(w*w,c,b2,hess,ST=ST)
    v=v1+v2+2*lam*c*c
    pc=4*lam*c                                   # d/dc of 2 lam c^2
    G=[g1[0]*2*u+(g1[1]+g2[1]+pc)*w, g2[0]*2*w+(g1[1]+g2[1]+pc)*u, g1[2], g2[2]]
    if not hess: return v,G,None
    cc=H1[1,1]+H2[1,1]+4*lam; c1=g1[1]+g2[1]+pc
    H={}
    H[0,0]=4*u*u*H1[0,0]+4*u*w*H1[0,1]+w*w*cc+2*g1[0]
    H[1,1]=4*w*w*H2[0,0]+4*u*w*H2[0,1]+u*u*cc+2*g2[0]
    H[0,1]=2*u*u*H1[0,1]+2*w*w*H2[0,1]+u*w*cc+c1
    H[0,2]=2*u*H1[0,2]+w*H1[1,2]; H[1,2]=u*H1[1,2]
    H[0,3]=w*H2[1,2]; H[1,3]=2*w*H2[0,2]+u*H2[1,2]
    H[2,2]=H1[2,2]; H[3,3]=H2[2,2]; H[2,3]=0*u
    for i in range(4):
        for j in range(i): H[i,j]=H[j,i]
    return v,G,H

# ---- high precision stationary points --------------------------------------
mp.dps=40
def newton(z,lam,s):
    from mpmath import matrix, lu_solve
    s=mpf(s); lam=mpf(lam)
    z=[mpf(x) for x in z]
    for _ in range(60):
        v,G,H=jet_mp(z,lam,(s,1-s))
        d=lu_solve(matrix(4,4)+matrix([[H[i,j] for j in range(4)] for i in range(4)]),matrix(G))
        z=[z[i]-d[i] for i in range(4)]
        if max(abs(x) for x in d)<mpf(10)**-35: break
    return z,v
_raw=None
def jet_mp(z,lam,ST,num=None):
    """same jet with mpmath numbers (mpf or iv.mpf)"""
    global JV,JG,JH
    sv=(JV,JG,JH); num=num or mpf
    def cm(f):
        r={q:sp.Symbol(f'R{abs(q.p)}_{q.q}_{int(q.p<0)}') for q in f.atoms(sp.Rational) if q.q!=1}
        vals=[num(q.p)/num(q.q) for q in r]
        fn=sp.lambdify([_a,_c,_b,_m]+list(r.values()),f.xreplace(r),modules=[{}])
        return lambda a,c,b,m:fn(a,c,b,m,*vals)
    if num not in _cache:
        _cache[num]=([cm(I1),cm(I2)],[[cm(D(f,v)) for v in VS] for f in(I1,I2)],
                     [{p:cm(D(D(f,VS[p[0]]),VS[p[1]])) for p in PAIRS} for f in(I1,I2)])
    JV,JG,JH=_cache[num]
    try: return jet(z,lam,True,ST)
    finally: JV,JG,JH=sv
_cache={}

def pd_lower(H):
    """vectorised lower bound of the least eigenvalue of an interval 4x4 matrix"""
    n=H[0,0].l.shape
    M=np.zeros(n+(4,4)); R=np.zeros(n+(4,4))
    for i in range(4):
        for j in range(4):
            h=H[i,j]; mid=.5*(h.l+h.h); M[...,i,j]=mid; R[...,i,j]=up(np.maximum(h.h-mid,mid-h.l))
    M=.5*(M+np.swapaxes(M,-1,-2))
    return np.linalg.eigvalsh(M)[...,0]-R.sum(-1).max(-1)*(1+1e-12)-1e-11*(1+abs(M).sum(-1).max(-1))

def chamber(z):
    u,w,b1,b2=z; c=u*w
    return (u.l>0)&(w.h<0)&(b1.l>0)&(b2.l>0)&((u*u+c+b1).l>0)&((w*w+c+b2).l>0)

LAMS=[I(0.),rat(1,1000)]
starts={'B1':((.516108,-.915777,.425230,.197805),0),'B2':((.755038,-.755038,.333736,.333736),0),
        'B3':((.476238,-.932831,.429944,.177344),1)}
def setup():
    boxes={}; tgt=[INF,INF]
    for name,(z0,li) in starts.items():
        z,_=newton(z0,'0' if li==0 else '0.001','0.293596305')
        cen=np.array([float(x) for x in z])
        for r in (8e-3,4e-3,2e-3,1e-3,5e-4,2e-4,1e-4,4e-5):
            B=[I(dn(x-r),up(x+r)) for x in cen]
            if not chamber(B): continue
            k=9; o=(2*np.arange(k)+1-k)/k*r       # Hessian enclosed on k^4 subcells covering the box
            pts=np.stack(np.meshgrid(o,o,o,o,indexing='ij'),-1).reshape(-1,4)+cen; hh=r/k*(1+1e-6)
            mu=float(pd_lower(jet([I(pts[:,i]-hh,pts[:,i]+hh) for i in range(4)],LAMS[li])[2]).min())
            m0=float(pd_lower(jet([I(x) for x in cen],LAMS[li])[2]))
            if mu>m0/3>0: break
        else: raise SystemExit(name+f': no convex box, centre eig {m0}, last {mu}')
        v,G,_=jet([I(x) for x in cen],LAMS[li],False)
        g=float(up(np.sqrt(sum(float(x.mag())**2 for x in G)))*(1+1e-12))
        assert 2*g/mu<r, 'no interior stationary point'
        c2=2*B[0]*B[0]*B[1]*B[1]
        print(f'{name}: centre {cen} radius {r} min eig>{mu:.4g} dist<= {2*g/mu:.2e} value [{float(v.l):.10f},{float(v.h):.10f}] R in [{float(c2.l):.4f},{float(c2.h):.4f}]')
        boxes[name]=(cen,r,mu,li); tgt[li]=min(tgt[li],float(v.h))
    print('v(S) >',float(V.l),' targets',tgt)

    return boxes,tgt

def crossing(boxes):
    # crossing
    iv.dps=40
    ends=[]
    for s in ('0.29359630','0.29359631'):
        enc=[]
        for name in('B1','B2'):
            z,_=newton(boxes[name][0],'0',s)
            assert all(abs(float(z[i])-boxes[name][0][i])<boxes[name][1]/2 for i in range(4))
            num,den=s.replace('0.',''),10**8
            sv=iv.mpf(int(num))/iv.mpf(den)
            v,G,_=jet_mp([iv.mpf(x) for x in z],iv.mpf(0),(sv,1-sv),iv.mpf)
            g2=sum(x*x for x in G)
            enc.append((v-g2/(2*iv.mpf(boxes[name][2]))).a); enc.append(v.b)
        d=(iv.mpf(enc[2])-iv.mpf(enc[1]), iv.mpf(enc[3])-iv.mpf(enc[0]))
        lo,hi=d[0].a,d[1].b; ends.append((lo,hi))
        print('S =',s,' J(B2)-J(B1) in [',mp.nstr(mpf(lo.a if hasattr(lo,"a") else lo),8),',',mp.nstr(mpf(hi.b if hasattr(hi,"b") else hi),8),']')
    assert ends[0][0]>0 and ends[1][1]<0
    print('sign change certified, so a tie S* exists in I_S')


def search(boxes,tgt,part,parts):
    """exclude every weight cell of this part outside the certified boxes, for both penalties"""
    t0=time.time()
    # ---- stage 0: hand bounds ----
    tmax=max(tgt)
    sV=float(sq_lo(V.l))
    A=I(37/16)**2
    assert (T*(A-1)**2/(3*(A+1)**2)).l>tmax            # |weight| >= 37/16
    assert (S*S*rat(25,16)).l>tmax and (T/3).l>tmax    # b>=5/4 ; dead row
    def lowrow(dist): return max(0.,sV-SIG*dist*(1+1e-12))**2*(1-1e-12)
    W0=.3
    assert 2*lowrow(2*W0*W0)>tmax                      # both |weights| <= .3
    # Row bound: g(x)=x-relu(ax+z) has slope 1 or 1-a, so for a<=1, whatever z is,
    # E g(X)^2 >= Var g(X) >= (1-a)^2 v(S). Conditioning on the other input: rho >= (1-a)^2 v(S).
    UMIN=1/16
    assert (V*(1-I(UMIN)**2)**2).l>tmax                # u <= 1/16, any w
    def psi(ahi): return np.where(ahi<1,dn(dn(V.l*dn(np.maximum(1-ahi,0)**2))*(1-1e-15)),0)

    # ---- stage 1: weight cells, each row minimised over all biases ----
    def row_min(a,c,da,dc,cut):
        """lower bound of sqrt-row over |a'-a|<=da,|c'-c|<=dc and all b; stops refining above cut or at fine b"""
        n=len(a); slack=SIG*(da+dc)*(1+1e-12)
        blo=-(a+np.maximum(c,0))-(da+dc)-1e-9; nb=64
        idx=np.repeat(np.arange(n),nb); h=(1.25-blo)/nb/2
        b=(blo[:,None]+h[:,None]*(2*np.arange(nb)+1)).ravel(); h=np.repeat(h,nb)*(1+1e-9)
        best=np.full(n,INF)
        for it in range(6):
            r=rho(I(a[idx]),I(c[idx]),I(b)); f=sq_lo(r.l)
            ub=np.full(n,INF); np.minimum.at(ub,idx,sq_hi(np.maximum(r.h,0)))
            lb=f-h
            keep=lb<ub[idx]-tol[it]
            np.minimum.at(best,idx[~keep],lb[~keep])
            if not keep.any(): break
            if it==5: np.minimum.at(best,idx,lb); break
            idx,b,h=idx[keep],b[keep],h[keep]/4*(1+1e-12)
            idx=np.repeat(idx,4); b=(b[:,None]+h[:,None]*np.array([-3,-1,1,3])).ravel(); h=np.repeat(h,4)
        return np.maximum(best-slack,0)
    tol=[2e-4]*6
    nu,nw=74,148
    ue=np.linspace(UMIN,37/16,nu+1); we=np.linspace(-37/16,37/16,nw+1)
    uc,wc=np.meshgrid(.5*(ue[:-1]+ue[1:]),.5*(we[:-1]+we[1:]),indexing='ij')
    cu=uc.ravel(); cw=wc.ravel(); hu=np.full(cu.shape,(ue[1]-ue[0])/2*(1+1e-9)); hw=np.full(cu.shape,(we[1]-we[0])/2*(1+1e-9))
    total=0
    cu,cw,hu,hw=[q[part::parts] for q in (cu,cw,hu,hw)]
    done=[]
    for lev in range(12):
        ok=(abs(cw)+hw>=cu-hu)&~((cu+hu<=W0)&(abs(cw)+hw<=W0))   # |w|>=u; both small done above
        cu,cw,hu,hw=cu[ok],cw[ok],hu[ok],hw[ok]
        out=np.zeros(len(cu),bool)
        for s0 in range(0,len(cu),2000):
            sl=slice(s0,s0+2000); u,w,du,dw=cu[sl],cw[sl],hu[sl],hw[sl]
            c=u*w; c=np.where(abs(c)<1e-7,1e-7,c)
            dc=abs(u)*dw+(abs(w)+dw)*du+2e-7
            a1=u*u; a2=np.maximum(w*w,1e-4)
            r1=row_min(a1,c,2*u*du+du*du+1e-12,dc,None); r2=row_min(a2,c,2*abs(w)*dw+dw*dw+1e-4*(w*w<1e-4)+1e-12,dc,None)
            q1=np.maximum(dn(r1*r1),psi(up((u+du)**2)*(1+1e-15))); q2=np.maximum(dn(r2*r2),psi(up((abs(w)+dw)**2)*(1+1e-15)))
            out[sl]=dn(q1+q2)>tmax         # penalty dropped: valid for both lambdas
        total+=int(out.sum())
        cu,cw,hu,hw=cu[~out],cw[~out],hu[~out],hw[~out]
        print(f'stage 1 level {lev}: left {len(cu)}, e.g. {[(round(float(q),4),round(float(r),4)) for q,r in zip(cu[:3],cw[:3])]}, {time.time()-t0:.0f}s',flush=True)
        # cells with w<0 and both |weights|<1.1 go to stage 2 after level 4; the rest is refined until excluded
        if lev>=4:
            go=(cw+hw<0)&(cu+hu<1.1)&(abs(cw)+hw<1.1)
            done.append([q[go] for q in (cu,cw,hu,hw)]); cu,cw,hu,hw=[q[~go] for q in (cu,cw,hu,hw)]
        if not len(cu): break
        cu=np.concatenate([cu-hu/2,cu-hu/2,cu+hu/2,cu+hu/2]); cw=np.concatenate([cw-hw/2,cw+hw/2]*2)
        hu=np.tile(hu/2*(1+1e-9),4); hw=np.tile(hw/2*(1+1e-9),4)
    assert not len(cu),('stage 1 did not finish',len(cu),cu[:3],cw[:3])
    if done: cu,cw,hu,hw=[np.concatenate(q) for q in zip(*done)]
    print('stage 1 excluded',total,'cells; to stage 2:',len(cu))
    base=np.stack([cu,cw],1),np.stack([hu,hw],1)

    # ---- stage 2: four coordinates ----
    for li in(0,1):
        if not len(cu): break
        lam=LAMS[li]; tg=tgt[li]
        bl=np.linspace(-1.25,1.25,21)    # a<1.21 and c<0 here, so b in [-5/4,5/4]
        assert (base[0][:,1]+base[1][:,1]).max()<0 and (abs(base[0])+base[1]).max()<1.1
        g1,g2=np.meshgrid(.5*(bl[1:]+bl[:-1]),.5*(bl[1:]+bl[:-1]),indexing='ij'); g=np.stack([g1.ravel(),g2.ravel()],1)
        stack=[]
        n=len(base[0])
        for s0 in range(0,n,200):
            C=base[0][s0:s0+200];H_=base[1][s0:s0+200]
            stack.append((np.concatenate([np.repeat(C,len(g),0),np.tile(g,(len(C),1))],1),
                          np.concatenate([np.repeat(H_,len(g),0),np.full((len(C)*len(g),2),(bl[1]-bl[0])/2*(1+1e-9))],1)))
        cnt=dict(sym=0,row=0,grad=0,value=0,inside=0); proc=0; inb={k:0 for k in boxes}; small=INF
        while stack:
            C,Hh=stack.pop()
            if len(C)>20000: stack.append((C[20000:],Hh[20000:])); C,Hh=C[:20000],Hh[:20000]
            proc+=len(C)
            if proc>3e8: raise SystemExit('budget exceeded')
            alive=np.ones(len(C),bool)
            sy=(abs(C[:,1])+Hh[:,1]<C[:,0]-Hh[:,0]); alive&=~sy; cnt['sym']+=int(sy.sum())
            for k,(cen,r,mu,l2) in boxes.items():
                if l2!=li: continue
                ins=alive&np.all(abs(C-cen)+Hh<r*(1-1e-9),1); alive&=~ins; cnt['inside']+=int(ins.sum()); inb[k]+=int(ins.sum())
            C,Hh=C[alive],Hh[alive]
            if not len(C): continue
            u,w=C[:,0],C[:,1]; c=u*w; dc=(abs(u)*Hh[:,1]+(abs(w)+Hh[:,1])*Hh[:,0])*(1+1e-12)+1e-15
            tot=0
            for a,da,b,db in((u*u,2*u*Hh[:,0]+Hh[:,0]**2,C[:,2],Hh[:,2]),(w*w,2*abs(w)*Hh[:,1]+Hh[:,1]**2,C[:,3],Hh[:,3])):
                f=np.maximum(sq_lo(rho(I(a),I(c),I(b)).l)-(SIG*(da+dc)+db)*(1+1e-12)-1e-15,0); tot=dn(tot+dn(f*f))
            cmin=np.maximum(abs(c)-dc,0)
            tot=dn(tot+dn(dn(2*lam.l*cmin)*cmin))
            ex=tot>tg; cnt['row']+=int(ex.sum()); C,Hh=C[~ex],Hh[~ex]
            if not len(C): continue
            Z=[I(dn(C[:,i]-Hh[:,i]),up(C[:,i]+Hh[:,i])) for i in range(4)]
            ch=chamber(Z); ex=np.zeros(len(C),bool)
            if ch.any():
                k=np.where(ch)[0]
                _,_,H=jet([z[k] for z in Z],lam)
                v,G,_=jet([I(C[k,i]) for i in range(4)],lam,False)
                d=[I(-Hh[k,i],Hh[k,i])*I(1-1e-12,1+1e-12) for i in range(4)]
                bad=np.zeros(len(k),bool)
                lin=v
                for i in range(4):
                    gi=G[i]
                    for j in range(4): gi=gi+H[i,j]*d[j]
                    bad|=(gi.l>0)|(gi.h<0)
                    lin=lin+G[i]*d[i]
                    lin=lin+H[i,i]*(d[i]**2)*.5
                    for j in range(i): lin=lin+H[i,j]*d[i]*d[j]
                vb=(~bad)&(lin.l>tg)
                cnt['grad']+=int(bad.sum()); cnt['value']+=int(vb.sum()); ex[k]=bad|vb
            C,Hh=C[~ex],Hh[~ex]
            if not len(C): continue
            j=Hh.argmax(1); q=np.arange(len(C)); small=min(small,Hh.min())
            assert Hh.max(1).min()>1e-8,'cell too small'
            H2=Hh.copy(); H2[q,j]*=.5*(1+1e-9); A1=C.copy(); A1[q,j]-=Hh[q,j]/2; A2=C.copy(); A2[q,j]+=Hh[q,j]/2
            stack.append((np.concatenate([A1,A2]),np.concatenate([H2,H2])))
        print(f'stage 2 lambda={"0" if li==0 else "1/1000"}: queue empty, processed {proc}, {cnt}, ended in {inb}, {time.time()-t0:.0f}s',flush=True)
    print(f'PART {part}/{parts} PASS')

if __name__=='__main__':
    # python check_2c.py cross | python check_2c.py PART PARTS   (PART=0..PARTS-1, independent)
    boxes,tgt=setup()
    if sys.argv[1]=='cross': crossing(boxes)
    else: search(boxes,tgt,int(sys.argv[1]),int(sys.argv[2]))
