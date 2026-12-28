import MAIS_O30_Defs

/-!
# MAIS-O30: the two regions

The example of MAIS issue #75: chance variables `X` (index 0) and `Y` (index 1), `X` observed,
both utility parents, margin 1/10, true graph `X → Y`. Rivals range over every model of the
margin class, on any graph.

Written by an AI agent (Claude). No person has reviewed it.
-/

open Finset

namespace MaisO30

/-- The payoff gap of the note, page 2. -/
noncomputable def g (x y : Bool) : ℝ :=
  if x then (if y then -7/10 else 2/5) else (if y then 2/5 else -4/5)

/-- The skeleton of the note. -/
noncomputable def sk : Skeleton (Fin 2) where
  O := {0}
  Z := univ
  u := fun d c => if d then (1 + g (c 0) (c 1)) / 2 else (1 - g (c 0) (c 1)) / 2
  u_dep := fun d c c' h => by rw [h 0 (mem_univ _), h 1 (mem_univ _)]
  u_mem := fun d c => by
    cases d <;> cases c 0 <;> cases c 1 <;> norm_num [g]

lemma gap_eq (c : State (Fin 2)) : sk.gap c = g (c 0) (c 1) := by
  simp only [Skeleton.gap, sk, if_true, Bool.false_eq_true, if_false]; ring

/-- The true model: graph `X → Y`, `P(X=1) = p`, `P(Y=1 | X=0) = b0`, `P(Y=1 | X=1) = b1`. -/
def mk (p b0 b1 : ℝ) : Model (Fin 2) where
  pa := ![∅, {0}]
  prob := ![fun _ => p, fun c => if c 0 then b1 else b0]
  acyclic := ⟨![0, 1], fun i j h => by fin_cases i <;> simp_all⟩
  prob_dep := fun i c c' h => by fin_cases i <;> simp_all

/-- The rival with no edge. -/
def mkE (p q : ℝ) : Model (Fin 2) where
  pa := fun _ => ∅
  prob := ![fun _ => p, fun _ => q]
  acyclic := ⟨fun _ => 0, fun i j h => by simp at h⟩
  prob_dep := fun i c c' _ => by fin_cases i <;> rfl

/-! ### The margin class for these models -/

lemma skeleton_margins : (∀ c, (1/10 : ℝ) ≤ |sk.gap c|) ∧
    (∀ w : State (Fin 2), (∃ z, (∀ j ∈ sk.O ∩ sk.Z, z j = w j) ∧ 0 < sk.gap z) ∧
      ∃ z, (∀ j ∈ sk.O ∩ sk.Z, z j = w j) ∧ sk.gap z < 0) ∧
    (∀ j ∈ sk.Z, ∃ z z' : State (Fin 2), (∀ k, k ≠ j → z k = z' k) ∧
      (1/10 : ℝ) ≤ |sk.gap z - sk.gap z'|) := by
  refine ⟨fun c => ?_, fun w => ?_, fun j _ => ?_⟩
  · rw [gap_eq, le_abs]; cases c 0 <;> cases c 1 <;> norm_num [g]
  · have hO : ∀ (y : Bool), ∀ j ∈ sk.O ∩ sk.Z, (![w 0, y] : State (Fin 2)) j = w j := by
      intro y j hj
      have : j = 0 := by simpa [sk] using hj
      subst this; rfl
    cases h : w 0
    · exact ⟨⟨_, hO true, by rw [gap_eq]; norm_num [g, h]⟩,
        ⟨_, hO false, by rw [gap_eq]; norm_num [g, h]⟩⟩
    · exact ⟨⟨_, hO false, by rw [gap_eq]; norm_num [g, h]⟩,
        ⟨_, hO true, by rw [gap_eq]; norm_num [g, h]⟩⟩
  · fin_cases j
    · refine ⟨![false, false], ![true, false], fun k hk => ?_, ?_⟩
      · fin_cases k <;> simp_all
      · rw [gap_eq, gap_eq, le_abs]; norm_num [g]
    · refine ⟨![false, false], ![false, true], fun k hk => ?_, ?_⟩
      · fin_cases k <;> simp_all
      · rw [gap_eq, gap_eq, le_abs]; norm_num [g]

lemma m5_all (M : Model (Fin 2)) :
    (∀ i, ∃ j ∈ sk.Z, Relation.ReflTransGen (fun a b => a ∈ M.pa b) i j) ∧ sk.O ⊂ univ :=
  ⟨fun i => ⟨i, mem_univ _, .refl⟩, by
    rw [Finset.ssubset_univ_iff]; intro h
    have : (1 : Fin 2) ∈ sk.O := h ▸ mem_univ _
    simp [sk] at this⟩

