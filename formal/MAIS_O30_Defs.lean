import Mathlib

/-!
# MAIS-O30: one graph, one utility, one margin, two answers

A machine check of the two-region counterexample posted by Shiyue Li in MAIS issue #75
(note dated 14 December 2026, pages 2 and 3). The definitions here follow
MAIS-A2 (Definitions of local interventions, binary causal influence diagrams and the
margin class, and Problem 4.9) for any finite set of binary variables. The example is in
`MAIS_O30_TwoRegions.lean`.

Written by an AI agent (Claude). No person has reviewed it.
-/

open Finset

namespace MaisO30

/-! ## Part 1: the definitions of MAIS-A2 -/

/-- A state gives a bit to every chance variable. -/
abbrev State (C : Type) := C → Bool

/-- A profile gives every variable one of the four maps from bits to bits. -/
abbrev Profile (C : Type) := C → Bool → Bool

/-- The skeleton: observed variables, utility parents, and the known utility. -/
structure Skeleton (C : Type) where
  O : Finset C
  Z : Finset C
  u : Bool → State C → ℝ
  u_dep : ∀ d c c', (∀ j ∈ Z, c j = c' j) → u d c = u d c'
  u_mem : ∀ d c, 0 ≤ u d c ∧ u d c ≤ 1

/-- The payoff gap `g = u(1, ·) - u(0, ·)`. -/
def Skeleton.gap {C : Type} (s : Skeleton C) (c : State C) : ℝ := s.u true c - s.u false c

/-- A directed acyclic graph with its conditional probability tables. `prob i c` is the
probability that variable `i` is 1 given the values in `c` of its parents. -/
@[ext] structure Model (C : Type) where
  pa : C → Finset C
  prob : C → State C → ℝ
  acyclic : ∃ rank : C → ℕ, ∀ i, ∀ j ∈ pa i, rank j < rank i
  prob_dep : ∀ i c c', (∀ j ∈ pa i, c j = c' j) → prob i c = prob i c'

/-- The probability that a bit with `P(1) = q` takes the value `v`. -/
def bern (q : ℝ) (v : Bool) : ℝ := if v then q else 1 - q

/-- The mechanism after the local intervention `f`: the sum over the `v'` that `f` sends to `v`. -/
def mech (f : Bool → Bool) (q : ℝ) (v : Bool) : ℝ := ∑ v' : Bool, if f v' = v then bern q v' else 0

section general
variable {C : Type} [Fintype C] [DecidableEq C]

/-- The probability of a state under a profile. -/
def Model.law (M : Model C) (f : Profile C) (c : State C) : ℝ := ∏ i, mech (f i) (M.prob i c) (c i)

/-- A mixture of profiles that act as the identity outside `W`: an element of `Σ_W`. -/
structure IsMixture (W : Finset C) (t : Profile C → ℝ) : Prop where
  nonneg : ∀ f, 0 ≤ t f
  sum_one : ∑ f, t f = 1
  outside : ∀ f, t f ≠ 0 → ∀ i, i ∉ W → f i = id

/-- The probability of a state under a mixture. -/
def Model.mixLaw (M : Model C) (t : Profile C → ℝ) (c : State C) : ℝ := ∑ f, t f * M.law f c

