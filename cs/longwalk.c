/* A second full count of the n-state 2-symbol machines that halt from blank, sharing no code with halters.c.
   The tree and weights are those of plainwalk.c. Two rules, written afresh here, cut runs that can never halt:

   repeats  two moments a < b in the same state, where everything the run can touch after b looks like what it
            touched after a, moved by the distance d the head travelled. The same moves then repeat for ever.
   closed   a finite set of local views (state, head cell, n cells each side) that contains the blank start, is
            closed under every step and never reads an undefined entry. A cell may also remember its last h visits.

   A run that neither rule settles is walked to CAP, which must be the proved Busy Beaver value. If the rules
   cut a machine that halts, the count comes out too low.

       cc -O2 -o longwalk longwalk.c && ./longwalk 5 47176870

   Prints "t STEP MACHINES" for each halting leaf past step 2000, then the totals. AGE (default 256) is how many
   steps a run takes before the closed rule is tried; the tests set it low so the rule meets every machine. */
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef unsigned __int128 u128;
typedef struct { int lo, hi, pos, q, t; } Run;       /* tape[lo..hi] visited, head, state, steps taken */
enum { LOOPS = 1 << 16, GRAMS = 512, VIEWS = 1 << 13, SLOTS = 1 << 15 };

static int N, CAP, AGE = 256;
static int tr[8][2];                    /* -1 undefined, else w | mv << 1 | next << 2 (mv 1 = right) */
static unsigned char *buf[16], *old;    /* one tape per depth, and the tape at the earlier moment */
static u128 halters, steps;
static long long leaves, loops, closes, capped;

static void print128(const char *name, u128 v) {
    char b[48], *p = b + 47; *p = 0;
    do { *--p = '0' + (int)(v % 10); v /= 10; } while (v);
    printf("%s %s\n", name, p);
}

static int cell(const unsigned char *tape, const Run *c, int x) { return x >= c->lo && x <= c->hi ? tape[x] : 0; }

/* a is the earlier moment (tape in old), c is now, and the head stayed in [l, r] in between. A run drifting right
   never goes left of l again (moved by d each time), so every cell from l rightward must match; mirrored for left. */
static int repeats(const unsigned char *tape, const Run *a, const Run *c, int l, int r) {
    int d = c->pos - a->pos;
    if (c->q != a->q || tape[c->pos] != old[a->pos]) return 0;
    int from = d < 0 ? c->lo : l, to = d > 0 ? c->hi : r;
    for (int x = from; x <= to; x++) if (cell(old, a, x) != cell(tape, c, x + d)) return 0;
    return 1;
}

static u128 view[VIEWS], gram[2][GRAMS];
static int slot[SLOTS], nview, ngram[2];
static unsigned mark[SLOTS], stamp;

static int add_view(u128 v) {           /* 0 when full */
    uint64_t h = ((uint64_t)v * 0xD6E8FEB86659FD93ull ^ (uint64_t)(v >> 64) * 0xA0761D6478BD642Full) >> 49;
    for (; mark[h] == stamp; h = (h + 1) % SLOTS) if (view[slot[h]] == v) return 1;
    if (nview == VIEWS) return 0;
    mark[h] = stamp; slot[h] = nview; view[nview++] = v;
    return 1;
}

/* 1 = no view reachable from blank reads an undefined entry. A cell is its symbol, then h visits of 4 bits each.
   In each side's window the cell nearest the head is lowest. gram[side] holds every window that can lie one cell
   or more away from the head on that side (0 left, 1 right). */
static int closed(int n, int h) {
    int bits = 1 + 4 * h, side = n * bits;
    u128 one = ((u128)1 << bits) - 1, all = ((u128)1 << side) - 1;
    stamp++; nview = 0; ngram[0] = ngram[1] = 1; gram[0][0] = gram[1][0] = 0;
    add_view(0);
    for (int grew = 1; grew;) {         /* views added in a pass are met in it; a new window needs another pass */
        grew = 0;
        for (int i = 0; i < nview; i++) {
            u128 v = view[i], win[2] = {v >> (3 + bits) & all, v >> (3 + bits + side) & all}, c = v >> 3 & one;
            int q = (int)(v & 7), s = (int)(c & 1), e = tr[q][s], j;
            if (e < 0) return 0;
            int ahead = e >> 1 & 1, behind = !ahead;
            for (j = 0; j < ngram[behind] && gram[behind][j] != win[behind]; j++);
            if (j == ngram[behind]) {
                if (j == GRAMS) return 0;
                gram[behind][ngram[behind]++] = win[behind]; grew = 1;
            }
            c = (((c >> 1) << 4 | (unsigned)(2 * q + s + 1)) << 1 | (unsigned)(e & 1)) & one;
            u128 next[2];
            next[behind] = (win[behind] << bits | c) & all;
            for (j = 0; j < ngram[ahead]; j++) {
                if ((gram[ahead][j] & (all >> bits)) != win[ahead] >> bits) continue;
                next[ahead] = gram[ahead][j];
                if (!add_view((u128)(e >> 2) | (win[ahead] & one) << 3 | next[0] << (3 + bits)
                              | next[1] << (3 + bits + side))) return 0;
            }
        }
    }
    return 1;
}

