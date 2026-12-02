import Mathlib

/-!
# Sorting with a fixed budget of nonadjacent transpositions

Source: https://mathoverflow.net/questions/191539
Credit: @Venkat-RJ

Mohammad Al-Turkistany asks if one can decide whether a list of 2N positive
integers, possibly with repetitions, can be sorted in at most N transpositions.
The final paragraph makes the upper-bound interpretation explicit. The indices
of a permitted transposition differ by more than one. The question asks if the
decision problem is NP-complete under polynomial-time many-one reductions.

Each integer uses Mathlib's binary encoding, prefixed by its bit length in
unary and a zero delimiter. Encoded lists can be parsed without ambiguity.
The polynomial verifier and reduction conventions agree with the project's
Berman-Hartmanis statement, using Mathlib's bounded Turing-machine model.
-/

namespace OMA.S_mo_191539

abbrev Bits := List Bool

def frame (w : Bits) : Bits := List.replicate w.length true ++ [false] ++ w

def encode (w : List ℕ) : Bits := w.flatMap (fun a => frame (Computability.encodeNat a))

def Allowed {n : ℕ} (p : Fin n × Fin n) : Prop :=
  p.1.val + 1 < p.2.val ∨ p.2.val + 1 < p.1.val

def Sortable (w : List ℕ) : Prop :=
  Even w.length ∧ (∀ a ∈ w, 0 < a) ∧
    ∃ swaps : List (Fin w.length × Fin w.length),
      swaps.length ≤ w.length / 2 ∧ (∀ p ∈ swaps, Allowed p) ∧
      Monotone (swaps.foldl (fun a p => a ∘ Equiv.swap p.1 p.2) w.get)

def Language : Set Bits := {x | ∃ w : List ℕ, encode w = x ∧ Sortable w}

def poly {α β : Type} (ea : α → Bits) (eb : β → Bits) (f : α → β) : Prop :=
  Nonempty (Turing.TM2ComputableInPolyTime ea eb f)

def InNP (L : Set Bits) : Prop :=
  ∃ (verify : Bits × Bits → Bool) (c d : ℕ),
    poly (fun p => frame p.1 ++ p.2) (fun b => [b]) verify ∧
    ∀ x, x ∈ L ↔ ∃ witness : Bits,
      witness.length ≤ c * (x.length+1)^d ∧ verify (x,witness) = true

def NPHard (H : Set Bits) : Prop :=
  ∀ L : Set Bits, InNP L → ∃ f : Bits → Bits, poly id id f ∧
    ∀ x, x ∈ L ↔ f x ∈ H

theorem main : InNP Language ∧ NPHard Language := by
  sorry

end OMA.S_mo_191539
