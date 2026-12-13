"""Step 4 of the TRIANGULAR.md proof, checked by brute force.

The proof says det K(s, t) is a signed, weighted sum over the perfect matchings of the honeycomb torus,
and that with s, t = +-1 the weight of a matching is s^p t^q for its crossing parity class (p, q). Four
determinants then invert to the four class counts, and a(n) = 2 N(n mod 2, n mod 2).

Nothing here uses the closed form. Matchings are enumerated one by one and classified directly, so an
error in the cycle-sign argument shows up as a disagreement.

    python3 torus_check.py [N=4]
    python3 torus_check.py matrices [N=8]   the determinants themselves against a row-by-row count, to N = 8
"""
import itertools
import sys

from ising import _det, _torus_product, no_mono_triangle_count


def triangles(n):
    """The 2 n^2 triangles of the n x n triangular torus, up triangles first, as (kind, r, c)."""
    return [(k, r, c) for k in (0, 1) for r in range(n) for c in range(n)]


def bonds(n):
    """Each bond of the triangular lattice as (up triangle, down triangle, crosses_row, crosses_col).

    A bond is an edge of the dual honeycomb graph. U(r, c) meets D(r, c) by its diagonal, D(r-1, c) by
    its horizontal bond, and D(r, c-1) by its vertical bond, exactly as the proof sets it up. The two
    flags say whether the bond lies on the row-0 or column-0 cut, which is what the crossing parities count.
    """
    out = []
    for r in range(n):
        for c in range(n):
            out.append(((0, r, c), (1, r, c), 0, 0))                      # diagonal, crosses neither
            out.append(((0, r, c), (1, (r - 1) % n, c), r == 0, 0))       # horizontal, on the row cut
            out.append(((0, r, c), (1, r, (c - 1) % n), 0, c == 0))       # vertical, on the column cut
    return out


def matchings(n):
    """Every perfect matching of the dual honeycomb torus, as a list of bond indices."""
    es, ups = bonds(n), [t for t in triangles(n) if t[0] == 0]
    at = {}
    for i, (u, d, _, _) in enumerate(es):
        at.setdefault(u, []).append(i)
    out, used = [], set()

    def walk(k, picked):
        if k == len(ups):
            out.append(list(picked))
            return
        for i in at[ups[k]]:
            d = es[i][1]
            if d in used:
                continue
            used.add(d); picked.append(i)
            walk(k + 1, picked)
            picked.pop(); used.remove(d)

    walk(0, [])
    return out


def classes(n):
    """{(row parity, column parity): how many matchings}, by direct enumeration."""
    es, out = bonds(n), {}
    for m in matchings(n):
        p = sum(es[i][2] for i in m) % 2, sum(es[i][3] for i in m) % 2
        out[p] = out.get(p, 0) + 1
    return out


def from_determinants(n):
    """The same four class counts, read off the four P(s, t) the proof uses."""
    P = {(s, t): _torus_product(n, s, t) for s in (1, -1) for t in (1, -1)}
    sign = (-1) ** n  # det K(1, 1) is (-1)^n times the all-plus count, per step 4
    return {(p, q): sign * sum(P[(s, t)] * s ** p * t ** q for s in (1, -1) for t in (1, -1)) // 4
            for p in (0, 1) for q in (0, 1)}


def kasteleyn(n, s, t):
    """det K(s, t) itself, from the bond list: rows are up triangles, columns are down triangles, and a bond on
    the row or column cut carries s or t. This is the matrix of the proof, before anything is diagonalised."""
    k = [[0] * (n * n) for _ in range(n * n)]
    for (_, r, c), (_, i, j), row, col in bonds(n):
        k[r * n + c][i * n + j] += (s if row else 1) * (t if col else 1)
    return _det(k)


def from_matrices(n):
    """The four signed class counts, read off the four determinants. No closed form."""
    d = {(s, t): kasteleyn(n, s, t) for s in (1, -1) for t in (1, -1)}
    return {(p, q): sum(d[(s, t)] * s ** p * t ** q for s in (1, -1) for t in (1, -1)) // 4 for p in (0, 1) for q in (0, 1)}


def by_rows(n):
    """{(row parity, column parity): how many matchings}, one row at a time, with no determinant and no list.

    H is the set of columns where row r's up triangles use their horizontal bond, so they cover row r - 1's down
    triangles. The others cover what row r + 1 leaves of row r, each by its diagonal (c) or its vertical bond (c - 1).
    """
    full = range(n)

    def row(up, down):
        """Ways, split by column parity, for the up triangles `up` to cover the down triangles `down` of their row."""
        out = [0, 0]
        for pick in itertools.product((0, 1), repeat=len(up)):
            hit = {(c - v) % n for c, v in zip(up, pick)}
            if hit == down:
                out[sum(v for c, v in zip(up, pick) if c == 0) % 2] += 1
        return out

    total = {(p, q): 0 for p in (0, 1) for q in (0, 1)}
    for size in range(n + 1):  # every row uses the same number of horizontal bonds
        sets = list(itertools.combinations(full, size))
        step = {}
        for a in sets:
            up = [c for c in full if c not in a]
            for b in sets:
                w = row(up, set(full) - set(b))
                if any(w):
                    step.setdefault(a, []).append((b, w))
        for start in sets:
            at = {start: (1, 0)}
            for _ in full:
                new = {}
                for a, (e, o) in at.items():
                    for b, (x, y) in step.get(a, ()):
                        u, v = new.get(b, (0, 0))
                        new[b] = (u + e * x + o * y, v + e * y + o * x)
                at = new
            e, o = at.get(start, (0, 0))
            total[(size % 2, 0)] += e
            total[(size % 2, 1)] += o
    return total


def check(n):
    direct, det = classes(n), from_determinants(n)
    a = 2 * direct[(n % 2, n % 2)]
    return direct, det, a, no_mono_triangle_count(n)


if __name__ == '__main__':
    if sys.argv[1:2] == ['matrices']:
        for n in range(2, (int(sys.argv[2]) if sys.argv[2:] else 8) + 1):
            det, rows = from_matrices(n), by_rows(n)
            same = {k: abs(v) for k, v in det.items()} == rows
            print('n=%d  %s  %s, sum %d, 2 N = %d, transfer matrix %d' % (
                n, det, 'agree' if same else 'DISAGREE', sum(rows.values()), 2 * rows[(n % 2, n % 2)], no_mono_triangle_count(n)), flush=True)
        sys.exit()
    for n in range(2, int(sys.argv[1]) if sys.argv[1:] else 5):
        direct, det, a, counted = check(n)
        agree = all(abs(det[k]) == direct.get(k, 0) for k in direct)
        print('n=%d  classes %s' % (n, dict(sorted(direct.items()))))
        print('      determinants %s  %s' % (dict(sorted(det.items())), 'agree' if agree else 'DISAGREE'))
        print('      2 x N(%d,%d) = %d, transfer-matrix count %d  %s'
              % (n % 2, n % 2, a, counted, 'ok' if a == counted else 'MISMATCH'))
