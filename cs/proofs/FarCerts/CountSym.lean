/-
The 4-state counting tree that uses the symmetry weights, and its soundness. `first_rule4` (Symmetry.lean) leaves
two first rules to search. Below them, while a partial table cannot tell states 2 and 3 apart, `tree4` tries only
the choices that go to state 2 and counts each twice. `count4` turns the two replays into the count over every
4-state table. Only a small step bound is replayed here: the full count still needs BB(4) as its bound.
-/
import FarCerts.CountTree
import FarCerts.Symmetry

set_option autoImplicit false

namespace FAR
namespace Count

/-- Swapping states 2 and 3 changes neither the partial table p nor the row of entry e. -/
abbrev Alike (p : List (Option Nat)) (e : Nat) : Prop := p.length = 8 ∧ renT 2 3 p = p ∧ posSw 2 3 e = e

/-- The choices to try at entry e: those going to state 3 (16 to 19) are left out when state 2 stands for both. -/
def kids4 (p : List (Option Nat)) (e : Nat) : List Nat := if Alike p e then List.range 16 else List.range 20

/-- How many choices x stands for at entry e. -/
def mult4 (p : List (Option Nat)) (e x : Nat) : Nat := if 12 ≤ x ∧ Alike p e then 2 else 1

/-- Any f that agrees on states 2 and 3 can be added up over 16 choices, with the last 4 counted twice. -/
theorem sum_alike (f m : Nat → Nat) (hf : ∀ c, f (ren 2 3 c) = f c) (h1 : ∀ x, x < 12 → m x = 1)
    (h2 : ∀ x, 12 ≤ x → m x = 2) :
    ((List.range 16).map fun x => m x * f x).sum = ((List.range 20).map f).sum := by
  have r : ∀ c d, ren 2 3 c = d → f d = f c := fun c d h => h ▸ hf c
  have e16 := r 12 16 (by decide)
  have e17 := r 13 17 (by decide)
  have e18 := r 14 18 (by decide)
  have e19 := r 15 19 (by decide)
  rw [show List.range 16 = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15] by decide,
    show List.range 20 = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19] by decide]
  simp only [List.map_cons, List.map_nil, List.sum_cons, List.sum_nil, e16, e17, e18, e19,
    h1 0 (by decide), h1 1 (by decide), h1 2 (by decide), h1 3 (by decide), h1 4 (by decide), h1 5 (by decide),
    h1 6 (by decide), h1 7 (by decide), h1 8 (by decide), h1 9 (by decide), h1 10 (by decide), h1 11 (by decide),
    h2 12 (by decide), h2 13 (by decide), h2 14 (by decide), h2 15 (by decide), Nat.one_mul]
  clear r hf h1 h2 e16 e17 e18 e19
  omega

/-- Trying only `kids4`, each counted `mult4` times, gives the sum over every completion. -/
theorem sum_kids4 (B : Nat) (w : Nat → Nat) (p : List (Option Nat)) (e : Nat) (he : p.getD e (some 0) = none) :
    ((kids4 p e).map fun x => mult4 p e x * Sm 20 (F B w) (p.set e (some x))).sum = Sm 20 (F B w) p := by
  rw [Sm_split 20 p (F B w) e he]
  by_cases h : Alike p e
  · have hk : kids4 p e = List.range 16 := by unfold kids4; exact if_pos h
    have hf : ∀ c, Sm 20 (F B w) (p.set e (some (ren 2 3 c))) = Sm 20 (F B w) (p.set e (some c)) := fun c =>
      fresh_state_rename 20 B w 2 3 4 (by omega) (by omega) (by omega) (by omega) ren_perm4.2.2 p h.1 h.2.1 e
        (lt_of_none he).1 h.2.2 c
    rw [hk]
    exact sum_alike (fun x => Sm 20 (F B w) (p.set e (some x))) (mult4 p e) hf
      (fun x hx => by unfold mult4; exact if_neg fun hc => absurd hc.1 (Nat.not_le_of_lt hx))
      (fun x hx => by unfold mult4; exact if_pos ⟨hx, h⟩)
  · have hk : kids4 p e = List.range 20 := by unfold kids4; exact if_neg h
    have hm : ∀ x, mult4 p e x = 1 := fun x => by unfold mult4; exact if_neg fun hc => h hc.2
    rw [hk]
    exact sum_congr _ fun x _ => by simp only [hm, Nat.one_mul]

