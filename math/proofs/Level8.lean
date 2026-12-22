import Noema

set_option autoImplicit false
set_option warningAsError true

-- One whole level of the residue tree (descent.py): the classes mod 2^8.
namespace Noema

-- While a is even, a * k + b has the parity of b, so one step is forced for every k.
def forced (p : Nat × Nat) : Nat × Nat :=
  if p.2 % 2 = 0 then (p.1 / 2, p.2 / 2) else (3 * p.1, 3 * p.2 + 1)

def affine : Nat → Nat → Nat × Nat
  | 0, r => (256, r)
  | t + 1, r => forced (affine t r)

def parityFixed (t r : Nat) : Bool :=
  (List.range t).all fun s => (affine s r).1 % 2 == 0

theorem orbit_affine (r k t : Nat) (fixed : parityFixed t r = true) :
    orbit t (256 * k + r) = (affine t r).1 * k + (affine t r).2 := by
  induction t with
  | zero => rfl
  | succ t ih =>
    unfold parityFixed at fixed
    rw [List.all_eq_true] at fixed
    have before : parityFixed t r = true := by
      unfold parityFixed
      rw [List.all_eq_true]
      intro s hs
      have := List.mem_range.mp hs
      exact fixed s (List.mem_range.mpr (by omega))
    have even : (affine t r).1 = 2 * ((affine t r).1 / 2) := by
      have h : (affine t r).1 % 2 = 0 := by
        simpa using fixed t (List.mem_range.mpr (Nat.lt_succ_self t))
      omega
    have halved : (affine t r).1 * k = 2 * ((affine t r).1 / 2 * k) := by
      rw [← Nat.mul_assoc, ← even]
    show step (orbit t (256 * k + r)) = (forced (affine t r)).1 * k + (forced (affine t r)).2
    rw [ih before]
    unfold step forced
    by_cases parity : (affine t r).2 % 2 = 0
    · have h : ((affine t r).1 * k + (affine t r).2) % 2 = 0 := by omega
      rw [ite_eq_left h, ite_eq_left parity]
      dsimp only
      omega
    · have h : ¬((affine t r).1 * k + (affine t r).2) % 2 = 0 := by omega
      rw [ite_eq_right h, ite_eq_right parity]
      dsimp only
      rw [Nat.mul_assoc]
      omega

-- Every member 256k+r with k >= k0 is below its start after t steps.
def descends (t r k0 : Nat) : Bool :=
  parityFixed t r && decide ((affine t r).1 ≤ 256) &&
    decide ((affine t r).1 * k0 + (affine t r).2 < 256 * k0 + r)

-- No member 256k+r is below its start after t steps.
def stays (t r : Nat) : Bool :=
  parityFixed t r && decide (256 ≤ (affine t r).1) && decide (r ≤ (affine t r).2)

theorem member_below (t r k0 k : Nat) (h : descends t r k0 = true) (large : k0 ≤ k) :
    orbit t (256 * k + r) < 256 * k + r := by
  unfold descends at h
  simp only [Bool.and_eq_true, decide_eq_true_eq] at h
  obtain ⟨⟨fixed, small⟩, base⟩ := h
  rw [orbit_affine r k t fixed]
  obtain ⟨j, rfl⟩ := Nat.exists_eq_add_of_le large
  rw [Nat.mul_add, Nat.mul_add]
  have := Nat.mul_le_mul_right j small
  omega

theorem member_stays (t r k : Nat) (h : stays t r = true) :
    256 * k + r ≤ orbit t (256 * k + r) := by
  unfold stays at h
  simp only [Bool.and_eq_true, decide_eq_true_eq] at h
  obtain ⟨⟨fixed, large⟩, base⟩ := h
  rw [orbit_affine r k t fixed]
  have := Nat.mul_le_mul_right k large
  omega

def levelEight : List Nat := [39, 79, 95, 123, 175, 199, 219]

def closes (r : Nat) : Bool :=
  ((List.range 13).all fun t => stays t r) && descends 13 r 0

-- A listed class first descends at step 13. Any other class has already descended
-- (classes 0 and 1 from k = 1) or has not descended at step 13.
def rowOk (r : Nat) : Bool :=
  if r ∈ levelEight then closes r
  else ((List.range 13).any fun t => descends t r (if r < 2 then 1 else 0)) || stays 13 r

theorem level_eight_table : (List.range 256).all rowOk = true := by
  decide +kernel

theorem first_descent_thirteen_iff (n : Nat) :
    FirstDescent n 13 ↔ n % 256 ∈ levelEight := by
  have parts : 256 * (n / 256) + n % 256 = n := Nat.div_add_mod n 256
  have row : rowOk (n % 256) = true :=
    List.all_eq_true.mp level_eight_table (n % 256)
      (List.mem_range.mpr (Nat.mod_lt _ (by decide)))
  generalize n / 256 = k at parts
  generalize n % 256 = r at parts row ⊢
  subst parts
  unfold rowOk at row
  by_cases listed : r ∈ levelEight
  · rw [ite_eq_left listed] at row
    unfold closes at row
    rw [Bool.and_eq_true] at row
    obtain ⟨early, last⟩ := row
    constructor
    · intro _
      exact listed
    · intro _
      constructor
      · exact member_below 13 r 0 k last (Nat.zero_le k)
      · intro s hs
        exact member_stays s r k (List.all_eq_true.mp early s (List.mem_range.mpr hs))
  · rw [ite_eq_right listed, Bool.or_eq_true] at row
    constructor
    · intro descent
      exfalso
      obtain ⟨down, waits⟩ := descent
      rcases row with early | last
      · obtain ⟨t, ht, fell⟩ := List.any_eq_true.mp early
        have before := List.mem_range.mp ht
        by_cases large : (if r < 2 then 1 else 0) ≤ k
        · have := member_below t r _ k fell large
          have := waits t before
          omega
        · have small : 256 * k + r = 0 ∨ 256 * k + r = 1 := by
            split at large <;> omega
          rcases small with h | h <;> rw [h] at down <;> revert down <;> decide
      · have := member_stays 13 r k last
        omega
    · intro h
      exact absurd h listed

-- The level's term in the A100982 row.
theorem level_eight_count :
    ((List.range 256).filter fun r => decide (r ∈ levelEight)).length = 7 := by
  decide +kernel

#print axioms first_descent_thirteen_iff
#print axioms level_eight_count

end Noema
