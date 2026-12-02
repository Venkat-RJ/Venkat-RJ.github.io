import Mathlib

/-!
# From colored token swapping on cliques to nonadjacent sorting

Formalization by Venkat-RJ with Codex, November 2026.
MathOverflow question by Mohammad Al-Turkistany.
https://mathoverflow.net/questions/191539

The reduction preserves both answers for every input. The earlier NP-hardness
of the source problem is due to Bonnet, Miltzow and Rzążewski (2017).
https://drops.dagstuhl.de/entities/document/10.4230/LIPIcs.STACS.2017.16
-/

namespace NonadjacentSorting

/-- The interleaved word has length 2m. Each four-position pad costs three swaps. -/
theorem budget_equivalence (m k d : ℕ) (hk : k ≤ m) :
    d + 3*(m-k) ≤ (2*m + 4*(m-k))/2 ↔ d ≤ k := by omega

theorem exact_budget_with_idle (m k d : ℕ) (hk : k ≤ m) :
    d + 3*(m-k+2) ≤ (2*m + 4*(m-k+2) + 4)/2 ↔ d ≤ k := by omega

theorem even_positions_nonadjacent {a b : ℕ} (h : a < b) : 2*a+1 < 2*b := by omega

def swapAt (w : Fin 4 → Fin 4) (i j : Fin 4) := w ∘ Equiv.swap i j

def pad : Fin 4 → Fin 4 := ![3,2,0,1]

theorem pad_sorted_in_three :
    swapAt (swapAt (swapAt pad 1 3) 0 3) 0 2 = id := by decide

/-- Even with all pairs allowed, no two swaps can sort the pad. -/
theorem pad_needs_three :
    pad ≠ id ∧ (∀ i j, swapAt pad i j ≠ id) ∧
      ∀ i j k l, swapAt (swapAt pad i j) k l ≠ id := by decide

end NonadjacentSorting

namespace NonadjacentSorting

variable {α β : Type*} [DecidableEq α]

def exchange (w : α → β) (a b : α) : α → β := w ∘ Equiv.swap a b

/-- A word of exactly n transpositions between arbitrary positions. -/
inductive Moves : ℕ → (α → β) → (α → β) → Prop where
  | nil (w) : Moves 0 w w
  | snoc {n u v} (p : Moves n u v) (a b : α) : Moves (n+1) u (exchange v a b)

/-- Delete a distinguished token, currently at t. If it has left the special
slot, fill its current position from that slot. -/
def cut (w : Option α → β) (t : Option α) (x : α) : β :=
  if some x = t then w none else w (some x)

theorem cut_none (w : Option α → β) : cut w none = fun x => w (some x) := by
  funext x
  simp [cut]

private theorem cut_some_swap (w : Option α → β) (t : Option α) (i j : α) :
    cut (exchange w (some i) (some j)) (Equiv.swap (some i) (some j) t) =
      exchange (cut w t) i j := by
  funext x
  cases t <;> simp [cut, exchange, Equiv.swap_apply_def] <;>
    split_ifs <;> grind

private theorem cut_leave (w : Option α → β) (i : α) :
    cut (exchange w none (some i)) (some i) = cut w none := by
  funext x
  simp [cut, exchange, Equiv.swap_apply_def]
  split_ifs <;> grind

private theorem cut_return (w : Option α → β) (i : α) :
    cut (exchange w none (some i)) none = cut w (some i) := by
  funext x
  simp [cut, exchange, Equiv.swap_apply_def]
  split_ifs <;> rfl

private theorem cut_stays (w : Option α → β) (i j : α) (h : i ≠ j) :
    cut (exchange w none (some j)) (some i) = exchange (cut w (some i)) i j := by
  funext x
  simp [cut, exchange, Equiv.swap_apply_def]
  split_ifs <;> grind

private def penalty : Option α → ℕ
  | none => 0
  | some _ => 1

/-- Project one move through the deletion. The first move of the
distinguished token out of its original slot costs no projected move. -/
private theorem project_one {u : α → β} {w : Option α → β} {k : ℕ}
    (t a b : Option α) (hp : Moves k u (cut w t)) :
    ∃ l, Moves l u (cut (exchange w a b) (Equiv.swap a b t)) ∧
      l + penalty (Equiv.swap a b t) ≤ k + penalty t + 1 := by
  have special (j : α) : ∃ l, Moves l u (cut (exchange w none (some j))
      (Equiv.swap none (some j) t)) ∧ l + penalty (Equiv.swap none (some j) t) ≤ k + penalty t + 1 := by
    cases t with
    | none => exact ⟨k, by simpa [cut_leave] using hp, by simp [penalty]⟩
    | some i =>
      by_cases h : i = j
      · subst j
        exact ⟨k, by simpa [cut_return] using hp, by simp [penalty]; omega⟩
      · have hfix : Equiv.swap none (some j) (some i) = some i := by
          simp [Equiv.swap_apply_def, h]
        exact ⟨k+1, by rw [hfix, cut_stays _ _ _ h]; exact hp.snoc i j,
          by simp [hfix, penalty]⟩
  cases a with
  | none =>
    cases b with
    | none => exact ⟨k, by simpa [exchange] using hp, by simp⟩
    | some j => exact special j
  | some i =>
    cases b with
    | none => simpa only [exchange, Equiv.swap_comm (some i) none] using special i
    | some j =>
      refine ⟨k+1, ?_, ?_⟩
      · rw [cut_some_swap]
        exact hp.snoc i j
      · cases t <;> simp [Equiv.swap_apply_def, penalty]
        split_ifs <;> simp

