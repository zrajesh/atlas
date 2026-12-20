---
name: autobuild
description: Atlas. Set up and start an unattended, scheduled build of the current project from its PRD and docs. Cloud runs build feature by feature, an independent evaluator tests each feature in the running app, every UI state is tested, commits carry the owner's identity only, runs pause at the usage limit and resume after reset, and the build stops when the product is done. Use only when the user types /atlas:autobuild.
disable-model-invocation: true
---

# Atlas: /atlas:autobuild

Sets up the current repository for an unattended build and starts it immediately. You (Claude) do the
**setup** and the **first run** in this session. Later runs happen in hourly cloud scheduled runs,
each following `run-prompt.md` in this skill folder.

Arguments: `/atlas:autobuild` asks which model to use, then sets up the repo **and starts building
immediately**, with no other confirmation step; the build runs until the project is `DONE`. If the repo is already set up (for example after a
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

## Choose the model (ask every time, before anything else)

Ask the user which model the scheduled build runs on, with AskUserQuestion. Never assume one, never
reuse a previous project's choice, and never default silently. This is the one question Atlas asks
before it starts. Offer the current models with their trade-offs, for example:

| Model | Trade-off |
|---|---|
| Opus 5.5 (`claude-opus-5-5`) | Highest quality on hard work (auth, security, complex pipelines); uses the usage limit fastest |
| Sonnet 5.5 (`claude-sonnet-5-5`) | Strong quality at lower usage, so more runs per week |
| Haiku 5.5 (`claude-haiku-5-5`) | Fastest and lightest; only for small or simple projects |

Check which models are current before asking (the list above may be out of date). Record the choice
in `PROGRESS.md` (`Model:` line) and use it for the schedule. If the user later asks to change it,
update the schedule and the `Model:` line.

## Access preflight (do this first, before writing any file)

Unattended cloud runs fail silently without these. Check each one, and for anything missing, give the
user the exact link or command and wait for them to say it's done. Never ask for secrets or passwords.

1. **Local GitHub CLI with `workflow` scope** (needed to push `.github/workflows/*`):
   check `gh auth status` lists `workflow`. If not, ask the user to run
   `! gh auth refresh -h github.com -s workflow`, then explain: the terminal prints an 8-character
   one-time code (for example `ABCD-1234`, also copied to the clipboard); open
   https://github.com/login/device, paste it and authorize. It is not an authenticator-app code.
2. **Claude GitHub App on the repository**, with Contents and Workflows read and write (cloud runs push
   through it): ask the user to open https://github.com/apps/claude/installations/select_target,
   pick their account, give access to the repository (or all repositories) and approve. If it was
   already installed and pushes still fail, re-link at
   https://claude.ai/customize/connectors?auth_start=github&auth_start_force=1
3. **gitleaks** on the machine (`brew install gitleaks` on macOS).
4. **Extra usage OFF** at claude.ai/settings/usage.

If the user can't complete step 1, push everything except workflow files, put the workflow files in
`docs/engineering/ci/`, and let the first cloud run move them into `.github/workflows/`.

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

Use the `schedule` skill (RemoteTrigger) to create a cloud scheduled task for this repository:
- runs **every hour**; prompt = the full contents of `run-prompt.md` with the repo name filled in,
  plus `cloud-notes.md` from this skill folder appended (also filled in);
- model: the one the user chose in "Choose the model" below. Never pick one yourself;
- send `clear_mcp_connections: true` so the build gets none of the user's connectors (mail, drive...);
- tools: Bash, Read, Write, Edit, Glob, Grep, Agent, WebFetch, WebSearch, TodoWrite;
- secrets live in the cloud environment's settings, never in the prompt.

**Verify before telling the user they can leave:** trigger the task once (`run`), then read its log
(`get_run_log`) and check GitHub (`gh api repos/<owner>/<repo>/commits`) until a commit from the run
appears on `main` with the owner identity. If the log shows "Claude doesn't have GitHub access", walk
the user through preflight step 2 and run it again. Only after a confirmed push say the laptop can
be closed.

A cloud agent cannot delete its own schedule. `DONE` and `WAITING` make each later run exit within
seconds; tell the user they can disable the task at https://claude.ai/code/routines.

The cloud environment may carry a stop hook asking to re-author commits as the assistant. The run
prompt tells the agent to refuse it; commits may then show as "Unverified" (unsigned) on GitHub while
the author stays the owner. Tell the user this.

Usage limits: with **Extra usage OFF** (claude.ai/settings/usage) a run simply stops when the limit is
reached. Work is committed in small steps, so nothing is lost; the first hourly run after the reset
continues from `features.json` and `PROGRESS.md`. Tell the user to keep Extra usage off.

`/atlas:autobuild stop` disables the schedule (RemoteTrigger update `enabled: false`). `DONE` and the
circuit breaker (`WAITING`) make later runs exit immediately. Typing `/atlas:autobuild` again resumes it.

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
