# Do the ten "end-to-end" Lean files in MAIS #105 state what the problems ask?

[MAIS #105](https://github.com/Math-for-AI-Safety/MAIS/pull/105) lists ten of its 83 entries as proved in Lean from end to end. Lean checks that a proof proves its statement. It does not check that the statement is the problem. On 2026-12-26 the definitions and main theorem statements of those ten files were read against the problem pages.

**Read:** [`seinari-ai/mais-lean`](https://github.com/seinari-ai/mais-lean) at `1ca4097`, MAIS `main` at `52521e7`, and agendas A2 and A8 where a page defers to them.

**Not done:** no file was compiled, and no proof inside a Lean file was read. That the files compile with standard axioms only is their authors' report. The reader is an AI model (Claude), and no person has reviewed this.

| Entry | Do the main theorems state what the page asks? | Notes |
|---|---|---|
| O23 | Yes | (M1)–(M6), masks and mixtures as in agenda A2. The answer is an exact criterion for when the margin class is identifiable. |
| **O24** | **In part** | See below. |
| O31 | Yes | The classification is spread over several theorems about the same chain model, and a null exceptional set. The case split joining them is not itself a theorem. |
| O33 | Yes | Goals are counted as sets of lists of sub-goals, as agenda A2 says. `etaStar` is a supremum of a set shown to contain 0 and no positive number. |
| O42 | Yes | `L1` is the conditional loss as an integral. Attainment, and the pentagon for every minimiser. |
| O48 | Yes | Data law, network, alignment index and frontier as on the page. Both parts. |
| O60 | Yes | The theorem holds for any selection of trajectories. That trajectories exist is in the proof note. The problem was already resolved in August. |
| O62 | Yes, as a search | `answer p` counts the widths at which an exhaustive search of a finite rational grid fails. So the theorem gives a correct finite procedure and not a formula in `p`. The bundle says this. Whether it "determines" the width is for a maintainer. |
| O85 | Yes | The criterion takes the training features as given. One-hot and monomial features are in the proof note, as the index says. |
| O89 | Yes | `dLimit` is the start value minus the infinite sum of the iteration's own decreases. Whether that "computes" the limit is for a maintainer. |

## O24

Proved in Lean about the causal models themselves: clauses 1 and 2 of the problem when at most one utility parent is hidden (`literal_o24_single_hidden`), and in general with extra margins on the utility (`repaired_o24_ident_and_modulus`).

Proved in Lean only in separate parts, which the proof note joins in prose:

1. **Impossibility with two or more hidden utility parents.** `same_graph_collision` is about models. `continuous_o24_impossibility` is about continuous functions on a box, and takes clause 1 on that box as a hypothesis (`hA`). Neither is used by any other declaration. No Lean statement says that a box of models in the margin class meets that hypothesis.
2. **Clause 3, the excluded volume.** `volume_union_linear_strips_le` bounds a union of strips in a cube. No declaration in the file names both a measure and a causal model.
3. **Theorem 3, the dependence on depth.** `chain_volume_lower_bound` is an inequality between numbers. `chain_exponent_log_bound` takes the key inequality as a hypothesis (`hbound`), and `no_m_independent_exponents` is about the resulting inequality in `a` and `b`. No Lean statement says that a solution of the problem must satisfy it.

The prose that joins them (sections 2, 3.4 and 4 of the proof note) was read once, and no error was found. So this is about the label and not about whether the result is true.

[`uses.py`](uses.py) lists which declarations use each headline theorem; [`results-o24.txt`](results-o24.txt) is its output for O24. It reads text and runs no Lean:

```
python uses.py EffectiveGenericity.lean
```