/-- Removing a token never increases the shortest possible sorting length.
If its final slot differs from its first slot, at least one move is saved. -/
theorem delete_token {n : ℕ} {u v : Option α → β} (p : Moves n u v) :
    ∃ k t, Moves k (cut u none) (cut v t) ∧ v t = u none ∧
      k + (if t.isSome then 1 else 0) ≤ n := by
  suffices ∃ k t, Moves k (cut u none) (cut v t) ∧ v t = u none ∧ k + penalty t ≤ n by
    obtain ⟨k,t,hs,he,hb⟩ := this
    exact ⟨k,t,hs,he,by cases t <;> exact hb⟩
  induction p with
  | nil w => exact ⟨0, none, Moves.nil _, rfl, by simp [penalty]⟩
  | @snoc n start w p a b ih =>
    obtain ⟨k,t,hs,hv,hb⟩ := ih
    obtain ⟨l,hl,hle⟩ := project_one t a b hs
    exact ⟨l,Equiv.swap a b t, hl, by simpa [exchange] using hv, by omega⟩

/-- Correctly placed separator colors may be deleted without increasing cost,
even when other occurrences of the same color appear elsewhere. -/
theorem delete_agreement {n : ℕ} {u v : Option α → β} (p : Moves n u v) (h : u none = v none) :
    ∃ k ≤ n, Moves k (fun x => u (some x)) (fun x => v (some x)) := by
  obtain ⟨k,t,hp,he,hk⟩ := delete_token p
  have hs : cut v t = fun x => v (some x) := by
    funext x
    unfold cut
    split_ifs with hx
    · rw [hx, he, h]
    · rfl
  exact ⟨k,by omega,by rwa [cut_none, hs] at hp⟩

end NonadjacentSorting

namespace NonadjacentSorting

variable {α β γ : Type*} [DecidableEq α]

def front (a : β) (w : α → β) : Option α → β
  | none => a
  | some x => w x

def toPad (a b c d : ℕ) (w : α → ℕ) :=
  front a (front b (front c (front d (fun x => w x+4))))

private theorem delete_forced {n : ℕ} {a : β} {u : α → β} {v : Option α → β} {j : α}
    (p : Moves n (front a u) v) (hj : ∀ t, v t = a → t = some j) :
    ∃ k, Moves k u (cut v (some j)) ∧ k+1 ≤ n := by
  obtain ⟨k,t,hp,he,hk⟩ := delete_token p
  rw [hj t he] at hp hk
  exact ⟨k, by simpa only [cut_none, front] using hp, hk⟩

theorem Moves.map_colors {n : ℕ} {u v : α → β} (p : Moves n u v) (f : β → γ) :
    Moves n (f ∘ u) (f ∘ v) := by
  induction p with
  | nil => exact Moves.nil _
  | snoc _ a b ih => exact ih.snoc a b

/-- Four fresh symbols in a 4-cycle cost at least three extra swaps.
Every swap, including a cross-block swap, is allowed in the input path. -/
theorem pad_lower {n : ℕ} {u v : α → ℕ} (p : Moves n (toPad 3 2 0 1 u) (toPad 0 1 2 3 v)) :
    ∃ k, Moves k u v ∧ k+3 ≤ n := by
  let U := fun x => u x+4
  let V := fun x => v x+4
  change Moves n (front 3 (front 2 (front 0 (front 1 U)))) (front 0 (front 1 (front 2 (front 3 V)))) at p
  obtain ⟨n₁,h₁,b₁⟩ := delete_forced (j := some (some none)) p (by
    rintro (_|_|_|_|i) h <;> simp_all [front, V])
  have t₁ : cut (front 0 (front 1 (front 2 (front 3 V)))) (some (some (some none))) =
      front 1 (front 2 (front 0 V)) := by
    funext i
    rcases i with _|_|_|i <;> simp [cut,front]
  rw [t₁] at h₁
  obtain ⟨n₂,h₂,b₂⟩ := delete_forced (j := none) h₁ (by
    rintro (_|_|_|i) h <;> simp_all [front, V])
  have t₂ : cut (front 1 (front 2 (front 0 V))) (some none) = front 1 (front 0 V) := by
    funext i
    rcases i with _|_|i <;> simp [cut,front]
  rw [t₂] at h₂
  obtain ⟨n₃,h₃,b₃⟩ := delete_forced (j := none) h₂ (by
    rintro (_|_|i) h <;> simp_all [front, V])
  have t₃ : cut (front 1 (front 0 V)) (some none) = front 1 V := by
    funext i
    cases i <;> simp [cut,front]
  rw [t₃] at h₃
  obtain ⟨k,b₄,h₄⟩ := delete_agreement h₃ rfl
  change Moves k U V at h₄
  have hf := h₄.map_colors (fun x => x-4)
  exact ⟨k,by simpa [U,V,Function.comp_def] using hf,by omega⟩

end NonadjacentSorting

namespace NonadjacentSorting

variable {α β γ δ : Type*} [DecidableEq α]

