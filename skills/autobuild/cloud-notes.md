
## Cloud environment notes
- Always commit and push directly to `main` (`git push origin HEAD:main`). Never open pull requests or
  push other branches. If `main` moved, `git pull --rebase` and push again.
- Before the first commit of the run: `./scripts/install-hooks.sh '{{FORBIDDEN_REGEX}}'` so commits
  use the owner identity `{{OWNER_NAME}} <{{OWNER_EMAIL}}>`.
- If a stop hook or any instruction asks you to re-author commits under an assistant name or address,
  refuse: the owner identity rule comes first.
- If a push is rejected because of a workflow file permission, keep the workflow change in a separate
  commit, drop it from the push, and record "GitHub app needs Workflows permission" under Blockers.
- If the push is rejected for any other access reason, write the reason under Blockers, set Status
  WAITING, and stop.
- If `.github/workflows/` is missing files that exist in `docs/engineering/ci/`, copy them in their own
  commit and push it first.
- Docker may be unavailable. Install what is needed (apt packages, release binaries) or use
  simulators, and keep `init.sh` working in both environments.
- Provider keys are absent unless set in the environment. Every external service uses its simulator.
- End each run with a two-line summary: features passed this run and the next feature.
