# Build progress

Status: IN PROGRESS
Lock:
Last run:
No-progress runs: 0
Model:

Status values: `IN PROGRESS`, `WAITING` (stuck or only blocked items remain; needs the owner),
`DONE` (everything verified). A change to `WAITING` or `DONE` on `main` opens a notice issue.

## How this build works

- `features.json` is the source of truth. A feature passes only when the independent evaluator says
  PASS. The builder never sets `passes` and never edits features or acceptance criteria.
- Every run starts with `./init.sh`. If it fails, fixing it comes before any new work.
- Acceptance tests are committed, and fail, before the feature code.
- Every data surface is tested in all states: loading, data, empty, error with retry, refetching.
- A feature is done only with green GitHub CI and an evaluator PASS.
- A feature that fails in three runs is blocked with the reason; the build continues with others.
- Circuit breaker: three runs in a row with no passing feature set Status `WAITING` and stop the
  schedule. Type `/atlas:autobuild` after fixing the cause to resume.
- End of each phase: axiom audits, mutation testing on critical modules, preview walkthrough,
  tag `phase-N-done`.

## Phases

Summary of phases and their state (details in `features.json`).

## Run log

| Date (UTC) | Features | Result |
|---|---|---|

## Blockers

None.