theorem Moves.reindex [DecidableEq δ] {n : ℕ} {u v : α → β}
    (p : Moves n u v) (e : δ ≃ α) : Moves n (u ∘ e) (v ∘ e) := by
  induction p with
  | nil => exact .nil _
  | @snoc n w y _ i j ih =>
    have h : exchange y i j ∘ e = exchange (y ∘ e) (e.symm i) (e.symm j) := by
      funext x
      change y (Equiv.swap i j (e x)) = y (e ((Equiv.swap (e.symm i) (e.symm j)) x))
      have hi : x = e.symm i ↔ e x = i := e.eq_symm_apply
      have hj : x = e.symm j ↔ e x = j := e.eq_symm_apply
      by_cases hx : e x = i <;> by_cases hy : e x = j <;>
        simp [Equiv.swap_apply_def, hi, hj, hx, hy]
      rw [if_neg (by grind : j ≠ i), e.apply_symm_apply]
    rw [h]
    exact ih.snoc _ _

private def separatorIndex (α : Type*) (m : ℕ) : Option (α ⊕ Fin m) ≃ α ⊕ Fin (m+1) where
  toFun
    | none => .inr 0
    | some (.inl x) => .inl x
    | some (.inr j) => .inr j.succ
  invFun
    | .inl x => some (.inl x)
    | .inr i => (finSuccEquiv m i).map Sum.inr
  left_inv x := by rcases x with _|x|i <;> simp
  right_inv x := by
    rcases x with x|i
    · rfl
    · induction i using Fin.cases <;> simp

/-- A path on the expanded array projects to a path on the original entries.
All separators are allowed to interact with the original entries along the input path. -/
theorem separators_lower {n m : ℕ} {u v : α → β} (z : Fin m → β)
    (p : Moves n (Sum.elim u z) (Sum.elim v z)) :
    ∃ k ≤ n, Moves k u v := by
  induction m generalizing n with
  | zero =>
    let e : α ≃ α ⊕ Fin 0 := (Equiv.sumEmpty α (Fin 0)).symm
    exact ⟨n,le_rfl,p.reindex e⟩
  | succ m ih =>
    have h := p.reindex (separatorIndex α m)
    obtain ⟨l,hl,hp⟩ := delete_agreement h rfl
    have hu : (fun x => (Sum.elim u z ∘ separatorIndex α m) (some x)) =
        Sum.elim u (fun j => z j.succ) := by funext x; cases x <;> rfl
    have hv : (fun x => (Sum.elim v z ∘ separatorIndex α m) (some x)) =
        Sum.elim v (fun j => z j.succ) := by funext x; cases x <;> rfl
    rw [hu,hv] at hp
    obtain ⟨k,hk,path⟩ := ih _ hp
    exact ⟨k,hk.trans hl,path⟩

/-- Swaps whose physical positions have at least one entry between them. -/
def separated (r s : ℕ) : Prop := r+1 < s ∨ s+1 < r

inductive Legal (idx : α → ℕ) : ℕ → (α → β) → (α → β) → Prop where
  | nil (w) : Legal idx 0 w w
  | snoc {n u v} (p : Legal idx n u v) (a b : α) (allow : separated (idx a) (idx b)) :
      Legal idx (n+1) u (exchange v a b)

theorem Legal.forget {idx : α → ℕ} {n : ℕ} {u v : α → β} (p : Legal idx n u v) :
    Moves n u v := by
  induction p with
  | nil => exact .nil _
  | snoc _ a b _ ih => exact ih.snoc a b

def twinIndex {m : ℕ} : Fin m ⊕ Fin m → ℕ
  | .inl i => 2*i.val
  | .inr i => 2*i.val+1

theorem separators_upper {m n : ℕ} {u v : Fin m → β} (z : Fin m → β) (p : Moves n u v) :
    ∃ k ≤ n, Legal twinIndex k (Sum.elim u z) (Sum.elim v z) := by
  induction p with
  | nil => exact ⟨0,le_rfl,.nil _⟩
  | @snoc n u v _ i j ih =>
    obtain ⟨k,hk,path⟩ := ih
    by_cases eq : i=j
    · subst j
      exact ⟨k, by omega, by simpa [exchange] using path⟩
    · have hidx : separated (twinIndex (.inl i)) (twinIndex (.inl j)) := by
        have hval : i.val ≠ j.val := fun h => eq (Fin.ext h)
        change 2*i.val+1 < 2*j.val ∨ 2*j.val+1 < 2*i.val
        omega
      have heq : Sum.elim (exchange v i j) z = exchange (Sum.elim v z) (.inl i) (.inl j) := by
        funext a
        cases a <;> simp [exchange, Equiv.swap_apply_def]
        split_ifs <;> simp_all
      exact ⟨k+1,by omega,heq ▸ path.snoc _ _ hidx⟩

end NonadjacentSorting

namespace NonadjacentSorting

variable {α β γ : Type*} [DecidableEq α]

def frontIndex (idx : α → ℕ) : Option α → ℕ := front 0 (fun x => idx x+1)

theorem Legal.color {idx : α → ℕ} {n : ℕ} {u v : α → β} (p : Legal idx n u v) (f : β → γ) :
    Legal idx n (f ∘ u) (f ∘ v) := by
  induction p with
  | nil => exact .nil _
  | snoc _ a b h ih => exact ih.snoc a b h

