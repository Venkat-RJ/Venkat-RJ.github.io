import OMAStatements.S_oeis_a359493

namespace A359493Symmetry

open OMA.S_oeis_a359493

private def next (f : ℕ → ℚ) (i : ℕ) := f i / f (i + 1)

private def eval : ℕ → (ℕ → ℚ) → ℚ
  | 0, f => f 0
  | n + 1, f => eval n (next f)

private theorem eval_eq (n : ℕ) (xs : List ℚ) (f : ℕ → ℚ)
    (h : ∀ i ≤ n, xs[i]? = some (f i)) : (ratioRow n xs).head? = some (eval n f) := by
  induction n generalizing xs f with
  | zero => exact List.head?_eq_getElem?.trans (h 0 (by omega))
  | succ n ih =>
    apply ih
    intro i hi
    apply List.getElem?_zipWith_eq_some.mpr
    exact ⟨f i,f (i+1),h i (by omega),by simpa using h (i+1) (by omega),rfl⟩

private theorem symmetry (n : ℕ) (f : ℕ → ℚ) (K : ℚ) (pos : ∀ i ≤ 2*n, 0 < f i)
    (symm : ∀ i j, i+j=2*n → f i * f j = K) (base : n ≠ 0 ∨ K = 1) : eval (2*n) f = 1 := by
  induction n generalizing f K with
  | zero =>
    have h := (symm 0 0 rfl).trans (base.resolve_left (by simp))
    have p := pos 0 (by omega)
    change f 0 = 1
    nlinarith
  | succ n ih =>
    change eval (2*n) (next (next f)) = 1
    apply ih _ 1
    · intro i hi
      dsimp [next]
      exact div_pos (div_pos (pos i (by omega)) (pos (i+1) (by omega)))
                    (div_pos (pos (i+1) (by omega)) (pos (i+1+1) (by omega)))
    · intro i j hij
      have pal (a b : ℕ) (h : a+b=2*n+1) : next f a = next f b := by
        apply (div_eq_div_iff (pos (a+1) (by omega)).ne' (pos (b+1) (by omega)).ne').mpr
        calc
          f a * f (b+1) = K := symm _ _ (by omega)
          _ = f b * f (a+1) := (symm _ _ (by omega)).symm
      change (next f i / next f (i+1)) * (next f j / next f (j+1)) = 1
      rw [pal i (j+1) (by omega),pal j (i+1) (by omega)]
      have pa : next f (i+1) ≠ 0 := div_ne_zero (pos _ (by omega)).ne' (pos _ (by omega)).ne'
      have pb : next f (j+1) ≠ 0 := div_ne_zero (pos _ (by omega)).ne' (pos _ (by omega)).ne'
      field_simp

    · exact Or.inr rfl

/-- Between symmetric divisors, adjacent ratios are a palindrome. Their second
row therefore has reciprocal pairs, including a central value of one. -/
theorem reciprocal_row (n : ℕ) (xs : List ℚ) (f : ℕ → ℚ) (K : ℚ)
    (h : ∀ i ≤ 2*n+2, xs[i]? = some (f i))
    (pos : ∀ i ≤ 2*n+2, 0 < f i)
    (symm : ∀ i j, i+j=2*n+2 → f i * f j = K) :
    (ratioRow (2*n+2) xs).head? = some 1 := by
  rw [eval_eq _ _ _ h]
  exact congrArg some (symmetry (n+1) f K pos symm (Or.inl (by omega)))

private theorem sorted_divisors (k : ℕ) :
    k.divisors.sort = k.divisorsAntidiagonalList.map Prod.fst := by
  have hs := Nat.sortedLT_map_fst_divisorsAntidiagonalList (n := k)
  have he : (k.divisorsAntidiagonalList.map Prod.fst).toFinset = k.divisors := by
    calc
      _ = k.divisorsAntidiagonalList.toFinset.image Prod.fst := by ext; simp only [List.mem_toFinset, Finset.mem_image, List.mem_map]
      _ = _ := by rw [Nat.toFinset_divisorsAntidiagonalList, Nat.image_fst_divisorsAntidiagonal]
  rw [← he]
  exact (List.toFinset_sort _ hs.nodup).2 hs.sortedLE.pairwise

