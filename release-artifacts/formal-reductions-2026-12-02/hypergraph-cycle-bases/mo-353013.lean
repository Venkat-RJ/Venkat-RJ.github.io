import Mathlib

/-! # Minimum cycle bases in simple 3-uniform hypergraphs

Anthony Mann asks whether a minimum-total-weight basis of the binary incidence
kernel of a 3-uniform hypergraph can be found efficiently. Shahrooz Janbaz
identified the binary-code viewpoint in the original discussion. This statement
gives an explicit reduction from finding a minimum nonzero word of an arbitrary
binary code. Vardy proved general binary minimum distance NP-hard in 1997.

The input is a Boolean parity-check matrix with at least two rows. Zero rows
can be appended to any matrix. Coordinates are replicated 2m times uniformly.
The resulting hyperedges are distinct three-element sets. An optimal basis
yields a lightest nonzero input word by block decoding. A zero-dimensional
kernel is detected in polynomial time and requires no basis-vector query.

Source: https://mathoverflow.net/questions/353013
Vardy: https://doi.org/10.1109/18.641542
Formalization: Venkateshwar Reddy Jambula (@Venkat-RJ) with Codex assistance.
-/

namespace OMA.S_mo_353013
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

open Module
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

theorem main :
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
  sorry

end OMA.S_mo_353013