private theorem Legal.front {idx : α → ℕ} {n : ℕ} {u v : α → β} (p : Legal idx n u v) (c : β) :
    Legal (frontIndex idx) n (NonadjacentSorting.front c u) (NonadjacentSorting.front c v) := by
  induction p with
  | nil => exact .nil _
  | @snoc n u v _ a b h ih =>
    have hl : separated (frontIndex idx (some a)) (frontIndex idx (some b)) := by
      change idx a + 1 + 1 < idx b + 1 ∨ idx b + 1 + 1 < idx a + 1
      unfold separated at h
      omega
    have he : exchange (NonadjacentSorting.front c v) (some a) (some b) =
        NonadjacentSorting.front c (exchange v a b) := by
      funext x
      cases x <;> simp [exchange, NonadjacentSorting.front, Equiv.swap_apply_def]
      split_ifs <;> rfl
    rw [← he]
    exact ih.snoc _ _ hl

abbrev PadSlots (α : Type*) := Option (Option (Option (Option α)))

def padIndex (idx : α → ℕ) : PadSlots α → ℕ :=
  frontIndex (frontIndex (frontIndex (frontIndex idx)))

/-- A legal path lifts unchanged into the core. Three extra legal swaps sort the prefix. -/
theorem pad_upper {n : ℕ} {u v : α → ℕ} {idx : α → ℕ} (p : Legal idx n u v) :
    Legal (padIndex idx) (n+3) (toPad 3 2 0 1 u) (toPad 0 1 2 3 v) := by
  have h := ((((p.color (fun x => x+4)).front 1).front 0).front 2).front 3
  let a : PadSlots α := none
  let b : PadSlots α := some none
  let c : PadSlots α := some (some none)
  let d : PadSlots α := some (some (some none))
  have h₁ := h.snoc b d (by left; change 1+1 < (3:ℕ); decide)
  have h₂ := h₁.snoc a d (by left; change 0+1 < (3:ℕ); decide)
  have h₃ := h₂.snoc a c (by left; change 0+1 < (2:ℕ); decide)
  have hw : exchange (exchange (exchange (toPad 3 2 0 1 v) b d) a d) a c = toPad 0 1 2 3 v := by
    funext x
    rcases x with _|_|_|_|i <;> rfl
  rw [← hw]
  exact h₃

/-- The left half of each interleaved pair is active. Every prefix adds four physical positions. -/
def Positions (m : ℕ) : ℕ → Type
  | 0 => Fin m ⊕ Fin m
  | j+1 => PadSlots (Positions m j)

instance (m j : ℕ) : DecidableEq (Positions m j) := by
  induction j with
  | zero => exact inferInstanceAs (DecidableEq (Fin m ⊕ Fin m))
  | succ j ih => exact inferInstanceAs (DecidableEq (PadSlots (Positions m j)))

def physicalIndex (m : ℕ) : (j : ℕ) → Positions m j → ℕ
  | 0 => twinIndex
  | j+1 => padIndex (physicalIndex m j)

def fromWord {m : ℕ} (u z : Fin m → ℕ) : (j : ℕ) → Positions m j → ℕ
  | 0 => Sum.elim u z
  | j+1 => toPad 3 2 0 1 (fromWord u z j)

def targetWord {m : ℕ} (v : Fin m → ℕ) : (j : ℕ) → Positions m j → ℕ
  | 0 => Sum.elim v v
  | j+1 => toPad 0 1 2 3 (targetWord v j)

theorem padding_sound {m : ℕ} {u v : Fin m → ℕ} (j : ℕ) {s : ℕ}
    (h : Moves s (fromWord u v j) (targetWord v j)) :
    ∃ k, Moves k u v ∧ k+3*j ≤ s := by
  induction j generalizing s with
  | zero =>
    obtain ⟨k,b,p⟩ := separators_lower v h
    exact ⟨k,p,by omega⟩
  | succ j ih =>
    obtain ⟨l,p,b⟩ := pad_lower h
    obtain ⟨k,hk,b'⟩ := ih p
    exact ⟨k,hk,by omega⟩

theorem padding_complete {m : ℕ} {u v : Fin m → ℕ} (j : ℕ) {s : ℕ} (h : Moves s u v) :
    ∃ k ≤ s + 3*j, Legal (physicalIndex m j) k (fromWord u v j) (targetWord v j) := by
  induction j with
  | zero =>
    rw [Nat.mul_zero,Nat.add_zero]
    exact separators_upper v h
  | succ j ih =>
    obtain ⟨k,hk,p⟩ := ih
    exact ⟨k+3,by omega,pad_upper p⟩

/-- Arbitrary swaps with budget k correspond exactly to nonadjacent swaps with
half the length as budget after the explicit interleaving and four-cycle padding. -/
theorem half_budget_reduction {m k : ℕ} (hk : k ≤ m) (u v : Fin m → ℕ) :
    (∃ s ≤ k, Moves s u v) ↔
      ∃ t ≤ (2*m + 4*(m-k))/2, Legal (physicalIndex m (m-k)) t
        (fromWord u v (m-k)) (targetWord v (m-k)) := by
  constructor
  · rintro ⟨s,b,hs⟩
    obtain ⟨t,ht,path⟩ := padding_complete (m-k) hs
    exact ⟨t,by omega,path⟩
  · rintro ⟨t,b,ht⟩
    obtain ⟨s,path,hs⟩ := padding_sound (m-k) ht.forget
    exact ⟨s,by omega,path⟩

