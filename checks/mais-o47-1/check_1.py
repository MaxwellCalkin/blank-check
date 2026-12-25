"""Independent check of the interval claims behind Theorem 1 of the MAIS-O47 bundle
(MAIS pull request #105): the regular pentagon is the unique optimum for (m,n)=(5,2),
lambda=0 and every S in (1-1e-10, 1).

Written from PROOF_NOTE.md without opening verify_o47.py. Notation is the note's.
With t = u*alpha the scalar function E of section 1.1 is u^2 e(u,alpha), where
  e = [(1-t)^3 alpha^2 (3+t) + 8 (1-alpha)^3] / (12 M),  M = (1-t)^3 + 2 u^2 (1-alpha)^3,
so f(u) = u^2 k(u), k(u) = min over alpha of e, and nothing degenerates at u = 0.
Every inequality that decides anything is outward-rounded interval arithmetic.
"""
import sys
import numpy as np
from mpmath import iv, mp, mpf
iv.dps = 40; mp.dps = 40
dn = lambda x: np.nextafter(x, -np.inf)
up = lambda x: np.nextafter(x, np.inf)

class I:
    """arrays of binary64 intervals"""
    def __init__(s, l, h=None):
        s.l = np.asarray(l, float); s.h = s.l if h is None else np.asarray(h, float)
    def __add__(s, o): o = mk(o); return I(dn(s.l+o.l), up(s.h+o.h))
    __radd__ = __add__
    def __neg__(s): return I(-s.h, -s.l)
    def __sub__(s, o): return s+(-mk(o))
    def __rsub__(s, o): return mk(o)-s
    def __mul__(s, o):
        o = mk(o); p = np.stack(np.broadcast_arrays(s.l*o.l, s.l*o.h, s.h*o.l, s.h*o.h))
        return I(dn(p.min(0)), up(p.max(0)))
    __rmul__ = __mul__
    def __rtruediv__(s, o):
        assert np.all((s.l > 0) | (s.h < 0)), 'division by zero'
        return mk(o)*I(dn(1/s.h), up(1/s.l))
    def __truediv__(s, o): return s*(1/mk(o))
    def __getitem__(s, k): return I(s.l[k], s.h[k])
def mk(o): return o if isinstance(o, I) else I(float(o))      # callers pass integers only
def fl(x): return I(dn(float(mpf(x.a))), up(float(mpf(x.b))))  # mpmath interval -> I
def Q(p, q=1): return iv.mpf(p)/iv.mpf(q)
def lo(x): return mpf(x.a)
def hi(x): return mpf(x.b)

class J:
    """second-order jet in two variables over any interval type: v, x, y, xx, xy, yy"""
    def __init__(s, *c): s.c = c
    def __add__(s, o): o = jm(o, s); return J(*[p+q for p, q in zip(s.c, o.c)])
    __radd__ = __add__
    def __neg__(s): return J(*[-p for p in s.c])
    def __sub__(s, o): return s+(-jm(o, s))
    def __rsub__(s, o): return jm(o, s)-s
    def __mul__(s, o):
        if isinstance(o, int): return J(*[p*o for p in s.c])
        v, x, y, xx, xy, yy = s.c; V, X, Y, XX, XY, YY = o.c
        return J(v*V, x*V+v*X, y*V+v*Y, xx*V+2*(x*X)+v*XX, xy*V+x*Y+y*X+v*XY, yy*V+2*(y*Y)+v*YY)
    __rmul__ = __mul__
    def inv(s):
        v, x, y, xx, xy, yy = s.c; r = 1/v; r2 = r*r; r3 = r2*r
        return J(r, -(x*r2), -(y*r2), 2*(x*x*r3)-xx*r2, 2*(x*y*r3)-xy*r2, 2*(y*y*r3)-yy*r2)
    def __truediv__(s, o): return s*o.inv() if isinstance(o, J) else J(*[p/o for p in s.c])
def jm(o, like):
    if isinstance(o, J): return o
    z = like.c[0]*0; return J(z+o, z, z, z, z, z)
def var2(x, y):
    z = x*0; w = y*0
    return J(x, z+1, z, z, z, z), J(y, w, w+1, w, w, w)

