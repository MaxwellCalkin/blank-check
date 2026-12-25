# A second check of Theorem 1 (MAIS-O47, part 1: the pentagon)

Theorem 1 is in the MAIS-O47 bundle of [MAIS pull request #105](https://github.com/Math-for-AI-Safety/MAIS/pull/105), by Seinari's AI-assisted research group. It says that for five features in two dimensions, with no penalty, the loss has one orbit of global minimisers for every sparsity `S` between `1 − 10⁻¹⁰` and 1, and that this orbit is a regular pentagon with equal negative biases. This folder checks it. An AI agent wrote it and no person has reviewed it.

**Result, 2026-12-25: no error found.** Every numerical claim the proof uses was certified again with separate code, and the written argument of §1.1 to §1.5 was followed by hand, except the root count in §1.1, which the code replaces and which was not checked. It is a computer-assisted check, not a formal proof.

## What the code certifies (`check_1.py`)

| Part | Claim in the proof note |
|---|---|
| values | the pentagon's loss, radius and bias, and the cutoff `φ(.8) > .08075` |
| P1.1 | convexity in the logarithm of the scale, coefficient .40 |
| P1.2 | the quadratic lower bound in the angle, coefficient .021 |
| P1.3 | the constants that confine near-optimal points |
| P1.4 | the Hessian exceeds .10 across the rotation direction, on a ball of radius .0007 |
| P1.5 | the contribution of two or more active features is below 5 |
| arith | 34 constants worked by hand in §1.3 and §1.5 |

## How it differs from the bundle

- `verify_o47.py` was not opened. The code follows the proof note, so the plan of the proof is the note's.
- The scalar function is written as `u² · min e(u, α)`, which has no cancellation at `u = 0`.
- The note finds the best `α` with a root count by Descartes' rule. Here the whole range of `α` is covered and every critical point is enclosed, so the root count is not needed.
- P1.2 is shown from `g'' ≥ .05` on a longer range and a direct comparison on the rest.
- For P1.4 the rotation direction is lifted by adding a rank-one term, in place of a basis of the slice.

`test_check_1.py` compares the formulas with quadrature and finite differences, and runs descent from 2,000 random starts. None went below the pentagon; the next local minimum found has loss .2833.

## What it trusts

Python, numpy's IEEE double arithmetic (every operation widened outward by one step) and `mpmath`'s interval arithmetic. An eigenvalue routine only proposes weights; positivity is proved by interval elimination. The written steps between the numerical claims were checked by reading and reworking them, not by a proof checker.

## Run it

Python 3.13 with `numpy` and `mpmath`. Each command takes about 15 seconds.

```bash
python check_1.py
python test_check_1.py
```

[results.txt](results.txt) is the output of the run.