end NonadjacentSorting

namespace NonadjacentSorting

variable {α β δ : Type*} [DecidableEq α]

private theorem index_lt (m j : ℕ) (x : Positions m j) :
    physicalIndex m j x < 2*m+4*j := by
  induction j with
  | zero =>
    rcases x with i|i <;> simp [physicalIndex,twinIndex]
    all_goals omega
  | succ j ih =>
    rcases x with _|_|_|_|x
    all_goals simp [physicalIndex,padIndex,frontIndex,front]
    all_goals first | omega | specialize ih x; omega

private theorem index_injective (m j : ℕ) : Function.Injective (physicalIndex m j) := by
  intro x y
  induction j with
  | zero =>
    rcases x with i|i <;> rcases y with l|l
    · intro he
      exact congrArg Sum.inl (Fin.ext (show i.val = l.val by change 2*i.val = 2*l.val at he; omega))
    · intro he
      change 2*i.val = 2*l.val+1 at he
      omega
    · intro he
      change 2*i.val+1 = 2*l.val at he
      omega
    · intro he
      exact congrArg Sum.inr (Fin.ext (show i.val = l.val by change 2*i.val+1 = 2*l.val+1 at he; omega))
  | succ j ih =>
    rcases x with _|_|_|_|x <;> rcases y with _|_|_|_|y <;>
      simp [physicalIndex,padIndex,frontIndex,front] <;> first | rfl | exact fun h => congrArg _ (congrArg _ (congrArg _ (congrArg _ (ih h))))

def arraySlot (m : ℕ) : (j : ℕ) → Fin (2*m+4*j) → Positions m j
  | 0, i =>
    let a : Fin m := ⟨i.val/2, by omega⟩
    if i.val % 2 = 0 then Sum.inl a else Sum.inr a
  | _+1, ⟨0,_⟩ => none
  | _+1, ⟨1,_⟩ => some none
  | _+1, ⟨2,_⟩ => some (some none)
  | _+1, ⟨3,_⟩ => some (some (some none))
  | j+1, ⟨r+4,h⟩ => some (some (some (some (arraySlot m j ⟨r, by omega⟩))))

private theorem index_slot (m j : ℕ) (i : Fin (2*m+4*j)) :
    physicalIndex m j (arraySlot m j i) = i.val := by
  induction j with
  | zero =>
    simp only [arraySlot,physicalIndex]
    by_cases h : i.val % 2 = 0 <;> simp [h,twinIndex] <;> omega
  | succ j ih =>
    rcases i with ⟨_|_|_|_|r,h⟩ <;> simp [arraySlot,physicalIndex,padIndex,frontIndex,front,ih]

def arrayEquiv (m j : ℕ) : Fin (2*m+4*j) ≃ Positions m j where
  toFun := arraySlot m j
  invFun x := ⟨physicalIndex m j x, index_lt m j x⟩
  left_inv i := Fin.ext (index_slot m j i)
  right_inv _x := index_injective m j (index_slot m j _)

private theorem target_order {m : ℕ} {v : Fin m → ℕ} (hv : Monotone v) (j : ℕ)
    (x y : Positions m j) (h : physicalIndex m j x ≤ physicalIndex m j y) :
    targetWord v j x ≤ targetWord v j y := by
  induction j with
  | zero =>
    rcases x with i|i <;> rcases y with l|l <;>
      simp [physicalIndex,twinIndex,targetWord] at * <;>
      apply hv <;> exact (show i.val ≤ l.val by omega)
  | succ j ih =>
    rcases x with _|_|_|_|x <;> rcases y with _|_|_|_|y <;>
      simp [physicalIndex,padIndex,frontIndex,front,toPad,targetWord] at * <;>
      first | omega | exact ih _ _ h

theorem Legal.reindex [DecidableEq δ] {n : ℕ} {u v : α → β} {idx : α → ℕ}
    (p : Legal idx n u v) (e : δ ≃ α) : Legal (idx ∘ e) n (u ∘ e) (v ∘ e) := by
  induction p with
  | nil => exact .nil _
  | @snoc n w y _ i j hd ih =>
    have he : exchange y i j ∘ e = exchange (y ∘ e) (e.symm i) (e.symm j) := by
      funext x
      change y (Equiv.swap i j (e x)) = y (e ((Equiv.swap (e.symm i) (e.symm j)) x))
      have hi : x = e.symm i ↔ e x = i := e.eq_symm_apply
      have hj : x = e.symm j ↔ e x = j := e.eq_symm_apply
      by_cases hx : e x = i <;> by_cases hy : e x = j <;> simp [Equiv.swap_apply_def, hi, hj, hx, hy]
      rw [if_neg (by grind : j ≠ i), e.apply_symm_apply]
    rw [he]
    exact ih.snoc _ _ (by simpa using hd)

/-- The executable array has ordinary consecutive positions and positive entries. -/
def expanded {m : ℕ} (u v : Fin m → ℕ) (j : ℕ) (i : Fin (2*m+4*j)) : ℕ :=
  fromWord u v j (arraySlot m j i) + 1

