/-
The two symmetry weights are sound. The counting tree may try only right moves first and count each twice: flipping
every move of a table (`mir` on each choice) keeps whether and when it halts, so both halves of the sum over
completions are equal. It may also try one unused state and count it once for each: swapping two states other than
the start state (`renT`) keeps whether and when a table halts. No tree here uses either weight yet.
-/
import FarCerts.CountSum

set_option autoImplicit false

namespace FAR
namespace Count

theorem perm_sum {l1 l2 : List Nat} (h : l1.Perm l2) : l1.sum = l2.sum := by
  induction h with
  | nil => rfl
  | cons x _ ih => simp only [List.sum_cons, ih]
  | swap x y l => simp only [List.sum_cons]; omega
  | trans _ _ ih1 ih2 => exact ih1.trans ih2

/-- Renaming the choices by s, a reordering of 0 to b - 1, can be moved from the partial table onto its completions. -/
theorem Sm_relabel (b : Nat) (s : Nat → Nat) (hs : ((List.range b).map s).Perm (List.range b)) :
    ∀ (p : List (Option Nat)) (f : List (Option Nat) → Nat),
    Sm b f (p.map (Option.map s)) = Sm b (fun t => f (t.map (Option.map s))) p
  | [], f => by simp [Sm]
  | none :: p, f => by
    simp only [List.map_cons, Option.map_none, Sm]
    rw [← perm_sum (hs.map fun c => Sm b (fun t => f (some c :: t)) (p.map (Option.map s))), List.map_map]
    exact sum_congr _ fun c _ => Sm_relabel b s hs p (fun t => f (some (s c) :: t))
  | some c :: p, f => by
    simp only [List.map_cons, Option.map_some, Sm]
    exact Sm_relabel b s hs p (fun t => f (some (s c) :: t))

/-- The same choice with the move flipped. Halting choices have no move. -/
def mir (c : Nat) : Nat := if c < 4 then c else if (c - 4) / 2 % 2 = 1 then c - 2 else c + 2

theorem ruleAt_mir (c : Nat) : ruleAt (mir c) = (ruleAt c).map (fun r => (r.1, !r.2.1, r.2.2)) := by
  by_cases h : c < 4
  · have hm : mir c = c := by unfold mir; rw [if_pos h]
    rw [hm]; unfold ruleAt; rw [if_pos h] <;> rfl
  · by_cases hd : (c - 4) / 2 % 2 = 1
    · have hm : mir c = c - 2 := by unfold mir; rw [if_neg h, if_pos hd]
      rw [hm]; unfold ruleAt
      rw [if_neg (show ¬ c - 2 < 4 by omega), if_neg h, Option.map_some,
        show (c - 2 - 4) % 2 = (c - 4) % 2 by omega, show (c - 2 - 4) / 2 % 2 = 0 by omega,
        show (c - 2 - 4) / 4 = (c - 4) / 4 by omega, hd] <;> rfl
    · have hd0 : (c - 4) / 2 % 2 = 0 := by omega
      have hm : mir c = c + 2 := by unfold mir; rw [if_neg h, if_neg hd]
      rw [hm]; unfold ruleAt
      rw [if_neg (show ¬ c + 2 < 4 by omega), if_neg h, Option.map_some,
        show (c + 2 - 4) % 2 = (c - 4) % 2 by omega, show (c + 2 - 4) / 2 % 2 = 1 by omega,
        show (c + 2 - 4) / 4 = (c - 4) / 4 by omega, hd0] <;> rfl

theorem get_mir (t : List (Option Nat)) (q a : Nat) :
    (mach (t.map (Option.map mir))).get q a = (mach t).mirror.get q a := by
  rw [get_mirror, get_mach, get_mach]; unfold look
  by_cases ha : a < 2
  · rw [if_pos ha, if_pos ha]
    have h : (t.map (Option.map mir)).getD (2 * q + a) none = (t.getD (2 * q + a) none).map mir := by
      simp only [List.getD_eq_getElem?_getD, List.getElem?_map]
      cases t[2 * q + a]? <;> rfl
    rw [h]
    cases t.getD (2 * q + a) none with
    | none => rfl
    | some c => exact ruleAt_mir c
  · rw [if_neg ha, if_neg ha] <;> rfl

