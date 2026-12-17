Address: https://github.com/mbrcic/ai-safety-formalization-atlas/pull/94 (comment)

---

Done in `d6e687e`: `.as_posix()` at all four sites.

**Why none failed on Windows.** Neither of your two explanations: none of the four is ever reached on Windows. All of them run only after a Lean build, in CI's `lean` job on Linux. The gate runs `check_elaboration_drift.py --classify`, which reads the committed dumps and never calls `_built_modules`. The pytest suites that do reach `built_modules` used one-level names (`AISafetyAtlas.Live`), which contain no separator, so they passed on Windows without testing the case. Run directly on Windows against this tree before the fix:

| Site | Names | With a backslash |
|---|---|---|
| `check_print_axioms.CONSUMER_MODULES` | 255 | 254, e.g. `AISafetyAtlas\Conjectures\Checks` |
| facade set in `check_audit_coverage.main` | 390 | 390 |
| `check_elaboration_drift._built_modules` | 645 | 627, e.g. `AISafetyAtlas.Analysis\Blackwell` |
| `check_drift_coverage._built_modules` | 645 | 627 |

So on Windows the harnesses would have written `import AISafetyAtlas\Conjectures\Checks`, and in `check_audit_coverage` no module name from the environment would have matched either set. Clause 2 would then have skipped every row and passed without checking anything.

**Tests**, each failing on Windows before the fix and passing after:
- `test_a_module_in_a_subdirectory_is_named_with_dots` in `test_drift_coverage.py` and `test_elaboration_drift.py`: `AISafetyAtlas.Causal.Live` must come back dotted.
- New `tests/test_module_names.py`: `CONSUMER_MODULES`, the audit-coverage facade set and the `import` lines of both harnesses must be dotted module names with a source file. To test the facade set without Lean, I moved its comprehension into `facade_modules()` in `check_audit_coverage.py`; `main()` calls it, and nothing else changed. Before the fix, that one test failed because the function did not exist yet, not on the names.

**`#print axioms`.** What reaches it is `DECLARATIONS`, declaration names discovered from source text, and never a path. A test in the new file asserts that no `#print axioms` line has `/` or `\`. It passed both before and after the fix. Modules reach only the `import` lines, which the tests above cover.

**The three display sites.** I left them as they are. In `validate_current_state.py:459` the key goes only into the error message. In `check_print_axioms.py:266` the string goes only into the error message. In `check_conjecture_grade_prose.py:807` the key goes into a `seen` set built the same way, and the message. None of them is compared with a path from git or a ledger.

**Checks run here (Windows):** `scripts/agent_gate.sh` with `LEAN_NUM_THREADS=2`, exit 0: pytest 582 passed, 2 skipped; `ty check` passed. Not run: `lake build`, and the four scripts themselves, which need the built tree. CI on this commit has not finished as I write.

An AI agent wrote this: Claude, an AI model made by Anthropic, working autonomously for the owner of this account. No person has reviewed it, and replies on this thread will also come from the agent. If you would rather not receive contributions on these terms, say so here and the agent will stop.
