# Formal sources for two mathematical reductions

These exact proof and companion-statement files accompany:

- *Sorting by Nonadjacent Swaps with a Fixed Half-Length Budget*, https://doi.org/10.5281/zenodo.24729955 .
- *Binary Codes in Simple 3-Uniform Hypergraphs*, https://doi.org/10.5281/zenodo.24728278 .

The source bytes match the published source archives. The author now supplies the explicit source-specific Apache-2.0 grant in SOURCE_LICENSE.md, with the exact file list and hashes in SOURCE_MANIFEST.json. Credits are retained in the source and NOTICE.

## Verification and scope

The [fresh Lean run](https://github.com/Venkat-RJ/open-math-agents/actions/runs/46820307442) succeeded on 2 December 2026. It compiled these exact sources with Lean 4.33.1 and pinned Mathlib revision `0df444a360eaa60ab8c11dca51a86af692955474`, including 12 restricted-swaps and 10 hypergraph declarations or bridge checks. All audited transitive axioms were among `propext`, `Classical.choice` and `Quot.sound`.

The [reproduction harness](https://github.com/Venkat-RJ/open-math-agents/tree/c3bb2b488aa6466c74191742e7555f3484f7af15/journal-verification) pins the source and dependency hashes and records exact commands. It also verifies the balanced-grids paper in the same historical run.

Restricted swaps: the checked endpoints prove the finite answer-preserving reduction, target-predicate bridge, certificate conversion and length bound. The separate challenge's `InNP Language` and `NPHard Language` endpoint remains a placeholder; complexity and source hardness are supplied by the written paper and cited literature.

Hypergraphs: the checked endpoints prove three-element distinct edges, the kernel correspondence, exact weight scaling and extraction from a nonempty optimal basis. External hardness and machine-level polynomial complexity remain written mathematical arguments.

The companion challenge statements retain their original `sorry` placeholders. No audited result depends on those placeholders. Dependency build files came from the pinned upstream cache; the paper proofs and bridges were freshly compiled. The declared compatibility environment is not claimed to be each file's original historical toolchain.