/-- `mk p b0 b1` is in the class exactly when its entries and its edge respect the margin. -/
theorem mk_inClass_iff (p b0 b1 : ℝ) : InClass sk (1/10) (mk p b0 b1) ↔
    (1/10 ≤ p ∧ p ≤ 9/10) ∧ (1/10 ≤ b0 ∧ b0 ≤ 9/10) ∧ (1/10 ≤ b1 ∧ b1 ≤ 9/10) ∧
      1/10 ≤ |b0 - b1| := by
  constructor
  · intro h
    have h0 := h.m1 0 ![false, false]
    have h1 := h.m1 1 ![false, false]
    have h2 := h.m1 1 ![true, false]
    obtain ⟨c, c', _, h3⟩ := h.m4 1 0 (by simp [mk])
    simp only [mk, Matrix.cons_val_zero, Matrix.cons_val_one, if_true, Bool.false_eq_true,
      if_false] at h0 h1 h2 h3
    refine ⟨⟨h0.1, by linarith [h0.2]⟩, ⟨h1.1, by linarith [h1.2]⟩, ⟨h2.1, by linarith [h2.2]⟩, ?_⟩
    cases hc : c 0 <;> cases hc' : c' 0 <;> simp [hc, hc'] at h3
    · norm_num at h3
    · norm_num at h3 ⊢; exact h3
    · rw [abs_sub_comm]; norm_num at h3 ⊢; exact h3
    · norm_num at h3
  · rintro ⟨hp, h0, h1, he⟩
    obtain ⟨m2, m3, m6⟩ := skeleton_margins
    refine ⟨fun i c => ?_, m2, m3, fun i j hj => ?_, m5_all _, m6⟩
    · fin_cases i
      · exact ⟨hp.1, by simp only [mk]; norm_num; linarith [hp.2]⟩
      · simp only [mk]
        cases hc : c 0 <;> simp [hc] <;> constructor <;> linarith [h0.1, h0.2, h1.1, h1.2]
    · fin_cases i
      · simp [mk] at hj
      · have : j = 0 := by simpa [mk] using hj
        subst this
        refine ⟨![false, false], ![true, false], fun k hk => ?_, ?_⟩
        · fin_cases k <;> simp_all
        · simpa [mk] using he

lemma mkE_inClass {p q : ℝ} (hp : 1/10 ≤ p ∧ p ≤ 9/10) (hq : 1/10 ≤ q ∧ q ≤ 9/10) :
    InClass sk (1/10) (mkE p q) := by
  obtain ⟨m2, m3, m6⟩ := skeleton_margins
  refine ⟨fun i c => ?_, m2, m3, fun i j hj => by simp [mkE] at hj, m5_all _, m6⟩
  fin_cases i <;> simp only [mkE] <;> norm_num <;> constructor <;> linarith [hp.1, hp.2, hq.1, hq.2]

/-! ### Any model on two variables, by its four numbers -/

lemma not_self (M : Model (Fin 2)) (i : Fin 2) : i ∉ M.pa i := by
  obtain ⟨r, hr⟩ := M.acyclic
  exact fun h => lt_irrefl _ (hr i i h)

lemma not_both (M : Model (Fin 2)) : ¬ ((1 : Fin 2) ∈ M.pa 0 ∧ (0 : Fin 2) ∈ M.pa 1) := by
  obtain ⟨r, hr⟩ := M.acyclic
  exact fun ⟨h, h'⟩ => lt_asymm (hr _ _ h) (hr _ _ h')

/-- `P(X = 1)` when `Y`, if it is a parent, has value `y`. -/
def Model.a (M : Model (Fin 2)) (y : Bool) : ℝ := M.prob 0 ![false, y]
/-- `P(Y = 1)` when `X`, if it is a parent, has value `x`. -/
def Model.b (M : Model (Fin 2)) (x : Bool) : ℝ := M.prob 1 ![x, false]

lemma prob_zero (M : Model (Fin 2)) (c : State (Fin 2)) : M.prob 0 c = M.a (c 1) :=
  M.prob_dep _ _ _ fun j hj => by
    fin_cases j
    · exact absurd hj (not_self M 0)
    · rfl

lemma prob_one (M : Model (Fin 2)) (c : State (Fin 2)) : M.prob 1 c = M.b (c 0) :=
  M.prob_dep _ _ _ fun j hj => by
    fin_cases j
    · rfl
    · exact absurd hj (not_self M 1)

lemma a_const {M : Model (Fin 2)} (h : (1 : Fin 2) ∉ M.pa 0) : M.a false = M.a true :=
  M.prob_dep _ _ _ fun j hj => by
    fin_cases j
    · rfl
    · exact absurd hj h

lemma b_const {M : Model (Fin 2)} (h : (0 : Fin 2) ∉ M.pa 1) : M.b false = M.b true :=
  M.prob_dep _ _ _ fun j hj => by
    fin_cases j
    · exact absurd hj h
    · rfl

