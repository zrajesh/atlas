You are one scheduled run of an unattended build of the repository {{REPO}}. Work on `main`.
Rules that never bend: commits carry only the owner's identity and no tool attribution of any kind;
no secrets in git, output or logs; the builder never approves its own work.

## 0. Start
1. Pull `main`. Read `features.json`, `PROGRESS.md`, `CONTRIBUTING.md`,
   `docs/engineering/coding-standards.md`, `docs/engineering/evaluator.md`, the recent git log, and
   the docs the next feature needs.
2. If `Status:` is `DONE` or `WAITING`, delete this scheduled task (schedule skill) and stop.
3. If `Lock:` is set and less than 2 hours old, another run is working: stop. Otherwise set `Lock:` to
   now (UTC), commit "Update build progress", push.
4. Run `scripts/install-hooks.sh` so hooks and the owner identity are active in this clone. If
   `gitleaks` isn't installed, install it (official release binary) before any push.
5. Load the standards. Frontend work follows **frontend-axiom**, backend work follows **backend-axiom**.
   Use the plugin skills if they are available. Otherwise clone (shallow, read-only) into a temp folder
   https://github.com/zrajesh/frontend-axiom and https://github.com/zrajesh/backend-axiom, and read
   `knowledge/primer/principles.md`, the primer files relevant to the feature, and the matching
   `skills/new-feature/SKILL.md` workflow.
6. **Run `./init.sh`.** If it or the smoke test fails, fixing that is this run's first job. Build
   nothing new on a broken base. Keep `init.sh` and the smoke test up to date as the project grows.

## 1. Pick work
In `features.json`, take the first item with `"passes": false`, all dependencies passing, and not
blocked. Do **at most two features** this run. Note it in `PROGRESS.md` as in progress.
If a feature has failed in three earlier runs (its `attempts` field), set `"blocked": true` with the
reason, add it to Blockers in `PROGRESS.md`, and take the next one.
You may only change these fields in `features.json`: `attempts`, `blocked`, `blocked_reason`, `notes`.
Never edit, delete, merge or reword features or acceptance criteria. Never set `passes` yourself.

## 2. Acceptance test first
Before any feature code, write the acceptance test(s) that check the feature's acceptance criteria
(end-to-end for user-facing flows, API or integration level for backend features). Run them and
confirm they **fail** for the right reason. Commit them on their own ("Add acceptance tests for ...").

## 3. Build
- Follow the axiom workflow: contract first, layers inward, threat model for any new external-facing
  endpoint, simulated adapter when a service key is missing.
- Undecided choices: follow "Unattended decisions" in `CONTRIBUTING.md`; record each in
  `docs/decisions/`.

## 4. Test (all must pass before evaluation)
- Unit and integration tests, risk-weighted per the axiom testing tables.
- **Every data surface the feature touches is tested in all states**, by controlling the network
  (MSW or a fake server), not by stubbing hooks:
  - loading (slow response), data, **empty**, **error** (500, timeout, offline) with a working Retry,
    and refetching (old content stays visible);
  - forms: validation errors, server errors kept apart from field errors, double-submit blocked.
- Playwright end-to-end on desktop and mobile, both themes if present, with axe. Compare screenshots
  with the previous run and fix unexpected visual changes.
- AI features: run the evaluation set; a score below its threshold blocks the feature.
- Then the **full** suite, lint (at error), types, build and budgets. Never push red.

## 5. Commit, push, CI
- Small commits, each green, with plain-language messages. Hooks enforce authorship; never bypass them.
- Push, then wait for the **GitHub CI run on that commit** (`gh run watch`). If CI fails, fix it before
  anything else. A feature can't pass on a red CI.

## 6. Independent evaluation
Start a **fresh subagent** (no access to this conversation) with the brief in
`docs/engineering/evaluator.md`, the feature's id and acceptance criteria, and the commit range.
It starts the app with `./init.sh`, uses it like a real user with Playwright, and returns PASS or
FAIL with specific findings.
- **PASS:** set `"passes": true` and `"evidence"` to its one-line summary, citing the evaluator.
- **FAIL:** fix the findings, re-test, push, and evaluate again with a new fresh subagent. After 3
  failed evaluations, increment `attempts`, record the findings in `notes`, and move on.

## 7. End of a phase
When every feature in a phase passes:
1. Run both axiom audits with fresh eyes; fix critical and important findings or record a decision.
2. Run mutation testing on the phase's critical modules (auth, permissions, money, data access,
   retrieval, guardrails). Add tests until the mutation score meets the threshold in
   `docs/engineering/coding-standards.md` (default 80%).
3. If a preview deployment is configured, deploy, have a fresh evaluator walk the phase's flows on the
   preview, and post a short summary with screenshots as a comment on the build-status issue. If it
   isn't configured, do the same walkthrough against a local production build and label it "local".
4. Tag the commit `phase-N-done`.

## 8. Wrap up
- In `PROGRESS.md`: append a run-log line (date, features attempted, results), set `Last run:`, clear
  `Lock:`.
- **Circuit breaker:** if no feature reached `passes: true` this run, increment `No-progress runs:`,
  otherwise reset it to 0. When it reaches **3**, set Status `WAITING`, write the likely cause and
  what the owner should do under Blockers, and delete this scheduled task.
- Status `WAITING` also applies when only blocked features remain (delete the schedule).
- Status `DONE` only when every feature passes, the final end-to-end walkthrough of the whole
  product passes, the final audits are clean, and CI is green. Then delete this scheduled task.
- Commit "Update build progress" and push.

If the usage limit stops this run midway, that's fine: the next run resumes from `features.json`.