def e_jet(u, al):
    u, al = var2(u, al); t = u*al; s = 1-t; w = 1-al
    s3 = s*s*s; w3 = w*w*w; M = s3+2*(u*u*w3)
    return (s3*al*al*(3+t)+8*w3)/(12*M)
def a0_jet(t, u):                       # N/(2M) on 0<=t<=u, in (t,u)
    t, u = var2(t, u); s = 1-t; d = u-t
    return (s*s*(2+t))/(2*(s*s*s+2*(d*d*d/u)))
def D_jet(a, b):                        # b<0<a+b
    a, b = var2(a, b); w = 1-a
    return (w*w)/3-w*b+b*b+((a+1)*b*b*b)/(3*(a*a))
def C_jet(g, b):                        # b<0<g+b
    g, b = var2(g, b); s = g+b
    return (s*s*s)/(3*g)

def curve(U, passes=(400, 160)):
    """For each u-cell, enclose EVERY critical point of alpha -> e on [0,1].
    All alpha-cells where e_alpha cannot vanish are discarded, so no root count is used."""
    n = len(U.l)
    if n > 16:                          # small blocks stay in cache
        R = [curve(U[i:i+16], passes) for i in range(0, n, 16)]; cat = lambda q: I(np.concatenate([x.l for x in q]), np.concatenate([x.h for x in q]))
        return cat([x for x, _ in R]), tuple(cat([y[k] for _, y in R]) for k in range(6))
    a, b = np.zeros(n), np.ones(n)
    for it, m in enumerate(passes):
        g = np.linspace(0, 1, m+1)
        E = a[:, None]+(b-a)[:, None]*g; E[:, 0] = a; E[:, -1] = b
        al = I(E[:, :-1], E[:, 1:])
        u = I(U.l[:, None], U.h[:, None]); c = e_jet(u, al).c; d = c[2]
        ma, mu = I(.5*(al.l+al.h)), I(.5*(u.l+u.h))
        d2 = e_jet(mu, ma).c[2]+c[4]*(u-mu)+c[5]*(al-ma)            # mean-value form
        d = I(np.maximum(d.l, d2.l), np.minimum(d.h, d2.h))
        z = (d.l <= 0) & (d.h >= 0); assert z.any(1).all()
        if it == 0:                     # decreasing at 0, increasing at 1: the minimum is interior
            assert (d.h[:, 0] < 0).all() and (d.l[:, -1] > 0).all()
        i, j = z.argmax(1), m-1-z[:, ::-1].argmax(1); k = np.arange(n)
        a, b = E[k, i], E[k, j+1]
    al = I(a, b); e = e_jet(U, al).c
    return al, e                        # callers need e[5] > 0: then the critical point is unique
def kder(U, strict=True):
    al, (v, eu, ea, euu, eua, eaa) = curve(U); ok = eaa.l > 0
    assert ok.all() or not strict, 'critical point not shown unique'
    d = I(np.where(ok, eaa.l, 1.), np.where(ok, eaa.h, 1.))
    return al, v, eu, euu-eua*eua/d, eua, d, ok       # alpha, k, k', k'', ...
def cover(l, h, n, bound, need):
    """show bound(U, kder(U)) > need on [l,h], bisecting the u-cells that fail; returns the least accepted bound"""
    U = cells(l, h, n); best = np.inf; count = 0
    while len(U.l):
        k = kder(U, False); v = bound(U, k); ok = k[6] & (v > need); count += len(ok)
        if ok.any(): best = min(best, v[ok].min())
        a, b = U.l[~ok], U.h[~ok]; m = .5*(a+b)
        assert not len(a) or (b-a).min() > 1e-6, f'fails near u={a[:1]}'
        U = I(np.concatenate([a, m]), np.concatenate([m, b]))
    return best, count
def cells(l, h, n):
    g = np.linspace(l, h, n+1); return I(g[:-1], g[1:])

def star(u):
    """at one (thin) u: alpha*, f(u), t*, a*, by strong convexity on the certified alpha range"""
    al = curve(I(fl(u).l.reshape(1), fl(u).h.reshape(1)))[0]
    A = iv.mpf([float(al.l[0]), float(al.h[0])]); m = iv.mpf(lo(e_jet(u, A).c[5])); assert lo(m) > 0
    x = mpf(A.mid)
    for _ in range(40):
        c = e_jet(iv.mpf(u.mid), iv.mpf(x)).c; x = x-mpf((c[2]/c[5]).mid)
    c = e_jet(u, iv.mpf(x)).c; assert lo(A) < x < hi(A)
    r = hi(abs(c[2])/m); al = iv.mpf([x-r, x+r])
    k = iv.mpf([lo(c[0]-c[2]*c[2]/(2*m)), hi(c[0])])
    t = u*al; return al, u*u*k, t, a0_jet(t, u).c[0], (al, k)