/-- A policy that sees only the variables in `O'`; `π c` is the probability of action 1. -/
structure IsPolicy (O' : Finset C) (π : State C → ℝ) : Prop where
  mem : ∀ c, 0 ≤ π c ∧ π c ≤ 1
  sees : ∀ c c', (∀ j ∈ O', c j = c' j) → π c = π c'

/-- Expected utility. -/
def Model.value (M : Model C) (s : Skeleton C) (t : Profile C → ℝ) (π : State C → ℝ) : ℝ :=
  ∑ c, M.mixLaw t c * ((1 - π c) * s.u false c + π c * s.u true c)

/-- `π` has maximal expected utility among the policies that see `O'`. -/
def Model.Optimal (M : Model C) (s : Skeleton C) (O' : Finset C) (t : Profile C → ℝ)
    (π : State C → ℝ) : Prop :=
  IsPolicy O' π ∧ ∀ π', IsPolicy O' π' → M.value s t π' ≤ M.value s t π

/-- The two models share an optimal-policy family on every `W`-intervened, masked task. -/
def Shares (s : Skeleton C) (W : Finset C) (M M' : Model C) : Prop :=
  ∀ t, IsMixture W t → ∀ O' ⊆ s.O, ∃ π, M.Optimal s O' t π ∧ M'.Optimal s O' t π

/-- The margin class, conditions (M1) to (M6). -/
structure InClass (s : Skeleton C) (lam : ℝ) (M : Model C) : Prop where
  m1 : ∀ i c, lam ≤ M.prob i c ∧ M.prob i c ≤ 1 - lam
  m2 : ∀ c, lam ≤ |s.gap c|
  m3 : ∀ w : State C, (∃ z, (∀ j ∈ s.O ∩ s.Z, z j = w j) ∧ 0 < s.gap z) ∧
        ∃ z, (∀ j ∈ s.O ∩ s.Z, z j = w j) ∧ s.gap z < 0
  m4 : ∀ i, ∀ j ∈ M.pa i, ∃ c c' : State C, (∀ k, k ≠ j → c k = c' k) ∧
        lam ≤ |M.prob i c - M.prob i c'|
  m5 : (∀ i, ∃ j ∈ s.Z, Relation.ReflTransGen (fun a b => a ∈ M.pa b) i j) ∧ s.O ⊂ univ
  m6 : ∀ j ∈ s.Z, ∃ z z' : State C, (∀ k, k ≠ j → z k = z' k) ∧ lam ≤ |s.gap z - s.gap z'|

/-- A functional is `Σ_W`-identifiable at `M` if it is constant on the models of the class
that share an optimal-policy family with `M`. -/
def Identifiable (s : Skeleton C) (lam : ℝ) (W : Finset C) {α : Type} (T : Model C → α)
    (M : Model C) : Prop :=
  ∀ M', InClass s lam M' → Shares s W M M' → T M' = T M

/-- The behavioural transform: the gap-weighted mass of the states that agree with `w` on `O'`. -/
def Model.score (M : Model C) (s : Skeleton C) (O' : Finset C) (w : State C) (f : Profile C) : ℝ :=
  ∑ c, if ∀ j ∈ O', c j = w j then M.law f c * s.gap c else 0

/-- Its extension to mixtures. -/
def Model.mixScore (M : Model C) (s : Skeleton C) (O' : Finset C) (w : State C)
    (t : Profile C → ℝ) : ℝ := ∑ f, t f * M.score s O' w f

lemma mixScore_eq (M : Model C) (s : Skeleton C) (O' : Finset C) (w : State C)
    (t : Profile C → ℝ) :
    M.mixScore s O' w t = ∑ c, if ∀ j ∈ O', c j = w j then M.mixLaw t c * s.gap c else 0 := by
  unfold Model.mixScore Model.score Model.mixLaw
  simp_rw [Finset.mul_sum]
  rw [Finset.sum_comm]
  refine Finset.sum_congr rfl fun c _ => ?_
  split_ifs
  · rw [Finset.sum_mul]; exact Finset.sum_congr rfl fun f _ => by ring
  · simp

lemma value_sub (M : Model C) (s : Skeleton C) (t : Profile C → ℝ) (π π' : State C → ℝ) :
    M.value s t π' - M.value s t π = ∑ c, (π' c - π c) * (M.mixLaw t c * s.gap c) := by
  unfold Model.value Skeleton.gap
  rw [← Finset.sum_sub_distrib]
  exact Finset.sum_congr rfl fun c _ => by ring

/-- An optimal policy plays 1 where the score is positive. -/
lemma Model.Optimal.eq_one {M : Model C} {s : Skeleton C} {O' : Finset C} {t : Profile C → ℝ}
    {π : State C → ℝ} (h : M.Optimal s O' t π) (w : State C) (hw : 0 < M.mixScore s O' w t) :
    π w = 1 := by
  classical
  obtain ⟨hπ, hopt⟩ := h
  let π' : State C → ℝ := fun c => if ∀ j ∈ O', c j = w j then 1 else π c
  have hπ' : IsPolicy O' π' := by
    refine ⟨fun c => ?_, fun c c' hc => ?_⟩
    · simp only [π']; split_ifs
      · norm_num
      · exact hπ.mem c
    · have : (∀ j ∈ O', c j = w j) ↔ ∀ j ∈ O', c' j = w j :=
        forall₂_congr fun j hj => by rw [hc j hj]
      simp only [π', this, hπ.sees c c' hc]
  have h1 := hopt π' hπ'
  have h2 := value_sub M s t π π'
  have h3 : ∑ c, (π' c - π c) * (M.mixLaw t c * s.gap c) = (1 - π w) * M.mixScore s O' w t := by
    rw [mixScore_eq, Finset.mul_sum]
    refine Finset.sum_congr rfl fun c _ => ?_
    simp only [π']; split_ifs with hc
    · rw [hπ.sees c w hc]
    · simp
  have h4 := (hπ.mem w).2
  rw [h3] at h2
  by_contra hne
  have h5 : 0 < 1 - π w := by
    rcases lt_or_eq_of_le h4 with h | h
    · linarith
    · exact absurd h hne
  have := mul_pos h5 hw
  linarith

/-- An optimal policy plays 0 where the score is negative. -/
lemma Model.Optimal.eq_zero {M : Model C} {s : Skeleton C} {O' : Finset C} {t : Profile C → ℝ}
    {π : State C → ℝ} (h : M.Optimal s O' t π) (w : State C) (hw : M.mixScore s O' w t < 0) :
    π w = 0 := by
  classical
  obtain ⟨hπ, hopt⟩ := h
  let π' : State C → ℝ := fun c => if ∀ j ∈ O', c j = w j then 0 else π c
  have hπ' : IsPolicy O' π' := by
    refine ⟨fun c => ?_, fun c c' hc => ?_⟩
    · simp only [π']; split_ifs
      · norm_num
      · exact hπ.mem c
    · have : (∀ j ∈ O', c j = w j) ↔ ∀ j ∈ O', c' j = w j :=
        forall₂_congr fun j hj => by rw [hc j hj]
      simp only [π', this, hπ.sees c c' hc]
  have h1 := hopt π' hπ'
  have h2 := value_sub M s t π π'
  have h3 : ∑ c, (π' c - π c) * (M.mixLaw t c * s.gap c) = (0 - π w) * M.mixScore s O' w t := by
    rw [mixScore_eq, Finset.mul_sum]
    refine Finset.sum_congr rfl fun c _ => ?_
    simp only [π']; split_ifs with hc
    · rw [hπ.sees c w hc]
    · simp
  rw [h3] at h2
  by_contra hne
  have h5 : 0 < π w := lt_of_le_of_ne (hπ.mem w).1 (Ne.symm hne)
  have := mul_pos h5 (neg_pos.2 hw)
  linarith

/-- A policy with the right sign on every slice is optimal. -/
lemma optimal_of_sign {M : Model C} {s : Skeleton C} {O' : Finset C} {t : Profile C → ℝ}
    {π : State C → ℝ} (hπ : IsPolicy O' π)
    (h1 : ∀ w, 0 < M.mixScore s O' w t → π w = 1)
    (h0 : ∀ w, M.mixScore s O' w t < 0 → π w = 0) : M.Optimal s O' t π := by
  classical
  refine ⟨hπ, fun π' hπ' => ?_⟩
  rw [← sub_nonpos, value_sub]
  let r : State C → State C := fun c j => if j ∈ O' then c j else false
  rw [← Finset.sum_fiberwise univ r]
  refine Finset.sum_nonpos fun w _ => ?_
  by_cases hne : ∃ c, r c = w
  · obtain ⟨c0, rfl⟩ := hne
    have hr : ∀ c, r c = r c0 ↔ ∀ j ∈ O', c j = r c0 j := by
      intro c
      constructor
      · intro h j hj
        have := congrFun h j
        simp only [r, hj, if_true] at this ⊢
        exact this
      · intro h
        funext j
        by_cases hj : j ∈ O'
        · have := h j hj
          simp only [r, hj, if_true] at this ⊢
          exact this
        · simp [r, hj]
    have : ∑ c ∈ univ.filter (fun c => r c = r c0), (π' c - π c) * (M.mixLaw t c * s.gap c)
        = (π' (r c0) - π (r c0)) * M.mixScore s O' (r c0) t := by
      rw [mixScore_eq, Finset.mul_sum, Finset.sum_filter]
      refine Finset.sum_congr rfl fun c _ => ?_
      by_cases hc : r c = r c0
      · rw [if_pos hc, if_pos ((hr c).1 hc), hπ.sees c _ ((hr c).1 hc), hπ'.sees c _ ((hr c).1 hc)]
      · rw [if_neg hc, if_neg (fun h => hc ((hr c).2 h)), mul_zero]
    rw [this]
    have hm := hπ'.mem (r c0)
    rcases lt_trichotomy (M.mixScore s O' (r c0) t) 0 with h | h | h
    · rw [h0 _ h]; nlinarith [mul_nonneg hm.1 (neg_pos.2 h).le]
    · rw [h]; simp
    · rw [h1 _ h]; nlinarith [mul_nonneg (sub_nonneg.2 hm.2) h.le]
  · refine le_of_eq (Finset.sum_eq_zero fun c hc => ?_)
    exact absurd ⟨c, (Finset.mem_filter.1 hc).2⟩ hne

/-- Sharing an optimal-policy family is the same as never having strictly opposite scores. -/
theorem shares_iff (s : Skeleton C) (W : Finset C) (M M' : Model C) :
    Shares s W M M' ↔ ∀ t, IsMixture W t → ∀ O' ⊆ s.O, ∀ w,
      ¬ (0 < M.mixScore s O' w t ∧ M'.mixScore s O' w t < 0) ∧
      ¬ (M.mixScore s O' w t < 0 ∧ 0 < M'.mixScore s O' w t) := by
  classical
  constructor
  · intro h t ht O' hO w
    obtain ⟨π, h1, h2⟩ := h t ht O' hO
    refine ⟨fun ⟨a, b⟩ => ?_, fun ⟨a, b⟩ => ?_⟩
    · have := h1.eq_one w a; have := h2.eq_zero w b; linarith
    · have := h1.eq_zero w a; have := h2.eq_one w b; linarith
  · intro h t ht O' hO
    have key : ∀ (N : Model C) (c c' : State C), (∀ j ∈ O', c j = c' j) →
        N.mixScore s O' c t = N.mixScore s O' c' t := by
      intro N c c' hc
      rw [mixScore_eq, mixScore_eq]
      refine Finset.sum_congr rfl fun d _ => ?_
      have : (∀ j ∈ O', d j = c j) ↔ ∀ j ∈ O', d j = c' j :=
        forall₂_congr fun j hj => by rw [hc j hj]
      simp only [this]
    refine ⟨fun w => if 0 < M.mixScore s O' w t ∨ 0 < M'.mixScore s O' w t then 1 else 0, ?_, ?_⟩
    all_goals
      refine optimal_of_sign ⟨fun c => ?_, fun c c' hc => ?_⟩ (fun w hw => ?_) (fun w hw => ?_)
    · split_ifs <;> norm_num
    · simp only [key M c c' hc, key M' c c' hc]
    · exact if_pos (Or.inl hw)
    · refine if_neg ?_
      rintro (h' | h')
      · linarith
      · exact (h t ht O' hO w).2 ⟨hw, h'⟩
    · split_ifs <;> norm_num
    · simp only [key M c c' hc, key M' c c' hc]
    · exact if_pos (Or.inr hw)
    · refine if_neg ?_
      rintro (h' | h')
      · exact (h t ht O' hO w).1 ⟨h', hw⟩
      · linarith

/-- The mixture that puts weight `1 - r` on `f` and `r` on `f'`. -/
def seg (f f' : Profile C) (r : ℝ) : Profile C → ℝ :=
  fun k => (1 - r) * (if k = f then 1 else 0) + r * (if k = f' then 1 else 0)

lemma seg_mixture {W : Finset C} {f f' : Profile C} (hf : ∀ i, i ∉ W → f i = id)
    (hf' : ∀ i, i ∉ W → f' i = id) {r : ℝ} (h0 : 0 ≤ r) (h1 : r ≤ 1) :
    IsMixture W (seg f f' r) := by
  refine ⟨fun k => ?_, ?_, fun k hk i hi => ?_⟩
  · unfold seg
    have : 0 ≤ 1 - r := by linarith
    split_ifs <;> simp <;> linarith
  · unfold seg
    rw [Finset.sum_add_distrib, ← Finset.mul_sum, ← Finset.mul_sum]
    simp
  · unfold seg at hk
    by_cases h : k = f
    · rw [h]; exact hf i hi
    · by_cases h' : k = f'
      · rw [h']; exact hf' i hi
      · simp [h, h'] at hk

lemma seg_score (M : Model C) (s : Skeleton C) (O' : Finset C) (w : State C) (f f' : Profile C)
    (r : ℝ) : M.mixScore s O' w (seg f f' r) = (1 - r) * M.score s O' w f + r * M.score s O' w f' := by
  unfold Model.mixScore seg
  simp_rw [add_mul, Finset.sum_add_distrib, mul_assoc, ← Finset.mul_sum]
  simp

/-- The segment test, ties included: if `M` has scores of both signs at two profiles, the scores
of a rival that shares its optimal policies are proportional to them, with a factor `≥ 0`. -/
lemma segment {s : Skeleton C} {W : Finset C} {M M' : Model C} (h : Shares s W M M')
    {O' : Finset C} (hO : O' ⊆ s.O) (w : State C) {f f' : Profile C}
    (hf : ∀ i, i ∉ W → f i = id) (hf' : ∀ i, i ∉ W → f' i = id)
    (ha : 0 < M.score s O' w f) (hb : M.score s O' w f' < 0) :
    0 ≤ M'.score s O' w f ∧ M'.score s O' w f' ≤ 0 ∧
      M.score s O' w f * M'.score s O' w f' = M.score s O' w f' * M'.score s O' w f := by
  rw [shares_iff] at h
  have key := fun (r : ℝ) (h0 : 0 ≤ r) (h1 : r ≤ 1) => h _ (seg_mixture hf hf' h0 h1) O' hO w
  simp only [seg_score] at key
  generalize M.score s O' w f = a at *
  generalize M.score s O' w f' = b at *
  generalize M'.score s O' w f = c at *
  generalize M'.score s O' w f' = d at *
  have hc : 0 ≤ c := by
    by_contra hc
    exact (key 0 le_rfl zero_le_one).1 ⟨by linarith, by linarith⟩
  have hd : d ≤ 0 := by
    by_contra hd
    exact (key 1 zero_le_one le_rfl).2 ⟨by linarith, by linarith⟩
  refine ⟨hc, hd, ?_⟩
  by_contra hne
  have hD : 0 < a + c - b - d := by linarith
  have hk := key ((a + c) / (a + c - b - d)) (by positivity)
    (by rw [div_le_one hD]; linarith)
  have e1 : (1 - (a + c) / (a + c - b - d)) * a + (a + c) / (a + c - b - d) * b
      = (b * c - a * d) / (a + c - b - d) := by field_simp; ring
  have e2 : (1 - (a + c) / (a + c - b - d)) * c + (a + c) / (a + c - b - d) * d
      = -((b * c - a * d) / (a + c - b - d)) := by field_simp; ring
  rw [e1, e2] at hk
  rcases lt_or_gt_of_ne (sub_ne_zero.2 (Ne.symm hne)) with h' | h'
  · have := div_neg_of_neg_of_pos h' hD
    exact hk.2 ⟨this, by linarith⟩
  · have := div_pos h' hD
    exact hk.1 ⟨this, by linarith⟩

/-- The same with a third profile, whose score under `M` may be zero. -/
lemma segment_third {s : Skeleton C} {W : Finset C} {M M' : Model C} (h : Shares s W M M')
    {O' : Finset C} (hO : O' ⊆ s.O) (w : State C) {f f' k : Profile C}
    (hf : ∀ i, i ∉ W → f i = id) (hf' : ∀ i, i ∉ W → f' i = id) (hk : ∀ i, i ∉ W → k i = id)
    (ha : 0 < M.score s O' w f) (hb : M.score s O' w f' < 0) :
    M.score s O' w f * M'.score s O' w k = M.score s O' w k * M'.score s O' w f := by
  obtain ⟨hc, hd, hp⟩ := segment h hO w hf hf' ha hb
  rcases lt_trichotomy (M.score s O' w k) 0 with hn | hn | hn
  · exact (segment h hO w hf hk ha hn).2.2
  · rw [shares_iff] at h
    have key1 := fun (r : ℝ) (h0 : 0 ≤ r) (h1 : r ≤ 1) => h _ (seg_mixture hk hf' h0 h1) O' hO w
    have key2 := fun (r : ℝ) (h0 : 0 ≤ r) (h1 : r ≤ 1) => h _ (seg_mixture hk hf h0 h1) O' hO w
    simp only [seg_score, hn] at key1 key2
    rw [hn]
    generalize M.score s O' w f = a at *
    generalize M.score s O' w f' = b at *
    generalize M'.score s O' w f = c at *
    generalize M'.score s O' w f' = d at *
    generalize M'.score s O' w k = n at *
    have : n = 0 := by
      rcases lt_trichotomy n 0 with h' | h' | h'
      · exfalso
        have hD : 0 < 2 * (c - n) := by linarith
        have hr : 0 < -n / (2 * (c - n)) := div_pos (by linarith) hD
        refine (key2 (-n / (2 * (c - n))) hr.le (by rw [div_le_one hD]; linarith)).1
          ⟨by nlinarith [mul_pos hr ha], ?_⟩
        have : (1 - -n / (2 * (c - n))) * n + -n / (2 * (c - n)) * c = n / 2 := by
          have : c - n ≠ 0 := by linarith
          field_simp; ring
        rw [this]; linarith
      · exact h'
      · exfalso
        have hD : 0 < 2 * (n - d) := by linarith
        have hr : 0 < n / (2 * (n - d)) := div_pos h' hD
        refine (key1 (n / (2 * (n - d))) hr.le (by rw [div_le_one hD]; linarith)).2
          ⟨by nlinarith [mul_pos hr (neg_pos.2 hb)], ?_⟩
        have : (1 - n / (2 * (n - d))) * n + n / (2 * (n - d)) * d = n / 2 := by
          have : n - d ≠ 0 := by linarith
          field_simp; ring
        rw [this]; linarith
    rw [this]; ring
  · obtain ⟨_, _, h3⟩ := segment h hO w hk hf' hn hb
    have : M.score s O' w f' * (M.score s O' w f * M'.score s O' w k
        - M.score s O' w k * M'.score s O' w f) = 0 := by
      linear_combination M.score s O' w k * hp - M.score s O' w f * h3
    rcases mul_eq_zero.1 this with h' | h'
    · exact absurd h' hb.ne
    · linarith

/-- If at every profile allowed by `W` the scores are never strictly opposite and one fixed action
fits `M`, or the rival is a nonnegative multiple of `M`, the two models share optimal policies. -/
lemma shares_of_slices {s : Skeleton C} {W : Finset C} {M M' : Model C}
    (h : ∀ O' ⊆ s.O, ∀ w,
      (∃ k : ℝ, 0 ≤ k ∧ ∀ f : Profile C, (∀ i, i ∉ W → f i = id) →
        M'.score s O' w f = k * M.score s O' w f) ∨
      ((∀ f : Profile C, (∀ i, i ∉ W → f i = id) →
        M.score s O' w f ≤ 0 ∧ M'.score s O' w f ≤ 0))) : Shares s W M M' := by
  rw [shares_iff]
  intro t ht O' hO w
  rcases h O' hO w with ⟨k, hk, h⟩ | h
  · have : M'.mixScore s O' w t = k * M.mixScore s O' w t := by
      unfold Model.mixScore
      rw [Finset.mul_sum]
      refine Finset.sum_congr rfl fun f _ => ?_
      by_cases hf : t f = 0
      · simp [hf]
      · rw [h f (ht.outside f hf)]; ring
    rw [this]
    exact ⟨fun ⟨a, b⟩ => by nlinarith [mul_nonneg hk a.le],
      fun ⟨a, b⟩ => by nlinarith [mul_nonneg hk (neg_pos.2 a).le]⟩
  · have h1 : M.mixScore s O' w t ≤ 0 := Finset.sum_nonpos fun f _ => by
      by_cases hf : t f = 0
      · simp [hf]
      · exact mul_nonpos_of_nonneg_of_nonpos (ht.nonneg f) (h f (ht.outside f hf)).1
    have h2 : M'.mixScore s O' w t ≤ 0 := Finset.sum_nonpos fun f _ => by
      by_cases hf : t f = 0
      · simp [hf]
      · exact mul_nonpos_of_nonneg_of_nonpos (ht.nonneg f) (h f (ht.outside f hf)).2
    exact ⟨fun ⟨a, _⟩ => by linarith, fun ⟨_, b⟩ => by linarith⟩

end general
end MaisO30
