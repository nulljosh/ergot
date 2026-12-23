// Fewest comparators that sort n <= 9 inputs: sortnet.py's generate and prune, with the pruning tests of Codish et al.
// (2014) that rule out most pairs and relabellings before any output set is compared.
// cc -O2 -o sortnet sortnet.c && ./sortnet 8     (layer sizes go to stderr, the answer to stdout)
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define MAXN 9
#define WORDS 8  // 2^9 bits

typedef struct {
    uint64_t bits[WORDS];         // bit x set: the network can still output the 0/1 vector x
    uint16_t size;                // how many such vectors
    uint8_t count[MAXN + 1];      // how many with k ones
    uint16_t where[2][MAXN + 1];  // channels on which some vector with k ones holds a 0, or a 1
} Set;

static int n;

static int has(const Set *s, int x) { return s->bits[x >> 6] >> (x & 63) & 1; }
static void put(Set *s, int x) { s->bits[x >> 6] |= 1ULL << (x & 63); }

static void describe(Set *s) {
    s->size = 0;
    memset(s->count, 0, sizeof s->count);
    memset(s->where, 0, sizeof s->where);
    for (int x = 0; x < 1 << n; x++) {
        if (!has(s, x)) continue;
        int k = __builtin_popcount(x);
        s->size++;
        s->count[k]++;
        s->where[0][k] |= ~x & ((1 << n) - 1);
        s->where[1][k] |= x;
    }
}

// Put comparator (i, j) after s. Returns 0 if it changes nothing, so no smallest network uses it there.
static int compare(const Set *s, int i, int j, Set *out) {
    int changed = 0;
    memset(out->bits, 0, sizeof out->bits);
    for (int x = 0; x < 1 << n; x++) {
        if (!has(s, x)) continue;
        int y = x;
        if ((x >> i & 1) > (x >> j & 1)) {
            y ^= (1 << i) | (1 << j);
            changed = 1;
        }
        put(out, y);
    }
    if (changed) describe(out);
    return changed;
}

// Try every relabelling that sends each channel i into may[i], giving up on a partial one as soon as it fails.
// image[x] is where the vector x goes. Placing channel i settles every x whose highest one is on i.
static int place(const Set *a, const Set *b, const unsigned *may, int i, unsigned used, uint16_t *image) {
    if (i == n) return 1;
    for (unsigned left = may[i] & ~used; left; left &= left - 1) {
        int to = __builtin_ctz(left), x = 1 << i;
        for (; x < 2 << i; x++) {
            image[x] = image[x - (1 << i)] | 1 << to;
            if (has(b, x) && !has(a, image[x])) break;
        }
        if (x == 2 << i && place(a, b, may, i + 1, used | 1u << to, image)) return 1;
    }
    return 0;
}

// Some relabelling maps b's outputs into a's. It keeps the number of ones, so each test below is necessary.
static int subsumes(const Set *a, const Set *b) {
    unsigned may[MAXN];
    uint16_t image[1 << MAXN];
    image[0] = 0;  // the all-zero vector stays put, and the count test below covers it
    for (int i = 0; i < n; i++) may[i] = (1u << n) - 1;
    for (int k = 0; k <= n; k++) {
        if (b->count[k] > a->count[k]) return 0;
        for (int v = 0; v < 2; v++) {
            if (__builtin_popcount(b->where[v][k]) > __builtin_popcount(a->where[v][k])) return 0;
            for (int i = 0; i < n; i++)
                if (b->where[v][k] >> i & 1) may[i] &= a->where[v][k];
        }
    }
    return place(a, b, may, 0, 0, image);
}

static int by_size(const void *x, const void *y) { return ((const Set *)x)->size - ((const Set *)y)->size; }

int main(int argc, char **argv) {
    n = argc > 1 ? atoi(argv[1]) : 0;
    if (n < 1 || n > MAXN) {
        fprintf(stderr, "usage: sortnet n   (1 <= n <= %d)\n", MAXN);
        return 1;
    }
    Set *layer = calloc(1, sizeof *layer);
    if (!layer) return 1;
    for (int x = 0; x < 1 << n; x++) put(layer, x);
    describe(layer);
    size_t count = 1;
    for (int size = 0;; size++) {
        for (size_t s = 0; s < count; s++)
            if (layer[s].size == n + 1) {  // a sorted output set has exactly n + 1 vectors
                printf("%d\n", size);
                free(layer);
                return 0;
            }
        Set *grown = malloc(count * (n * (n - 1) / 2) * sizeof *grown);
        if (!grown) {
            fprintf(stderr, "out of memory at %d comparators\n", size + 1);
            return 1;
        }
        size_t made = 0, kept = 0;
        for (size_t s = 0; s < count; s++)
            for (int i = 0; i < n; i++)
                for (int j = i + 1; j < n; j++) made += compare(&layer[s], i, j, &grown[made]);
        qsort(grown, made, sizeof *grown, by_size);
        for (size_t c = 0; c < made; c++) {  // drop any set that subsumes a set we already kept
            size_t k = 0;
            while (k < kept && !subsumes(&grown[c], &grown[k])) k++;
            if (k == kept) grown[kept++] = grown[c];
        }
        free(layer);
        layer = grown;
        count = kept;
        fprintf(stderr, "%d comparators: %zu sets\n", size + 1, count);
    }
}