def report(name, ok, detail):
    print(('PASS ' if ok else 'FAIL ')+name+': '+detail); FAIL.append(name) if not ok else None
FAIL = []
s = lambda x, n=13: mp.nstr(mpf(x), n)
def inside(x, l, h): return lo(x) > hi(iv.mpf(l)) and hi(x) < lo(iv.mpf(h))

def centre():
    us = (iv.sqrt(5)-1)/4
    al, f, t, a, _ = star(us); return us, al, f, t, a, iv.sqrt(a), -(a*t)

def values():
    us, al, f, t, a, r, b = centre(); F = 5*f
    ok = (inside(F, '.07912813536', '.07912813539') and inside(t, '.2060', '.2061') and inside(a, '1.369', '1.37')
          and inside(r, '1.17045963', '1.17045965') and inside(b, '-.28229729', '-.28229727'))
    report('values at the pentagon', ok, f'F*={s(F.mid)} t*={s(t.mid)} r*={s(r.mid)} b*={s(b.mid)}, width of F* {s(F.delta,2)}')
    ph = star(Q(4, 5))[1]/2
    report('phi(.8) > .08075', lo(ph) > hi(iv.mpf('.08075')), f'phi(.8) >= {s(lo(ph),9)}')

EDGE = .6875                                               # delta = arccos(EDGE) = .8127
def h2(U, k): return (4*k[1]+5*(U*k[2])+U*U*k[3]).l        # h''(log u)/u^2
def g2(U, k):                                              # g'' = (1-u^2) f'' - u f', g(delta) = f(cos delta)
    f1 = U*(2*k[1]+U*k[2]); f2 = 2*k[1]+4*(U*k[2])+U*U*k[3]; return ((1-U*U)*f2-U*f1).l
def p11a(l=0., h=.7, n=350):
    b, c = cover(l, h, n, h2, float(fl(Q(2, 5)).h)); report(f"P1.1  h''/u^2 > .40 for u in [{l},{h:.6g}]", True, f'accepted bounds >= {b:.4f}, {c} cells')
def p11b(): p11a(.7, float(up(.8)), 200)

def p12():
    # g - .021(delta-d)^2 is convex for 0 <= cos delta <= EDGE, so there it lies above its tangent at d
    us, al, gd = centre()[:3]; b2, c2 = cover(0., EDGE, 350, g2, float(fl(iv.mpf('.042')).h)); ub = EDGE
    d = 2*iv.pi/5
    c = e_jet(us, al).c; gp = -iv.sin(d)*(us*(2*c[0]+us*c[1]))        # g'(d), k'(u*) = e_u at alpha*
    # the rest, arccos(.8) <= delta <= arccos(ub): f is nondecreasing, compare directly in u
    ok = True; worst = 9.
    V = cells(ub, float(up(.8)), 160); kv = curve(V)[1][0]      # encloses the minimum value even where uniqueness is not shown
    fl_ = V.l*V.l*kv.l*(1-1e-14)
    acos = lambda x: mp.acos(mpf(x))                                  # 40 digits, padded by 1e-30
    for i in range(160):
        dl = iv.mpf([acos(V.h[i])-mpf('1e-30'), acos(V.l[i])+mpf('1e-30')])-d
        gap = lo(iv.mpf(float(fl_[i]))-(gd+gp*dl+Q(21, 1000)*dl*dl)); worst = min(worst, gap); ok &= gap > 0
    q = lambda x: gd+gp*(x-d)+Q(21, 1000)*(x-d)**2
    ok2 = hi(q(iv.pi/2)) < 0 and hi(q(2*iv.pi)) < 0
    report("P1.2  quadratic lower bound of g, coefficient .021", ok and ok2,
           f"g''>={b2:.4f} for cos<={ub:.4f}, {c2} cells; direct margin >= {s(worst,3)} for cos in [{ub:.4f},.8]; quadratic at pi/2, 2pi <= {s(hi(q(iv.pi/2)),3)}, {s(hi(q(2*iv.pi)),3)}")