private theorem odd_length {s : ℕ} (hs : 0 < s) : Odd (s^2).divisors.card := by
  rw [Nat.card_divisors (by positivity)]
  apply Finset.prod_induction _ _ (fun _ _ ha hb => ha.mul hb) odd_one
  intro p _
  exact ⟨s.factorization p, by simp [Nat.factorization_pow, two_mul]⟩

/-- Every positive perfect square has bottom quotient equal to one. -/
theorem square_mem (s : ℕ) (hs : 0 < s) : IsA359493 (s^2) := by
  rcases eq_or_ne s 1 with rfl | hone
  · exact ⟨by decide, by norm_num [bottom, divisorRow, ratioRow]⟩
  have hk : 0 < s^2 := by positivity
  obtain ⟨m, hcard⟩ := odd_length hs
  obtain _ | m := m
  · have h1 := (Nat.divisors_card_eq_one_iff (s^2)).mp (by simpa using hcard)
    have : 2 ≤ s := by omega
    nlinarith
  let l := (s^2).divisorsAntidiagonalList
  let f (i : ℕ) : ℚ := (l[i]?.getD (0,0)).1
  have hlen : l.length = 2*m+3 := by
    have he := congrArg List.length (sorted_divisors (s^2))
    simp only [Finset.length_sort, List.length_map] at he
    dsimp [l]
    omega
  have hrow : divisorRow (s^2) = l.map (fun x => (x.1 : ℚ)) := by
    simp [divisorRow, sorted_divisors, List.map_map, Function.comp_def, l]
  refine ⟨hk, ?_⟩
  change (ratioRow ((divisorRow (s^2)).length-1) (divisorRow (s^2))).head? = some 1
  rw [hrow, List.length_map, hlen, show 2*m+3-1=2*m+2 by omega]
  apply reciprocal_row m _ f (s^2)
  · intro i hi
    have hi' : i < l.length := by omega
    simp [f, List.getElem?_eq_getElem hi']
  · intro i hi
    have hi' : i < l.length := by omega
    have h := Nat.mem_divisorsAntidiagonalList.mp (List.getElem_mem (l := l) (n := i) hi')
    have hp := (mul_ne_zero_iff.mp (h.1.symm ▸ h.2)).1
    simpa [f, List.getElem?_eq_getElem hi'] using hp.bot_lt
  · intro i j hij
    have hi : i < l.length := by omega
    have hj : j < l.length := by omega
    have hrev : l.reverse = l.map Prod.swap := Nat.reverse_divisorsAntidiagonalList _
    have he := congrArg (fun xs : List (ℕ × ℕ) => xs[j]?) hrev
    simp only [List.getElem?_reverse hj, show l.length-1-j=i by omega, List.getElem?_map,
      List.getElem?_eq_getElem hi, List.getElem?_eq_getElem hj, Option.map_some, Option.some.injEq] at he
    have h := (Nat.mem_divisorsAntidiagonalList.mp (List.getElem_mem (l := l) (n := j) hj)).1
    simp only [f, List.getElem?_eq_getElem hi, List.getElem?_eq_getElem hj, Option.getD_some]
    exact_mod_cast (show l[i].1*l[j].1=s^2 by rw [he, Nat.mul_comm]; exact h)

/-- Every sixth power of a positive multiple of six is an abundant cube
whose divisor quotient triangle ends in one. -/
theorem counterexamples (m : ℕ) (hm : 0 < m) :
    IsA124581 ((6*m)^6) ∧ IsA359493 ((6*m)^6) := by
  constructor
  · refine ⟨⟨(6*m)^2, by positivity, by rw [← pow_mul]⟩, Nat.abundant_twelve.of_dvd ?_ (by positivity)⟩
    exact ⟨3888*m^6, by ring⟩
  · rw [show (6*m)^6 = ((6*m)^3)^2 by ring]
    exact square_mem _ (by positivity)

end A359493Symmetry
#print axioms A359493Symmetry.counterexamples
