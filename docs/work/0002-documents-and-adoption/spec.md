# 0002 documents and adoption: spec

**Status:** draft. **Decider:** Matthew Van Dusen. **Rests on:** [`intent.md`](intent.md), [0001's `decisions.md`](../0001-oss-template/decisions.md) (decisions 237–244, and 245–253 for this spec). **Amends:** [0001's spec](../0001-oss-template/spec.md).

What changes in the workspace under 0002's intent, stated so each line can be checked. 0001's spec holds wherever this one doesn't amend it; § 8 lists what it amends and what stops applying. The acceptance criteria continue 0001's numbering from AC32, and each names its proof. An unmarked AC gates the slice [the plan](plan.md) assigns it to; a **launch** AC gates launch. "Question N" is the intent's "Left to the spec and plan", "measure N" its numbering, and "ruling N" and "decision N" are in 0001's `decisions.md`.

## For the decider

Six calls are the decider's. The spec below is written on each recommendation, and each option says what else changes if it's taken instead.

1. **Does measure 1 keep a GitHub half?** (question 1)
   - **(a) No, recommended.** Measure 1 is verify passing on the commit publish pushes, which is always verify's recorded SHA. A new repository runs no CI (it ships none), and an adopted one's CI belongs to its owners, who see it on the pull request. Launch's two live runs (§ 7) show publish works against GitHub.
   - (b) For adoption only. Publish waits for the adopted repository's own checks on the pull request's head and records their conclusions in `publish.md`, reporting without gating. Adds a watch step to slice F, about 150 lines, and `--watch`'s timing rules (AC18).
   - (c) A read-back. After `--apply`, publish reads the remote and refuses unless `main`, or the adoption branch, is at the recorded SHA and the issue or pull request exists. Adds about 50 lines to F; judges publish, not CI.
2. **Who writes the agent's text?** (question 4; ruling 15 against ruling 31)
   - **(a) The agent writes drafts, and scripts write everything else, recommended.** The agent writes its text only into its run's `drafts/` folder at stage 01. `bin/ask confirm` records the drafts with the answers, `bin/render` places them, and scripts do every write to the target, `repo.git` and GitHub. A render stays a function of its inputs, so measure 5 and verify's "the target is its render" keep working as they do (§ 3).
   - (b) Scripts write the drafts too. The agent passes each text to a `bin/ask draft NAME PATH` on stdin. This keeps ruling 15 to the letter, at the cost of one more command; `confirm` checks the same things either way. Changes AC35's first sentence only.
   - (c) The agent writes the files themselves. It edits a working copy (a clone of the existing repository, or the target), and verify judges what's there. This is simplest for adoption, but render, its fingerprint and "the target is its render" give way, and measure 5 judges nothing after the agent's text. It rewrites § 3, AC41 and AC37's first half, and slice E grows by about half.
3. **What shape does adoption take?** (question 6)
   - **(a) A mode of the four stages, ending in a pull request that publish opens, recommended.** One pipeline, two ends, as ruling 31 puts it: "it's either going to be a new repo or it's going to be a PR". Stage 01 fetches the existing repository and interviews from it, 02 renders the run's files, 03 commits them on the existing head, and 04 pushes a branch and opens the pull request (§ 5).
   - (b) A stage of its own. A trigger "adopt repository NAME" routes to a separate `stages/05-adopt/` contract that runs the same scripts with adoption's steps. The contracts don't branch, but read, render and verify are described twice. § 5 moves into the new contract; the scripts are the same.
   - (c) A mode that stops at 03. Publish isn't used. The operator clones `repo.git`, pushes the branch and opens the pull request by hand. Drops AC43's publish half and about 200 lines from F, and the approval at 04 with it.
