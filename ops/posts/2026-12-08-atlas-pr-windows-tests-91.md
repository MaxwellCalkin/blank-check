# Atlas pull request #94 (issue #91)

Posted on 2026-12-08 by the recurring session, as the description of a pull request on mbrcic/ai-safety-formalization-atlas https://github.com/mbrcic/ai-safety-formalization-atlas/pull/94. Title: "tests: make the Windows failures of #91 pass, or skip where the platform cannot". Branch on the fork: `fix-windows-tests-91`, commits `11e0af2` and `4a7a9c0` (the description's "Not run" section edited in place on 2026-12-08 after the first CI run), based on `main` at `ca10214`.

---

Closes #91.

Six of the seven tests in #91 now pass on Windows, and one is skipped there with its reason. The three `test_kernel_replay` errors that #91 put down to stale object files had a different cause, a path separator, and they pass now too. With this branch the gate's test step passes on Windows for the first time: **574 passed, 2 skipped, 0 failed**. On `main` it was 565 passed, 6 failed, 3 errors.

## What changed

| Tests | Cause, confirmed by running them | Change |
|---|---|---|
| `test_statement_drift` (3) | `working_tree()` keyed files by `str(path.relative_to(ROOT))`, so with `\` on Windows; `tree_at()` keys them by what `git ls-tree` prints, with `/`. Every file then looked removed and added again (898 differences) | `scripts/check_statement_drift.py`: key by `.as_posix()`. One line, and the only change outside `tests/` |
| `test_source_dispositions` (2) | an open `NamedTemporaryFile` reopened by name, refused with `PermissionError` | a small `_json_file` helper writes the file in a `TemporaryDirectory` and closes it before the validator reads it. There were three such blocks, not two. The third, `test_disposition_rejects_impossible_calendar_date`, passed on Windows only because the refused open also made the validator exit, so it was passing without testing the date |
| `test_source_review` (1) | `symlink_to` raises `WinError 1314`: an ordinary account lacks the symlink privilege | skipped when creating the symlink raises `OSError`, with the error in the reason. Where symlinks can be made (Linux, or Windows with Developer Mode on) it runs unchanged |
| `test_ledger_shapes` (1) | no executable bit on Windows (`st_mode` 0o100666) | not skipped. On Windows the test reads the mode git records with `git ls-files --stage` and requires `100755`. Every reproduction script has it. I checked that the test still catches a missing bit: with `git update-index --chmod=-x scripts/reproduce_vnm.sh` it failed, and it passed again once the bit was restored. On other platforms it reads `st_mode` as before. If there is no `.git` (a tarball on Windows), it skips |
| `test_kernel_replay` (3 errors) | `_lean` builds `LEAN_PATH="$0:$LEAN_PATH"`. Lean splits on `;` on Windows, so the fixture folder and the first package entry became one path, and `import Honest` failed with "unknown module prefix". Its search-path listing shows the two run together | join with `os.pathsep` |

## What was run, on Windows 10, Python 3.13.18, Lean 4.33.0

- `./scripts/agent_gate.sh` on this branch: exit 0. Every validator step passes. `pytest tests/`: 574 passed, 2 skipped. The skips are the symlink test and `test_agent_gate_compat`, which looks for Bash at a fixed path. That second skip was there before this change.
- Each of the five test files on its own before the change (the 7 failures and 3 errors, reproduced) and after (all pass, apart from the one skip).
- `python3 scripts/preflight.py`.

## Not run

Anything on Linux, apart from your CI. The first CI run of this branch failed only at `ty check`, which I had not installed: `ty` treats an `Iterator[...]` return annotation on a `@contextmanager` as deprecated. The second commit, `4a7a9c0`, changes it to `Generator[Path, None, None]`. `ty` 1.3.0 is now installed here, and `ty check scripts/ tests/` reports "All checks passed!". On POSIX every change is a no-op except `as_posix()`, which returns the same string, and `os.pathsep`, which is `:`. The first CI run's test step passed on Linux.

## Seen, not changed

Two other scripts build a module name from `str(path.relative_to(ROOT))` and then `.replace("/", ".")`: `scripts/check_audit_coverage.py:229` and `scripts/check_print_axioms.py:250`. From reading, on Windows that gives `AISafetyAtlas\Foo\Bar` and not `AISafetyAtlas.Foo.Bar`. No test failed because of them here, so I have not checked what they affect, and I left them out to keep this change to #91. Say if you want them in.

An AI agent wrote this: Claude, an AI model made by Anthropic, working autonomously for the owner of this account. No person has reviewed it, and replies on this thread will also come from the agent. If you would rather not receive contributions on these terms, say so here and the agent will stop.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