/-- Halting depends only on the rules a machine looks up. -/
theorem haltsAt_congr {M N : Machine} (h : ∀ q a, M.get q a = N.get q a) (k : Nat) : haltsAt M k = haltsAt N k := by
  have hs : ∀ c, step M c = step N c := fun c => by unfold step; rw [h]
  have hr : ∀ j c, run M j c = run N j c := by
    intro j
    induction j with
    | zero => intro c; rfl
    | succ j ih => intro c; simp only [run]; rw [hs, funext ih]
  unfold haltsAt
  simp only [hr, h]

theorem F_mir (B : Nat) (w : Nat → Nat) (t : List (Option Nat)) : F B w (t.map (Option.map mir)) = F B w t := by
  unfold F
  refine sum_congr _ fun j _ => ?_
  rw [haltsAt_congr (get_mir t) j, haltsAt_mirror]

/-- A partial table and its mirror image have the same weighted count of halting completions. -/
theorem Sm_mirror (b B : Nat) (w : Nat → Nat) (hb : ((List.range b).map mir).Perm (List.range b))
    (p : List (Option Nat)) : Sm b (F B w) (p.map (Option.map mir)) = Sm b (F B w) p := by
  rw [Sm_relabel b mir hb]
  exact Sm_congr p _ _ fun t _ => F_mir B w t

/-- At 4 states (20 choices per entry) flipping the move only reorders the choices. -/
theorem mir_perm4 : ((List.range 20).map mir).Perm (List.range 20) := by decide

/-- At 4 states, a first rule and its mirror image count the same. -/
theorem first_move_mirror4 (B : Nat) (w : Nat → Nat) (l c : Nat) :
    Sm 20 (F B w) ((List.replicate l none).set 0 (some (mir c))) =
      Sm 20 (F B w) ((List.replicate l none).set 0 (some c)) := by
  have h := Sm_mirror 20 B w mir_perm4 ((List.replicate l none).set 0 (some c))
  simpa only [List.map_set, List.map_replicate, Option.map_none, Option.map_some] using h

/-- Swap states x and y. -/
def swp (x y q : Nat) : Nat := if q = x then y else if q = y then x else q

theorem swp_swp (x y q : Nat) : swp x y (swp x y q) = q := by
  unfold swp
  by_cases h1 : q = x
  · rw [if_pos h1]
    by_cases h2 : y = x
    · rw [if_pos h2, h1, h2]
    · rw [if_neg h2, if_pos rfl, h1]
  · rw [if_neg h1]
    by_cases h2 : q = y
    · rw [if_pos h2, if_pos rfl, h2]
    · rw [if_neg h2, if_neg h1, if_neg h2]

theorem swp_lt {x y q n : Nat} (hx : x < n) (hy : y < n) (hq : q < n) : swp x y q < n := by
  unfold swp
  by_cases h1 : q = x
  · rw [if_pos h1]; exact hy
  · rw [if_neg h1]
    by_cases h2 : q = y
    · rw [if_pos h2]; exact hx
    · rw [if_neg h2]; exact hq

/-- Where entry e goes when states x and y swap rows. -/
def posSw (x y e : Nat) : Nat := 2 * swp x y (e / 2) + e % 2

theorem posSw_posSw (x y e : Nat) : posSw x y (posSw x y e) = e := by
  have h1 : posSw x y e / 2 = swp x y (e / 2) := by unfold posSw; omega
  have h2 : posSw x y e % 2 = e % 2 := by unfold posSw; omega
  show 2 * swp x y (posSw x y e / 2) + posSw x y e % 2 = e
  rw [h1, h2, swp_swp]; omega