def sortedTarget {m : ℕ} (v : Fin m → ℕ) (j : ℕ) (i : Fin (2*m+4*j)) : ℕ :=
  targetWord v j (arraySlot m j i) + 1

theorem sortedTarget_monotone {m : ℕ} {v : Fin m → ℕ} (hv : Monotone v) (j : ℕ) :
    Monotone (sortedTarget v j) := by
  intro i l h
  apply Nat.add_le_add_right
  apply target_order hv
  simpa only [index_slot] using (show i.val ≤ l.val from h)

theorem array_reduction {m k : ℕ} (hk : k ≤ m) (u v : Fin m → ℕ) :
    (∃ s ≤ k, Moves s u v) ↔ ∃ t ≤ (2*m + 4*(m-k))/2, Legal Fin.val t
      (expanded u v (m-k)) (sortedTarget v (m-k)) := by
  let j := m-k
  let e := arrayEquiv m j
  have hr : physicalIndex m j ∘ e = Fin.val := funext (index_slot m j)
  rw [half_budget_reduction hk u v]
  constructor
  · rintro ⟨t,b,h⟩
    have h' := (h.reindex e).color (fun x => x+1)
    rw [hr] at h'
    exact ⟨t,b,h'⟩
  · rintro ⟨t,b,h⟩
    change Legal Fin.val t (fun i => fromWord u v j (e i)+1)
        (fun i => targetWord v j (e i)+1) at h
    rw [← hr] at h
    have h' := (h.color (fun x => x-1)).reindex e.symm
    exact ⟨t,b,by simpa [Function.comp_def] using h'⟩

end NonadjacentSorting

namespace NonadjacentSorting

variable {α β : Type*} [DecidableEq α]

theorem Moves.join {i j : ℕ} {u v z : α → β} (a : Moves i u v) (b : Moves j v z) :
    Moves (i+j) u z := by
  induction b with
  | nil => exact a
  | snoc _ x y ih => exact (ih a).snoc x y

theorem Legal.join {idx : α → ℕ} {i j : ℕ} {u v z : α → β} (a : Legal idx i u v)
    (b : Legal idx j v z) : Legal idx (i+j) u z := by
  induction b with
  | nil => exact a
  | snoc _ x y h ih => exact (ih a).snoc x y h

theorem reachable_perm [Finite α] (e : Equiv.Perm α) (u : α → β) :
    ∃ n, Moves n u (u ∘ e) := by
  induction e using Equiv.Perm.swap_induction_on generalizing u with
  | one => exact ⟨0,.nil _⟩
  | swap_mul e i j _ ih =>
    obtain ⟨n,h⟩ := ih (exchange u i j)
    exact ⟨1+n,((Moves.nil u).snoc i j).join h⟩

theorem moves_perm {m n : ℕ} {u v : Fin m → β} (p : Moves n u v) :
    (List.ofFn u).Perm (List.ofFn v) := by
  induction p with
  | nil => exact .refl _
  | @snoc _ _ y _ i j ih => exact ih.trans ((Equiv.swap i j).ofFn_comp_perm y).symm

def play {m : ℕ} (u : Fin m → ℕ) (swaps : List (Fin m × Fin m)) : Fin m → ℕ :=
  swaps.foldl (fun a p => exchange a p.1 p.2) u

def safePair {m : ℕ} (p : Fin m × Fin m) := separated p.1.val p.2.val

theorem legal_certificate {m t : ℕ} {u v : Fin m → ℕ} :
    Legal Fin.val t u v ↔ ∃ zs : List (Fin m × Fin m),
      zs.length = t ∧ (∀ p ∈ zs, safePair p) ∧ play u zs = v := by
  constructor
  · intro h
    induction h with
    | nil => exact ⟨[],rfl,by simp,rfl⟩
    | @snoc t a b _ i j ok ih =>
      obtain ⟨zs,hl,hz,hp⟩ := ih
      refine ⟨zs ++ [(i,j)],by simp [hl],?_,?_⟩
      · intro z hz'
        rcases List.mem_append.mp hz' with h₁|h₂
        · exact hz z h₁
        · simp only [List.mem_singleton] at h₂
          exact h₂ ▸ ok
      · rw [← hp]
        simp [play,List.foldl_append]
  · rintro ⟨zs,rfl,hz,rfl⟩
    induction zs generalizing u with
    | nil => exact .nil _
    | cons p ps ih =>
      have hs := (Legal.nil u).snoc p.1 p.2 (hz p (by simp))
      have hr := ih (u := exchange u p.1 p.2) (fun q hq => hz q (by simp [hq]))
      simpa [Nat.add_comm,play] using hs.join hr

