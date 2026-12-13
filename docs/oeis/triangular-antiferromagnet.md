# OEIS draft: triangular antiferromagnet ground states

Not submitted. Joshua got the summary in chat on 2026-12-07 and does not want to read the draft, so do not send him back to it. It goes in after the A332717 b-file, once a slot opens. Citations fixed 2026-12-10: the closed form is Jiang and Hou's (arXiv:2611.00154), so the entry credits them for it and keeps only the divisibility bound and the Wendt / A048954 link as ours.

## Ready to paste (internal format, `edit?seq=A999999999&internal=1`)

    %S 6,42,42,3630,263640,2620800,906124242,547003370634,44898196092066,81999223056043590,379028233842678000000,237768934267004683405590,2576994357762460833834817536,87934912263192096558472630935552,406824950543986195285934363702267298
    %N Number of 2-colorings of the vertices of the n X n triangular lattice on a torus with no monochromatic triangle.
    %C Number of ground states of the antiferromagnetic Ising model on the n X n triangular lattice with periodic boundary conditions. Vertex (r, c) is joined to (r, c+1), (r+1, c) and (r+1, c-1), indices mod n.
    %C If p = 2n+1 is prime, then p^(ceiling(n/2)-1) divides a(n) (proof in the Trommel link).
    %H Weiqi Jiang and Pengcheng Hou, <a href="https://arxiv.org/abs/2611.00154">Weak-coupling selection and finite-torus entropy in the triangular Ising antiferromagnet</a>, arXiv:2611.00154 [cond-mat.stat-mech], 2026. Proves the product formula.
    %H Joshua Trommel, <a href="https://github.com/nulljosh/ergot/blob/main/physics/TRIANGULAR.md">Notes, the Wendt determinant link and the divisibility proof</a> and <a href="https://github.com/nulljosh/ergot/blob/main/physics/ising.py">Python program</a>.
    %H M. J. Krawczyk, <a href="https://arxiv.org/abs/1004.1070">Topology of space of periodic ground states in antiferromagnetic Ising and Potts models in selected spatial structures</a>, arXiv:1004.1070 [cond-mat.stat-mech], 2010. Gives a(5) and a(6).
    %F a(n) = ((-1)^n*P(1,1) + 3*P(-1,1))/2, where P(s,t) is the product of 1+x+y over all x, y with x^n = s and y^n = t (Jiang and Hou).
    %F Limit_{n->oo} log(a(n))/n^2 = A244996.
    %F For odd n, a(n) = (A096964(n) + 3*A048954(n))/2.
    %o (Python)
    %o from sympy import resultant, Symbol
    %o x = Symbol('x')
    %o def P(n, s, t): return resultant(x**n - s, (1 + x)**n - (-1)**n*t, x)
    %o def a(n): return ((-1)**n*P(n, 1, 1) + 3*P(n, -1, 1))//2
    %o print([a(n) for n in range(2, 17)])
    %Y Cf. A048954, A096964, A244996.
    %K nonn
    %O 2,1
    %A _Joshua Trommel_, Mon DD YYYY

Discussion note: terms for n = 2..15 were counted directly by a row transfer program, and listing every coloring agrees for n <= 5. a(16) comes from the formula. A separate exact-integer program for the formula gives the same 14 terms (2026-12-07). The programs and the proof were written with the help of an AI coding assistant; I checked the results as described.

OEIS search 2026-12-07: no match for 6,42,42,3630,263640 or for either shorter run.

## Background

**Name.** Number of ground states of the antiferromagnetic Ising model on the n X n triangular lattice with periodic boundary conditions; equivalently, the number of 2-colorings of the vertices of the n X n triangular torus with no monochromatic triangle.

**Offset.** 2.

**Data (n = 2..15).** 6, 42, 42, 3630, 263640, 2620800, 906124242, 547003370634, 44898196092066, 81999223056043590, 379028233842678000000, 237768934267004683405590, 2576994357762460833834817536, 87934912263192096558472630935552

**Comments.** The torus has n^2 sites, 3n^2 bonds and 2n^2 triangles. Site (r, c) bonds to (r, c+1), (r+1, c) and (r+1, c-1), indices mod n. A 2-coloring has the most unlike bonds (2n^2) exactly when every triangle has one like bond, which is when no triangle has all three vertices the same color. log(a(n))/n^2 tends to the residual entropy 0.3230659... = (2/Pi) Integral_{0..Pi/3} log(2 cos w) dw, which is the Mahler measure of 1+x+y (G. H. Wannier, Phys. Rev. 79 (1950), 357, with the value corrected in Phys. Rev. B 7 (1973), 5017). It is 0.32403 at n = 30 and 0.32313 at n = 120. Observed: for n = 4..10 the n = 1 (mod 3) sizes sit lowest (0.234, 0.302, 0.314), so convergence depends on n mod 3.

**Pattern in the terms (the lower bound is now proved in `TRIANGULAR.md`; the exact power is observed only).** The terms factor smoothly, with large powers of 2n+1: 11^2 | a(5), 13^3 | a(6), 17^3 | a(8), 19^4 | a(9), 23^5 | a(11), 29^6 | a(14), 31^7 | a(15). For odd n with 2n+1 prime (n = 3, 5, 9, 11, 15), the exact power of 2n+1 dividing a(n) is (n-1)/2 in every case. A product formula over roots of unity, as in Kasteleyn's dimer counts, would likely explain it.

**Formula.** a(n) = ((-1)^n P(1,1) + 3 P(-1,1))/2, where P(s,t) is the product of (1+x+y) over x^n = s, y^n = t (published with proof by Jiang and Hou, arXiv:2611.00154, Eqs. (8)-(10) and Prop. 2; our independent proof is in ergot/physics/TRIANGULAR.md). For odd n, a(n) = (A096964(n) + 3*A048954(n))/2.

**Checks.** Two independent programs agree for n = 2..9: a full energy polynomial by row transfer (`ising.py`, `density_of_states(n, triangular=True)`) and a 0/1 transfer over rows with no monochromatic triangle (`no_mono_triangle_count`). Listing all 2^n^2 colorings agrees for n <= 5.

**Program.** Python, `ergot/physics/ising.py`: `python3 ising.py tri 12`.

**References.** M. J. Krawczyk, "Topology of space of periodic ground states in antiferromagnetic Ising and Potts models in selected spatial structures", Physics Letters A 374 (2010) 2510, arXiv:1004.1070 (the same counts reappear in his "Wandering in the state space", arXiv:1007.4460), gives 3630 and 263640 for the periodic 5x5 and 6x6 triangular lattices, matching a(5) and a(6).

**Literature search (2026-10-26).** No OEIS entry for these terms and no published table found by web search for the exact torus counts. The limit is classical (Wannier 1950, corrected 1973).

**Literature search (2026-12-10).** Jiang and Hou, arXiv:2611.00154 (v2, 23 Nov 2026), publish the closed form and the counts 42 and 2620800; they do not mention Wendt's determinant, circulants, divisibility or OEIS. OEIS still has no match for 6,42,42,3630. Blakeley and Millane, "Exact enumeration of the ground states of a triangular Ising antiferromagnet", Comput. Phys. Commun. 174 (2006) 198-201, is paywalled with no open copy (OpenAlex: closed; publisher page refuses scripts). Jiang and Hou cite it only for boundary-dependent entropy and vortices. Still unread, so it is not cited.
