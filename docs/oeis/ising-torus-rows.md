# OEIS draft: Ising energy counts on the 3 X 3 and 4 X 4 square tori

Not submitted. For Joshua to review before anything goes to OEIS. The values come from `physics/benchmarks/ising-latest.json`, which `physics/ising.py` writes. That program checks every size against brute force (L <= 4) and Kaufman's 1949 closed form. The zero positions below were worked out by hand, not by running code. The check command in the review notes confirms them.

Each row is the number of colorings of the L X L torus with exactly k edges joining vertices of different colors, listed for every k from 0 up to the number of edges.

## Entry 1: 3 X 3 torus

Ready to paste (internal format, `edit?seq=A999999999&internal=1`):

    %S 2,0,0,0,18,0,48,0,198,0,144,0,102,0,0,0,0,0,0
    %N Number of 2-colorings of the vertices of the 3 X 3 square torus with exactly k edges joining vertices of different colors, for k = 0, 1, 2, ...
    %C The 3 X 3 torus has 9 vertices and 18 edges. Each vertex is joined to its left and right neighbours and to the ones above and below, with the edges wrapping around. The terms sum to 2^9 = 512.
    %C Every set of vertices has an even number of edges leaving it on this torus, so a(k) = 0 for odd k. No set has exactly two edges leaving it, so a(2) = 0.
    %C The terms give the energy sum of the Ising model on this torus: Z(K) = Sum_k a(k) exp(K(18 - 2k)), where K is the inverse temperature.
    %H Joshua Trommel, <a href="https://github.com/nulljosh/ergot/blob/main/physics/ising.py">Python program</a>, which counts the terms and checks them against brute force and Kaufman's closed form.
    %K nonn
    %O 0,1
    %A _Joshua Trommel_, Mon DD YYYY

## Entry 2: 4 X 4 torus

Ready to paste (internal format, `edit?seq=A999999999&internal=1`):

    %S 2,0,0,0,32,0,64,0,424,0,1728,0,6688,0,13568,0,20524,0,13568,0,6688,0,1728,0,424,0,64,0,32,0,0,0,2
    %N Number of 2-colorings of the vertices of the 4 X 4 square torus with exactly k edges joining vertices of different colors, for k = 0, 1, 2, ...
    %C The 4 X 4 torus has 16 vertices and 32 edges. Each vertex is joined to its left and right neighbours and to the ones above and below, with the edges wrapping around. The terms sum to 2^16 = 65536.
    %C Every set of vertices has an even number of edges leaving it on this torus, so a(k) = 0 for odd k. No set has exactly two edges leaving it, and none has exactly 30, so a(2) = a(30) = 0.
    %C Observed: the terms are symmetric, a(k) = a(32 - k). The two single-color colorings give a(0) = 2, and the two checkerboard colorings give a(32) = 2.
    %C The terms give the energy sum of the Ising model on this torus: Z(K) = Sum_k a(k) exp(K(32 - 2k)), where K is the inverse temperature.
    %H Joshua Trommel, <a href="https://github.com/nulljosh/ergot/blob/main/physics/ising.py">Python program</a>, which counts the terms and checks them against brute force and Kaufman's closed form.
    %K nonn
    %O 0,1
    %A _Joshua Trommel_, Mon DD YYYY

## Review notes for Joshua

- **Values.** Each row has the same nonzero values as the `g_nonzero` lists in `physics/benchmarks/ising-latest.json` for L = 3 and L = 4. The positions are placed by hand, as follows.
  - 3 X 3: the six nonzero values sit at k = 0, 4, 6, 8, 10, 12. Each of these k is shown to occur by an example. The count of six then rules out every other k.
  - 4 X 4: the 15 nonzero values sit at the 15 even k from 0 to 32 except k = 2 and k = 30. No set has exactly two edges leaving it, since the torus stays connected after any four edges are removed. For k = 30, the torus cannot be split into two 8-vertex halves that each have exactly one edge inside them.
- **Check before submitting.** From `physics/`, run `python3 -c "from ising import density_of_states as d; print(d(3)); print(d(4))"`. Each output should match the `%S` line of its entry above (the program keeps zeros in its list).
- **OEIS search.** Not done. This session has no web access. Search both data lines in OEIS before submitting, and fill in `%Y` if a related entry turns up.
- **Literature.** None checked here. The counts are exact Ising energy counts, and Kaufman (1949) is the published reference for the closed form.
- **Status.** Draft only. Joshua decides whether and when to submit.
