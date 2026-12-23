/-
The mirror symmetry weight is sound, for any number of states. The counting tree may try only right moves first and
count each twice: flipping every move of a table (`mir` on each choice) keeps whether and when it halts, so both
halves of the sum over completions are equal. The weights for renaming states are not proved here.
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

end Count
end FAR
