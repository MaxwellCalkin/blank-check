"""Floating-point tests that check_1.py's formulas are the problem's own (not part of the certificate)."""
import numpy as np
from check_1 import centre, star, pent, hessian, pairs, curve, I, Q, mpf
rng = np.random.default_rng(0); relu = lambda x: np.maximum(x, 0)
def gl(n, cuts=40):                             # composite Gauss-Legendre on [0,1]
    x, w = np.polynomial.legendre.leggauss(n); k = np.arange(cuts)[:, None]
    return ((k+(x+1)/2)/cuts).ravel(), np.tile(w/2/cuts, cuts)
X, WT = gl(8); XF, WF = gl(4, 5000)      # the fine rule resolves the kinks
us, al, f, t, a, r, b = centre(); r, b = float(mpf(r.mid)), float(mpf(b.mid))
W0 = r*np.stack([np.cos(2*np.pi*np.arange(5)/5), np.sin(2*np.pi*np.arange(5)/5)]); B0 = np.full(5, b); FS = 5*float(mpf(f.mid))

def F(W, B):                                    # 5 L_1 by quadrature, straight from the definition
    G = W.T@W; out = relu(G[:, :, None]*XF+B[:, None, None]); T = np.eye(5)[:, :, None]*XF
    return float((((T-out)**2)*WF).sum())
def F_closed(W, B):                             # vectorised closed form, any signs; W (N,2,5), B (N,5)
    G = np.einsum('nki,nkj->nij', W, W); B = B[:, :, None]; p = lambda x: relu(x)
    G = np.where(abs(G) < 1e-9, 1e-9, G)
    sq = (p(G+B)**3-p(B)**3)/(3*G)
    A = np.einsum('nii->ni', G); b = B[:, :, 0]
    xr = p(A+b)**2/(2*A)-(p(A+b)**3-p(b)**3)/(6*A*A)   # int x relu(ax+b)
    return 5/3+sq.sum((1, 2))-2*xr.sum(1)

def grad(W, B):                                 # exact gradient of F_closed
    p = relu; G = np.einsum('nki,nkj->nij', W, W); G = np.where(abs(G) < 1e-9, 1e-9, G); b = B[:, :, None]
    s = p(G+b); S = (s**3-p(b)**3)/(3*G); M = (s**2-S)/G; gb = ((s**2-p(b)**2)/G).sum(2)
    a = np.einsum('nii->ni', G); s = p(a+B); c = s**3-p(B)**3
    i = np.arange(5); M[:, i, i] -= 2*(s/a-s**2/a**2+c/(3*a**3))
    return np.einsum('nki,nij->nkj', W, M+M.transpose(0, 2, 1)), gb-2*(s/a-(s**2-p(B)**2)/(2*a**2))

def formulas():
    print('F at the pentagon: quadrature', F(W0, B0), 'certificate', FS); assert abs(F(W0, B0)-FS) < 1e-7
    Wr = rng.normal(size=(50, 2, 5)); Br = rng.normal(size=(50, 5))*.5
    d = max(abs(F(Wr[i], Br[i])-F_closed(Wr[i:i+1], Br[i:i+1])[0]) for i in range(50)); print('closed form vs quadrature', d); assert d < 1e-7

    for u in (.05, .2, .5, .75):                    # f(u) = min of D(a,b)+2C(au,b) on a grid, no formula for the minimiser
        A, B = np.meshgrid(np.linspace(0, 4, 401), np.linspace(-2, .5, 251), indexing='ij'); v = np.zeros(A.shape)
        for x, w in zip(X[::1], WT): v += w*((x-relu(A*x+B))**2+2*relu(A*u*x+B)**2)
        fu = float(mpf(star(Q(int(u*100), 100))[1].mid)); print(f'f({u}) grid {v.min():.6f} certificate {fu:.6f}'); assert -1e-7 < v.min()-fu < 2e-4

    h = 1e-3; z0 = np.concatenate([W0.T.ravel(), B0]); Fz = lambda z: F_closed(z[:10].reshape(5, 2).T[None], z[None, 10:])[0]
    H = np.array([[(Fz(z0+h*(np.eye(15)[i]+np.eye(15)[j]))-Fz(z0+h*(np.eye(15)[i]-np.eye(15)[j]))-Fz(z0-h*(np.eye(15)[i]-np.eye(15)[j]))+Fz(z0-h*(np.eye(15)[i]+np.eye(15)[j])))/(4*h*h) for j in range(15)] for i in range(15)])
    ev = np.linalg.eigvalsh(H); ce = hessian(*centre()[5:])[2]
    print('Hessian eigenvalues, finite differences', np.round(ev[:4], 4), 'certificate', np.round(ce[:3], 4)); assert abs(ev[0]) < 1e-3 and abs(ev[1]-ce[0]) < 1e-3

    G = W0.T@W0; x, y = np.meshgrid(X, X); w = np.outer(WT, WT); L2 = 0
    for p in range(5):
        for q in range(p+1, 5):
            for i in range(5): L2 += (w*((x*(i == p)+y*(i == q))-relu(G[i, p]*x+G[i, q]*y+b))**2).sum()
    print('10 L_2: quadrature', L2, 'certificate', float(mpf(pairs(*centre()[5:]).mid))); assert abs(L2-2.45119043588) < 1e-5

def descent(N=2000, steps=3000):                # random starts: nothing below the pentagon
    W = rng.normal(size=(N, 2, 5))*rng.uniform(.3, 1.3, (N, 1, 1)); B = rng.uniform(-.8, .3, (N, 5))
    gW, gB = grad(W, B); e = 1e-6; V = rng.normal(size=W.shape); U = rng.normal(size=B.shape)
    fd = (F_closed(W+e*V, B+e*U)-F_closed(W-e*V, B-e*U))/(2*e); err = np.median(abs(fd-(gW*V).sum((1, 2))-(gB*U).sum(1)))
    print('gradient vs finite difference, median error', err); assert err < 1e-6
    mW = mB = 0
    for k in range(steps):
        gW, gB = grad(W, B); mW = .9*mW+np.clip(gW, -5, 5); mB = .9*mB+np.clip(gB, -5, 5); W = W-.015*mW; B = B-.015*mB
    v = F_closed(W, B); assert np.isfinite(v).all()
    print(f'descent from {N} starts: least F {v.min():.10f} (pentagon {FS:.10f}); within 1e-6 of it: {(v < FS+1e-6).sum()}; next values {np.unique(np.round(v[v > FS+1e-4], 4))[:4]}')
    assert FS-1e-9 < v.min() < FS+1e-8

import sys
for name in sys.argv[1:] or ('formulas', 'descent'): globals()[name](); print('PASS', name)