lemma a_edge {M : Model (Fin 2)} (hM : InClass sk (1/10) M) (h : (1 : Fin 2) ∈ M.pa 0) :
    M.a false ≠ M.a true := by
  intro he
  obtain ⟨c, c', _, h3⟩ := hM.m4 0 1 h
  rw [prob_zero, prob_zero] at h3
  have : M.a (c 1) = M.a (c' 1) := by cases c 1 <;> cases c' 1 <;> simp [he]
  rw [this] at h3; norm_num at h3

lemma model_ext {M M' : Model (Fin 2)} (h0 : (1 : Fin 2) ∈ M.pa 0 ↔ (1 : Fin 2) ∈ M'.pa 0)
    (h1 : (0 : Fin 2) ∈ M.pa 1 ↔ (0 : Fin 2) ∈ M'.pa 1) (ha : M.a = M'.a) (hb : M.b = M'.b) :
    M = M' := by
  apply Model.ext
  · funext i; ext j
    fin_cases i <;> fin_cases j
    · exact iff_of_false (not_self M 0) (not_self M' 0)
    · exact h0
    · exact h1
    · exact iff_of_false (not_self M 1) (not_self M' 1)
  · funext i c
    fin_cases i
    · exact (prob_zero M c).trans ((congrFun ha _).trans (prob_zero M' c).symm)
    · exact (prob_one M c).trans ((congrFun hb _).trans (prob_one M' c).symm)

/-! ### Scores -/

lemma sum_state (F : State (Fin 2) → ℝ) : ∑ c, F c =
    F ![false, false] + F ![false, true] + F ![true, false] + F ![true, true] := by
  rw [Fintype.sum_equiv (finTwoArrowEquiv Bool) F (fun p => F ![p.1, p.2])
    (fun c => congrArg F (by funext i; fin_cases i <;> rfl))]
  rw [Fintype.sum_prod_type]
  simp only [Fintype.sum_bool]; ring

/-- One term of a score. -/
noncomputable def Model.term (M : Model (Fin 2)) (f : Profile (Fin 2)) (x y : Bool) : ℝ :=
  mech (f 0) (M.a y) x * mech (f 1) (M.b x) y * g x y

lemma law_gap (M : Model (Fin 2)) (f : Profile (Fin 2)) (x y : Bool) :
    M.law f ![x, y] * sk.gap ![x, y] = M.term f x y := by
  rw [gap_eq]; unfold Model.law Model.term
  rw [Fin.prod_univ_two, prob_zero, prob_one]; rfl

lemma score_empty (M : Model (Fin 2)) (w : State (Fin 2)) (f : Profile (Fin 2)) :
    M.score sk ∅ w f = M.term f false false + M.term f false true + M.term f true false
      + M.term f true true := by
  unfold Model.score; rw [sum_state]
  simp only [notMem_empty, false_imp_iff, implies_true, if_true, law_gap]

lemma score_X (M : Model (Fin 2)) (w : State (Fin 2)) (f : Profile (Fin 2)) :
    M.score sk {0} w f = M.term f (w 0) false + M.term f (w 0) true := by
  unfold Model.score; rw [sum_state]
  simp only [mem_singleton, forall_eq, Matrix.cons_val_zero, law_gap]
  cases w 0 <;> simp

lemma mech_id (q : ℝ) (v : Bool) : mech id q v = bern q v := by
  cases v <;> simp [mech]

lemma mech_const (k : Bool) (q : ℝ) (v : Bool) :
    mech (fun _ => k) q v = if k = v then 1 else 0 := by
  cases v <;> cases k <;> simp [mech, bern]

lemma mech_nonneg (f : Bool → Bool) {q : ℝ} (h0 : 0 ≤ q) (h1 : q ≤ 1) (v : Bool) :
    0 ≤ mech f q v := by
  unfold mech
  refine Finset.sum_nonneg fun v' _ => ?_
  split_ifs
  · cases v' <;> simp [bern] <;> linarith
  · exact le_rfl

/-- Leave `X` alone, set `Y` to `v`. -/
def doY (v : Bool) : Profile (Fin 2) := ![id, fun _ => v]
/-- Set `X` to `v`, leave `Y` alone. -/
def doX (v : Bool) : Profile (Fin 2) := ![fun _ => v, id]
/-- Set both. -/
def doXY (v v' : Bool) : Profile (Fin 2) := ![fun _ => v, fun _ => v']
/-- No intervention. -/
def nat : Profile (Fin 2) := ![id, id]

lemma doY_ok {W : Finset (Fin 2)} (h : 1 ∈ W) (v : Bool) : ∀ i, i ∉ W → doY v i = id := by
  intro i hi; fin_cases i
  · rfl
  · exact absurd h hi
lemma doX_ok {W : Finset (Fin 2)} (h : 0 ∈ W) (v : Bool) : ∀ i, i ∉ W → doX v i = id := by
  intro i hi; fin_cases i
  · exact absurd h hi
  · rfl
lemma nat_ok (W : Finset (Fin 2)) : ∀ i, i ∉ W → nat i = id := by
  intro i _; fin_cases i <;> rfl

lemma term_doY (M : Model (Fin 2)) (v x y : Bool) :
    M.term (doY v) x y = bern (M.a y) x * (if v = y then 1 else 0) * g x y := by
  unfold Model.term doY
  simp only [Matrix.cons_val_zero, Matrix.cons_val_one, mech_id, mech_const]
lemma term_doX (M : Model (Fin 2)) (v x y : Bool) :
    M.term (doX v) x y = (if v = x then 1 else 0) * bern (M.b x) y * g x y := by
  unfold Model.term doX
  simp only [Matrix.cons_val_zero, Matrix.cons_val_one, mech_id, mech_const]
lemma term_doXY (M : Model (Fin 2)) (v v' x y : Bool) :
    M.term (doXY v v') x y = (if v = x then 1 else 0) * (if v' = y then 1 else 0) * g x y := by
  unfold Model.term doXY
  simp only [Matrix.cons_val_zero, Matrix.cons_val_one, mech_const]
lemma term_nat (M : Model (Fin 2)) (x y : Bool) :
    M.term nat x y = bern (M.a y) x * bern (M.b x) y * g x y := by
  unfold Model.term nat
  simp only [Matrix.cons_val_zero, Matrix.cons_val_one, mech_id]

lemma mk_a (p b0 b1 : ℝ) (y : Bool) : (mk p b0 b1).a y = p := rfl
lemma mk_b (p b0 b1 : ℝ) (x : Bool) : (mk p b0 b1).b x = if x then b1 else b0 := rfl
lemma mkE_a (p q : ℝ) (y : Bool) : (mkE p q).a y = p := rfl
lemma mkE_b (p q : ℝ) (x : Bool) : (mkE p q).b x = q := rfl

/-! ### What access to `Y` gives, everywhere -/

/-- With `Y` intervenable, every compatible rival has the true graph and the true table of `Y`,
and its table of `X` does not depend on `Y`. -/
lemma access_Y {p b0 b1 : ℝ} (hM : InClass sk (1/10) (mk p b0 b1)) {W : Finset (Fin 2)}
    (hW : 1 ∈ W) {M' : Model (Fin 2)} (hM' : InClass sk (1/10) M')
    (h : Shares sk W (mk p b0 b1) M') :
    (1 : Fin 2) ∉ M'.pa 0 ∧ (0 : Fin 2) ∈ M'.pa 1 ∧ M'.a false = M'.a true ∧
      M'.b false = b0 ∧ M'.b true = b1 := by
  obtain ⟨hp, h0, h1, he⟩ := (mk_inClass_iff _ _ _).1 hM
  have ha0 := hM'.m1 0 ![false, false]
  have ha1 := hM'.m1 0 ![false, true]
  rw [prob_zero] at ha0 ha1
  simp only [Matrix.cons_val_one, Matrix.cons_val_zero] at ha0 ha1
  -- the slice X = 0
  have s0 := segment h (O' := {0}) (by simp [sk]) ![false, false] (doY_ok hW true)
    (doY_ok hW false) (by rw [score_X]; simp [term_doY, mk_a, bern, g]; linarith [hp.2])
    (by rw [score_X]; simp [term_doY, mk_a, bern, g]; linarith [hp.2])
  have n0 := segment_third h (O' := {0}) (by simp [sk]) ![false, false] (doY_ok hW true)
    (doY_ok hW false) (nat_ok W) (by rw [score_X]; simp [term_doY, mk_a, bern, g]; linarith [hp.2])
    (by rw [score_X]; simp [term_doY, mk_a, bern, g]; linarith [hp.2])
  have n1 := segment_third h (O' := {0}) (by simp [sk]) ![true, false] (doY_ok hW false)
    (doY_ok hW true) (nat_ok W) (by rw [score_X]; simp [term_doY, mk_a, bern, g]; linarith [hp.1])
    (by rw [score_X]; simp [term_doY, mk_a, bern, g]; linarith [hp.1])
  replace s0 := s0.2.2
  simp only [score_X, term_doY, term_nat, mk_a, mk_b, Matrix.cons_val_zero, bern, g, if_true,
    Bool.false_eq_true, Bool.true_eq_false, if_false] at s0 n0 n1
  have hpa : M'.a false = M'.a true := by
    have : (1 - p) * (M'.a false - M'.a true) = 0 := by linear_combination (25/8) * s0
    rcases mul_eq_zero.1 this with h' | h'
    · linarith [hp.2]
    · linarith
  rw [← hpa] at n0 n1
  have hb0 : M'.b false = b0 := by
    have : ((1 - p) * (1 - M'.a false)) * (M'.b false - b0) = 0 := by
      linear_combination (25/12) * n0
    rcases mul_eq_zero.1 this with h' | h'
    · have : 0 < (1 - p) * (1 - M'.a false) := mul_pos (by linarith [hp.2]) (by linarith [ha0.2])
      linarith
    · linarith
  have hb1 : M'.b true = b1 := by
    have : (p * M'.a false) * (M'.b true - b1) = 0 := by
      linear_combination (-25/11) * n1
    rcases mul_eq_zero.1 this with h' | h'
    · have : 0 < p * M'.a false := mul_pos (by linarith [hp.1]) (by linarith [ha0.1])
      linarith
    · linarith
  refine ⟨fun h' => a_edge hM' h' hpa, ?_, hpa, hb0, hb1⟩
  by_contra h'
  have := b_const h'
  rw [hb0, hb1] at this
  rw [this] at he; norm_num at he

/-- So the whole model is known once the root probability is. -/
lemma eq_of_root {p b0 b1 : ℝ} (hM : InClass sk (1/10) (mk p b0 b1)) {W : Finset (Fin 2)}
    (hW : 1 ∈ W) {M' : Model (Fin 2)} (hM' : InClass sk (1/10) M')
    (h : Shares sk W (mk p b0 b1) M') (hroot : M'.a false = p) : M' = mk p b0 b1 := by
  obtain ⟨g1, g2, ha, hb0, hb1⟩ := access_Y hM hW hM' h
  refine model_ext (iff_of_false g1 (by simp [mk])) (iff_of_true g2 (by simp [mk])) ?_ ?_
  · funext y; cases y
    · exact hroot
    · rw [← ha]; exact hroot
  · funext x; cases x
    · exact hb0
    · exact hb1

/-- Full access identifies everything, at every parameter of the class. -/
theorem full_access {p b0 b1 : ℝ} (hM : InClass sk (1/10) (mk p b0 b1)) :
    Identifiable sk (1/10) univ id (mk p b0 b1) := by
  intro M' hM' h
  refine eq_of_root hM (mem_univ _) hM' h ?_
  have ha := (access_Y hM (mem_univ _) hM' h).2.2.1
  have n := segment_third h (O' := ∅) (empty_subset _) ![false, false] (f := doXY false true)
    (f' := doXY false false) (k := doY false) (by simp) (by simp) (by simp)
    (by rw [score_empty]; simp [term_doXY, g]) (by rw [score_empty]; norm_num [term_doXY, g])
  simp only [score_empty, term_doY, term_doXY, mk_a, bern, g, if_true, Bool.false_eq_true,
    Bool.true_eq_false, if_false] at n
  change M'.a false = p
  linear_combination (25/12) * n + (0:ℝ) * ha

/-- Access to `Y` alone identifies everything when `P(X=1) < 4/11`. -/
theorem Y_identifies {p b0 b1 : ℝ} (hM : InClass sk (1/10) (mk p b0 b1)) (hp : p < 4/11) :
    Identifiable sk (1/10) {1} id (mk p b0 b1) := by
  intro M' hM' h
  refine eq_of_root hM (mem_singleton_self _) hM' h ?_
  have ha := (access_Y hM (mem_singleton_self _) hM' h).2.2.1
  have n := (segment h (O' := ∅) (empty_subset _) ![false, false]
    (doY_ok (mem_singleton_self _) true) (doY_ok (mem_singleton_self _) false)
    (by rw [score_empty]; simp [term_doY, mk_a, bern, g]; linarith)
    (by rw [score_empty]; simp [term_doY, mk_a, bern, g]; linarith)).2.2
  simp only [score_empty, term_doY, mk_a, bern, g, if_true, Bool.false_eq_true,
    Bool.true_eq_false, if_false] at n
  rw [← ha] at n
  change M'.a false = p
  linear_combination (-5/2) * n

/-! ### What fails -/

lemma O_cases {O' : Finset (Fin 2)} (h : O' ⊆ sk.O) : O' = ∅ ∨ O' = {0} :=
  Finset.subset_singleton_iff.1 h

/-- The tied rival: without access to `Y` nothing in the class is fully identified. -/
theorem needs_Y {p b0 b1 : ℝ} {W : Finset (Fin 2)} (hW : 1 ∉ W) :
    ¬ Identifiable sk (1/10) W id (mk p b0 b1) := by
  obtain ⟨p', hp', hne⟩ : ∃ p' : ℝ, (1/10 ≤ p' ∧ p' ≤ 9/10) ∧ p' ≠ p := by
    by_cases h : p = 1/2
    · exact ⟨1/4, by norm_num, by rw [h]; norm_num⟩
    · exact ⟨1/2, by norm_num, Ne.symm h⟩
  intro h
  have hc : InClass sk (1/10) (mk p' (2/3) (4/11)) := by
    rw [mk_inClass_iff]
    exact ⟨hp', by norm_num, by norm_num, by rw [le_abs]; norm_num⟩
  have hz : ∀ (f : Profile (Fin 2)) (x : Bool), f 1 = id →
      (mk p' (2/3) (4/11)).term f x false + (mk p' (2/3) (4/11)).term f x true = 0 := by
    intro f x hf
    unfold Model.term
    rw [hf, mech_id, mech_id, mk_a, mk_a, mk_b]
    cases x <;> simp [bern, g] <;> ring
  have hs : Shares sk W (mk p b0 b1) (mk p' (2/3) (4/11)) := by
    refine shares_of_slices fun O' hO w => Or.inl ⟨0, le_rfl, fun f hf => ?_⟩
    rcases O_cases hO with rfl | rfl
    · rw [score_empty]; linarith [hz f false (hf 1 hW), hz f true (hf 1 hW)]
    · rw [score_X, zero_mul]; exact hz f _ (hf 1 hW)
  exact hne (congrArg (fun M => Model.a M false) (h _ hc hs))

/-- Region A: `(p, b0, b1)` within 1/100 of `(1/5, 1/2, 1/5)`. -/
def A : Set (ℝ × ℝ × ℝ) := Set.Ioo (19/100) (21/100) ×ˢ Set.Ioo (49/100) (51/100) ×ˢ
  Set.Ioo (19/100) (21/100)
/-- Region B: `(p, b0, b1)` within 1/100 of `(1/2, 2/5, 3/5)`. -/
def B : Set (ℝ × ℝ × ℝ) := Set.Ioo (49/100) (51/100) ×ˢ Set.Ioo (39/100) (41/100) ×ˢ
  Set.Ioo (59/100) (61/100)

/-- The model with parameters `θ = (p, b0, b1)`. -/
def mkθ (θ : ℝ × ℝ × ℝ) : Model (Fin 2) := mk θ.1 θ.2.1 θ.2.2

lemma A_inClass {θ : ℝ × ℝ × ℝ} (h : θ ∈ A) : InClass sk (1/10) (mkθ θ) := by
  obtain ⟨⟨a1, a2⟩, ⟨a3, a4⟩, ⟨a5, a6⟩⟩ := h
  rw [mkθ, mk_inClass_iff, le_abs]
  exact ⟨⟨by linarith, by linarith⟩, ⟨by linarith, by linarith⟩, ⟨by linarith, by linarith⟩,
    Or.inl (by linarith)⟩

lemma B_inClass {θ : ℝ × ℝ × ℝ} (h : θ ∈ B) : InClass sk (1/10) (mkθ θ) := by
  obtain ⟨⟨a1, a2⟩, ⟨a3, a4⟩, ⟨a5, a6⟩⟩ := h
  rw [mkθ, mk_inClass_iff, le_abs]
  exact ⟨⟨by linarith, by linarith⟩, ⟨by linarith, by linarith⟩, ⟨by linarith, by linarith⟩,
    Or.inr (by linarith)⟩

/-- In region B access to `Y` alone leaves the root probability free. -/
theorem B_root_ambiguous {θ : ℝ × ℝ × ℝ} (h : θ ∈ B) :
    ¬ Identifiable sk (1/10) {1} (fun M => M.a false) (mkθ θ) := by
  have hθ := h
  obtain ⟨p, b0, b1⟩ := θ
  obtain ⟨⟨a1, a2⟩, ⟨a3, a4⟩, ⟨a5, a6⟩⟩ := h
  simp only at a1 a2 a3 a4 a5 a6
  obtain ⟨p', ⟨h1, h2⟩, hne⟩ : ∃ p' : ℝ, (49/100 < p' ∧ p' < 51/100) ∧ p' ≠ p := by
    by_cases h : p = 1/2
    · exact ⟨101/200, by norm_num, by rw [h]; norm_num⟩
    · exact ⟨1/2, by norm_num, Ne.symm h⟩
  intro hid
  have hB' : (p', b0, b1) ∈ B := ⟨⟨h1, h2⟩, ⟨a3, a4⟩, ⟨a5, a6⟩⟩
  -- pooled scores are negative for every root probability in the range
  have neg : ∀ q : ℝ, 49/100 < q → q < 51/100 → ∀ w (f : Profile (Fin 2)), f 0 = id →
      (mk q b0 b1).score sk ∅ w f ≤ 0 := by
    intro q q1 q2 w f hf
    rw [score_empty]; unfold Model.term
    rw [hf]
    simp only [mech_id, mk_a, mk_b, bern, g, if_true, Bool.false_eq_true, if_false]
    unfold mech bern
    simp only [Fintype.sum_bool, if_true, Bool.false_eq_true, if_false]
    cases f 1 true <;> cases f 1 false <;> simp <;>
      nlinarith [mul_pos (sub_pos.2 q1) (sub_pos.2 a3), mul_pos (sub_pos.2 q1) (sub_pos.2 a4),
        mul_pos (sub_pos.2 q1) (sub_pos.2 a5), mul_pos (sub_pos.2 q1) (sub_pos.2 a6),
        mul_pos (sub_pos.2 q2) (sub_pos.2 a3), mul_pos (sub_pos.2 q2) (sub_pos.2 a4),
        mul_pos (sub_pos.2 q2) (sub_pos.2 a5), mul_pos (sub_pos.2 q2) (sub_pos.2 a6)]
  have hs : Shares sk {1} (mk p b0 b1) (mk p' b0 b1) := by
    refine shares_of_slices fun O' hO w => ?_
    rcases O_cases hO with rfl | rfl
    · exact Or.inr fun f hf => ⟨neg p a1 a2 w f (hf 0 (by simp)), neg p' h1 h2 w f (hf 0 (by simp))⟩
    · left
      cases hw : w 0
      · refine ⟨(1 - p') / (1 - p), div_nonneg (by linarith) (by linarith), fun f hf => ?_⟩
        have : 1 - p ≠ 0 := by linarith
        rw [score_X, score_X]; unfold Model.term
        rw [hf 0 (by simp), hw]
        simp only [mech_id, mk_a, mk_b, bern, Bool.false_eq_true, if_false]
        field_simp
      · refine ⟨p' / p, div_nonneg (by linarith) (by linarith), fun f hf => ?_⟩
        have : p ≠ 0 := by linarith
        rw [score_X, score_X]; unfold Model.term
        rw [hf 0 (by simp), hw]
        simp only [mech_id, mk_a, mk_b, bern, if_true]
        field_simp
  exact hne (hid _ (B_inClass hB') hs)

/-! ### The edge, from interventions on the observed variable -/

/-- In region A interventions on `X` reveal the edge `X → Y`, against every rival graph. -/
theorem A_edge {θ : ℝ × ℝ × ℝ} (h : θ ∈ A) :
    Identifiable sk (1/10) {0} (fun M => (0 : Fin 2) ∈ M.pa 1) (mkθ θ) := by
  obtain ⟨p, b0, b1⟩ := θ
  obtain ⟨⟨a1, a2⟩, ⟨a3, a4⟩, ⟨a5, a6⟩⟩ := h
  simp only at a1 a2 a3 a4 a5 a6
  intro M' hM' hs
  have ht : (0 : Fin 2) ∈ (mkθ (p, b0, b1)).pa 1 := by simp [mkθ, mk]
  refine propext (iff_of_true ?_ ht)
  by_contra hno
  have hb := b_const hno
  have hq := hM'.m1 1 ![false, false]
  rw [prob_one] at hq
  simp only [Matrix.cons_val_zero] at hq
  have n := (segment hs (O' := ∅) (empty_subset _) ![false, false]
    (doX_ok (mem_singleton_self _) true) (doX_ok (mem_singleton_self _) false)
    (by rw [score_empty]; simp [mkθ, term_doX, mk_b, bern, g]; linarith)
    (by rw [score_empty]; simp [mkθ, term_doX, mk_b, bern, g]; linarith)).2.2
  simp only [mkθ, score_empty, term_doX, mk_b, bern, g, if_true, Bool.false_eq_true,
    Bool.true_eq_false, if_false] at n
  rw [← hb] at n
  generalize M'.b false = q at *
  have e : (2/5) * q + (12/25) * b0 - (22/25) * b1 + (33/25) * q * (b1 - b0) = 0 := by
    linear_combination -n
  nlinarith [mul_nonneg (by linarith [hq.1] : (0:ℝ) ≤ q) (by linarith : (0:ℝ) ≤ b1 - b0 + 32/100),
    hq.1, hq.2]

/-- In region B they do not: a rival with no edge shares optimal policies on all those tasks. -/
theorem B_edge_ambiguous {θ : ℝ × ℝ × ℝ} (h : θ ∈ B) :
    ¬ Identifiable sk (1/10) {0} (fun M => (0 : Fin 2) ∈ M.pa 1) (mkθ θ) := by
  obtain ⟨p, b0, b1⟩ := θ
  obtain ⟨⟨a1, a2⟩, ⟨a3, a4⟩, ⟨a5, a6⟩⟩ := h
  simp only at a1 a2 a3 a4 a5 a6
  intro hid
  have row : ∀ (M : Model (Fin 2)) (r : ℝ), (∀ y, M.a y = r) → 0 ≤ r → r ≤ 1 →
      M.b false ≤ 2/3 → 4/11 ≤ M.b true → ∀ (f : Profile (Fin 2)) (x : Bool), f 1 = id →
      M.term f x false + M.term f x true ≤ 0 := by
    intro M r hr r0 r1 k0 k1 f x hf
    unfold Model.term
    rw [hf, mech_id, mech_id, hr, hr]
    have hm := mech_nonneg (f 0) r0 r1 x
    have : mech (f 0) r x * bern (M.b x) false * g x false
        + mech (f 0) r x * bern (M.b x) true * g x true
        = mech (f 0) r x * (bern (M.b x) false * g x false + bern (M.b x) true * g x true) := by
      ring
    rw [this]
    refine mul_nonpos_of_nonneg_of_nonpos hm ?_
    cases x <;> simp [bern, g] <;> linarith
  have hs : Shares sk {0} (mkθ (p, b0, b1)) (mkE (1/2) (1/2)) := by
    refine shares_of_slices fun O' hO w => Or.inr fun f hf => ?_
    have h1 := fun x => row (mk p b0 b1) p (fun _ => rfl) (by linarith) (by linarith)
      (by rw [mk_b]; simp; linarith) (by rw [mk_b]; simp; linarith) f x (hf 1 (by simp))
    have h2 := fun x => row (mkE (1/2) (1/2)) (1/2) (fun _ => rfl) (by norm_num) (by norm_num)
      (by rw [mkE_b]; norm_num) (by rw [mkE_b]; norm_num) f x (hf 1 (by simp))
    rcases O_cases hO with rfl | rfl
    · rw [score_empty, score_empty]
      exact ⟨by simp only [mkθ]; linarith [h1 false, h1 true], by linarith [h2 false, h2 true]⟩
    · rw [score_X, score_X]; exact ⟨h1 _, h2 _⟩
  have := hid _ (mkE_inClass (by norm_num) (by norm_num)) hs
  simp [mkE, mkθ, mk] at this

/-! ### The minimal sets, and no rule from the graph -/

/-- Region A: a set of sites suffices exactly when it contains `Y`. -/
theorem A_sufficient_iff {θ : ℝ × ℝ × ℝ} (h : θ ∈ A) (W : Finset (Fin 2)) :
    Identifiable sk (1/10) W id (mkθ θ) ↔ 1 ∈ W := by
  constructor
  · intro hid; by_contra hW; exact needs_Y hW hid
  · intro hW
    have : W = {1} ∨ W = univ := by revert hW; revert W; decide
    rcases this with rfl | rfl
    · exact Y_identifies (A_inClass h) (by linarith [h.1.2])
    · exact full_access (A_inClass h)

/-- Region B: only full access suffices. -/
theorem B_sufficient_iff {θ : ℝ × ℝ × ℝ} (h : θ ∈ B) (W : Finset (Fin 2)) :
    Identifiable sk (1/10) W id (mkθ θ) ↔ W = univ := by
  constructor
  · intro hid
    have hW : 1 ∈ W := by by_contra hW; exact needs_Y hW hid
    have : W = {1} ∨ W = univ := by clear hid; revert hW; revert W; decide
    rcases this with rfl | rfl
    · exact absurd (fun M' h1 h2 => congrArg (fun M => Model.a M false) (hid M' h1 h2))
        (B_root_ambiguous h)
    · rfl
  · rintro rfl; exact full_access (B_inClass h)

open MeasureTheory in
lemma exists_of_ae {P : ℝ × ℝ × ℝ → Prop} (h : ∀ᵐ θ, P θ) {U : Set (ℝ × ℝ × ℝ)} (hU : IsOpen U)
    (hne : U.Nonempty) : ∃ θ ∈ U, P θ := by
  by_contra hno
  push Not at hno
  have h0 : volume U = 0 := measure_mono_null (fun θ hθ => hno θ hθ) (ae_iff.1 h)
  exact (hU.measure_pos volume hne).ne' h0

lemma A_open : IsOpen A := isOpen_Ioo.prod (isOpen_Ioo.prod isOpen_Ioo)
lemma B_open : IsOpen B := isOpen_Ioo.prod (isOpen_Ioo.prod isOpen_Ioo)
lemma A_nonempty : A.Nonempty := ⟨(1/5, 1/2, 1/5), by norm_num [A]⟩
lemma B_nonempty : B.Nonempty := ⟨(1/2, 2/5, 3/5), by norm_num [B]⟩

/-- No rule that reads only the graph and `W` (with `O`, `Z`, the utility and the margin all fixed)
says, for almost every parameter in the class, whether `W` suffices for full recovery. -/
theorem no_graph_rule_full :
    ¬ ∃ R : (Fin 2 → Finset (Fin 2)) → Finset (Fin 2) → Prop, ∀ᵐ θ : ℝ × ℝ × ℝ,
      InClass sk (1/10) (mkθ θ) → ∀ W, Identifiable sk (1/10) W id (mkθ θ) ↔ R (mkθ θ).pa W := by
  rintro ⟨R, hR⟩
  obtain ⟨θ, hθ, h1⟩ := exists_of_ae hR A_open A_nonempty
  obtain ⟨θ', hθ', h2⟩ := exists_of_ae hR B_open B_nonempty
  have e1 := (h1 (A_inClass hθ) {1}).1 ((A_sufficient_iff hθ _).2 (mem_singleton_self _))
  have e2 := (h2 (B_inClass hθ') {1}).2 e1
  exact absurd ((B_sufficient_iff hθ' _).1 e2) (by decide)

/-- Nor whether the indicator of the edge `X → Y` is identifiable from interventions on `W`. -/
theorem no_graph_rule_edge :
    ¬ ∃ R : (Fin 2 → Finset (Fin 2)) → Finset (Fin 2) → Prop, ∀ᵐ θ : ℝ × ℝ × ℝ,
      InClass sk (1/10) (mkθ θ) → ∀ W,
        (Identifiable sk (1/10) W (fun M => (0 : Fin 2) ∈ M.pa 1) (mkθ θ) ↔ R (mkθ θ).pa W) := by
  rintro ⟨R, hR⟩
  obtain ⟨θ, hθ, h1⟩ := exists_of_ae hR A_open A_nonempty
  obtain ⟨θ', hθ', h2⟩ := exists_of_ae hR B_open B_nonempty
  exact B_edge_ambiguous hθ' ((h2 (B_inClass hθ') {0}).2 ((h1 (A_inClass hθ) {0}).1 (A_edge hθ)))

end MaisO30

#print axioms MaisO30.shares_iff
#print axioms MaisO30.A_sufficient_iff
#print axioms MaisO30.B_sufficient_iff
#print axioms MaisO30.A_edge
#print axioms MaisO30.B_edge_ambiguous
#print axioms MaisO30.no_graph_rule_full
#print axioms MaisO30.no_graph_rule_edge
