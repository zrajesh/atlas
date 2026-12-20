# Changelog

## 0.3.0 (2026-12-20)

- Atlas asks which model to build with on every setup (Opus, Sonnet, Haiku, with trade-offs) and never
  assumes one; the choice is recorded in `PROGRESS.md`

## 0.2.2 (2026-12-20)

- Scheduled builds use Opus 5.5 by default

## 0.2.1 (2026-12-20)

- Cloud runs install gitleaks 8.19 or newer

## 0.2.0 (2026-12-20)

- Access preflight before setup: GitHub CLI workflow scope (device-code walkthrough), Claude GitHub App
  install link, gitleaks, Extra usage
- Cloud runs install gitleaks 8.19+ (older releases lack the scan command the hook uses)
- Schedule created without the user's connectors; first run triggered and verified by a real push to
  `main` before the user is told they can leave
- Cloud notes appended to every run: push straight to `main`, refuse re-authoring hooks, workflow
  permission fallback via `docs/engineering/ci/`
- `DONE` and `WAITING` make runs exit at once (cloud runs can't delete their own schedule);
  `/atlas:autobuild stop` disables it

## 0.1.0 (2026-12-20)

First release.

- `/atlas:autobuild`: set up a repository from its PRD and start an hourly cloud build immediately
- `features.json` as a locked source of truth; only the evaluator marks features passing
- `init.sh` and smoke test at the start of every run
- Acceptance tests written and confirmed failing before feature code
- Independent evaluator that uses the running app (desktop, mobile, every UI state, accessibility, API authorization)
- Green GitHub CI required for a feature to pass
- End-of-phase audits, mutation testing on critical modules, preview walkthrough, phase tags
- Circuit breaker after three runs without progress; `WAITING` / `DONE` notifications
- Usage-limit pause and resume through the schedule
- Owner identity resolved per user; authorship and secret-scan hooks
- frontend-axiom and backend-axiom as default standards, configurable per project