static int closed_any(int late) {
    static const int first[][2] = {{1, 0}, {2, 0}, {3, 0}, {4, 0}, {0, 0}};
    static const int then[][2] = {{6, 0}, {8, 0}, {2, 1}, {3, 1}, {4, 1}, {2, 2}, {3, 2}, {4, 2}, {6, 2}, {0, 0}};
    for (const int (*p)[2] = late ? then : first; (*p)[0]; p++) if (closed((*p)[0], (*p)[1])) return 1;
    return 0;
}

/* 1 = stopped at an undefined entry, 0 = never halts */
static int reaches(unsigned char *tape, Run *c) {
    Run a = *c;
    int start = c->t, next = 1, l = c->pos, r = c->pos;
    memcpy(old + a.lo, tape + a.lo, a.hi - a.lo + 1);
    for (;;) {
        if (c->t == CAP) { capped++; return 0; }
        int e = tr[c->q][tape[c->pos]];
        if (e < 0) return 1;
        tape[c->pos] = e & 1; c->pos += (e >> 1 & 1) ? 1 : -1; c->q = e >> 2; c->t++;
        if (c->pos < c->lo) { c->lo = c->pos; tape[c->pos] = 0; }
        if (c->pos > c->hi) { c->hi = c->pos; tape[c->pos] = 0; }
        int age = c->t - start;
        if (age > LOOPS) continue;
        if (c->pos < l) l = c->pos;
        if (c->pos > r) r = c->pos;
        if (repeats(tape, &a, c, l, r)) { loops++; return 0; }
        if (age == next) {
            next *= 2; a = *c; l = r = c->pos;
            memcpy(old + a.lo, tape + a.lo, a.hi - a.lo + 1);
        }
        if ((age == AGE && closed_any(0)) || (age == 16 * AGE && closed_any(1))) { closes++; return 0; }
    }
}

/* the run c on buf[d] waits at an undefined entry, with d entries defined, k states introduced, weight f */
static void walk(Run c, int d, int k, u128 f) {
    int s = buf[d][c.pos];
    u128 w = f * 4;
    for (int i = d + 1; i < 2 * N; i++) w *= 4 * (N + 1);
    halters += w; steps += w * (c.t + 1); leaves++;
    if (c.t + 1 > 2000) { printf("t %d", c.t + 1); print128("", w); }
    if (d == 2 * N - 1) return;          /* no entry left to define */
    for (int e = 0; e < 4 * (k < N ? k + 1 : N); e++) {
        if (!d && !(e >> 1 & 1)) continue;   /* the first move goes right; its mirror is counted by weight 2 */
        int fresh = e >> 2 == k;
        Run b = c;
        memcpy(buf[d + 1] + c.lo, buf[d] + c.lo, c.hi - c.lo + 1);
        tr[c.q][s] = e;
        if (reaches(buf[d + 1], &b)) walk(b, d + 1, k + fresh, f * (fresh ? N - k : 1) * (d ? 1 : 2));
        tr[c.q][s] = -1;
    }
}

int main(int argc, char **argv) {
    if (argc < 3) { fprintf(stderr, "usage: longwalk N CAP [AGE]\n"); return 1; }
    N = atoi(argv[1]); CAP = atoi(argv[2]);
    if (argc > 3) AGE = atoi(argv[3]);
    size_t width = 2 * (size_t)CAP + 8;
    memset(tr, -1, sizeof tr);
    old = malloc(width);
    for (int i = 0; i < 2 * N; i++) buf[i] = malloc(width);   /* cells are cleared when first visited */
    Run c = {CAP + 4, CAP + 4, CAP + 4, 0, 0};
    buf[0][c.pos] = 0;
    walk(c, 0, 1, 1);
    print128("halters", halters);
    print128("stepsum", steps);
    printf("leaves %lld loops %lld closed %lld capped %lld\n", leaves, loops, closes, capped);
    return 0;
}
