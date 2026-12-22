"""Do the small tables inside the two standard ciphers do what their designers said?

A substitution box ("S-box") swaps a few bits for other bits. It is the only step in AES and DES that is not plain
XOR arithmetic, so the cipher's strength rests on it. Two numbers measure it:

  spread: flip the same input bits in every input; how many inputs give the most common output change?
  slant:  how far does any XOR of output bits lean from a fair coin against any XOR of input bits?

Both are counted directly, over every case. `by_transform` gets them a second way
and never looks at a pair of inputs. Run: python3 sboxes.py
"""
import json

# FIPS 197 (updated 2023), Table 4, read by machine from the published PDF.
AES_HEX = (
    "637c777bf26b6fc53001672bfed7ab76ca82c97dfa5947f0add4a2af9ca472c0"
    "b7fd9326363ff7cc34a5e5f171d8311504c723c31896059a071280e2eb27b275"
    "09832c1a1b6e5aa0523bd6b329e32f8453d100ed20fcb15b6acbbe394a4c58cf"
    "d0efaafb434d338545f9027f503c9fa851a3408f929d38f5bcb6da2110fff3d2"
    "cd0c13ec5f974417c4a77e3d645d197360814fdc222a908846eeb814de5e0bdb"
    "e0323a0a4906245cc2d3ac629195e479e7c8376d8dd54ea96c56f4ea657aae08"
    "ba78252e1ca6b4c6e8dd741f4bbd8b8a703eb5664803f60e613557b986c11d9e"
    "e1f8981169d98e949b1e87e9ce5528df8ca1890dbfe6426841992d0fb054bb16"
)
AES = list(bytes.fromhex(AES_HEX))

# FIPS 46-3 (1999), Appendix 1, read by machine from the published PDF. Four rows of sixteen, in hexadecimal.
DES_ROWS = [
    "e4d12fb83a6c5907 0f74e2d1a6cb9538 41e8d62bfc973a50 fc8249175b3ea06d",
    "f18e6b34972dc05a 3d47f28ec01a69b5 0e7ba4d158c6932f d8a13f42b67c05e9",
    "a09e63f51dc7b428 d709346a285ecbf1 d6498f30b12c5ae7 1ad069874fe3b52c",
    "7de3069a1285bc4f d8b56f03472c1ae9 a690cb7df13e5284 3f06a1d8945bc72e",
    "2c417ab6853fd0e9 eb2c47d150fa3986 421bad78f9c5630e b8c71e2d6f09a453",
    "c1af92680d34e75b af427c9561de0b38 9ef528c3704a1db6 432c95fabe17608d",
    "4b2ef08d3c975a61 d0b7491ae35c2f86 14bdc37eaf680592 6bd814a7950fe23c",
    "d2846fb1a93e50c7 1fd8a374c56b0e92 7b419ce206adf358 21e74a8dfc90356b",
]


def des_box(rows):
    """The outer two bits of the input pick the row and the middle four pick the column."""
    rows = rows.split()
    return [int(rows[(x >> 4 & 2) | (x & 1)][x >> 1 & 15], 16) for x in range(64)]


DES = [des_box(rows) for rows in DES_ROWS]


def aes_from_the_rule():
    """The table built from its definition: one over x in the field of 256 elements, then a fixed bit mix."""
    def times(a, b):
        out = 0
        while b:
            if b & 1:
                out ^= a
            a = a << 1 ^ (0x11B if a & 0x80 else 0)
            b >>= 1
        return out

    table = []
    for x in range(256):
        inverse = next((y for y in range(256) if times(x, y) == 1), 0)
        out = 0x63
        for turn in range(5):
            out ^= (inverse << turn | inverse >> (8 - turn)) & 0xFF
        table.append(out)
    return table


def odd(x):
    return bin(x).count("1") & 1


def spreads(box):
    """spreads[a][b]: inputs x where flipping the bits in a changes the output by exactly b. Direct count."""
    size = max(box).bit_length()
    out = []
    for a in range(len(box)):
        row = [0] * (1 << size)
        for x, y in enumerate(box):
            row[y ^ box[x ^ a]] += 1
        out.append(row)
    return out


def slant(box, inputs, outputs):
    """Inputs where the two XORs agree, less half of all inputs. Direct count."""
    return sum(odd(x & inputs) == odd(y & outputs) for x, y in enumerate(box)) - len(box) // 2


def worst(box):
    """(largest spread, largest slant), both by direct count over every input and every choice of bits."""
    outputs = 1 << max(box).bit_length()
    parity = [odd(x) for x in range(max(len(box), outputs))]
    slants = []
    for v in range(1, outputs):
        out = [parity[y & v] for y in box]
        slants.append(max(abs(sum(parity[x & u] == o for x, o in enumerate(out)) - len(box) // 2)
                          for u in range(len(box))))
    return max(max(row) for row in spreads(box)[1:]), max(slants)


def transform(values):
    """Fast Walsh-Hadamard transform."""
    values, step = list(values), 1
    while step < len(values):
        for i in range(0, len(values), step * 2):
            for j in range(i, i + step):
                values[j], values[j + step] = values[j] + values[j + step], values[j] - values[j + step]
        step *= 2
    return values


def by_transform(box):
    """The same two numbers with no counting of pairs: transform the table, square it, transform back.

    With W the transform of the table's graph, the spread table is the transform of W squared over its size, and
    every slant is W / 2."""
    outputs = 1 << max(box).bit_length()
    graph = [0] * (len(box) * outputs)
    for x, y in enumerate(box):
        graph[x * outputs + y] = 1
    w = transform(graph)
    back = [v // len(graph) for v in transform([v * v for v in w])]
    return max(back[outputs:]), max(abs(v) for i, v in enumerate(w) if i % outputs) // 2


def des_rules(box):
    """The design rules S-2 to S-7 as Coppersmith, one of the designers, printed them in 1994."""
    table = spreads(box)
    few = [b for b in range(16) if bin(b).count("1") < 2]
    return {
        "S-2 largest slant of one output bit": max(abs(slant(box, u, 1 << bit)) for u in range(64) for bit in range(4)),
        "S-3 each row holds every output once": all(
            sorted(box[(r & 2) << 4 | c << 1 | r & 1] for c in range(16)) == list(range(16)) for r in range(4)),
        "S-4 one flipped input bit changes two or more": all(table[1 << i][b] == 0 for i in range(6) for b in few),
        "S-5 flipping the middle two changes two or more": all(table[0b001100][b] == 0 for b in few),
        "S-6 flipping the first two always changes it": all(table[0b110000 | m << 2][0] == 0 for m in range(4)),
        "S-7 at most 8 of 32 pairs share a change": max(max(row) for row in table[1:]) // 2,
    }


def main():
    out = {"aes": dict(zip(("spread", "slant"), worst(AES)), table_follows_its_rule=AES == aes_from_the_rule(),
                       fixed_points=sum(x == y for x, y in enumerate(AES)),
                       second_method=by_transform(AES) == worst(AES)),
           "des": [dict(zip(("spread", "slant"), worst(b)), second_method=by_transform(b) == worst(b), **des_rules(b))
                   for b in DES]}
    print(json.dumps(out, indent=1))


if __name__ == "__main__":
    main()
