// Fewest comparators that sort n inputs, for n up to 9, as a two-sided search.
//
// State: the set X of 0/1 vectors a network can still output (the 0-1 principle says these are all that matter), up to
// relabelling channels and up to swapping 0 with 1. least(X) is the fewest comparators that bring X down to one vector
// of each weight, which is what sorted means up to a relabelling. A network that sorts must get there, so a lower bound
// on least(all 2^n vectors) is a lower bound for sorting. prove(X, b) decides whether least(X) >= b, three ways:
//
// 1. Counting. One comparator maps vectors at most two to one, so the set can at best halve each step.
// 2. Paths (Van Voorhis 1972). If X holds the vector with a single 1, on channel i, follow that 1 through any network
//    that sorts X. It meets d_i comparators and ends on the top channel. By monotonicity every vector of X with a 1 on
//    channel i carries a 1 along the same path, so deleting the path leaves a network with d_i fewer comparators that
//    sorts X_i: the vectors with a 1 on i, that channel removed. The paths only ever merge, in pairs, so they form a
//    binary tree, and size >= max(least(X_i) + d_i) >= the least such maximum over all binary trees. Huffman's rule
//    finds it: replace the two smallest a <= b by b + 1. The same holds for a single 0, by swapping 0 and 1.
// 3. Trying every comparator. least(X) >= b exactly when every set one useful comparator away has least >= b - 1. A
//    comparator is useless when X never holds 1,0 or never holds 0,1 on its two channels: then it only relabels.
//    If Y is a subset of Z then least(Y) <= least(Z), so Z need not be tried.
//
// "No" answers are exact too: they come only from rule 3 bottoming out in a sorted set.
//   c++ -O2 -std=c++17 -o sortbound sortbound.cpp
//   ./sortbound n          prints the fewest comparators for n inputs
//   ./sortbound n nopaths  the same without rule 2, a separate check for small n
//   ./sortbound check n t  t random half-built networks, solved both ways
#include <algorithm>
#include <array>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <unordered_map>
#include <vector>
using u64 = uint64_t;
using std::vector;

struct Set {
    std::array<u64, 8> w{};
    int n = 0;
    bool has(int x) const { return w[x >> 6] >> (x & 63) & 1; }
    void add(int x) { w[x >> 6] |= u64(1) << (x & 63); }
    int size() const { int c = 0; for (u64 v : w) c += __builtin_popcountll(v); return c; }
    bool operator==(const Set &o) const { return n == o.n && w == o.w; }
    bool operator<(const Set &o) const { return w < o.w; }
    bool inside(const Set &o) const { for (int i = 0; i < 8; i++) if (w[i] & ~o.w[i]) return false; return true; }
};
static u64 mix(u64 h, u64 v) { h = (h ^ v) * 0x9E3779B97F4A7C15ull; return h ^ h >> 29; }
struct Hash { size_t operator()(const Set &s) const { u64 h = s.n; for (u64 v : s.w) h = mix(h, v); return h; } };
template <class F> static void each(const Set &s, F f) {
    for (int i = 0; i < 8; i++) for (u64 v = s.w[i]; v; v &= v - 1) f(i * 64 + __builtin_ctzll(v));
}

// Relabelling. A wrong or incomplete choice here can only cost time: two sets with the same name really are relabellings
// of each other, because the name is itself one of them.
using Colour = std::array<u64, 9>;
static u64 pairCount[9][9];
static void refine(int n, Colour &c) {
    for (int round = 0; round < 3; round++) {
        Colour next;
        for (int i = 0; i < n; i++) {
            u64 sum = 0;
            for (int j = 0; j < n; j++) if (j != i) sum += mix(mix(c[j], pairCount[i][j]), 77);
            next[i] = mix(c[i], sum);
        }
        c = next;
    }
}
static Set best;
static bool haveBest;
static int leaves;
static void name(const Set &s, const Colour &c) {
    int n = s.n, order[9];
    for (int i = 0; i < n; i++) order[i] = i;
    std::sort(order, order + n, [&](int a, int b) { return c[a] < c[b]; });
    int tie = -1;
    for (int i = 0; i + 1 < n && tie < 0; i++) if (c[order[i]] == c[order[i + 1]]) tie = i;
    if (tie >= 0) {
        for (int i = tie; i < n && c[order[i]] == c[order[tie]] && leaves < 24; i++) {
            Colour d = c;
            d[order[i]] = mix(d[order[i]], 12345);
            refine(n, d);
            name(s, d);
        }
        return;
    }
    leaves++;
    int to[512];
    to[0] = 0;
    int place[9];
    for (int i = 0; i < n; i++) place[order[i]] = i;
    for (int x = 1; x < 1 << n; x++) to[x] = to[x & (x - 1)] | 1 << place[__builtin_ctz(x)];
    Set t;
    t.n = n;
    each(s, [&](int x) { t.add(to[x]); });
    if (!haveBest || t < best) best = t, haveBest = true;
}
static void nameOne(const Set &s) {
    int n = s.n;
    memset(pairCount, 0, sizeof pairCount);
    each(s, [&](int x) {
        u64 weight = mix(99, __builtin_popcount(x));
        for (int a = x; a; a &= a - 1) for (int b = x; b; b &= b - 1) pairCount[__builtin_ctz(a)][__builtin_ctz(b)] += weight;
    });
    Colour c{};
    for (int i = 0; i < n; i++) c[i] = mix(5, pairCount[i][i]);
    refine(n, c);
    leaves = 0;
    name(s, c);
}
static Set flip(const Set &s) {
    Set t;
    t.n = s.n;
    each(s, [&](int x) { t.add(x ^ ((1 << s.n) - 1)); });
    return t;
}
static Set canon(const Set &s) {
    haveBest = false;
    nameOne(s);
    nameOne(flip(s));
    return best;
}

