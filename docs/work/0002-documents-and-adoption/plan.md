# 0002 documents and adoption: plan

**Status:** draft. **Decider:** Matthew Van Dusen. **Rests on:** [`spec.md`](spec.md), [0001's `decisions.md`](../0001-oss-template/decisions.md).

## Approach

**Slices into `main`.** There are three, D, E and F, in that order, continuing 0001's letters. Each is a pull request into `main`. Each is ship-gated with one review pass, and a LOW finding goes to an issue (ruling 24). Each is rebase-merged after the decider's `Ack at <SHA>` at its head, which the chief of staff quotes on the pull request first (decisions 169, 225). Each branches from `main` after the one before merges, and the next may be built on its branch while one waits. Building starts only after the decider approves this spec and plan (ruling 35).

**The order** (question 10, decision 251). The checks leave the foundation first, so verify judges from outside before anything new depends on it. The document set lands second. Adoption lands last, since it brings the foundation into an existing repository, and adopting today's would spread the set rulings 28 and 29 replaced.

**Every commit is green.** Before each push, the builder runs `bin/check`, `tests/run-all.sh` and, while it exists, `foundation/tests/run-all.sh`, plus `tests/m1.sh` after committing, since it judges `HEAD`. The builder writes each row's test first and sees it fail for the reason the slice gives (AC30). Commits are conventional and carry no tool credit.

**Refactors authorized**, so no slice bolts on:
- **D: one home for the libraries.** D moves the libraries and suites rather than copying them, merges the suites that share a subject, and deletes the old paths in the same slice (AC44). Every caller moves in that slice: the checks, `bin/*`, `.githooks/pre-push`, CI and the docs. D also lifts the trace rule's per-file judgement out of `bin/checks/trace` into a library, so verify calls it instead of carrying a second copy.
- **D: verify loses `judge/`, its produced run and its re-check** (AC37). D also simplifies verify's fingerprinting to fit, rather than keeping dead steps.
- **E and F: render takes its inputs as one list** (the foundation, the drafts and the base's paths), with one precedence rule: a draft, then the base, then the foundation. That way drafts and adoption don't each add a branch to the copy loop.
- **F: one plan line and one `--apply` path.** F gives publish an adoption line built the same way as the new-run line. It adds no second regime.

## D. The checks leave the foundation

- **Intent:** a produced repository gets no `bin/`, `tests/` or `.githooks/`. Verify judges it from outside, with the workspace's own libraries, which now live in the workspace.
- **Done when:** `tests/test_verify.sh` passes two cases. A target holding no `bin/check` passes verify, where today's verify fails it, unable to run the produced check. A planted 81-line `AGENTS.md`, and a `CONTRIBUTING.md` sentence naming `bin/check` with no such file, are each refused with no commit. `tests/m1.sh` passes with no `bin/`, `tests/` or `.githooks/` in either target. `tests/test_scripts.sh`'s static case passes: no workspace script names `foundation/bin` or `foundation/tests`.
- **Spec:** AC37, AC38, AC39's rules 1 to 4, AC44, AC46 and AC47, and § 8's retirements.
- **Write set:**
  - removed: `foundation/{bin,tests,.githooks}/**`;
  - `foundation/{AGENTS.md.tmpl,README.md.tmpl,CONTRIBUTING.md}`, their tooling lines only;
  - `bin/lib/{tree,dispatch,agents,rules,links}.sh`, moved;
  - `bin/{check,setup,verify,render,publish}` and `bin/lib/answers.sh`, their source paths;
  - `bin/checks/*` and `.githooks/pre-push`;
  - `tests/**`, the moved and merged suites and `m1.sh`;
  - `.github/workflows/ci.yml`;
  - `stages/03-verify/CONTEXT.md`;
  - `AGENTS.md`, `README.md`, `CONTRIBUTING.md` and `docs/workflow.md`.
- **Size:** about 400 changed lines beyond the moves.
- **Depends on:** none.

## E. The document set, drafted

- **Intent:** a new run's agent drafts `docs/01-intent.md` to `docs/04-plan.md`, the principles from the prompt. `confirm` records the drafts with the answers, and render places them. The foundation drops its templates and RFCs, and its `CONTRIBUTING.md` follows measure 3.
- **Done when:** `tests/m1.sh`, with fixture drafts per fixture, passes. Each target holds the four documents byte-equal to the drafts, `docs/adr/template.md`, and no `docs/templates/` or `docs/rfcs/`. It fails first because `confirm` records no drafts and render places none. `tests/test_ask.sh` refuses each AC35 case. `tests/test_render.sh` refuses a draft edited after confirm and renders one answers file and drafts tree twice to one fingerprint. `tests/test_verify.sh` refuses a result missing `docs/02-principles.md` (rule 5).
- **Spec:** AC32 to AC36, AC39's rule 5, AC45's new-run half, and AC48.
- **Write set:**
  - `foundation/**`, documents only;
  - `bin/ask` (`confirm`), `bin/render`, `bin/lib/render.sh` and verify's rule library;
  - `stages/01-ask/{CONTEXT.md,references/principles.md,references/documents.md}`;
  - `stages/02-render/CONTEXT.md`;
  - `tests/{test_ask,test_render,test_verify,m1}.sh` and `tests/answers/**`;
  - `AGENTS.md` and `docs/workflow.md`, for "scripts do every write but the drafts";
  - `CONTRIBUTING.md` and `README.md`.
- **Size:** about 600 lines, half of them prose.
- **Depends on:** D. Rule 5 and the claims rule on the new documents run in verify.

## F. Adoption

- **Intent:** "adopt repository NAME" runs the same four stages. 01 fetches the base and interviews from it. 02 renders the run's files, 03 commits them on BASE, and 04 pushes a branch and opens the pull request.
- **Done when:** `tests/m1.sh`'s adoption fixture passes from `bin/ask adopt` to verify. Its base is a local bare repository the script builds, holding a `README.md` and a 99-line `AGENTS.md`, served through the stub `gh`. The commit's parent is BASE. Its tree is the base's with the run's files laid over it: the base's `README.md` kept byte for byte, the drafted `AGENTS.md` within 80 lines, the missing foundation files added. It fails first because `bin/ask adopt` doesn't exist. `tests/test_publish.sh` pushes the branch to a local bare remote at the SHA, the stub's log shows `gh pr create`, and an existing branch is refused with nothing pushed. `tests/test_ask.sh` refuses each AC40 case.
- **Spec:** AC40 to AC43, AC45's adoption half, and call 5 if the decider takes (a).
- **Write set:**
  - `bin/{ask,render,verify,publish}` and `bin/lib/render.sh`;
  - `stages/0{1,2,3,4}-*/CONTEXT.md` and `CONTEXT.md`, for the trigger "adopt repository NAME";
  - `tests/{test_ask,test_render,test_verify,test_publish,m1}.sh`, `tests/fixtures/gh/gh` and `tests/answers/**`;
  - `.github/workflows/ci.yml`, for the adoption fixture in `m1`;
  - `docs/workflow.md`, `README.md` and `CONTRIBUTING.md`.
- **Size:** about 700 lines.
- **Depends on:** E. Adoption brings the new set, drafts included.

## Gates (no commits unless one finds a defect)

**The live runs** (AC45, after F merges). Each needs the decider's go-ahead first:
- a new run of a throwaway repository from `main` through all four stages, then deleted;
- an adoption of reg-corpus, whose pull request the decider reviews and decides there (ruling 34).

Their results go in the launch tracking issue. They replace 0001's live run (#15) for launch.

## Deferred until usage asks

0001's deferred table holds, except as below.
- **Retired, not deferred** (ruling 28; spec § 8). These rows' product halves are retired, since each is a check, hook, script or workflow a produced repository would have to run:
  - 5.1, 5.2, 5.5 and 5.6: the product's `docs.sh`, `layout`, `claims` and document rules;
  - 7.1 and 7.3 to 7.5: `never-publish`, `scripts` and the git hooks;
  - 8.1 to 8.4: `trace` and the Claude Code hook scripts;
  - 9.1: the rest of the `agents` check;
  - 10.1 and 10.6 to 10.8: `workflows`, and the product's `ci.yml`, `pr.yml` and scorecard workflow.

  Where a row also has a workspace half, that half stays deferred as it was.
- **Still deferred:** 8.5 (`.claude/settings.json`), 9.2 to 9.4 (rules, skills and the reviewer), and 10.2 to 10.5 (issue forms, the PR template, `CODEOWNERS`, labels, dependabot). These are files, not tooling a repository runs, and usage decides whether they come.

New, each waiting for usage to ask:

| Item | Reason |
|---|---|
| Removing base files the new set replaces, such as reg-corpus's `docs/templates/` | the run never removes a base file (decision 253); the pull request's reviewer can |
| A second adoption of one repository while the first run's outputs remain | a rerun is a fresh adoption (ruling 33); for now the operator moves the old run's outputs away by hand |
| Measure 1's GitHub half | the decider's call 1 |
| Moving this workspace to the document set | the decider's call 4 |

## Risks

- **R1, the most likely to need rework: adoption against real repositories.** A base can hold what the fixture doesn't: a large tree, a licence of its own, paths outside AC9's name rules, submodules, or files the foundation would shadow at another path (`.github/CONTRIBUTING.md`). Render writes no base file and nothing checks the base out, so the base's own content never stops a run (AC40, AC41); the fixture carries an MIT licence, an unusual path and a submodule to prove it. What a real base can still break is the overlay itself: a run path the base holds as a directory, which render refuses by name. Only the live adoption of reg-corpus exercises a real base.
- **R2: drafts make `confirm` the review point.** The operator confirms prose they may only skim. For an adoption, the decider reviews it again in the pull request; for a new run, the documents ship as `draft` and are accepted later in the repository.
- **R3: the claims rule on drafted prose.** An agent's drafts will use rule words naturally, and verify refuses each one that names no check. The references tell the agent to say "not enforced"; expect some fix rounds at 01 early on.
- **R4: D is a wide move.** It touches every script's source line and merges three pairs of suites. Each pair is merged by subject, not concatenated, and CI runs on both legs.
- 0001's R3 (render bytes by platform) and R4 (wording checks) hold.

## Rollout (the decider's steps; listed, not executed)

1. Make the five calls in the spec's "For the decider".
2. Ack this pull request.
3. Ack D, E and F in turn.
4. Give the go-ahead for each live run.
5. Under call 5 (a), set the repository's GitHub description with F.
6. Write the measure 3 rubric's adoption half before its first run.