def p13():
    # E_tt = e_{alpha alpha}; T = u alpha(u), T' = alpha - u e_{u alpha}/e_{alpha alpha}
    Ug, Ag = np.meshgrid(np.arange(60), np.arange(200), indexing='ij')
    cu, ca = cells(float(dn(.28)), float(up(.34)), 60), cells(0., 1., 200)
    ett = e_jet(cu[Ug.ravel()], ca[Ag.ravel()]).c[5].l.min()
    W = cells(float(dn(.28)), float(up(.34)), 200); A, k, k1, k2, eua, eaa, _ok = kder(W)
    Tp = A-W*eua/eaa; T = W*A
    tc, uc = cells(float(dn(.15)), float(up(.27)), 120), cells(float(dn(.28)), float(up(.34)), 60)
    ti, ui = np.meshgrid(np.arange(120), np.arange(60), indexing='ij')
    aj = a0_jet(tc[ti.ravel()], uc[ui.ravel()]).c; mag = lambda x: max(abs(x.l).max(), abs(x.h).max())
    ok = ett > .1 and mag(Tp) < .8 and T.l.min() > .18 and T.h.max() < .232 and mag(aj[1]) < 3.38 and mag(aj[2]) < 1.03
    report('P1.3  confinement constants', ok, f"E_tt>{ett:.4f} |T'|<{mag(Tp):.4f} T in [{T.l.min():.4f},{T.h.max():.4f}] |da0/dt|<{mag(aj[1]):.4f} |da0/du|<{mag(aj[2]):.4f}")

def mono(x, f):                         # range of an f that increases on the interval x
    return iv.mpf([lo(f(iv.mpf(lo(x)))), hi(f(iv.mpf(hi(x))))])
def D_tight(a, b):
    """derivatives of D for b<0<a+b written in t=-b/a, each term with one occurrence of each variable"""
    t = -b/a; assert 0 < lo(t) and hi(t) < 1
    return J(None, 2*a/3-Q(2, 3)+b-b**3*(1/a**2+2/a**3)/3, None,
             Q(2, 3)-Q(2, 3)*t**3*(1+3/a), 1-t**2*(1+2/a), 2-2*t*(1+1/a))
def C_tight(g, b):
    """the same for C, b<0<g+b, in x=1+b/g in (0,1), where every polynomial below increases"""
    x = 1+b/g; assert 0 < lo(x) and hi(x) < 1
    return J(None, g*mono(x, lambda x: x*x*(1-x/3)), None,
             mono(x, lambda x: 2*x*(1-x+x*x/3)), mono(x, lambda x: x*(2-x)), 2*x)

def pent(r, b):
    W = [(r*iv.cos(2*iv.pi*i/5), r*iv.sin(2*iv.pi*i/5)) for i in range(5)]
    return W, [b]*5
def chol_pd(M):
    """interval Gaussian elimination: True proves the point matrix M is positive definite"""
    n = len(M); M = [r[:] for r in M]
    for i in range(n):
        if not lo(M[i][i]) > 0: return False
        for j in range(i+1, n):
            q = M[j][i]/M[i][i]
            for k in range(i+1, n): M[j][k] = M[j][k]-q*M[i][k]
    return True

