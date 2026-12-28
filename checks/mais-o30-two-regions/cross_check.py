"""A cross-check of formal/MAIS_O30_TwoRegions.lean that shares no code with it.

Exact rationals. Scores come from summing over states and profiles directly. Compatibility of two
models uses the finite sign test (Lemma 1 of the note in MAIS issue #75), not Lean's mixtures.
Rivals are searched on a grid over all three graphs, so "identified" here means only that the grid
holds no rival that disagrees; Lean covers every rival.
"""
from fractions import Fraction as F
from itertools import product
from multiprocessing import Pool

G = {(0, 0): F(-8, 10), (0, 1): F(4, 10), (1, 0): F(4, 10), (1, 1): F(-7, 10)}
MAPS = {"id": (0, 1), "0": (0, 0), "1": (1, 1), "neg": (1, 0)}
LAM = F(1, 10)


def mech(m, q, v):
    return sum((q if s else 1 - q) for s in (0, 1) if MAPS[m][s] == v)


def scores(model, W):
    """One vector per (mask, visible value), indexed by the profiles supported on W."""
    _, a, b = model
    profs = [(f, h) for f in (MAPS if 0 in W else ["id"]) for h in (MAPS if 1 in W else ["id"])]
    out = []
    for seen in (None, 0, 1):
        out.append([sum(mech(f, a[y], x) * mech(h, b[x], y) * G[x, y]
                        for x, y in G if seen is None or x == seen) for f, h in profs])
    return out


def compatible(M, N, W):
    for d, e in zip(scores(M, W), scores(N, W)):
        if any(v > 0 for v in d) and any(v < 0 for v in d):
            k = next(i for i, v in enumerate(d) if v)
            if d[k] * e[k] < 0 or any(d[k] * e[j] != e[k] * d[j] for j in range(len(d))):
                return False
        elif any(v > 0 for v in d) and min(e) < 0:
            return False
        elif any(v < 0 for v in d) and max(e) > 0:
            return False
    return True


def rivals(extra):
    grid = sorted({F(i, 20) for i in range(2, 19)} | set(extra))
    for p, q in product(grid, grid):
        yield ("empty", (p, p), (q, q))
    for r, s, t in product(grid, repeat=3):
        if abs(s - t) >= LAM:
            yield ("X->Y", (r, r), (s, t))
            yield ("Y->X", (s, t), (r, r))


REGIONS = {"A": (F(1, 5), F(1, 2), F(1, 5)), "B": (F(1, 2), F(2, 5), F(3, 5))}
WANT = {("A", ()): (0, 0), ("A", (0,)): (0, 1), ("A", (1,)): (1, 1), ("A", (0, 1)): (1, 1),
        ("B", ()): (0, 0), ("B", (0,)): (0, 0), ("B", (1,)): (0, 1), ("B", (0, 1)): (1, 1)}


def case(key):
    name, W = key
    p, b0, b1 = REGIONS[name]
    M = ("X->Y", (p, p), (b0, b1))
    c = [N for N in rivals([F(2, 3), F(4, 11)]) if compatible(M, N, W)]
    return key, len(c), int(all(N == M for N in c)), int(all(N[0] == "X->Y" for N in c))


if __name__ == "__main__":
    print(sum(1 for _ in rivals([F(2, 3), F(4, 11)])), "rivals on the grid")
    ok = True
    with Pool(4) as pool:
        for (name, W), n, full, edge in pool.imap(case, WANT):
            ok &= (full, edge) == WANT[name, W]
            print(name, "W =", "{" + ",".join("XY"[i] for i in W) + "}", "compatible:", n,
                  "all:", bool(full), "edge:", bool(edge))
    print("agrees with the Lean theorems" if ok else "DISAGREES")
    raise SystemExit(not ok)
