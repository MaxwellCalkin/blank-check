# A second check of Theorem 2C (MAIS-O47, part 2)

Theorem 2C is in the MAIS-O47 bundle of [MAIS pull request #105](https://github.com/Math-for-AI-Safety/MAIS/pull/105), by Seinari's AI-assisted research group. It says that for `m = 2`, `n = 1` and some sparsity `S*` between .29359630 and .29359631, the task loss `L` has two different orbits of global minimisers, and `L + R/1000` has exactly one. This folder checks that with code written from the problem statement. An AI agent wrote it and no person has reviewed it.

**Result, 2026-12-24: the check agrees with the theorem.** All 40 parts of the search finished. It is a computer-assisted check, not a formal proof.

## How it works

1. **Three points.** Around each of the two unregularised minimisers (B1, B2) and the regularised one (B3) there is a box on which the Hessian is positive definite. Each box therefore holds exactly one stationary point.
2. **The tie.** The value at B2 minus the value at B1 is positive at one end of the `S` interval and negative at the other, so they are equal somewhere between.
3. **Nothing else.** Every other point costs more than these, or has a non-zero gradient, for every `S` in the interval.
   - For `a ≤ 1` a row with slope `a` costs at least `(1 − a)² v(S)`, whatever the rest is. This removes `u ≤ 1/16`.
   - The square root of a row's loss is a distance, so it moves by at most `σ(|Δa| + |Δc|) + |Δb|`, with `σ = √((1 − S)/3)`. This removes most cells.
   - Near the minimisers, where the loss is smooth, a second-order expansion removes the rest.

## What it shares with the bundle, and what it does not

- No code is shared, and `verify_o47.py` was not run. The distance bound is not in the bundle.
- The starting points for Newton's method, the `S` interval and the bound for slopes above 1 come from the bundle's proof note.
- The smooth-region formula is the note's. It was rederived symbolically, and `test_check_2c.py` compares it with a separately derived general formula, which is itself compared with quadrature.

## What it trusts

Python, numpy (IEEE double arithmetic, with every interval operation widened outward by one step), `mpmath.iv` for the tie, sympy for derivatives, and numpy's symmetric eigenvalue routine with a margin of about 1e-11 for step 1. Theorem 1 of the bundle (the pentagon) is not checked here.

## Run it

Python 3.13 with `numpy`, `sympy` and `mpmath`; about four minutes on ten cores.

```bash
PYTHON=python ./run_all.sh out
python control.py B2 25 40     # hides one minimiser: the search must fail
python control.py B3 8 40
```

[results.txt](results.txt) is the output of the run.