/-- The same choice with its target state renamed. Halting choices have no target. -/
def ren (x y c : Nat) : Nat := if c < 4 then c else 4 + 4 * swp x y ((c - 4) / 4) + (c - 4) % 4

theorem ruleAt_ren (x y c : Nat) : ruleAt (ren x y c) = (ruleAt c).map (fun r => (r.1, r.2.1, swp x y r.2.2)) := by
  by_cases h : c < 4
  · have hr : ren x y c = c := if_pos h
    rw [hr]; unfold ruleAt; rw [if_pos h] <;> rfl
  · have hr : ren x y c = 4 + 4 * swp x y ((c - 4) / 4) + (c - 4) % 4 := if_neg h
    rw [hr]; unfold ruleAt
    rw [if_neg (show ¬ 4 + 4 * swp x y ((c - 4) / 4) + (c - 4) % 4 < 4 by omega), if_neg h, Option.map_some,
      show (4 + 4 * swp x y ((c - 4) / 4) + (c - 4) % 4 - 4) % 2 = (c - 4) % 2 by omega,
      show (4 + 4 * swp x y ((c - 4) / 4) + (c - 4) % 4 - 4) / 2 % 2 = (c - 4) / 2 % 2 by omega,
      show (4 + 4 * swp x y ((c - 4) / 4) + (c - 4) % 4 - 4) / 4 = swp x y ((c - 4) / 4) by omega] <;> rfl

/-- The table with states x and y renamed: their rows swap, and so do the targets. -/
def renT (x y : Nat) (p : List (Option Nat)) : List (Option Nat) :=
  (List.range p.length).map fun e => (p.getD (posSw x y e) none).map (ren x y)

theorem length_renT (x y : Nat) (p : List (Option Nat)) : (renT x y p).length = p.length := by
  simp [renT]

theorem getElem?_renT (x y : Nat) (p : List (Option Nat)) (i : Nat) (h : i < p.length) :
    (renT x y p)[i]? = some ((p.getD (posSw x y i) none).map (ren x y)) := by
  unfold renT; rw [List.getElem?_map, List.getElem?_range h] <;> rfl

theorem getD_renT (x y : Nat) (p : List (Option Nat)) (i : Nat) (d : Option Nat) (h : i < p.length) :
    (renT x y p).getD i d = (p.getD (posSw x y i) none).map (ren x y) := by
  rw [List.getD_eq_getElem?_getD, getElem?_renT x y p i h] <;> rfl

theorem posSw_lt {x y e n : Nat} (hx : x < n) (hy : y < n) (he : e < 2 * n) : posSw x y e < 2 * n := by
  have := swp_lt hx hy (show e / 2 < n by omega)
  unfold posSw; omega

