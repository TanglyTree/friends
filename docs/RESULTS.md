# Results (measured on the author's PC)

Every number below comes from a recorded run with saved evidence. Samples are **small**: read these as
engineering signals, not benchmarks.

## Coding workers on a frozen task set
Grading used hidden tests plus a fresh evaluation, both on the host. The task set was frozen before any run.

| Worker (model) | Tasks | Accepted | Wall time |
|---|---|---|---|
| Friends controller (Qwen3-Coder-30B) | 8 | 3 | 697 s |
| Friends controller (gpt-oss-20b) | 8 | 4 | 264 s |
| Codex CLI, local (Qwen3-Coder) | 4 | 0 | 8-27 min each |
| Friends + ClawCodex worker v1 (gpt-oss-20b) | 8 | 4 | 737 s |
| **Friends + ClawCodex worker v2** (gpt-oss-20b; gate-generated capability profile plus named gate feedback) | 8 | **7** | 608 s |

Building a small app from scratch with the ClawCodex worker: **4/5**, up from 3/5 twice before a helper-inlining
repair. The one miss passed every hidden test but failed 1 of 8 fresh-evaluation cases, and was correctly refused.

## Quality gates
- **Bridge:** 321 unit tests pass (1 skipped).
- **Engineering loop:** 53 regression suites, each with saved logs and exit codes.
- **A gap found in December 2026:** the `!task` gate ran only registered suites, so two patches whose *new* test files failed were marked ready. The owner's review caught it before they were applied. A fix that also runs changed and new test files has been written and is awaiting review.

## Trading research
- **Intraday momentum forward test (paper):** pre-registered and running. **0 trades so far** (it started December 2026), so there is no result yet.
- **Arbitrage scanner:** read-only collection only. No edge has been demonstrated.
- No strategy has shown a statistically supported edge yet. The project's rule is to report that plainly.

## Not measured / unknown
- End-to-end `!do` answer quality, beyond the owner's judgement.
- Long-run reliability. Restarts and crashes are logged but not summarised.
- Cost per task across vendors. Usage is recorded per run but not totalled.
