"""Every way to cut a polygon into triangles, by listing them all.

Two programs that share no code: `listed` splits the polygon at the triangle on one side and recurses, and `flipped`
starts from a single cutting and swaps one diagonal at a time until nothing new appears. The second also gives how
many swaps the two most different cuttings are apart. Run: python3 triangulations.py 12
"""
import sys


def listed(n):
    """All cuttings of an n-sided polygon, each a frozenset of its diagonals."""
    memo = {}

    def cut(i, j):
        if j - i < 2:
            return [frozenset()]
        if (i, j) not in memo:
            memo[i, j] = [left | right | {e for e in ((i, k), (k, j)) if e[1] - e[0] > 1}
                          for k in range(i + 1, j) for left in cut(i, k) for right in cut(k, j)]
        return memo[i, j]

    return set(cut(0, n - 1))


def neighbours(cutting, n):
    """Every cutting one swap away: each diagonal is the middle of a four-sided piece, so use its other diagonal."""
    lines = set(cutting) | {(i, i + 1) for i in range(n - 1)} | {(0, n - 1)}

    def joined(a, b):
        return (min(a, b), max(a, b)) in lines

    for a, b in cutting:
        inside = next(k for k in range(a + 1, b) if joined(a, k) and joined(k, b))
        outside = next(k for k in list(range(b + 1, n)) + list(range(a)) if joined(a, k) and joined(k, b))
        yield cutting - {(a, b)} | {(min(inside, outside), max(inside, outside))}


def steps_from(start, n):
    """How many swaps every reachable cutting is from this one."""
    far, edge = {start: 0}, [start]
    while edge:
        new = []
        for cutting in edge:
            for other in neighbours(cutting, n):
                if other not in far:
                    far[other] = far[cutting] + 1
                    new.append(other)
        edge = new
    return far


def flipped(n):
    return set(steps_from(frozenset((0, k) for k in range(2, n - 1)), n))


def shapes(cuttings, n):
    """One cutting from each group that turns or mirrors into each other."""
    left, out = set(cuttings), []
    while left:
        first = left.pop()
        out.append(first)
        for turn in range(n):
            for sign in (1, -1):
                left.discard(frozenset(tuple(sorted(((sign * a + turn) % n, (sign * b + turn) % n))) for a, b in first))
    return out


def widest(n):
    """The most swaps any two cuttings are apart. Starting from one of each shape is enough, by symmetry."""
    return max(max(steps_from(s, n).values()) for s in shapes(flipped(n), n))


def main(top=12):
    for n in range(3, top + 1):
        both = listed(n)
        assert both == flipped(n)
        print(n, len(both), len(shapes(both, n)), widest(n) if n <= 11 else "-", flush=True)


if __name__ == "__main__":
    main(*map(int, sys.argv[1:]))