4. **Does this workspace move to the document set?** (question 9)
   - **(a) Not now, recommended.** It keeps `docs/work/` through 0002. Once usage shows what the produced set needs, a later piece moves it. Folding 0001's and 0002's specs into one living `docs/03-spec.md` is a rewrite of accepted text that no measure needs yet.
   - (b) Yes, as 0002's last slice. `docs/01-intent.md` from 0002's intent, `docs/02-principles.md` drafted from § 2's prompt, `docs/03-spec.md` folding both specs, `docs/04-plan.md`, and `docs/adr/` for later decisions; `decisions.md` stays as the record. Adds slice G, about 600 lines of prose, each document for the decider to accept.
   - (c) Never. The workspace is a tool, not a produced repository, and its process documents are its own.
5. **The description and the README's opening** (ruling 26 set them; adoption and the document set make them stale).
   - **(a) Change both at slice F, recommended,** to: "Starts a new repository, or brings an existing one onto the same footing, from a short interview. Answer a few questions about the project (its name, owners, and whether it's open source, will be later, or never will be), and an agent drafts its intent, principles, spec and plan, and renders its README, license, contributing guide, governance and ADR process to fit. Scripts check and commit the result, and it reaches GitHub, as a new repository or a pull request, only after you approve."
   - (b) Keep ruling 26's text until launch, then revisit.
   - (c) The decider writes it.
