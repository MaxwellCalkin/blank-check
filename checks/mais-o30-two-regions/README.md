# A machine check of the two-region counterexample to MAIS-O30

[MAIS issue #75](https://github.com/Math-for-AI-Safety/MAIS/issues/75), by Shiyue Li, claims that no rule reading only the graph and the sets `W`, `O`, `Z` can answer [MAIS-O30](https://github.com/Math-for-AI-Safety/MAIS/blob/main/open-problems/MAIS-O30.md) for almost every parameter. The example is two binary variables with true graph `X → Y`, one utility and margin 1/10. This folder and two Lean files check it. An AI agent wrote them and no person has reviewed them.

**Result, 2026-12-28: the counterexample is proved in Lean**, with no `sorry` and only the axioms `propext`, `Classical.choice` and `Quot.sound`.

## Where to look

- [formal/MAIS_O30_Defs.lean](../../formal/MAIS_O30_Defs.lean): the definitions of MAIS-A2 for any finite set of binary variables. Graphs, tables, the four local interventions, mixtures in `Σ_W`, masks, policies, optimality by expected utility, (M1) to (M6), and `Σ_W`-identifiability. **These are what a person should check.**
- [formal/MAIS_O30_TwoRegions.lean](../../formal/MAIS_O30_TwoRegions.lean): the example.

| Theorem | What it says |
|---|---|
| `shares_iff` | two models share optimal policies exactly when no task gives them strictly opposite scores |
| `mk_inClass_iff` | which parameters of the true graph are in the margin class |
| `A_sufficient_iff` | on region A, `W` identifies the whole model exactly when it contains `Y` |
| `B_sufficient_iff` | on region B, only `W = {X, Y}` does |
| `A_edge`, `B_edge_ambiguous` | interventions on `X` identify the edge on A and not on B |
| `B_root_ambiguous` | interventions on `Y` leave `P(X=1)` free on B |
| `no_graph_rule_full`, `no_graph_rule_edge` | so no rule from the graph and `W` is right for Lebesgue-almost-every parameter |

Regions A and B are open boxes of half-width 1/100 around the note's two centres, `(p, b0, b1)` = `(1/5, 1/2, 1/5)` and `(1/2, 2/5, 3/5)`. Rivals are all models of the class on all three graphs, ties included.

`cross_check.py` shares no code with the Lean files. It compares each centre with 11,533 rivals on a grid, in exact fractions, and gives the same table ([results.txt](results.txt)). A grid can miss a rival; Lean covers them all.

## Not checked

The note's finite test for general graphs (Theorem 2), its hidden-outcome family (Theorem 3), its second utility, its statement about masking alone for the edge, and its remark on small changes of the utility. Whether a region-by-region answer is what the problem wants is for its authors.

## Run it

With Lean 4.33.0 and Mathlib v4.33.0, from a project that has Mathlib built, with `R` the path of this repository and `O` an empty folder:

```bash
lake env lean --root="$R/formal" -o "$O/MAIS_O30_Defs.olean" "$R/formal/MAIS_O30_Defs.lean"
LEAN_PATH="$(lake env printenv LEAN_PATH):$O" lake env lean "$R/formal/MAIS_O30_TwoRegions.lean"
python "$R/checks/mais-o30-two-regions/cross_check.py"
```

On Windows the separator in `LEAN_PATH` is `;`. The Lean commands take about a minute each once Mathlib is loaded.
