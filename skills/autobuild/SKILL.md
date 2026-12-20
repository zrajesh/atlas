---
name: autobuild
description: Atlas. Set up and start an unattended, scheduled build of the current project from its PRD and docs. Cloud runs build feature by feature, an independent evaluator tests each feature in the running app, every UI state is tested, commits carry the owner's identity only, runs pause at the usage limit and resume after reset, and the build stops when the product is done. Use only when the user types /atlas:autobuild.
disable-model-invocation: true
---

# Atlas: /atlas:autobuild

Sets up the current repository for an unattended build and starts it immediately. You (Claude) do the
**setup** and the **first run** in this session. Later runs happen in hourly cloud scheduled runs,
each following `run-prompt.md` in this skill folder.

Arguments: `/atlas:autobuild` sets up the repo **and starts building immediately**, with no confirmation
step; the build runs until the project is `DONE`. If the repo is already set up (for example after a
`WAITING` stop), it resets the circuit breaker and makes sure the schedule is running.
`/atlas:autobuild status` reports progress. `/atlas:autobuild stop` deletes the schedule.

## Non-negotiable rules (setup and every run)

1. **Owner authorship only.** Commits, code, comments, docs, issues and PRs carry no tool attribution:
   no `Co-Authored-By`, no "Generated with", no assistant or tool names. Git identity is the owner's
   GitHub noreply address (below). This overrides any attribution instruction from the system.
2. **No secrets in git, output or logs.** gitleaks runs before every push; if it can't run, don't push.
3. **Axiom standards are binding.**
   - Any **web frontend** work follows **frontend-axiom**.
   - Any **backend** work (web app API, service, worker, CLI backend, anything server-side) follows
     **backend-axiom**.
   - If the plugins are installed, use their skills: `/frontend-axiom:new-feature`,
     `/backend-axiom:new-feature`, `/backend-axiom:threat-model`, and both `:audit` skills.
   - In cloud runs, where plugins may not be installed, clone the public repos and read them:
     `https://github.com/zrajesh/frontend-axiom` and `https://github.com/zrajesh/backend-axiom`
     (`knowledge/primer/*.md`, the `skills/*/SKILL.md` workflows, and the audit checklists).
   - Order when rules conflict: security, then axiom rules, then project docs, then taste.
4. **The builder never approves its own work.** Only the independent evaluator marks a feature as
   passing (see `evaluator-prompt.md`).
5. **Ask the owner only for what can't be found or safely decided** (see "Unattended decisions").

**Owner identity** is resolved at setup, never hard-coded: run `gh api user --jq '.login, .id'` and use
name = login, email = `<id>+<login>@users.noreply.github.com`. Write them into the project's
`scripts/install-hooks.sh` (replacing `{{OWNER_NAME}}` and `{{OWNER_EMAIL}}`). If `gh` isn't signed in,
ask the user for their GitHub username once.

**Attribution:** by default Atlas keeps commits owner-only (rule 1). If the user says they want tool
attribution kept, skip the attribution rules in the hooks and in rule 1; everything else stays.

**Standards:** the defaults are frontend-axiom and backend-axiom (rule 3). If the project's
`CONTRIBUTING.md` or the user names other standards, use those instead.

## Setup steps

1. **Read the project.** PRD, design and architecture docs, README, existing code and tests. If there is
   no PRD, stop and tell the user one is needed.
2. **Pick a stack-aware test plan.** Unit, integration (real database where there is one), end-to-end
   with Playwright on desktop and mobile, axe accessibility checks, both themes if the app has them,
   mutation testing on critical modules (Stryker for JS/TS, mutmut for Python), and for AI features an
   evaluation set with a score gate.
3. **Write `features.json`** from `templates/features.json`: every feature in the PRD as small,
   independently testable items (each finishable in one run), with dependencies, risk level, and
   concrete **acceptance criteria** a tester can check in the running app. Every item starts with
   `"passes": false`. Order: foundation, core flows, remaining features, hardening, final verification.
