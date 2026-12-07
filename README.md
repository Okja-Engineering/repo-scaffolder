# repo-scaffolder

Starts a new repository from a short interview. Answer a few questions about the project (its name, owners, and whether it's open source, will be later, or won't be), and an agent renders its README, license, contributing guide, governance, and ADR and RFC process to fit. Scripts do every write, the result is checked and committed, and it's published to GitHub only after you approve.

## Status

Pre-launch. The workspace is being built slice by slice, and until the last one, C, merges and its live run passes, `main` may hold an incomplete foundation. [docs/workflow.md](docs/workflow.md#status) says what can run today.

## How it works

A run will go through four stages, each a folder under `stages/` with a short contract an agent follows: ask (the answers), render (the files), verify (the checks, then the first commit) and publish (the repository on GitHub). Scripts do every write; the agent drafts answers, presents each checkpoint and explains failures; you make the calls. [docs/workflow.md](docs/workflow.md) describes each stage and checkpoint.

## Getting started

```
bin/setup          # point git at .githooks/, once per clone
bin/check          # run the workspace's checks
bin/check --list   # list them
tests/run-all.sh   # run the workspace's suites
```

You need bash 3.2 or later, git 2.36 or later and the usual POSIX tools. `shellcheck` is optional on your machine.

## Layout

- `foundation/` is the product: every file a produced repository gets, its documents alone, with no scripts, checks or hooks. Nothing outside it reaches a produced repository.
- `bin/`, `tests/` and `.githooks/` are the workspace's own scripts, suites and git hooks. The libraries in `bin/lib/` serve both the workspace's checks and `bin/verify`, which judges a produced repository from outside.
- `docs/workflow.md` explains the workflow; `docs/work/` holds the work folders that plan the workspace.

## Contributing

[CONTRIBUTING.md](CONTRIBUTING.md) explains how a change lands, and [GOVERNANCE.md](GOVERNANCE.md) who decides.

## Licence

Apache-2.0; see [LICENSE](LICENSE).
