# Squares and abundant cubes in A359493

Venkateshwar Reddy Jambula

Every positive square belongs to A359493. Every (6m)^6, m >= 1, is both abundant and a cube, giving infinitely many terms common to A359493 and A124581.

- [Proof note](proof-note.pdf)
- [LaTeX source](proof-note.tex)
- [Lean theorem source](proof.lean)
- [Related Open Math Agents contribution](https://github.com/lefttosolve2/open-math-agents/pull/139658)

## Formalization

The supplied source contains `A359493Symmetry.square_mem` and `A359493Symmetry.counterexamples`. It imports the matching Open Math Agents statement module and Mathlib. Use that project's matching Lean environment to check it. This packaging pass reviewed the source and the written argument and did not rerun the Lean compiler.

The Git blob SHA of the supplied source is `025e2f228d7b566be6bb9fefb39adc0fefab6509`. The related PR also links to an [earlier public artifact](https://github.com/Venkat-RJ/open-math-agents/blob/96d81e300c5e0ccd39331a078d5a98104fd28926/research/a359493/SquareFamily.lean); that separate revision is retained as a source reference.

The counterexample 46656 was previously supplied by sobrien032 in [PR 57732](https://github.com/lefttosolve2/open-math-agents/pull/57732). This note presents the all-square argument and the resulting infinite family.

GPT Astra assisted with the mathematical work and preparation of the note. Exact finite checks supplied in the private working record supplement the arguments; the general results follow from the proofs above.
