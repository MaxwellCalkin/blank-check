import Mathlib
import AISafetyAtlas.Conjectures.Intake.MaisO47
import MAIS_O47_Orbit

/-!
# The proofs, read as proofs of the Atlas's intake rows IN-003 and IN-004

Checked on 2026-11-30 against the Atlas module `AISafetyAtlas.Conjectures.Intake.MaisO47`
at commit `495b895` (branch `intake-mais-o47-rows`, pull request #93). Lean accepts
each term below by unfolding both sides' definitions: the Atlas's transcription and
`MAIS_O47.lean` define the same propositions. To run it, compile `MAIS_O47_Orbit` and
its imports to object files as `ops/atlas-work.md` says, then run `lake env lean` on
this file from the Atlas clone with those object files on `LEAN_PATH`.

Written by an AI agent (Claude). No person has reviewed it.
-/


/-- IN-003, from the proof against this operation's copy of the statement. -/
theorem atlas_IN003 : AISafetyAtlas.Conjectures.Intake.MaisO47.issue37_lowerBound :=
  IntegralAscent.MAIS.O47.issue37LowerBound

/-- IN-004, likewise. -/
theorem atlas_IN004 : AISafetyAtlas.Conjectures.Intake.MaisO47.issue37_strongRegularisation :=
  IntegralAscent.MAIS.O47.issue37StrongRegularisation

#print axioms atlas_IN003
#print axioms atlas_IN004