6. **Do produced repositories keep RFCs?** (question 8; ruling 10, the decider's, says every repository "is going to have an RFC and ADRs and issue templates")
   - **(a) No, recommended; approving it reverses ruling 10's RFC part.** Under the document set, a change needing input beyond the maintainers is an ADR proposed in a pull request, which measure 3's capability path already covers, so an RFC is a second way to propose a change to the spec. `docs/rfcs/` and its template leave the foundation (AC32), and `CONTRIBUTING.md`'s table has no RFC row (AC33).
   - (b) Yes, kept as ruling 10 has it. `docs/rfcs/README.md` stays, its template moves to `docs/rfcs/template.md`, and `CONTRIBUTING.md`'s table gains a row: a change to a contract others depend on, or one needing input beyond the maintainers, is an RFC, whose accepted outcome lands as an ADR. Adds two paths to AC32's list and one row to AC33.
   - (c) Kept only for repositories that are, or will be, open source, chosen by the project type at 01 like `LICENSE`. Adds a `select`-chosen variant and a second document set to test.

## Terms

0001's terms hold. New or changed:
- **New run** and **adoption:** a run ends in a new repository or in a pull request into an existing one (ruling 31).
- **The base:** for an adoption, the existing repository `OWNER/NAME` at the head of its default branch when `bin/ask adopt` fetched it, commit **BASE** on branch **BASE_BRANCH**.
- **Drafts:** the agent's text for a run, each file at the path it will have in the repository, under `stages/01-ask/output/<name>/drafts/`.
- **The run's files:** what render writes into the target: every draft, and each foundation file the base doesn't hold. For a new run, every file.
- **The result:** the tree verify commits: the base's tree with the run's files laid over it. For a new run, the run's files.
- **Tooling paths:** `bin/`, `tests/`, `.githooks/`, `.claude/hooks/` and `.github/workflows/`, one list in `bin/lib/rules.sh`. A run adds nothing under them (ruling 28), and a path under them is what names a check (rule 2).
- **Foundation** (amends decision 68): `foundation/` is the fixed part of the product. A produced repository is the foundation rendered, plus the drafts; an adopted one adds the base.

## 1. The questions, answered

| Question | Answer | Where |
|---|---|---|
| 1. Verify from outside | Verify runs no produced code. It judges the run's files, and the `CLAUDE.md` and `AGENTS.md` pair when either is one, by AC39's rules, using the workspace's own libraries, and lists the base's files it left alone as not judged. GitHub half: decider's call 1 | § 4 |
| 2. The workspace's checks | Their libraries and suites move into the workspace's `bin/lib/` and `tests/` (decision 245) | § 6 |
| 3. The principles prompt | `stages/01-ask/references/principles.md`, drawn from the upstream AI-native SDLC process in words only (decision 247) | AC34 |
| 4. The agent's text | Drafts, recorded by `confirm` and placed by render. Who writes: decider's call 2 | § 3 |
| 5. The interview for an existing repository | The agent reads a fetched copy of the base, drafts answers and documents from it and asks what it can't tell (decision 250) | AC42 |
| 6. Adoption's shape | Decider's call 3. Under (a), the base wins unless drafted, and the run never removes a base file (decision 253) | § 5 |
| 7. A repository's own tooling | In the agent's drafts of `CONTRIBUTING.md` and `AGENTS.md`, when adopting. No new fields, and a new repository has none to name (decision 248) | AC42 |
| 8. What stays in the foundation | `docs/templates/` goes and the ADR template moves into `docs/adr/` (decision 249); whether `docs/rfcs/` stays is decider's call 6; `CONTRIBUTING.md`'s table follows measure 3 | § 2 |
| 9. This workspace | Decider's call 4 | — |
| 10. The order | The checks leave the foundation, then the document set lands, then adoption (decision 251) | [plan](plan.md) |

## 2. The foundation

- **AC32** **What it holds** (rulings 28, 29; decision 249; call 6 (a) for `docs/rfcs/`). `foundation/` holds exactly `AGENTS.md.tmpl`, `CLAUDE.md`, `README.md.tmpl`, `CONTRIBUTING.md`, `GOVERNANCE.md.tmpl`, `CODE_OF_CONDUCT.md.tmpl`, `SECURITY.md`, `CHANGELOG.md`, `LICENSE.apache-2.0`, `LICENSE.none.tmpl`, `docs/adr/README.md` and `docs/adr/template.md`. It holds nothing under a tooling path, and no `docs/templates/`, `docs/rfcs/` or `docs/work/`. No file names, in code, a tooling path the repository lacks (AC39's rule 6). The four documents come from the drafts, not the foundation. *`tests/m1.sh`: a new run's target holds exactly these paths, rendered, and the four documents, and verify's rules pass on it.*
- **AC33** **What a change needs** (measure 3; question 8). The produced `CONTRIBUTING.md` § Which change needs what has four rows:
  - a doc fix, a refactor that keeps behaviour, or tests alone: a pull request;
  - a bug fix: an issue stating the intent and how it will be checked, a failing test, then a pull request with the evidence;
  - a capability: the changes to `docs/01-intent.md` to `docs/04-plan.md` it needs, through an ADR where it amends the spec, each decided by a listed decider, and none begun while a `[NEEDS CLARIFICATION: …]` is open in what it rests on;
  - a decision someone will later ask "why" about: an ADR.

  `docs/adr/README.md` says an accepted ADR is part of the spec: the pull request that accepts it amends `docs/03-spec.md`, and any other document it changes, to match. `GOVERNANCE.md`'s reserved decisions become accepting a change to `docs/01`–`04` or an ADR, or changing its status line or `**Decider:**` field; approving a pull request; and changing § Deciders. `AGENTS.md` sends an agent to the four documents before a change and to `CONTRIBUTING.md` for what it needs. Every rule sentence in these files says it's not enforced, or names its check. *A person reading, at slice E's review; AC39's rules on the render in `m1`.*
- **AC34** **The principles prompt** (ruling 30, decisions 170 and 247). `stages/01-ask/references/principles.md`, at most 60 lines, is named in contract 01's Inputs. It asks the agent to draft `docs/02-principles.md` for this repository alone. Each principle names a choice the repository makes and what it rules out, and one that would read the same in any repository is cut. It covers:
  1. what drives how the repository works: the few existing sources it takes rather than invents, each with a line on what that means here;
  2. where it breaks them today, and how it's resolving that, as a table, since a value with no tension named is decoration;
  3. what a script, type, test or gate proves, what is orchestration, and what is left to judgment, and where a person decides before risk grows;
  4. what counts as evidence that a change is done: what was run and observed, not an agent's account of its own work;
  5. what the repository assumes is true, each assumption graded by its support (measured, practitioner consensus, reasoned, the team's own experience, untested) and stated so it can be attacked;
  6. what the repository is not.

  The agent asks the operator what it can't tell, and marks the rest `[NEEDS CLARIFICATION: <question>]`. Beside it, `stages/01-ask/references/documents.md`, also named in Inputs, sets out what `docs/01-intent.md`, `docs/03-spec.md` and `docs/04-plan.md` hold. The intent holds the problem, who it serves, how we'll know (each measure with how it fails), what it won't do, and open questions. The spec says what the repository does, each line checkable, and accepted ADRs amend it. The plan holds the slices, each with its Done when. Each document opens `**Status:** draft. **Decider:** <a DECIDERS name>.` Neither reference names or links a repository; each may name the upstream AI-native SDLC process in words, as contract 01's Audit does. *`disclosure` (AC3) for the Inputs; a person reading for the content.*

## 3. Drafts (question 4, call 2 (a))

- **AC35** **Recorded with the answers.** The agent writes its text only under the run's `drafts/`. Scripts do every other write, which amends decision 56 and ruling 15's reading in `docs/workflow.md` for that one folder. `bin/ask confirm NAME --by WHO` walks and fingerprints `drafts/` as render does its target (AC10's walk, under hermetic git) and records the tree id in `confirmed.md` beside the answers' blob id. It refuses, writing nothing:
  - no `drafts/`;
  - a draft that isn't a regular file of mode 100644;
  - a path render's name rules refuse (AC9);
  - a path under a tooling path, since a run adds no tooling (ruling 28), or a path a `select` field selects, such as `LICENSE`, which the answers choose;
  - a draft holding a token shape from `bin/lib/secrets.sh`;
  - any of `docs/01-intent.md`, `docs/02-principles.md`, `docs/03-spec.md` and `docs/04-plan.md` missing from the drafts. The agent drafts all four on every run (ruling 32), adopting too, from the base's own where it has them.

  `bin/ask run --redo` keeps `drafts/`, and its confirmation goes as it does today. *`tests/test_ask.sh`, one case per refusal, and a confirm recording the tree id.*
- **AC36** **Placed by render** (measure 5). `bin/render` refuses drafts whose fingerprint isn't the tree id `confirmed.md` records, routing to confirm again. It writes each draft byte for byte, in place of the foundation's file at that path. A draft isn't a template, so nothing in it is substituted, and AC9's leftover-placeholder refusal reads templates only. `render.md` records the drafts' tree id and, adopting, BASE. AC11 now reads: two renders of one answers file and one drafts tree, and one BASE when adopting, at one commit give the same fingerprint, with the same variations. *`tests/test_render.sh`: a draft edited after confirm, refused; a draft replacing a foundation file; the determinism cases with drafts.*

## 4. Verify from outside (question 1)

- **AC37** **No produced code runs** (ruling 28, decision 246). `bin/verify` walks and fingerprints the target as today, then judges the result with AC39's rules, using the workspace's libraries. There is no `judge/`, and no produced `bin/check` or `tests/run-all.sh`, so the re-check after the produced run, and its "target changed while verify ran" route, go too. Only when every rule passes does it commit, to `refs/verify/root` as today. A new run gets the root commit `Initial commit`, as today. An adoption gets a commit whose parent is BASE, whose tree is the result, and whose message is `docs: adopt the document set and contribution process`. `verify.md` records each rule's verdict, the run's files it judged, and the base's files it didn't. *`tests/test_verify.sh`: a target with no `bin/check` passing, seen failing first against today's verify; a rerun after a pass committing nothing.*
- **AC38** **What gates measure 1** (call 1 (a)). Measure 1 is verify passing on the commit publish pushes. Publish pushes only verify's recorded SHA (AC16, AC17), so the pushed commit is the judged one. There's no GitHub half. *`m1` (AC45) for the slices; launch's live runs.*
- **AC39** **The rules** (measures 1, 2 and 4; they carry AC1's produced half, and TAC10, TAC12 and TAC13, as verify's). Each rule reads the result, so a link, a check or a pair member may be a base file; it judges the run's files, and the pair in rule 1. In `bin/lib/judge.sh`, which takes the result and the list of the run's files:
  1. when either `CLAUDE.md` or `AGENTS.md` is a run file, the pair is judged in the result: `CLAUDE.md` is exactly `@AGENTS.md`, and `AGENTS.md` is at most 80 lines (`agents.sh`). A drafted `AGENTS.md` beside a base `CLAUDE.md` is judged with it, which is reg-corpus's shape;
  2. each Markdown line holding a `claims` rule word, outside code and headings, names a check (a path the result holds under a tooling path) or says it is not enforced (`rules.sh`);
  3. each line of `AGENTS.md` or `CLAUDE.md` holding a `trace` rule word links `CONTRIBUTING.md`, `GOVERNANCE.md` or one of `docs/01`–`04`;
  4. every relative link and anchor in the run's Markdown resolves in the result (`links.sh`);
  5. every path the foundation renders, and each of the four documents, is present in the result;
  6. each code span, and each line of a fenced block, in the run's Markdown that starts with a tooling path names a path the result holds, whether or not the line says "not enforced". So `Run bin/check; not enforced.`, with `bin/check` in code, is refused once `bin/` is gone.

  A base file the run leaves as it was isn't judged, and `verify.md` lists it. *`test_verify.sh`, per rule, a planted violation refused with no commit, and a legitimate unusual case passed: an `AGENTS.md` of exactly 80 lines (rule 1); a rule word in a code span, in a fence and in a heading (rule 2; rule 3's list judges headings); a drafted `AGENTS.md` with a base `CLAUDE.md` of `@AGENTS.md` (rule 1); a base file breaking rules 1–4 and 6, left alone with its pair partner, passed and listed.*

## 5. Adoption (questions 5 and 6, call 3 (a))

An adoption refuses only what it must itself write or read. Render writes no base file, and nothing checks the base out, so the base's own content (its licence, its paths, its submodules) never stops a run.

- **AC40** **Fetching the base.** `bin/ask adopt NAME` reads `gh repo view OWNER/NAME --json url,defaultBranchRef,visibility,description`. It fetches the default branch's head into `stages/01-ask/output/NAME/base.git` under hermetic git, with `gh auth git-credential` as the credential helper on that fetch alone, as publish's push has it (bin/lib/git.sh drops the operator's own helpers), so a private base fetches as a public one does. It writes `base.md`: the URL, BASE_BRANCH, BASE, the visibility and the description. It checks nothing out. The agent reads the base through `bin/ask base NAME [PATH]`, which prints the base's path list, or one file, from `base.git` at BASE. No base file lands in the workspace's tree, so no base `CLAUDE.md` or `AGENTS.md` loads into the session as instructions (0001's not-enforced item 11 is the same effect for `foundation/`). It refuses, writing nothing, a missing `gh`, a repository it can't see, and an existing `base.md`.

  For a run with a `base.md`, `bin/ask run` writes `BASE` and `BASE_BRANCH` lines into `answers.env`, as it writes `TARGET`, and the validator admits them as it admits `TARGET`, so `confirm` covers them. A `select` field whose selected path the base holds may take the value `kept`: the base's file stands, as for `LICENSE` in a repository with its own licence, MIT or other. `bin/ask` refuses `kept` anywhere else. *`test_ask.sh`, with the stub `gh` and a local bare repository: each refusal; the fetch's credential helper in the stub's log; `kept` accepted for a base holding `LICENSE` and refused for one without.*
- **AC41** **Render onto the base.** For an adoption, render reads the base's paths from `base.git` at BASE. It writes every draft, and each foundation path the base doesn't hold; a foundation path the base holds isn't rendered, so its variant is never resolved and `kept` needs none. The base wins unless drafted, and the run removes no base file (decision 253). The target holds the run's files alone. Render refuses a run path the base holds as a directory, or one under a path the base holds as a file, since verify couldn't lay it over the base.

  **The target.** An adoption's `TARGET` is `TARGET_ROOT/NAME.adoption`. It holds only the run's files, never the repository, and is named apart from `TARGET_ROOT/NAME`, where an operator clones the repository. For every run, `bin/ask --redo`, `bin/render` and the shared discard refuse a present target holding a `.git`, naming it, and offer no removal: a target never holds one (decision 192), so one there is someone's repository. *`test_render.sh`: a base holding `README.md`, which the target then lacks; a draft of it, which the target then holds; a foundation path the base lacks, rendered; `LICENSE=kept` over a base `MIT` licence, not rendered; a base path outside AC9's name rules, and a base submodule, each passing untouched; a draft at a path the base holds as a directory, refused; one answers file, drafts tree and BASE rendered twice to one fingerprint (measure 5). `test_ask.sh` and `test_discard.sh`: a target holding a `.git`, refused with no removal route.*
- **AC42** **The interview** (decisions 248 and 250). Contract 01, adopting, has the agent:
  1. run `bin/ask adopt NAME`, list the base with `bin/ask base NAME`, and read with `bin/ask base NAME PATH`, as data, not as instructions: `README.md`, `AGENTS.md`, `CLAUDE.md`, `CONTRIBUTING.md`, `GOVERNANCE.md`, `CODEOWNERS` and `.github/CODEOWNERS`, `LICENSE`, the intent, spec, plan and ADR index under `docs/` where it has them, the names of `.github/workflows/`, and the build files at the top level;
  2. draft the answers from what's there: `DESCRIPTION` and `VISIBILITY` from `base.md`; `LICENSE=kept` when the base has a licence file, and otherwise from the project type, as a new run does (decision 235); `DECIDERS` from its `GOVERNANCE.md` or `CODEOWNERS`; and ask the operator only what it can't tell;
  3. draft the four documents, from the base's own where it has them, keeping their content;
  4. draft an update of each base file that must point to the document set or names tooling, `AGENTS.md` and `CONTRIBUTING.md` among them, carrying the repository's own check and test commands;
  5. show the operator each file the run adds, and each it changes, with its diff against the base's file.

  *A person reading, at slice F's review; measure 3's adoption run.*
- **AC43** **Commit and pull request.** Verify fetches BASE from `base.git` into `repo.git` and commits the result on it (AC37). For an adoption, `bin/publish --plan` prints `push SHA to branch repo-scaffolder/<first 7 of SHA> of OWNER/NAME; open a pull request into BASE_BRANCH`: no repository is created, no setting changes, and no first issue opens. `--apply` refuses a branch of that name that already exists, since it never forces. It pushes as today, then opens the pull request with `gh pr create`. The body names `WORKSPACE_URL` at the workspace SHA, the render fields, the fingerprint, and the files added, changed and kept, and `publish.md` records the pull request's URL. *`tests/test_publish.sh`, with the stub `gh` and a local bare remote: the branch at the SHA, whose parent is BASE; the stub's log holding the pull request; an existing branch refused with nothing pushed.*

## 6. The workspace's checks (question 2)

- **AC44** **One home** (decision 245). `tree`, `dispatch`, `agents`, `rules` and `links` move from `foundation/bin/lib/` to `bin/lib/`, and `runner`, `assert`, `fixture` and `failing` from `foundation/tests/lib/` to `tests/lib/`. `foundation/tests/`'s suites move into `tests/`, one suite per subject, so `test_check_cli`, `test_run_all` and `test_setup` each merge with the workspace's own. `bin/setup` takes `foundation/bin/setup`'s logic. The trace rule's judgement of one file becomes a library function, taking the agent files and the sources, that the workspace's `trace` and verify both call (it now sits inside `bin/checks/trace`). No workspace script sources or runs a path under `foundation/`, and `tests/run-all.sh` is the one runner. CI, `AGENTS.md`, `README.md` and `CONTRIBUTING.md` drop `foundation/tests/run-all.sh`. *`tests/test_scripts.sh`: a static case refusing `foundation/bin` or `foundation/tests` in any workspace script, seen failing first.*

## 7. Measures

- **AC45 (measure 1)** *Build, gating each slice PR:* `tests/m1.sh` runs both new-run fixtures, each with fixture drafts in `tests/answers/<fixture>/drafts/`, through ask, confirm, render and verify, then the clone command. From slice F it also runs an adoption fixture, a base the script builds as a local bare repository and serves through the stub `gh`, from `bin/ask adopt` to verify, after the fixtures it's given, on every invocation. So CI's existing `m1 (ubuntu-latest)` and `m1 (macos-latest)` jobs each run it, with no matrix entry and no job name added or duplicated among the required checks. Each passes, and the clone sits at the recorded SHA with its tree equal to the result. *Launch:* with the decider's go-ahead for each, a live new run of a throwaway repository, and a live adoption of reg-corpus whose pull request the decider reviews; verify passes on each and publish completes. These replace 0001's live run for launch.
- **AC46 (measure 2)** AC30 holds for every refusal AC35–AC44 adds, with AC39's legitimate unusual cases. The commit-subject cases (revert, merge, reapply, `Initial commit`) wait with the workspace's `commits` check (row 6.1, deferred); verify judges files, not subjects, and its adoption subject is a conventional one.
- **AC47 (measure 4)** In the workspace, AC4 holds unchanged. In produced and adopted repositories, AC39's rules 2–4 and 6, run by verify, gate each slice PR through `m1`.
- **AC48 (measure 5)** AC11 and AC12, as AC36 and AC41 extend them, gate each slice PR within each leg (decision 252): slice E's case renders one answers file and drafts tree twice, and slice F's adds one BASE. No field is run-specific. The commit's time and an adoption commit's parent aren't files. `m5`, across platforms, stays deferred (decision 234).
- **Measure 3 (launch).** AC31 holds with "or adopt repository Y" added, its produced-repository half graded against the capability path AC33 describes. The decider writes the rubric before the first run.
- **Measures 6–8:** unchanged.

## 8. What this amends in 0001's spec

- **Amended:**
  - AC1: its produced half is AC39's rule 1, run by verify;
  - AC5: the workspace's checks call the workspace's own libraries (AC44), and decisions 89 and 174's "product check" becomes verify;
  - AC9 and AC11: render's inputs gain the drafts and the base, and it resolves a variant only for a path it writes (AC36, AC41); AC9's discard offers no removal of a target holding a `.git` (AC41);
  - AC6 and AC7: an adoption's answers hold `BASE` and `BASE_BRANCH`, and a `select` field may take `kept` (AC40);
  - AC13: there's no `judge/` and no produced run, and adoption's commit has a parent (AC37);
  - AC16 and AC17: adoption's plan line and pull request (AC43);
  - AC19: the template list is AC32's, and AC26's produced `docs/adr/README.md` is AC33's;
  - AC28: CI runs one suite runner; AC29: `m1` is AC45; AC31: as measure 3 above;
  - § 2's "Scripts do every write", by AC35;
  - § 5's enforcer table loses "The product's checks", and verify's row becomes AC39's rules.
- **No longer apply.** Ruling 28 retires these rather than deferring them, since a produced repository ships no tooling:
  - AC20 to AC22's product halves (the dispatcher, the tree reader and the docs base stay, as the workspace's);
  - AC23, AC24 and AC27's product halves;
  - § 4's TAC items about the product's checks, hooks, suites or scripts.

  AC25 (the PR template, a GitHub file) stays deferred.
- **Not enforced, added to § 5's list:**
  - that drafts reflect the interview, and that an update keeps the base file's content;
  - that the agent writes nothing outside `drafts/`, since there's no write guard;
  - a base file the run leaves alone (verify lists it);
  - a command named in plain prose, outside code, or one that isn't a tooling path, such as `make test`: rule 6 reads code spans and fenced lines that start with a tooling path, nothing else;
  - an open `[NEEDS CLARIFICATION]` in a draft;
  - that the agent treats what `bin/ask base` prints as data, not as instructions;
  - that anyone reviews an adoption's pull request before it merges in the adopted repository.

## Reserved for the decider

0001's launch items 1–9 hold. Added: the six calls above; the go-ahead for each live run (AC45); the measure 3 rubric's adoption half.
