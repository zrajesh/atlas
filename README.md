# Atlas

**Carries your whole product, from PRD to done, while you're away.**

Atlas is an agent harness for [Claude Code](https://claude.com/claude-code). Point it at a repository
with a product requirements document, type one command, and close your laptop. Atlas plans the build,
works through it feature by feature on an hourly cloud schedule, has every feature tested by an
independent evaluator in the running app, pauses when your usage limit runs out, resumes when it
resets, and stops when the product is done.

```
/atlas:autobuild
```

---

## Why Atlas

Autonomous coding loops are easy to start and hard to trust. Left alone, an agent tends to:

- declare features done that don't actually work,
- quietly rewrite or drop parts of the plan,
- test the happy path and skip loading, empty and error states,
- keep retrying the same broken thing and burn a week of usage,
- build on top of an environment that's already broken.

Atlas is built around those failure modes. It combines the long-running agent harness patterns
published by Anthropic's engineering team (an initializer, a locked feature list, a startup script,
and a separate evaluator) with the safeguards from community loops (circuit breakers, usage-limit
handling) and adds strict engineering standards and UI-state testing on top.

## How it works

```mermaid
flowchart TD
    A["/atlas:autobuild"] --> B[Setup: read PRD → features.json, init.sh, CI, hooks]
    B --> C[Start hourly cloud schedule + first run now]
    C --> D[Run: ./init.sh + smoke test]
    D -->|broken| D2[Fix the base first]
    D2 --> D
    D -->|ok| E[Pick next feature]
    E --> F[Write acceptance tests, confirm they fail]
    F --> G[Build to the standards]
    G --> H[Test every state + full suite]
    H --> I[Push, wait for green CI]
    I --> J{Independent evaluator<br/>uses the running app}
    J -->|FAIL| G
    J -->|PASS| K[Mark feature passing]
    K --> L{Phase complete?}
    L -->|yes| M[Audits · mutation testing · preview walkthrough · tag]
    L -->|no| N[Update progress]
    M --> N
    N --> O{All done?}
    O -->|no| P[Next hourly run]
    P --> D
    O -->|yes| Q[DONE: schedule removed, owner notified]
```

### The pieces

| Piece | What it does |
|---|---|
| **`features.json`** | Every feature from the PRD with concrete acceptance criteria, all starting at `passes: false`. The builder can't edit, delete or reword features, and only the evaluator can mark one passing |
| **`init.sh`** | One command that installs dependencies, starts services, migrates, seeds synthetic data and runs a smoke test. Every run and every evaluation starts with it, and nothing new is built on a broken base |
| **Acceptance tests first** | Tests for each feature are committed and confirmed failing before the feature code |
| **Independent evaluator** | A fresh agent that didn't build the feature starts the app and uses it like a real person: desktop and mobile, keyboard, accessibility scan, every data state, and API checks including "another user's data is refused". It returns PASS or FAIL with findings |
| **Every UI state** | Loading, data, empty, error with a working retry, and refetching for every data surface, forced by controlling the network rather than by stubbing code. Plus form validation, server errors and double submit |
| **Green CI required** | A feature can't pass while GitHub CI is red |
| **End-of-phase gates** | Independent code audits, mutation testing on critical modules (80% minimum), a preview walkthrough with screenshots, and a git tag per phase |
| **Circuit breaker** | Three runs in a row without a passing feature stops the schedule, sets `WAITING`, and opens a GitHub issue explaining what's needed |
| **Usage limits** | With Extra usage turned off, a run stops at your limit. Work is committed in small steps, so the next hourly run after the reset carries on |
| **Unattended decisions** | Reversible choices are made from the docs and recorded in `docs/decisions/`. Anything irreversible, costly or security-related becomes a blocker for you |
| **Simulated providers** | External services (LLM, email, OAuth, storage, payments) get simulated adapters, so the build never waits on your API keys |
| **Secrets and authorship** | A gitleaks scan before every push, and git hooks that keep commits under your own GitHub identity (configurable) |
| **Notifications** | A GitHub issue when the build is `WAITING` or `DONE`, with phase summaries posted as comments |