/-- The target is determined solely by sorting. The original promise gives a
matching of equally colored tokens from the input to the sorted target. -/
theorem half_length_sorting {m k : ℕ} (hk : k ≤ m) (u v : Fin m → ℕ)
    (hv : Monotone v) (agree : ∃ e : Equiv.Perm (Fin m), u ∘ e = v) :
    (∃ s ≤ k, Moves s u v) ↔
      ∃ zs : List (Fin (2*m+4*(m-k)) × Fin (2*m+4*(m-k))),
        zs.length ≤ (2*m+4*(m-k))/2 ∧ (∀ p ∈ zs, safePair p) ∧
        Monotone (play (expanded u v (m-k)) zs) := by
  rw [array_reduction hk]
  constructor
  · rintro ⟨t,b,h⟩
    obtain ⟨zs,hl,hs,hv'⟩ := legal_certificate.mp h
    exact ⟨zs,hl ▸ b,hs,hv' ▸ sortedTarget_monotone hv _⟩
  · rintro ⟨zs,b,hs,hmon⟩
    have hp := (legal_certificate (u := expanded u v (m-k))).mpr ⟨zs,rfl,hs,rfl⟩
    obtain ⟨e,he⟩ := agree
    obtain ⟨n,hn⟩ := reachable_perm e u
    rw [he] at hn
    obtain ⟨t,_,ht⟩ := padding_complete (m-k) hn
    let j := m-k
    let E := arrayEquiv m j
    have hh := ((ht.reindex E).color (fun x => x+1)).forget
    change Moves t (expanded u v j) (sortedTarget v j) at hh
    have hp' : Legal Fin.val zs.length (expanded u v j) (play (expanded u v j) zs) := hp
    have perm := (moves_perm hp'.forget).symm.trans (moves_perm hh)
    have heq := List.ofFn_injective
      (perm.eq_of_pairwise' hmon.sortedLE_ofFn.pairwise (sortedTarget_monotone hv j).sortedLE_ofFn.pairwise)
    exact ⟨zs.length,b,heq ▸ hp'⟩

end NonadjacentSorting

namespace NonadjacentSorting

/-- The sorting predicate as it appears on the formal statement, on a list of integers. -/
def sortWord (w : List ℕ) : Prop :=
  Even w.length ∧ (∀ a ∈ w, 0 < a) ∧ ∃ swaps : List (Fin w.length × Fin w.length),
    swaps.length ≤ w.length/2 ∧ (∀ p ∈ swaps, safePair p) ∧ Monotone (play w.get swaps)

private def tupleYes (w : Σ n, Fin n → ℕ) : Prop :=
  ∃ swaps : List (Fin w.1 × Fin w.1), swaps.length ≤ w.1/2 ∧
    (∀ p ∈ swaps, safePair p) ∧ Monotone (play w.2 swaps)

theorem list_reduction {m k : ℕ} (hk : k ≤ m) (u v : Fin m → ℕ)
    (hv : Monotone v) (agree : ∃ e : Equiv.Perm (Fin m), u ∘ e = v) :
    (∃ s ≤ k, Moves s u v) ↔ sortWord (List.ofFn (expanded u v (m-k))) := by
  let j := m-k
  let f := expanded u v j
  have eqv : List.equivSigmaTuple (List.ofFn f) = ⟨_,f⟩ :=
    List.equivSigmaTuple.apply_symm_apply ⟨_,f⟩
  have key := congrArg tupleYes eqv
  have even : Even (List.ofFn f).length := by
    rw [List.length_ofFn]
    exact ⟨m+2*j,by omega⟩
  have pos : ∀ a ∈ List.ofFn f, 0 < a := by
    rw [List.forall_mem_ofFn_iff]
    exact fun _ => Nat.zero_lt_succ _
  change (∃ s ≤ k, Moves s u v) ↔ Even (List.ofFn f).length ∧
    (∀ a ∈ List.ofFn f, 0 < a) ∧ tupleYes (List.equivSigmaTuple (List.ofFn f))
  rw [key]
  constructor
  · intro h
    exact ⟨even,pos,(half_length_sorting hk u v hv agree).mp h⟩
  · intro h
    exact (half_length_sorting hk u v hv agree).mpr h.2.2

/-- The output has length at most six times the number of source positions. -/
theorem output_length {m k : ℕ} (u v : Fin m → ℕ) :
    (List.ofFn (expanded u v (m-k))).length ≤ 6*m := by
  rw [List.length_ofFn]
  omega

end NonadjacentSorting

namespace NonadjacentSorting

variable {α β : Type*} [DecidableEq α]

private theorem Moves.front {t : ℕ} {u v : α → β} (p : Moves t u v) (c : β) :
    Moves t (NonadjacentSorting.front c u) (NonadjacentSorting.front c v) := by
  induction p with
  | nil => exact .nil _
  | @snoc n a b _ i j ih =>
    have he : exchange (NonadjacentSorting.front c b) (some i) (some j) =
        NonadjacentSorting.front c (exchange b i j) := by
      funext x
      cases x <;> simp [exchange, NonadjacentSorting.front, Equiv.swap_apply_def]
      split_ifs <;> rfl
    rw [← he]
    exact ih.snoc _ _

private theorem one_slot {b : ℕ} (w : Option α → β) (σ : Equiv.Perm (Option α))
    (ih : ∀ (p : Equiv.Perm α) (U : α → β), ∃ t ≤ b, Moves t U (U ∘ p)) :
    ∃ t ≤ b+1, Moves t w (w ∘ σ) := by
  let W := exchange w none (σ none)
  let P := Equiv.removeNone σ
  obtain ⟨k,hk,h⟩ := ih P (fun i => W (some i))
  have h₁ : front (W none) (fun i => W (some i)) = W := by funext i; cases i <;> rfl
  have h₂ : front (W none) ((fun i => W (some i)) ∘ P) = W ∘ P.optionCongr := by
    funext i
    cases i <;> rfl
  have hh := h.front (W none)
  rw [h₁,h₂] at hh
  have h₃ : W ∘ P.optionCongr = w ∘ σ := by
    funext i
    change w (Equiv.swap none (σ none) ((Equiv.removeNone σ).optionCongr i)) = w (σ i)
    rw [map_equiv_removeNone]
    simp [Equiv.Perm.mul_apply]
  rw [h₃] at hh
  exact ⟨1+k,by omega,((Moves.nil w).snoc none (σ none)).join hh⟩

theorem rearrange_within_size {n : ℕ} (p : Equiv.Perm (Fin n)) (u : Fin n → β) :
    ∃ t ≤ n, Moves t u (u ∘ p) := by
  induction n with
  | zero =>
    have h : u ∘ p = u := by funext x; exact x.elim0
    exact ⟨0,le_rfl,by rw [h]; exact Moves.nil u⟩
  | succ n ih =>
    let e := finSuccEquiv n
    obtain ⟨t,ht,h⟩ := one_slot (u ∘ e.symm) (e.permCongr p) ih
    have hh := h.reindex e
    exact ⟨t,ht,by simpa [Function.comp_def] using hh⟩

/-- For every word and every budget, unrestricted sorting reduces to the
half-length nonadjacent-swap language on a positive integer list. -/
theorem sorting_reduction {m : ℕ} (k : ℕ) (u : Fin m → ℕ) :
    (∃ t ≤ k, ∃ v : Fin m → ℕ, Moves t u v ∧ Monotone v) ↔
      sortWord (List.ofFn (expanded u (u ∘ Tuple.sort u) (m-min k m))) := by
  let v := u ∘ Tuple.sort u
  have hv : Monotone v := Tuple.monotone_sort u
  rw [← list_reduction (min_le_right k m) u v hv ⟨Tuple.sort u,rfl⟩]
  constructor
  · rintro ⟨t,ht,w,p,hw⟩
    obtain ⟨l,hl,path⟩ := rearrange_within_size (Tuple.sort u) u
    have perm := (moves_perm p).symm.trans (moves_perm path)
    have hEq : w = v := List.ofFn_injective
      (perm.eq_of_pairwise' hw.sortedLE_ofFn.pairwise hv.sortedLE_ofFn.pairwise)
    by_cases h : k ≤ m
    · exact ⟨t,le_min ht (ht.trans h),hEq ▸ p⟩
    · exact ⟨l,le_min (by omega) hl,path⟩
  · rintro ⟨t,ht,h⟩
    exact ⟨t,ht.trans (min_le_left _ _),v,h,hv⟩

end NonadjacentSorting

namespace NonadjacentSorting

private theorem impossible_word : ¬ sortWord [2,1] := by
  rintro ⟨_,_,zs,_,hs,hm⟩
  cases zs with
  | nil =>
    have h := hm (show (0 : Fin [2,1].length) ≤ 1 by decide)
    change 2 ≤ 1 at h
    omega
  | cons p ps =>
    have hp := hs p (by simp)
    change p.1.val + 1 < p.2.val ∨ p.2.val + 1 < p.1.val at hp
    have h₁ : p.1.val < 2 := p.1.isLt
    have h₂ : p.2.val < 2 := p.2.isLt
    omega

/-- The target colors of a clique may appear in any order. The sorting
permutation of the target relabels all vertices in the source instance. -/
def cliqueInstance {m : ℕ} (k : ℕ) (u v : Fin m → ℕ) : List ℕ :=
  if (List.ofFn u).Perm (List.ofFn v) then
    let w := u ∘ Tuple.sort v
    List.ofFn (expanded w (w ∘ Tuple.sort w) (m-min k m))
  else [2,1]

theorem clique_reduction {m : ℕ} (k : ℕ) (u v : Fin m → ℕ) :
    (∃ t ≤ k, Moves t u v) ↔ sortWord (cliqueInstance k u v) := by
  unfold cliqueInstance
  split_ifs with hp
  · let e := Tuple.sort v
    let w := u ∘ e
    have hv : Monotone (v ∘ e) := Tuple.monotone_sort v
    have hmatch := (e.ofFn_comp_perm u).trans (hp.trans (e.ofFn_comp_perm v).symm)
    rw [← sorting_reduction k w]
    constructor
    · rintro ⟨t,b,h⟩
      exact ⟨t,b,v ∘ e,h.reindex e,hv⟩
    · rintro ⟨t,b,y,h,hy⟩
      have eqv : y = v ∘ e := List.ofFn_injective
        (((moves_perm h).symm.trans hmatch).eq_of_pairwise' hy.sortedLE_ofFn.pairwise hv.sortedLE_ofFn.pairwise)
      rw [eqv] at h
      have hh := h.reindex e.symm
      exact ⟨t,b,by simpa [w,Function.comp_def] using hh⟩
  · exact ⟨fun ⟨_,_,p⟩ => (hp (moves_perm p)).elim, fun h => (impossible_word h).elim⟩

theorem clique_output_length {m : ℕ} (k : ℕ) (u v : Fin m → ℕ) :
    (cliqueInstance k u v).length ≤ max 2 (6*m) := by
  unfold cliqueInstance
  split_ifs
  · exact (output_length _ _).trans (le_max_right _ _)
  · exact le_max_left _ _

end NonadjacentSorting