/-- `tree` (CountTree.lean) at 4 states, with the choices cut to `kids4` and each value counted `mult4` times. -/
def tree4 (B : Nat) (w : Nat → Nat) : Nat → List (Option Nat) → Nat → Config → Stored → Option (Nat × Stored)
  | 0, _, _, _, _ => none
  | f + 1, p, k, c, S =>
    if S.head?.map (·.1) = some p then some ((S.headD ([], 0)).2, S.tail) else
    match firstStuck (mach p) (B + 1 - k) k c with
    | none => some (0, S)
    | some (k', d) =>
      if d.a < 2 ∧ (p.getD (2 * d.q + d.a) (some 0)).isNone then
        chain (fun x S => (if x < 4 then some (w (k' + 1) * 20 ^ (nones p - 1), S)
          else tree4 B w f (p.set (2 * d.q + d.a) (some x)) k' d S).map
            fun r => (mult4 p (2 * d.q + d.a) x * r.1, r.2)) (kids4 p (2 * d.q + d.a)) S
      else none

theorem map_mult {o : Option (Nat × Stored)} {m u : Nat} {S' : Stored}
    (h : o.map (fun r => (m * r.1, r.2)) = some (u, S')) : ∃ v, o = some (v, S') ∧ u = m * v := by
  cases o with
  | none => cases h
  | some r =>
    obtain ⟨v, S⟩ := r
    simp only [Option.map_some, Option.some.injEq, Prod.mk.injEq] at h
    obtain ⟨rfl, rfl⟩ := h
    exact ⟨v, rfl, rfl⟩

theorem tree4_sound (B : Nat) (w : Nat → Nat) : ∀ (f : Nat) (p : List (Option Nat)) (k : Nat) (c : Config)
    (S : Stored) (v : Nat) (S' : Stored), run (mach p) k blank = some c → (∀ e ∈ S, Sm 20 (F B w) e.1 = e.2) →
    tree4 B w f p k c S = some (v, S') → Sm 20 (F B w) p = v ∧ ∀ e ∈ S', Sm 20 (F B w) e.1 = e.2
  | 0, _, _, _, _, _, _, _, _, h => by simp [tree4] at h
  | f + 1, p, k, c, S, v, S', hr, hS, h => by
    simp only [tree4] at h
    split at h
    · rename_i hp
      cases S with
      | nil => simp at hp
      | cons e S0 =>
        simp only [List.head?_cons, Option.map_some, Option.some.injEq] at hp
        simp only [List.headD_cons, List.tail_cons, Option.some.injEq, Prod.mk.injEq] at h
        obtain ⟨rfl, rfl⟩ := h
        refine ⟨?_, fun x hx => hS x (List.mem_cons_of_mem _ hx)⟩
        rw [← hp]; exact hS e List.mem_cons_self
    -- every configuration before step k has a rule, so no completion halts there
    have early : ∀ t, Compl 20 p t → ∀ j < k, haltsAt (mach t) j = false := fun t ht j hj => by
      obtain ⟨e, he, hg⟩ := run_live _ k blank c hr j hj
      exact not_halt_ext (ext_compl ht) he hg
    split at h
    · rename_i hn
      simp only [Option.some.injEq, Prod.mk.injEq] at h; obtain ⟨rfl, rfl⟩ := h
      refine ⟨?_, hS⟩
      rw [Sm_congr p _ (fun _ => 0), Sm_const, Nat.zero_mul]
      intro t ht
      apply F_zero
      intro j hj
      by_cases hjk : j < k
      · exact early t ht j hjk
      · obtain ⟨e, he, hg⟩ := firstStuck_none _ _ _ _ hn (j - k) (by omega)
        have : run (mach p) j blank = some e := by
          rw [show j = k + (j - k) by omega, run_add, hr]; exact he
        exact not_halt_ext (ext_compl ht) this hg
    · rename_i k' d hs
      obtain ⟨j, rfl, hj, hrj, hgd⟩ := firstStuck_spec _ _ _ _ _ _ hs
      split at h
      · rename_i hc
        obtain ⟨ha, hn⟩ := hc
        have he : p.getD (2 * d.q + d.a) (some 0) = none := Option.isNone_iff_eq_none.1 hn
        have hrk : run (mach p) (k + j) blank = some d := by rw [run_add, hr]; exact hrj
        rw [← sum_kids4 B w p _ he]
        refine chain_spec _ _ (fun S => ∀ e ∈ S, Sm 20 (F B w) e.1 = e.2) _ (fun x hx S0 u S1 hS0 hu => ?_) S v S' hS h
        obtain ⟨y, hy, rfl⟩ := map_mult hu
        have hv : Sm 20 (F B w) (p.set (2 * d.q + d.a) (some x)) = y ∧ ∀ e ∈ S1, Sm 20 (F B w) e.1 = e.2 := by
          clear hu
          split at hy
          · rename_i hx4
            simp only [Option.some.injEq, Prod.mk.injEq] at hy; obtain ⟨rfl, rfl⟩ := hy
            refine ⟨?_, hS0⟩
            rw [Sm_congr _ _ (fun _ => w (k + j + 1)), Sm_const]
            · rw [← nones_set p _ x he, Nat.add_sub_cancel]
            intro t ht
            apply F_halt _ (by omega)
            apply haltsAt_of (run_ext (ext_compl ht) _ _ _ (run_ext (ext_set he) _ _ _ hrk))
            rw [get_mach]; unfold look
            rw [if_pos ha, compl_set p t _ x ht he]
            simp [ruleAt, hx4]
          · exact tree4_sound B w f _ _ _ S0 y S1 (run_ext (ext_set he) _ _ _ hrk) hS0 hy
        exact ⟨congrArg (mult4 p (2 * d.q + d.a) x * ·) hv.1, hv.2⟩
      · cases h

/-- Two replays, from first rules 10 and 11, count every 4-state table. S and T hold stored subtree values, so each
replay can be cut into pieces. -/
theorem count4 (B f : Nat) (w : Nat → Nat) (S T : Stored) (hS : ∀ e ∈ S, Sm 20 (F B w) e.1 = e.2)
    (hT : ∀ e ∈ T, Sm 20 (F B w) e.1 = e.2) (u v : Nat) (S' T' : Stored)
    (h10 : tree4 B w f ((List.replicate 8 none).set 0 (some 10)) 0 blank S = some (u, S'))
    (h11 : tree4 B w f ((List.replicate 8 none).set 0 (some 11)) 0 blank T = some (v, T')) :
    Sm 20 (F B w) (List.replicate 8 none) = 4 * (w 1 * 20 ^ 7) + 6 * (u + v) := by
  have e10 : first4 B w 10 = u := by
    unfold first4; exact (tree4_sound B w f _ 0 blank S u S' rfl hS h10).1
  have e11 : first4 B w 11 = v := by
    unfold first4; exact (tree4_sound B w f _ 0 blank T v T' rfl hT h11).1
  rw [first_rule4, e10, e11]

/-- 9728000000 of the 20^8 four-state tables halt within 3 steps. This is a small run of the tree, not A004147(4). -/
theorem halt_within3 : Sm 20 (F 2 (fun _ => 1)) (List.replicate 8 none) = 9728000000 :=
  (count4 2 8 (fun _ => 1) [] [] (fun _ h => nomatch h) (fun _ h => nomatch h) 358400000 409600000 [] []
    (by decide +kernel) (by decide +kernel)).trans (by decide +kernel)

-- the tree without the weights gives the same two values
example : tree 20 2 (fun _ => 1) 8 ((List.replicate 8 none).set 0 (some 10)) 0 blank [] = some (358400000, []) := by
  decide +kernel
example : tree 20 2 (fun _ => 1) 8 ((List.replicate 8 none).set 0 (some 11)) 0 blank [] = some (409600000, []) := by
  decide +kernel

/-- `chk` (CountTree.lean) for `tree4`. Entries (p, k, c, v1, v2): p has run k steps from blank to c, and its tree
gives v1 under w1 and v2 under w2. Each list is one kernel check, so the 4-state tree can be checked in pieces. -/
def chk4 (B f : Nat) (w1 w2 : Nat → Nat) (G : List (List (Option Nat) × Nat × Config × Nat × Nat)) : Bool :=
  G.all fun g => decide (run (mach g.1) g.2.1 blank = some g.2.2.1) &&
    decide (tree4 B w1 f g.1 g.2.1 g.2.2.1 [] = some (g.2.2.2.1, [])) &&
    decide (tree4 B w2 f g.1 g.2.1 g.2.2.1 [] = some (g.2.2.2.2, []))

theorem chk4_flatten (B f : Nat) (w1 w2 : Nat → Nat) (L : List (List (List (Option Nat) × Nat × Config × Nat × Nat)))
    (h : ∀ G ∈ L, chk4 B f w1 w2 G = true) : chk4 B f w1 w2 L.flatten = true := by
  unfold chk4; rw [List.all_eq_true]
  intro g hg
  obtain ⟨G, hG, hgG⟩ := List.mem_flatten.1 hg
  exact List.all_eq_true.1 (h G hG) g hgG

/-- Checked pieces are true subtree values, in the form `count4` takes for S and T. -/
theorem chk4_ok (B f : Nat) (w1 w2 : Nat → Nat) (G : List (List (Option Nat) × Nat × Config × Nat × Nat))
    (h : chk4 B f w1 w2 G = true) :
    (∀ e ∈ G.map (fun g => (g.1, g.2.2.2.1)), Sm 20 (F B w1) e.1 = e.2) ∧
    (∀ e ∈ G.map (fun g => (g.1, g.2.2.2.2)), Sm 20 (F B w2) e.1 = e.2) := by
  constructor <;> intro e he <;> obtain ⟨g, hg, rfl⟩ := List.mem_map.1 he <;>
    have hc := List.all_eq_true.1 h g hg <;> simp only [Bool.and_eq_true, decide_eq_true_eq] at hc
  · exact (tree4_sound B w1 f _ _ _ [] _ [] hc.1.1 (fun _ h => nomatch h) hc.1.2).1
  · exact (tree4_sound B w2 f _ _ _ [] _ [] hc.1.1 (fun _ h => nomatch h) hc.2).1

/-- Four pieces below first rule 10: the next rule goes to state 2, and the table halts on step 3 or runs on. -/
def small10 : List (List (Option Nat) × Nat × Config × Nat × Nat) :=
  [([some 10, none, some 12, none, none, none, none, none], 1, ⟨1, [0], 0, []⟩, 12800000, 38400000),
   ([some 10, none, some 13, none, none, none, none, none], 1, ⟨1, [0], 0, []⟩, 12800000, 38400000),
   ([some 10, none, some 14, none, none, none, none, none], 1, ⟨1, [0], 0, []⟩, 12800000, 38400000),
   ([some 10, none, some 15, none, none, none, none, none], 1, ⟨1, [0], 0, []⟩, 12800000, 38400000)]

theorem small10_ok : chk4 2 8 (fun _ => 1) id small10 = true := by decide +kernel

/-- The halting steps of the tables in `halt_within3` add up to 15872000000. The replay from first rule 10 reads
the stored pieces, a small run of the way the full tree has to be cut. -/
theorem steps_within3 : Sm 20 (F 2 id) (List.replicate 8 none) = 15872000000 :=
  (count4 2 8 id (small10.map fun g => (g.1, g.2.2.2.2)) [] (chk4_ok _ _ _ _ _ small10_ok).2 (fun _ h => nomatch h)
    819200000 972800000 [] [] (by decide +kernel) (by decide +kernel)).trans (by decide +kernel)

-- sabotage: a wrong stored value is caught
example : chk4 2 8 (fun _ => 1) id (small10.map fun g => (g.1, g.2.1, g.2.2.1, g.2.2.2.1, g.2.2.2.2 + 1)) = false := by
  decide +kernel

/-- BB(4) ≥ 107: the known champion, 1RB1LB_1LA0LC_---1LD_1RD0RA, takes 106 steps and halts on its 107th. So the
full count cannot use a smaller step bound than F 106. -/
theorem champion4 : haltsAt (mach ([11, 9, 5, 12, 0, 17, 19, 6].map some)) 106 = true := by decide +kernel

/-- If table t cannot halt after step 107, it halts exactly when F 106 (fun _ => 1) counts it. The hypothesis is the
upper half of BB(4) = 107, which is not proved here. -/
theorem halts_iff4 {t : List (Option Nat)} (hbb : ∀ k, haltsAt (mach t) k = true → k ≤ 106) :
    (∃ k, haltsAt (mach t) k = true) ↔ F 106 (fun _ => 1) t = 1 := by
  constructor
  · rintro ⟨k, hk⟩
    exact F_halt hk (hbb k hk)
  · intro h
    cases ha : (List.range 107).any (haltsAt (mach t)) with
    | true =>
      obtain ⟨j, _, hj⟩ := List.any_eq_true.1 ha
      exact ⟨j, hj⟩
    | false =>
      rw [F_zero (fun j hj => by
        have := List.any_eq_false.1 ha j (List.mem_range.2 (by omega))
        simpa using this)] at h
      cases h

end Count
end FAR