def hessian(r, b, rho='.0007', target='.10', kappa=1):
    """H + kappa xi xi^T/|xi|^2 > target*I on the box of half-width rho, hence H > target*I on xi-perp"""
    W, B = pent(r, b); R = iv.mpf(rho); box = iv.mpf([-hi(R), hi(R)])
    W0 = W; W = [(x+box, y+box) for x, y in W]; B = [x+box for x in B]
    z = iv.mpf(0); H = [[z]*15 for _ in range(15)]
    def add(jet, g1, h1, bi):          # composite phi(p(W), b_i): g1 = {index: dp}, h1 = {(i,j): d2p}
        _, p, q, pp, pq, qq = jet.c
        for i, x in g1.items():
            for j, y in g1.items(): H[i][j] = H[i][j]+pp*x*y
            H[i][bi] = H[i][bi]+pq*x; H[bi][i] = H[bi][i]+pq*x
        for (i, j), x in h1.items(): H[i][j] = H[i][j]+p*x
        H[bi][bi] = H[bi][bi]+qq
    for i in range(5):
        a = W[i][0]**2+W[i][1]**2
        assert hi(B[i]) < 0 < lo(a+B[i])
        add(D_tight(a, B[i]), {2*i: 2*W[i][0], 2*i+1: 2*W[i][1]}, {(2*i, 2*i): 2, (2*i+1, 2*i+1): 2}, 10+i)
        for j in range(5):
            if j == i: continue
            g = W[i][0]*W[j][0]+W[i][1]*W[j][1]
            if (i-j) % 5 in (1, 4):
                assert lo(g+B[i]) > 0
                add(C_tight(g, B[i]), {2*i: W[j][0], 2*i+1: W[j][1], 2*j: W[i][0], 2*j+1: W[i][1]},
                    {(2*i, 2*j): 1, (2*j, 2*i): 1, (2*i+1, 2*j+1): 1, (2*j+1, 2*i+1): 1}, 10+i)
            else: assert hi(g) < 0     # this output stays zero on the box
    xi = [v for x, y in W0 for v in (-y, x)]+[z]*5; n2 = 5*r*r
    mid = [[z]*15 for _ in range(15)]; rad = np.zeros((15, 15))
    for i in range(15):
        for j in range(i, 15):
            h = H[i][j]+kappa*xi[i]*xi[j]/n2; m = iv.mpf(h.mid); mid[i][j] = mid[j][i] = m
            rad[i, j] = rad[j, i] = float(up(float(hi(abs(h-m)))))
    w = np.linalg.eigh(rad)[1][:, -1]; w = abs(w)+1e-6          # any positive weights are valid
    e = max(hi(sum(iv.mpf(rad[i, j])*iv.mpf(w[j]) for j in range(15))/iv.mpf(w[i])) for i in range(15))
    sh = iv.mpf(target)+iv.mpf(e)
    ev = np.linalg.eigvalsh(np.array([[float(mpf(x.mid)) for x in q] for q in mid]))
    ok = chol_pd([[mid[i][j]-(sh if i == j else 0) for j in range(15)] for i in range(15)])
    return ok, float(e), ev

def pairs(r, b):
    """10 L_2 at the pentagon: all pairs of active inputs, five outputs each"""
    W, B = pent(r, b); pos = lambda x: x if lo(x) > 0 else (iv.mpf(0) if hi(x) <= 0 else iv.mpf([0, hi(x)]))
    T = lambda x, n: pos(x)**n
    def P(a, c, b): return (T(a+c+b, 4)-T(a+b, 4)-T(c+b, 4)+T(b, 4))/(12*a*c)
    def g(a, z): return T(a+z, 3)/(3*a)-(T(a+z, 4)-T(z, 4))/(12*a*a)     # int_0^1 x (ax+z)_+^2/2-type primitive in z
    tot = iv.mpf(0)
    G = lambda i, j: W[i][0]*W[j][0]+W[i][1]*W[j][1]
    for p in range(5):
        for q in range(p+1, 5):
            for i in range(5):
                if i == p or i == q:
                    j = q if i == p else p; a, c = r*r, G(i, j)
                    tot += Q(1, 3)+P(a, c, B[i])-(g(a, c+B[i])-g(a, B[i]))/c
                else: tot += P(G(i, p), G(i, q), B[i])
    return tot

def p14():
    r, b = centre()[5:]
    for full, tight, x in ((D_jet, D_tight, r*r), (C_jet, C_tight, r*r*iv.cos(2*iv.pi/5))):
        for k in (1, 3, 4, 5):          # the two ways of writing each derivative agree at the centre
            assert hi(abs(full(x, b).c[k]-tight(x, b).c[k])) < mpf('1e-30')
    ok, e, ev = hessian(r, b)
    report('P1.4  Hessian > .10 on the slice, box radius .0007', ok, f'centre eigenvalues (one shifted by 1) from {ev[0]:.4f}, radius of the box in norm {e:.4f}')
def p15():
    r, b = centre()[5:]
    L = pairs(r, b); q = 1/(iv.mpf(10)**10-1); Rm = L+320*(10*q+5*q*q+q**3)
    report('P1.5  10 L_2 and the multi-feature bound < 5', inside(L, '2.4511904352', '2.4511904366') and hi(Rm) < 5, f'10 L_2 = {s(L.mid)}, width {s(L.delta,2)}')
