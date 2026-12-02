import Mathlib

namespace TripleCode
open Finset
abbrev Bit := ZMod 2
abbrev Edge (m n : ℕ) := Fin n × Fin m × Bool
abbrev Vertex (m n : ℕ) := Sum (Fin n × Fin m × Bool) (Option (Fin m))

/-- Each column of the input is a bit word and each row a parity check. -/
def syndrome {m n} (H : Fin m → Fin n → Bool) (x : Fin n → Bit) (i : Fin m) : Bit :=
  ∑ j, if H i j then x j else 0

def word {m n} (H : Fin m → Fin n → Bool) (x : Fin n → Bit) : Prop :=
  ∀ i, syndrome H x i = 0

def weight {I : Type*} [Fintype I] (x : I → Bit) : ℕ := (univ.filter (x · ≠ 0)).card

def repeatWord {m n : ℕ} (x : Fin n → Bit) (e : Edge m n) : Bit := x e.1

def outer {m n} (H : Fin m → Fin n → Bool) (j : Fin n) (i : Fin m) (b : Bool) :
    Option (Fin m) := if b = false ∧ H i j then some i else none

/-- Each check-bit occurrence has a local link, a link to the next pair and
one original parity row or the common padding row. -/
def edge {m n} [NeZero m] (H : Fin m → Fin n → Bool) (e : Edge m n) : Finset (Vertex m n) :=
  let (j,i,b) := e
  {Sum.inl (j,i,false), Sum.inl (j,(if b then i else i-1),true), Sum.inr (outer H j i b)}

theorem cardinal_three {m n} [NeZero m] (H : Fin m → Fin n → Bool) (e : Edge m n) :
    (edge H e).card = 3 := by rcases e with ⟨j,i,b⟩; simp [edge]