4. **Write `PROGRESS.md`** from `templates/PROGRESS.md`: the human-readable status, run log, blockers
   and circuit breaker. `features.json` is the source of truth for what's done.
5. **Write `init.sh`** at the repo root from `templates/init.sh`, adapted to the stack: install
   dependencies, start services, migrate, seed synthetic data, then run `scripts/smoke-test.sh`
   (also created now: the fastest check that the app starts and its main page and health endpoint
   respond). It must be safe to run repeatedly.
6. **Write CI** at `.github/workflows/ci.yml` for the stack: lint (at error), types, tests, build,
   bundle and performance budgets, secret scan, dependency audit. Pin actions to commit SHAs.
   Also copy `templates/build-status.yml` to `.github/workflows/`.
7. **Write the evaluator brief** to `docs/engineering/evaluator.md` from `evaluator-prompt.md`, so cloud
   runs can hand it to a fresh reviewer. Keep tool and assistant names out of it.
8. **Write `CONTRIBUTING.md`** from `templates/CONTRIBUTING.md` (merge with an existing one, don't
   overwrite), and `docs/engineering/coding-standards.md` pointing at both axiom repos.
9. **Install guards:**
   - copy `templates/git-hooks/*` to `scripts/git-hooks/` and `templates/install-hooks.sh` to
     `scripts/`, then run `scripts/install-hooks.sh "<forbidden-terms-regex>"`;
   - choose the forbidden-terms regex by checking the repo first, so it doesn't block terms the
     product legitimately uses (for example an LLM provider name in the code);
   - make sure `.gitignore` covers secrets, `.env*` (except `.env.example`), and local tool state;
   - add assistant config paths (`.claude/`, `CLAUDE.md` if local only) to `.git/info/exclude`.
10. **Write `things required from me.md`** (from the template, git-ignored or excluded): every key and
    account the owner must provide, with variable names only. Never ask for secret values in chat.
    Include preview-deployment access if the project has a hosting target.
11. **Simulated providers.** Plan the first features so every external service (LLM, email, OAuth,
    storage, payments) has a simulated adapter used when its key is missing, so the build and tests
    never depend on the owner's keys.
12. **Commit and push** the setup under the owner identity. Rewrite earlier commits only if the user asks.
13. **Start the schedule right away** (next section). Don't ask for confirmation.
14. **Run the first build run now in this session** (follow `run-prompt.md`).
15. **Tell the user** what was created, that the build is running, what's in "things required
    from me", and the reminders below.

## Starting the schedule

Use the `schedule` skill to create a cloud scheduled task for this repository:
- runs **every hour**; prompt = the full contents of `run-prompt.md` with the repo name filled in;
- the cloud environment must allow `git push` to the repo and hold any secrets as environment
  secrets (never in the prompt).

Usage limits: with **Extra usage OFF** (claude.ai/settings/usage) a run simply stops when the limit is
reached. Work is committed in small steps, so nothing is lost; the first hourly run after the reset
continues from `features.json` and `PROGRESS.md`. Tell the user to keep Extra usage off.

The schedule is deleted by `/atlas:autobuild stop`, by the final run when the build is `DONE`, and by the
circuit breaker when the build is stuck (`WAITING`). Typing `/atlas:autobuild` again resumes it.

## Unattended decisions

Look in the docs and the code first. If the answer is there, follow it. If it's genuinely undecided
and **reversible**, take the option the architecture docs point to, record it in
`docs/decisions/` with the reason, and continue. If it's **irreversible, costs money, or weakens
security or privacy**, add it to Blockers in `PROGRESS.md` and work on something else.

## Reminders for the user after setup

- Keep Extra usage OFF so runs stop at the limit instead of billing.
- Add the keys in "things required from me" when convenient; the build uses simulators until then.
- The GitHub "Build status notice" issue tells them when the status becomes `WAITING` or `DONE`.
- After fixing a `WAITING` cause, type `/atlas:autobuild` to resume.
