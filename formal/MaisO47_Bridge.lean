import Mathlib
import AISafetyAtlas.Conjectures.Intake.MaisO47
import MAIS_O47_Orbit
import MAIS_O47_Witness
import MAIS_O47_TwoOrbits

/-!
# The proofs, read as proofs of the Atlas's intake rows IN-001, IN-003, IN-004, IN-005 and IN-006, and a disproof of IN-002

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

/-- IN-006, issue #37's boxed witness (added 2026-12-01). -/
theorem atlas_IN006 : AISafetyAtlas.Conjectures.Intake.MaisO47.issue37_witness :=
  IntegralAscent.MAIS.O47.issue37Witness

/-- IN-005, issue #37's Section 2: two orbits of minimisers at `(2, 1, 0)` (added 2026-12-02). -/
theorem atlas_IN005 : AISafetyAtlas.Conjectures.Intake.MaisO47.issue37_unregularisedTwoOrbits :=
  IntegralAscent.MAIS.O47.issue37UnregularisedTwoOrbits

/-- IN-001, MAIS-O47 part (2), first branch, as transcribed from the agenda. -/
theorem atlas_IN001 : AISafetyAtlas.Conjectures.Intake.MaisO47.maisO47_partTwoWitnessExists :=
  IntegralAscent.MAIS.O47.partTwoWitnessExists

/-- IN-002, the second branch, is false. -/
theorem atlas_not_IN002 : ¬ AISafetyAtlas.Conjectures.Intake.MaisO47.maisO47_partTwoNeverCreates :=
  fun h => h atlas_IN001

#print axioms atlas_IN003
#print axioms atlas_IN004
#print axioms atlas_IN006
#print axioms atlas_IN005
#print axioms atlas_IN001
#print axioms atlas_not_IN002