### Engineering standards

By default Atlas builds to two companion plugins:

- [**frontend-axiom**](https://github.com/zrajesh/frontend-axiom): React and Next.js architecture, every data state, accessibility, performance budgets and security.
- [**backend-axiom**](https://github.com/zrajesh/backend-axiom): layered architecture, authentication and authorization on every resource, transactions, idempotency, timeouts and observability.

Cloud runs read them straight from GitHub, so they apply even where the plugins aren't installed. To use
your own standards instead, name them in your project's `CONTRIBUTING.md`.

## Quick start

```bash
# 1. Register the marketplace
claude plugin marketplace add zrajesh/atlas

# 2. Install at user scope, available in every project
claude plugin install atlas@atlas

# 3. Recommended: the standards Atlas builds to
claude plugin marketplace add zrajesh/frontend-axiom
claude plugin install frontend-axiom@frontend-axiom
claude plugin marketplace add zrajesh/backend-axiom
claude plugin install backend-axiom@backend-axiom
```

Then, in a repository that has a PRD:

```
/atlas:autobuild
```

Atlas first asks which model the build should run on (for example Opus 5.5 for the highest quality,
Sonnet 5.5 for more runs per week). It never picks one for you. Then it sets everything up, starts
the schedule and does the first run immediately.

| Command | What it does |
|---|---|
| `/atlas:autobuild` | Set up and start building. Run it again to resume after a `WAITING` stop |
| `/atlas:autobuild status` | Show progress |
| `/atlas:autobuild stop` | Delete the schedule |

## Requirements

- Claude Code with access to cloud scheduled tasks, and the Claude GitHub app installed on the repository
- A GitHub repository with a product requirements document (for example `docs/PRD.md`)
- `gh` signed in, so Atlas can resolve your GitHub identity
- `gitleaks` on your machine for local pushes (cloud runs install it themselves)
- **Extra usage turned off** at claude.ai/settings/usage, so runs stop at your limit instead of billing

## First-time access setup

Atlas checks these before it starts and gives you the exact link for anything missing:

1. **GitHub CLI `workflow` permission** so CI files can be pushed. Run
   `gh auth refresh -h github.com -s workflow`, then paste the 8-character code it prints
   (also copied to your clipboard) at https://github.com/login/device.
2. **Claude GitHub App on the repository** with Contents and Workflows set to read and write, so
   cloud runs can push: https://github.com/apps/claude/installations/select_target
3. **gitleaks** installed locally.
4. **Extra usage off** at claude.ai/settings/usage.

Atlas then triggers the first cloud run and only tells you to close your laptop once it has seen that
run push a commit to `main` under your name.

## What Atlas adds to your repository

```
features.json                     the feature list and acceptance criteria (source of truth)
PROGRESS.md                       status, run log, blockers, circuit breaker
init.sh                           start everything + smoke test
scripts/smoke-test.sh
scripts/install-hooks.sh          owner identity + hooks
scripts/git-hooks/                commit-msg, pre-push (authorship, secrets)
.github/workflows/ci.yml          lint, types, tests, build, budgets, secret scan, audit
.github/workflows/build-status.yml   notifies you on WAITING / DONE
CONTRIBUTING.md                   rules every run follows
docs/engineering/                 coding standards, evaluator brief
docs/decisions/                   decisions made while you were away
things required from me.md        keys and accounts you'll need (kept local)
```

## Good to know

- **It uses your plan's usage.** A full product takes many runs and usually several weekly resets.
- **It needs a good spec.** Atlas is only as good as the PRD and acceptance criteria it builds against.
- **Review at the gates.** Phase summaries are the moments to look at what was built and steer.
- **Your keys stay yours.** Secrets live in local `.env` files, the cloud environment's secret settings and your host. Never in git or chat.

## Inspiration

- Anthropic engineering: *Effective harnesses for long-running agents* and *Harness design for long-running application development*
- The Ralph loop and [ralph-claude-code](https://github.com/frankbria/ralph-claude-code)
- [TDD Guard](https://github.com/nizos/tdd-guard)

## License

MIT
