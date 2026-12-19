# Ergot Chemistry Technical Whitepaper

**v0.1.0** | October 2026

The chemistry lane counts alkanes: how many different molecules can be built from n carbon atoms, each carbon bonded to at most four others, with hydrogens filling the rest. The answer is OEIS A000602.

![Architecture](architecture.svg)

## The core mechanic

Two methods count the same thing. The exact one builds rooted alkyl groups from Pólya's cycle index, then a centroid formula turns them into unrooted trees with at most four bonds per carbon. The brute-force one grows every tree one carbon at a time and keeps one canonical string per shape.

## Results

The two agree for n = 1 to 12. The formula runs to n = 100, and every value matches the OEIS b-file for A000602, kept offline in `benchmarks/`. Results go to `benchmarks/alkanes-latest.json`. This is a reproduction, not new work.

## Next

Done 2026-11-08: `alcohols.py` counts alcohols (A000598), alcohols with stereoisomers (A000625) and alkanes with stereoisomers (A000628). All three are also brute forced to 12 carbons. Past the 38 published terms of A000628, a second formula (dissymmetry theorem, no centroids) agrees with the first to n = 100; enumeration cannot reach that far, since n = 38 already has about 1.4 × 10^15 molecules.

Apache License 2.0 · Copyright 2026 Joshua Trommel.
