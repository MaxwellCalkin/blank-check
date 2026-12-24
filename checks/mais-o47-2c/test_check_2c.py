"""Sanity tests of the formulas in check_2c.py against quadrature and finite differences."""
from check_2c import *
rng=np.random.default_rng(0); n=1500; g=(np.arange(n)+.5)/n; X,Y=np.meshgrid(g,g,indexing='ij'); s=.293596305;t=1-s; e=0
f=lambda z:np.maximum(z,0); mid=lambda q:float(q.l+q.h)/2
for _ in range(40):
    a=rng.uniform(.01,4);c=rng.uniform(-3,3);b=rng.uniform(-3,1.3)
    q=s*s*f(b)**2+s*t*(np.mean((g-f(a*g+b))**2)+np.mean(f(c*g+b)**2))+t*t*np.mean((X-f(a*X+c*Y+b))**2)
    e=max(e,abs(q-mid(rho(I(a),I(c),I(b)))))
print('rho vs quadrature, max difference',e); assert e<1e-5
e1=e2=0; k=0
for _ in range(300):
    z=np.array([rng.uniform(.4,.9),-rng.uniform(.5,.98),rng.uniform(.1,.6),rng.uniform(.1,.6)])
    if not chamber([I(x) for x in z]): continue
    k+=1; lam=LAMS[1]; v,G,H=jet([I(x) for x in z],lam); c=z[0]*z[1]
    e1=max(e1,abs(mid(v)-mid(rho(I(z[0]**2),I(c),I(z[2])))-mid(rho(I(z[1]**2),I(c),I(z[3])))-.002*c*c))
    for i in range(4):
        h=1e-5; d=np.eye(4)[i]*h; vp,Gp,_=jet([I(x) for x in z+d],lam,False); vm,Gm,_=jet([I(x) for x in z-d],lam,False)
        e2=max(e2,abs((mid(vp)-mid(vm))/2/h-mid(G[i])),*[abs((mid(Gp[j])-mid(Gm[j]))/2/h-mid(H[i,j])) for j in range(4)])
print(k,'points: chamber value vs rho',e1,'; derivatives vs finite differences',e2); assert e1<1e-6 and e2<1e-3
