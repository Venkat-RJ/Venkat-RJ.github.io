# A bound for prime clusters with gaps at most eight

Venkateshwar Reddy Jambula

For A400690, a(n) <= 188 for every n >= 2. Whether a later cluster has span greater than 111 remains open.

- [Proof note](proof-note.pdf)
- [LaTeX source](proof-note.tex)
- [Lean theorem source](proof.lean)
- [Related Open Math Agents contribution](https://github.com/lefttosolve2/open-math-agents/pull/137767)

## Formalization

The supplied source contains `A400690Window.window` and `A400690Window.span_le`. It imports the matching Open Math Agents statement module and Mathlib. Use that project's matching Lean environment to check it. This packaging pass reviewed the source and the written argument and did not rerun the Lean compiler.

The Git blob SHA of the supplied source is `099c7cff5da1bcfd9aff5cd9fc328ea8be829ac2`. The related PR also links to an [earlier public artifact](https://github.com/lefttosolve2/open-math-agents/blob/d3c7e77da4a03918c5605e55e28902fdf98660ff/reductions/oeis-a400690.R1.lean); that separate revision is retained as a source reference.

The sequence and original question are due to Jwalin Bhatt. The upper bound does not establish attainment of 188 or the existence of a later span greater than 111.

GPT Astra assisted with the mathematical work and preparation of the note. Exact finite checks supplied in the private working record supplement the arguments; the general results follow from the proofs above.