struct Bound { uint8_t lo, hi; };  // lo <= least(X) <= hi
static std::unordered_map<Set, Bound, Hash> known;
static bool usePaths = true;
static size_t LIMIT = 12000000;  // sets kept, about 1.3 GB

static Bound start(const Set &x) {
    auto it = known.find(x);
    if (it != known.end()) return it->second;
    int size = x.size(), lo = 0;
    while ((x.n + 1) << lo < size) lo++;
    return {uint8_t(lo), uint8_t(size == x.n + 1 ? 0 : 99)};
}
static void store(const Set &x, Bound b) {
    if (known.size() >= LIMIT && !known.count(x)) { fprintf(stderr, "out of room\n"); exit(2); }
    known[x] = b;
}
static int huffman(vector<int> v) {
    while (v.size() > 1) {
        std::sort(v.begin(), v.end());
        v[1] = v[1] + 1;
        v.erase(v.begin());
    }
    return v[0];
}
static vector<Set> withoutOne(const Set &x) {  // the sets X_i, for each channel i whose single 1 is in X
    vector<Set> out;
    for (int i = 0; i < x.n; i++) {
        if (!x.has(1 << i)) continue;
        Set t;
        t.n = x.n - 1;
        each(x, [&](int v) { if (v >> i & 1) t.add((v & ((1 << i) - 1)) | (v >> (i + 1)) << i); });
        out.push_back(canon(t));
    }
    return out;
}

static bool prove(const Set &x, int b);
static bool byPaths(const Set &x, int b) {
    vector<Set> kids = withoutOne(x);
    if (kids.empty()) return false;
    for (;;) {
        vector<int> v;
        int pick = -1, low = 99;
        for (size_t i = 0; i < kids.size(); i++) {
            Bound k = start(kids[i]);
            v.push_back(k.lo);
            if (k.lo < k.hi && k.lo < low) low = k.lo, pick = int(i);
        }
        if (huffman(v) >= b) return true;
        if (pick < 0) return false;
        prove(kids[pick], low + 1);
    }
}
static bool prove(const Set &x, int b) {
    Bound k = start(x);
    if (k.lo >= b) return true;
    if (k.hi < b) return false;
    if (b > 1 && !prove(x, b - 1)) return false;  // climb one at a time, so easy sets fail early
    bool ok = usePaths && x.n > 2 && (byPaths(x, b) || byPaths(flip(x), b));
    if (!ok) {
        vector<Set> next;
        for (int i = 0; i < x.n; i++) for (int j = i + 1; j < x.n; j++) {
            Set t;
            t.n = x.n;
            bool down = false, up = false;
            int both = 1 << i | 1 << j;
            each(x, [&](int v) {
                int p = v & both;
                if (p == 1 << i) down = true, v ^= both;
                else if (p == 1 << j) up = true;
                t.add(v);
            });
            if (down && up) next.push_back(canon(t));
        }
        std::sort(next.begin(), next.end(), [](const Set &a, const Set &c) {
            int p = a.size(), q = c.size();
            return p != q ? p < q : a < c;
        });
        vector<Set> kept;
        for (const Set &t : next) {
            bool drop = false;
            for (const Set &s : kept) if (s.inside(t)) { drop = true; break; }
            if (!drop) kept.push_back(t);
        }
        ok = true;
        for (const Set &t : kept) if (start(t).hi < b - 1) { ok = false; break; }
        for (size_t i = 0; ok && i < kept.size(); i++) ok = prove(kept[i], b - 1);
    }
    k = start(x);
    if (ok) k.lo = std::max<int>(k.lo, b); else k.hi = std::min<int>(k.hi, b - 1);
    store(x, k);
    return ok;
}

static int least(const Set &x) { int b = 0; while (prove(x, b + 1)) b++; return b; }

// Half-built random networks, each solved with rule 2 and without it, from an empty memory both times.
static int check(int n, int trials) {
    u64 seed = 2026;
    int unlike = 0, spread = 0;
    for (int t = 0; t < trials; t++) {
        Set x;
        x.n = n;
        for (int v = 0; v < 1 << n; v++) x.add(v);
        for (int k = t % 5; k > 0; k--) {
            int i = int((seed = mix(seed, 3)) % n), j = int((seed = mix(seed, 4)) % n);
            if (i == j) continue;
            Set y;
            y.n = n;
            each(x, [&](int v) { y.add((v >> i & 1) && !(v >> j & 1) ? v ^ (1 << i | 1 << j) : v); });
            x = y;
        }
        x = canon(x);
        known.clear(), usePaths = true;
        int with = least(x);
        known.clear(), usePaths = false;
        int without = least(x);
        unlike += with != without;
        spread |= 1 << with;
    }
    printf("%d networks on %d inputs, %d disagreements, %d different answers\n", trials, n, unlike, __builtin_popcount(spread));
    return unlike != 0;
}

int main(int argc, char **argv) {
    if (argc == 4 && !strcmp(argv[1], "check")) return check(std::min(9, std::max(2, atoi(argv[2]))), atoi(argv[3]));
    int n = argc > 1 ? atoi(argv[1]) : 0;
    if (n < 1 || n > 9) { fprintf(stderr, "usage: sortbound n [nopaths], n from 1 to 9\n"); return 1; }
    usePaths = !(argc > 2 && !strcmp(argv[2], "nopaths"));
    Set all;
    all.n = n;
    for (int x = 0; x < 1 << n; x++) all.add(x);
    all = canon(all);
    int b = 0;
    while (prove(all, b + 1)) { b++; fprintf(stderr, "at least %d, %zu sets\n", b, known.size()); }
    printf("%d\n", b);
}