theorem simple {m n} [NeZero m] (hm : 2 ≤ m) (H : Fin m → Fin n → Bool) :
    Function.Injective (edge H) := by
  rintro ⟨j,i,b⟩ ⟨l,t,c⟩ he
  have ha : Sum.inl (j,i,false) ∈ edge H (l,t,c) := he ▸ by simp [edge]
  have eq : j = l ∧ i = t := by simpa [edge] using ha
  rcases eq with ⟨rfl,rfl⟩
  have hb : Sum.inl (j,(if b then i else i-1),true) ∈ edge H (j,i,c) := he ▸ by simp [edge]
  have ha' : (if b then i else i-1) = (if c then i else i-1) := by simpa [edge] using hb
  have h1 : (1 : Fin m) ≠ 0 := by
    intro heq
    have heq' := congrArg Fin.val heq
    simp [Nat.mod_eq_of_lt (by omega : 1 < m)] at heq'
  have hn : i-1 ≠ i := fun e => h1 (sub_eq_self.mp e)
  cases b <;> cases c
  · rfl
  · exact False.elim (hn ha')
  · exact False.elim (hn ha'.symm)
  · rfl

/-- The binary incidence matrix applied to an edge selection. -/
def check {m n} [NeZero m] (H : Fin m → Fin n → Bool)
    (y : Edge m n → Bit) (v : Vertex m n) : Bit :=
  ∑ e, if v ∈ edge H e then y e else 0

def cycle {m n} [NeZero m] (H : Fin m → Fin n → Bool) (y : Edge m n → Bit) := ∀ v, check H y v = 0

private theorem private_left {m n} [NeZero m] (H : Fin m → Fin n → Bool) (y : Edge m n → Bit)
    (j : Fin n) (i : Fin m) :
    check H y (Sum.inl (j,i,false)) = y (j,i,false) + y (j,i,true) := by
  classical
  simp [check, Fintype.sum_prod_type, edge, Prod.ext_iff, and_comm,
    ite_and, Finset.sum_add_distrib, add_comm]

private theorem private_right {m n} [NeZero m] (H : Fin m → Fin n → Bool) (y : Edge m n → Bit)
    (j : Fin n) (i : Fin m) :
    check H y (Sum.inl (j,i,true)) = y (j,i,true) + y (j,i+1,false) := by
  classical
  simp [check, Fintype.sum_prod_type, edge, Prod.ext_iff, and_comm,
    ite_and, Finset.sum_add_distrib, eq_sub_iff_add_eq, add_comm]

private theorem real_row {m n} [NeZero m] (H : Fin m → Fin n → Bool) (y : Edge m n → Bit)
    (i : Fin m) :
    check H y (Sum.inr (some i)) = ∑ j, if H i j then y (j,i,false) else 0 := by
  classical
  simp [check, Fintype.sum_prod_type, edge, outer]
  apply sum_congr rfl
  intro j _
  rw [Finset.sum_eq_single i]
  · split <;> simp_all
  · intro b _ ne
    split <;> simp_all
  · simp

theorem cycle_constant {m n} [NeZero m] (H : Fin m → Fin n → Bool) (y : Edge m n → Bit)
    (hy : cycle H y) : ∃ x : Fin n → Bit, y = repeatWord x := by
  let x (j : Fin n) := y (j,0,false)
  have eql (j : Fin n) (i : Fin m) : y (j,i,false) = y (j,i,true) := by
    have h := hy (Sum.inl (j,i,false)); rw [private_left] at h
    exact CharTwo.add_eq_zero.mp h
  have eqr (j : Fin n) (i : Fin m) : y (j,i,true) = y (j,i+1,false) := by
    have h := hy (Sum.inl (j,i,true)); rw [private_right] at h
    exact CharTwo.add_eq_zero.mp h
  have hcon (j : Fin n) (i : Fin m) : y (j,i,false) = x j := by
    obtain ⟨i,hi⟩ := i
    induction i with
    | zero => rfl
    | succ i ih =>
      let s : Fin m := ⟨i, by omega⟩
      have hs : s+1 = (⟨i+1,hi⟩ : Fin m) := by
        apply Fin.ext
        simp [Fin.val_add, s, Nat.add_mod_mod, Nat.mod_eq_of_lt hi]
      rw [← hs, ← eqr, ← eql]
      exact ih (by omega)
  refine ⟨x, ?_⟩
  funext ⟨j,i,b⟩
  cases b
  · exact hcon j i
  · exact (eql j i).symm.trans (hcon j i)

private theorem outer_total {m n} [NeZero m] (H : Fin m → Fin n → Bool) (y : Edge m n → Bit) :
    ∑ a : Option (Fin m), check H y (Sum.inr a) = ∑ e, y e := by
  classical
  unfold check
  rw [sum_comm]
  apply sum_congr rfl
  rintro ⟨j,i,b⟩ _
  simp [edge]

theorem repeat_iff {m n} [NeZero m] (H : Fin m → Fin n → Bool) (x : Fin n → Bit) :
    cycle H (repeatWord x) ↔ word H x := by
  constructor
  · intro h i
    simpa [real_row,syndrome,repeatWord] using h (Sum.inr (some i))
  · intro h v
    rcases v with ⟨j,i,b⟩ | a
    · cases b <;> simp [private_left, private_right, repeatWord, CharTwo.add_self_eq_zero]
    · cases a with
      | some i => simpa [real_row,syndrome,repeatWord] using h i
      | none =>
        have he := outer_total H (repeatWord x)
        rw [Fintype.sum_option] at he
        have hs : ∀ i, check H (repeatWord x) (Sum.inr (some i)) = 0 := by
          intro i; simpa [real_row,syndrome,repeatWord] using h i
        simpa [hs,Fintype.sum_prod_type,Fintype.sum_bool,repeatWord,show (2 : Bit) = 0 by decide] using he

theorem weight_repeat {m n} (x : Fin n → Bit) :
    weight (repeatWord (m := m) x) = (2*m) * weight x := by
  classical
  have he : (univ.filter (fun e : Edge m n => repeatWord x e ≠ 0)) =
      (univ.filter (fun j => x j ≠ 0)) ×ˢ (univ : Finset (Fin m × Bool)) := by
    ext ⟨j,i,b⟩
    constructor
    · intro h
      exact Finset.mem_product.mpr ⟨Finset.mem_filter.mpr ⟨Finset.mem_univ _, (Finset.mem_filter.mp h).2⟩, Finset.mem_univ _⟩
    · intro h
      exact Finset.mem_filter.mpr ⟨Finset.mem_univ _, (Finset.mem_filter.mp (Finset.mem_product.mp h).1).2⟩
  simp [weight, he, Nat.mul_comm]


end TripleCode


namespace TripleCode
open Finset Module

variable {I V : Type*} [Fintype I] [DecidableEq V]

def incidenceSpace (e : I → Finset V) : Submodule Bit (I → Bit) where
  carrier := {x | ∀ v, ∑ i, (if v ∈ e i then x i else 0) = 0}
  zero_mem' := by simp
  add_mem' := by
    intro x y hx hy v
    have he (i : I) : (if v ∈ e i then (x+y) i else 0) =
        (if v ∈ e i then x i else 0) + (if v ∈ e i then y i else 0) := by
      split <;> simp
    simp_rw [he]
    rw [Finset.sum_add_distrib, hx v, hy v, add_zero]
  smul_mem' := by
    intro a x hx v
    have he (i : I) : (if v ∈ e i then (a • x) i else 0) =
        a * (if v ∈ e i then x i else 0) := by split <;> simp
    simp_rw [he]
    rw [← Finset.mul_sum, hx v, mul_zero]

/-- Optimality means precisely minimum sum of costs among bases of this space. -/
def optimal {I M : Type*} [Fintype I] [AddCommGroup M] [Module Bit M]
    (w : M → ℕ) (b : Basis I Bit M) : Prop :=
  ∀ b' : Basis I Bit M, ∑ i, w (b i) ≤ ∑ i, w (b' i)

/-- Every minimum-total-cost binary basis contains a minimum-cost nonzero vector. -/
theorem optimal_exposes_minimum {J M : Type*} [Fintype J] [Nonempty J] [AddCommGroup M]
    [Module Bit M] (w : M → ℕ) (b : Basis J Bit M) (hb : optimal w b) :
    ∃ i, ∀ z : M, z ≠ 0 → w (b i) ≤ w z := by
  classical
  obtain ⟨i, -, hi⟩ := Finset.exists_min_image (univ : Finset J) (fun j => w (b j)) univ_nonempty
  refine ⟨i, fun z hz => ?_⟩
  have hrepr : ∃ j, b.repr z j ≠ 0 := by
    by_contra! h
    apply hz
    apply b.repr.injective
    ext j
    simp [h]
  obtain ⟨j, hj⟩ := hrepr
  have h1 : b.repr z j = 1 := by
    have binary : ∀ t : Bit, t = 0 ∨ t = 1 := by decide
    exact (binary _).resolve_left hj
  have hker : b.coord j (z - b j) = 0 := by simp [Basis.coord_apply, h1]
  let φ := LinearEquiv.transvection hker
  have hsame {a : J} (ha : a ≠ j) : (b.map φ) a = b a := by
    change b a + (b.coord j (b a)) • (z-b j) = b a
    simp [Basis.coord_apply, Ne.symm ha]
  have hnew : (b.map φ) j = z := by
    change b j + (b.coord j (b j)) • (z-b j) = z
    simp [Basis.coord_apply]
  have hsum := hb (b.map φ)
  rw [← sum_erase_add univ _ (mem_univ j), ← sum_erase_add univ (fun a => w ((b.map φ) a)) (mem_univ j), hnew] at hsum
  have he : ∑ a ∈ univ.erase j, w ((b.map φ) a) = ∑ a ∈ univ.erase j, w (b a) :=
    sum_congr rfl (fun a ha => congrArg w (hsame (mem_erase.mp ha).1))
  rw [he] at hsum
  exact (hi j (mem_univ _)).trans (Nat.le_of_add_le_add_left hsum)

/-- Explicit polynomial input/output sizes. -/
theorem sizes (m n : ℕ) :
    Fintype.card (Edge m n) = 2*m*n ∧ Fintype.card (Vertex m n) = 2*m*n + m + 1 := by
  simp [Edge, Vertex, Fintype.card_sum, Fintype.card_prod, Fintype.card_option]
  constructor <;> ring

/-- An optimal basis for the constructed hypergraph yields an actual minimum
word of the input code. The witness is recovered from the lightest basis vector
by reading just one bit per replicated block. -/
theorem decode_optimum {m n : ℕ} [NeZero m] (H : Fin m → Fin n → Bool)
    {J : Type*} [Fintype J] [Nonempty J] (b : Basis J Bit (incidenceSpace (edge H)))
    (hb : optimal (fun y : incidenceSpace (edge H) => weight y.1) b) :
    ∃ (i : J) (x : Fin n → Bit), (b i).1 = repeatWord x ∧ word H x ∧ x ≠ 0 ∧
      (∀ j, weight (b i).1 ≤ weight (b j).1) ∧
      ∀ z : Fin n → Bit, word H z → z ≠ 0 → weight x ≤ weight z := by
  obtain ⟨i, hi⟩ := optimal_exposes_minimum _ b hb
  have hcy : cycle H (b i).1 := (b i).2
  obtain ⟨x, hx⟩ := cycle_constant H _ hcy
  have hx0 : x ≠ 0 := by
    intro e
    apply b.ne_zero i
    apply Subtype.ext
    rw [hx,e]
    rfl
  refine ⟨i,x,hx,(repeat_iff H x).mp (hx ▸ hcy),hx0,fun j => hi (b j) (b.ne_zero j), ?_⟩
  intro z hz hz0
  let y : incidenceSpace (edge H) := ⟨repeatWord z, (repeat_iff H z).mpr hz⟩
  have hy : y ≠ 0 := by
    intro e
    apply hz0
    funext j
    exact congrArg (fun a : incidenceSpace (edge H) => a.1 (j,0,false)) e
  have h := hi y hy
  change weight (b i).1 ≤ weight (repeatWord (m := m) z) at h
  rw [hx, weight_repeat, weight_repeat] at h
  exact Nat.le_of_mul_le_mul_left h (Nat.mul_pos (by decide) (NeZero.pos m))

end TripleCode

namespace TripleCode

/-- Uniform, weight-preserving reduction to a simple three-uniform hypergraph. -/
theorem reduction :
    ∀ (m n : ℕ) [NeZero m], 2 ≤ m → ∀ H : Fin m → Fin n → Bool,
      Function.Injective (edge H) ∧ (∀ e, (edge H e).card = 3) ∧
      Fintype.card (Edge m n) = 2*m*n ∧ Fintype.card (Vertex m n) = 2*m*n+m+1 ∧
      (∀ y : Edge m n → Bit, y ∈ incidenceSpace (edge H) ↔
        ∃ x : Fin n → Bit, word H x ∧ y = repeatWord x) ∧
      (∀ x : Fin n → Bit, weight (repeatWord (m := m) x) = (2*m)*weight x) ∧
      ∀ d [Nonempty (Fin d)] (b : Module.Basis (Fin d) Bit (incidenceSpace (edge H))),
        optimal (fun y : incidenceSpace (edge H) => weight y.1) b →
        ∃ (i : Fin d) (x : Fin n → Bit), (b i).1 = repeatWord x ∧ word H x ∧ x ≠ 0 ∧
          (∀ j, weight (b i).1 ≤ weight (b j).1) ∧
          ∀ z : Fin n → Bit, word H z → z ≠ 0 → weight x ≤ weight z := by
  intro m n _ hm H
  refine ⟨simple hm H, cardinal_three H, (sizes m n).1, (sizes m n).2, ?_, weight_repeat, ?_⟩
  · intro y
    constructor
    · intro hy
      obtain ⟨x,hx⟩ := cycle_constant H y hy
      exact ⟨x,(repeat_iff H x).mp (hx ▸ hy),hx⟩
    · rintro ⟨x,h,rfl⟩
      exact (repeat_iff H x).mpr h
  · intro d _ b hb
    exact decode_optimum H b hb

end TripleCode