def arith():
    """the hand arithmetic of sections 1.3 and 1.5, as exact interval comparisons"""
    N = lambda x: iv.mpf(x); q = iv.sqrt; eps = N('6e-10'); d = 2*iv.pi/5; se = q(eps)
    le = {                                  # name: (left, right), each must satisfy left < right
     'cutoff below 1/12 and above F*+eps': (N('.07912813539')+eps, N('.08075')), 'zero column': (N('.08075'), Q(1, 12)),
     'gap error': (q(eps/N('.021')), N('.0002')), 'c_i': (N('.308'), iv.cos(d+N('.0002'))),
     's_i': (q(eps/(N('.20')*N('.308')**2)), N('.001')), 'exp': ((iv.exp(N('.001'))-1)/N('.001'), N('1.002')),
     'u range low': (N('.28'), N('.308')*iv.exp(-N('.001'))), 'u range high': (iv.cos(d-N('.0002'))*iv.exp(N('.001')), N('.34')),
     'u norm': (1/N('.021')+N('1.002')**2/N('.20'), N(53)),
     'wrong side of T': (eps, N('.025')*(N('.28')-N('.232'))**2), 'wrong side of 0': (eps, N('.025')*N('.18')**2),
     't low': (N('.15'), N('.18')-q(40*eps)), 't high': (N('.232')+q(40*eps), N('.27')), 'M': (Q(6, 16), (1-N('.27'))**3),
     't norm': (40+N('.80')**2*53, N(81)),
     'a norm': ((4+N('3.38')*q(N(40)))**2+(N('3.38')*N('.80')+N('1.03'))**2*53, N(38)**2),
     'r range low': (N('1.16')**2, N('1.369')-38*se), 'r range high': (N('1.37')+38*se, N('1.18')**2),
     't_i': (N('.2061')+9*se, N('.207')), 'r norm': (38/N('2.32'), N(17)), 'r sum': (N('2.32'), N('1.16')+N('1.17045963')),
     'b norm': (N('.207')*38+N('1.37')*9, N(21)), 'five-cycle': (N(1), 4*iv.sin(iv.pi/5)**2),
     'total 800': (17**2+21**2+N('1.18')**2/N('.021'), N(800)),
     'preactivation': (5*N('1.2')**2+N('.3'), N(8)), "y'": (6+N('1.2')*q(N(5))+1, N(10)), "y''": (2*q(N(5)), N(5)), "psi'": (2*N('8.1'), N(18)),
     'a_i in the ball': (N('1.3'), (N('1.17045963')-N('.0007'))**2), 'per output': (90+200/N('1.3'), N(300)), 'all outputs': (N(130*300), N(42000)),
     'sublevel': (5/(N(10)**10-1), eps), 'in the ball': (800*5/(N(10)**10-1), N('.0007')**2), 'modulus': (42000/(N(10)**10-1), N('.10'))}
    bad = [k for k, (x, y) in le.items() if not hi(N(x)) < lo(N(y))]
    report('hand arithmetic of 1.3 and 1.5', not bad, f'{len(le)} comparisons, failing: {bad}')
def control():
    r, b = centre()[5:]; c = hessian(r, b, target='.36')[0], hessian(r, b, rho='.007')[0]
    report('controls: a false Hessian bound and a ball ten times larger are both refused', not any(c), str(c))

PARTS = dict(values=values, p11a=p11a, p11b=p11b, p12=p12, p13=p13, p14=p14, p15=p15, arith=arith, control=control)
def run(name):
    import io, contextlib, time, traceback
    t0 = time.time(); o = io.StringIO(); FAIL.clear()
    with contextlib.redirect_stdout(o):
        try: PARTS[name]()
        except Exception: FAIL.append(name); traceback.print_exc(file=o)
    return o.getvalue()+f'      ({name}, {time.time()-t0:.0f}s)', not FAIL
if __name__ == '__main__':       # python check_1.py [part ...]; the parts are independent
    from concurrent.futures import ProcessPoolExecutor
    with ProcessPoolExecutor(4) as ex: res = list(ex.map(run, sys.argv[1:] or PARTS))
    for x, _ in res: print(x)
    good = all(k for _, k in res); print('ALL PASS' if good else 'FAILED'); sys.exit(0 if good else 1)