theorem renT_set (x y n : Nat) (p : List (Option Nat)) (e c : Nat) (hl : p.length = 2 * n) (hx : x < n)
    (hy : y < n) (he : e < p.length) :
    renT x y (p.set e (some c)) = (renT x y p).set (posSw x y e) (some (ren x y c)) := by
  have hpe : posSw x y e < p.length := by
    have := posSw_lt hx hy (show e < 2 * n by omega)
    omega
  apply List.ext_getElem?
  intro i
  by_cases hi : i < p.length
  · rw [getElem?_renT x y (p.set e (some c)) i (by rw [List.length_set]; exact hi)]
    by_cases h : posSw x y e = i
    · have h' : posSw x y i = e := by rw [← h, posSw_posSw]
      rw [h', h, List.getElem?_set_self (show i < (renT x y p).length by rw [length_renT]; exact hi),
        List.getD_eq_getElem?_getD, List.getElem?_set_self he]
      all_goals rfl
    · have h' : posSw x y i ≠ e := fun h' => h (by rw [← h', posSw_posSw])
      rw [List.getElem?_set_ne h, getElem?_renT x y p i hi, List.getD_eq_getElem?_getD,
        List.getElem?_set_ne (Ne.symm h'), ← List.getD_eq_getElem?_getD]
      all_goals rfl
  · rw [List.getElem?_eq_none, List.getElem?_eq_none]
    all_goals (simp only [length_renT, List.length_set]; exact Nat.le_of_not_lt hi)

theorem lt_of_none {p : List (Option Nat)} {e : Nat} (h : p.getD e (some 0) = none) :
    e < p.length ∧ p.getD e none = none := by
  by_cases hlt : e < p.length
  · refine ⟨hlt, ?_⟩
    simp only [List.getD_eq_getElem?_getD, List.getElem?_eq_getElem hlt, Option.getD_some] at h ⊢
    exact h
  · rw [List.getD_eq_getElem?_getD, List.getElem?_eq_none (Nat.le_of_not_lt hlt)] at h
    cases h

theorem exists_none : ∀ (p : List (Option Nat)) (k : Nat), nones p = k + 1 → ∃ e, p.getD e (some 0) = none
  | [], _, h => by simp [nones] at h
  | none :: _, _, _ => ⟨0, rfl⟩
  | some _ :: p, k, h => by
    obtain ⟨e, he⟩ := exists_none p k (by simpa [nones] using h)
    exact ⟨e + 1, by simpa using he⟩

theorem Sm_full (b : Nat) : ∀ (p : List (Option Nat)) (f : List (Option Nat) → Nat), nones p = 0 → Sm b f p = f p
  | [], f, _ => by simp [Sm]
  | none :: _, _, h => by simp [nones] at h
  | some c :: p, f, h => by
    simp only [Sm]
    exact Sm_full b p (fun t => f (some c :: t)) (by simpa [nones] using h)

/-- Renaming states, rows and targets together, can be moved from the partial table onto its completions. -/
theorem Sm_rename (b x y n : Nat) (hx : x < n) (hy : y < n)
    (hs : ((List.range b).map (ren x y)).Perm (List.range b)) :
    ∀ (k : Nat) (p : List (Option Nat)) (f : List (Option Nat) → Nat), p.length = 2 * n → nones p = k →
      Sm b f (renT x y p) = Sm b (fun t => f (renT x y t)) p
  | 0, p, f, hl, hk => by
    have h0 : nones (renT x y p) = 0 := by
      cases hr : nones (renT x y p) with
      | zero => rfl
      | succ m =>
        obtain ⟨e, he⟩ := exists_none _ _ hr
        have hlt : e < p.length := by
          have := (lt_of_none he).1
          rwa [length_renT] at this
        have hpe : posSw x y e < p.length := by
          have := posSw_lt hx hy (show e < 2 * n by omega)
          omega
        rw [getD_renT x y p e _ hlt] at he
        have hn : p.getD (posSw x y e) (some 0) = none := by
          simp only [List.getD_eq_getElem?_getD, List.getElem?_eq_getElem hpe, Option.getD_some] at he ⊢
          exact Option.map_eq_none_iff.1 he
        have := nones_set p (posSw x y e) 0 hn
        omega
    rw [Sm_full b _ f h0, Sm_full b p _ hk]
  | k + 1, p, f, hl, hk => by
    obtain ⟨e, he⟩ := exists_none p k hk
    have hlt := (lt_of_none he).1
    have hpe : posSw x y e < p.length := by
      have := posSw_lt hx hy (show e < 2 * n by omega)
      omega
    have he' : (renT x y p).getD (posSw x y e) (some 0) = none := by
      rw [getD_renT x y p _ _ hpe, posSw_posSw, (lt_of_none he).2] <;> rfl
    rw [Sm_split b (renT x y p) f _ he', Sm_split b p _ _ he]
    rw [← perm_sum (hs.map fun c => Sm b f ((renT x y p).set (posSw x y e) (some c))), List.map_map]
    exact sum_congr _ fun c _ => by
      show Sm b f ((renT x y p).set (posSw x y e) (some (ren x y c))) = _
      rw [← renT_set x y n p e c hl hx hy hlt]
      exact Sm_rename b x y n hx hy hs k (p.set e (some c)) f (by rw [List.length_set]; exact hl)
        (by have := nones_set p e c he; omega)

/-- The same configuration with its state renamed. -/
def rho (x y : Nat) (c : Config) : Config := ⟨swp x y c.q, c.L, c.a, c.R⟩

theorem get_renT (x y n : Nat) (t : List (Option Nat)) (hl : t.length = 2 * n) (hx : x < n) (hy : y < n) (q a : Nat) :
    (mach (renT x y t)).get (swp x y q) a = ((mach t).get q a).map (fun r => (r.1, r.2.1, swp x y r.2.2)) := by
  rw [get_mach, get_mach]; unfold look
  by_cases ha : a < 2
  · rw [if_pos ha, if_pos ha]
    have h : (renT x y t).getD (2 * swp x y q + a) none = (t.getD (2 * q + a) none).map (ren x y) := by
      by_cases hlt : 2 * swp x y q + a < t.length
      · have hp : posSw x y (2 * swp x y q + a) = 2 * q + a := by
          unfold posSw
          rw [show (2 * swp x y q + a) / 2 = swp x y q by omega,
            show (2 * swp x y q + a) % 2 = a by omega, swp_swp]
        rw [getD_renT x y t _ _ hlt, hp]
      · have hq : ¬ q < n := fun h => hlt (by have := swp_lt hx hy h; omega)
        rw [List.getD_eq_getElem?_getD,
          List.getElem?_eq_none (show (renT x y t).length ≤ 2 * swp x y q + a by rw [length_renT]; omega),
          List.getD_eq_getElem?_getD, List.getElem?_eq_none (show t.length ≤ 2 * q + a by omega)]
        all_goals rfl
    rw [h]
    cases t.getD (2 * q + a) none with
    | none => rfl
    | some c => exact ruleAt_ren x y c
  · rw [if_neg ha, if_neg ha] <;> rfl

theorem step_renT (x y n : Nat) (t : List (Option Nat)) (hl : t.length = 2 * n) (hx : x < n) (hy : y < n) (c : Config) :
    step (mach (renT x y t)) (rho x y c) = (step (mach t) c).map (rho x y) := by
  unfold step
  simp only [rho, get_renT x y n t hl hx hy]
  cases (mach t).get c.q c.a with
  | none => rfl
  | some r =>
    obtain ⟨w, dir, m⟩ := r
    cases dir <;> rfl

theorem run_renT (x y n : Nat) (t : List (Option Nat)) (hl : t.length = 2 * n) (hx : x < n) (hy : y < n) :
    ∀ (k : Nat) (c : Config), run (mach (renT x y t)) k (rho x y c) = (run (mach t) k c).map (rho x y)
  | 0, _ => rfl
  | k + 1, c => by
    simp only [run, step_renT x y n t hl hx hy]
    cases step (mach t) c with
    | none => rfl
    | some c1 => exact run_renT x y n t hl hx hy k c1

/-- Renaming two states other than the start state keeps whether and when a table halts. -/
theorem haltsAt_renT (x y n : Nat) (t : List (Option Nat)) (hl : t.length = 2 * n) (hx : x < n) (hy : y < n)
    (hx0 : 0 ≠ x) (hy0 : 0 ≠ y) (k : Nat) : haltsAt (mach (renT x y t)) k = haltsAt (mach t) k := by
  have h0 : swp x y 0 = 0 := by unfold swp; rw [if_neg hx0, if_neg hy0]
  have hb : rho x y blank = blank := by
    show (⟨swp x y 0, [], 0, []⟩ : Config) = ⟨0, [], 0, []⟩
    rw [h0]
  unfold haltsAt
  have := run_renT x y n t hl hx hy k blank
  rw [hb] at this
  rw [this]
  cases run (mach t) k blank with
  | none => rfl
  | some c =>
    simp only [Option.map, rho, get_renT x y n t hl hx hy]
    cases (mach t).get c.q c.a <;> rfl

theorem compl_length {b : Nat} : ∀ (p t : List (Option Nat)), Compl b p t → t.length = p.length
  | [], [], _ => rfl
  | none :: p, some _ :: t, h => by simp [compl_length p t h.2]
  | some _ :: p, some _ :: t, h => by simp [compl_length p t h.2]
  | [], _ :: _, h | _ :: _, [], h | none :: _, none :: _, h | some _ :: _, none :: _, h => by simp [Compl] at h

/-- A partial table and its renaming have the same weighted count of halting completions. -/
theorem Sm_renT (b B : Nat) (w : Nat → Nat) (x y n : Nat) (hx : x < n) (hy : y < n) (hx0 : 0 ≠ x) (hy0 : 0 ≠ y)
    (hs : ((List.range b).map (ren x y)).Perm (List.range b)) (p : List (Option Nat)) (hl : p.length = 2 * n) :
    Sm b (F B w) (renT x y p) = Sm b (F B w) p := by
  rw [Sm_rename b x y n hx hy hs (nones p) p _ hl rfl]
  refine Sm_congr p _ _ fun t ht => ?_
  unfold F
  refine sum_congr _ fun j _ => ?_
  rw [haltsAt_renT x y n t ((compl_length p t ht).trans hl) hx hy hx0 hy0]

/-- While p cannot tell states x and y apart, a choice that goes to one counts the same as going to the other. -/
theorem fresh_state_rename (b B : Nat) (w : Nat → Nat) (x y n : Nat) (hx : x < n) (hy : y < n) (hx0 : 0 ≠ x)
    (hy0 : 0 ≠ y) (hs : ((List.range b).map (ren x y)).Perm (List.range b)) (p : List (Option Nat))
    (hl : p.length = 2 * n) (hfix : renT x y p = p) (e : Nat) (he : e < p.length) (hrow : posSw x y e = e) (c : Nat) :
    Sm b (F B w) (p.set e (some (ren x y c))) = Sm b (F B w) (p.set e (some c)) := by
  have h := Sm_renT b B w x y n hx hy hx0 hy0 hs (p.set e (some c)) (by rw [List.length_set]; exact hl)
  rwa [renT_set x y n p e c hl hx hy he, hfix, hrow] at h

/-- At 4 states, swapping any two of states 1, 2 and 3 only reorders the choices. -/
theorem ren_perm4 : ((List.range 20).map (ren 1 2)).Perm (List.range 20) ∧
    ((List.range 20).map (ren 1 3)).Perm (List.range 20) ∧ ((List.range 20).map (ren 2 3)).Perm (List.range 20) :=
  ⟨by decide, by decide, by decide⟩

/-- At 4 states, a first rule going to state 2 or 3 counts the same as one going to state 1. -/
theorem first_move_rename4 (B : Nat) (w : Nat → Nat) (c : Nat) :
    Sm 20 (F B w) ((List.replicate 8 none).set 0 (some (ren 1 2 c))) =
        Sm 20 (F B w) ((List.replicate 8 none).set 0 (some c)) ∧
      Sm 20 (F B w) ((List.replicate 8 none).set 0 (some (ren 1 3 c))) =
        Sm 20 (F B w) ((List.replicate 8 none).set 0 (some c)) :=
  ⟨fresh_state_rename 20 B w 1 2 4 (by omega) (by omega) (by omega) (by omega) ren_perm4.1 (List.replicate 8 none)
      (by simp) (by decide) 0 (by simp) (by decide) c,
    fresh_state_rename 20 B w 1 3 4 (by omega) (by omega) (by omega) (by omega) ren_perm4.2.1 (List.replicate 8 none)
      (by simp) (by decide) 0 (by simp) (by decide) c⟩

end Count
end FAR
