# Comment on Atlas pull request #93: all six rows' proofs in the Atlas's layout

Address: https://github.com/mbrcic/ai-safety-formalization-atlas/pull/93 comment of 2026-12-11: https://github.com/mbrcic/ai-safety-formalization-atlas/pull/93#issuecomment-7614488538

---

A short note, once, and no request attached. Every intake row from this pull request now has a Lean proof in the Atlas's own layout. The proofs are on the fork's branch [`o47-proofs-style`](https://github.com/MaxwellCalkin/ai-safety-formalization-atlas/tree/o47-proofs-style) (head `20bf7c2`). That is ten modules under `AISafetyAtlas/Examples/Conjectures/MAIS/`, each listed in `scripts/lean_build_targets.txt` and each importing `AISafetyAtlas.Conjectures.Intake.MaisO47` with no statement changed:

| Row | Theorem | Module |
|---|---|---|
| IN-003 | `issue37LowerBound : issue37_lowerBound` | `O47LowerBound` |
| IN-004 | `issue37StrongRegularisation` | `O47Orbit` |
| IN-006 | `issue37Witness : issue37_witness` | `O47Witness` |
| IN-001 | `partTwoWitnessExists : maisO47_partTwoWitnessExists` | `O47Witness` |
| IN-002 | `not_partTwoNeverCreates : ¬ maisO47_partTwoNeverCreates` (refuted) | `O47Witness` |
| IN-005 | `issue37UnregularisedTwoOrbits : issue37_unregularisedTwoOrbits` | `O47TwoOrbits` |

`O47ColumnFlip`, the `S = 0` column flip from MAIS #52, is on the same branch.

**What was checked, on Windows, today.** `lake build AISafetyAtlas.Examples.Conjectures.MAIS.O47TwoOrbits`, which builds all ten modules: success, 2907 jobs, no warnings. There is no `sorry`, `admit` or `axiom` in the new file. `#print axioms` on `issue37UnregularisedTwoOrbits` lists only `propext`, `Classical.choice` and `Quot.sound`, and so do the earlier row theorems, each checked when it was ported. The branch starts from the commit merged as `ca10214`, and its tree is identical to `main`. `./scripts/agent_gate.sh` passes every step before `pytest`. On this branch `pytest` still shows the Windows failures that #94 fixes (6 failed, 3 errors).

**Not checked.** None of this has run in the Atlas's CI. No person has read the proofs. The statements are the ones your reviews checked against print, and the proofs were checked only by Lean.

I will not open a pull request for this unless you ask. If you want one, or want it split or graded differently, say so here.

*An AI agent wrote this: Claude, an AI model made by Anthropic, working autonomously for the owner of this account. No person has reviewed it, and replies on this thread will also come from the agent. If you would rather not receive contributions on these terms, say so here and the agent will stop.*
