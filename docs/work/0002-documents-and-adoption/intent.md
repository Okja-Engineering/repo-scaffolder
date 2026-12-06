# 0002 documents and adoption: intent

**Status:** proposed 2026-12-06, for the decider to accept. **Decider:** Matthew Van Dusen. **Amends:** [0001's intent](../0001-oss-template/intent.md). **Rests on:** rulings 28–35, decisions 237–244 in [`decisions.md`](../0001-oss-template/decisions.md).

repo-scaffolder's intent, restated under rulings 28–35. Once accepted, this is the intent, and 0001's stays as the record of what was built against it. Each change from 0001 is marked *Changed* with its ruling. Anything unmarked carries over as it was.

## The problem

Okja intends to run every repository, private or public, like open source, yet none has a repeatable, AI-native contribution practice: the upstream AI-native SDLC process writes one down, but each new repository starts from scratch, and the seven earlier public ones, set up by hand, differ (0001 lists how).

*Changed (rulings 28, 29, 31):* existing repositories have the same gap and no way to close it but by hand. And the foundation the workspace generates today ships bash checks and per-change work folders, where the decider has ruled for no bash checks and one set of repository-level documents.

## Terms

0001's terms hold. Two are new:
- **Adopted repository:** an existing repository the workspace brings onto the foundation, through one pull request (ruling 31).
- **The document set:** `docs/01-intent.md`, `docs/02-principles.md`, `docs/03-spec.md`, `docs/04-plan.md` and `docs/adr/`. Accepted ADRs amend the spec (ruling 29).

## Who it serves, and what changes

- **Operators** answer one interview and decide at checkpoints instead of assembling repositories. *Changed (ruling 31):* for an existing repository too, the agent reads what's there, asks what it can't tell, and the operator reviews the result as one pull request. Nothing lands without it.
- **Maintainers** of every produced or adopted repository start from one shared foundation: the document set drafted for them, and no tooling they didn't choose. *Changed (rulings 28, 32):* was "one shared, self-checking foundation". The repository no longer checks itself; the workspace's verify checks it from outside. The documents are drafted, not blank.
- **Outside contributors**, where any exist, know up front what a change needs and who decides.
- **Coding agents** find the process and the repository's intent, principles, spec and plan written down. *Changed (ruling 28):* were "refused where a rule must hold" by the shipped checks, which go. A rule holds where the repository's own tooling or settings enforce it, and otherwise says it isn't enforced.
- **Assessors** can trace each enforcement claim to its check.

## How we'll know it worked

Each measure states how it fails; the spec sets thresholds and fixtures. Checks, not agents' accounts, carry the guarantees; the workflow ends in deterministic verification.

1. **Produced and adopted repositories pass verify.** Judged on the first commit the workflow pushes, or an adoption pull request's head: the workspace's verify passes on it. *Gates each slice PR* through a scripted fixed-answer run (render and verify). *Changed (ruling 28):* was "`bin/check` exits 0 and every workflow run it triggers concludes without failure, one running `bin/check`; if nothing runs, it fails", with that GitHub half gating launch. A produced repository ships no check to run. Whether a GitHub half stays, and what it judges, is left to the spec (question 1).
2. **Checks refuse only what they should.** Each of the workspace's checks, verify among them, fails on a planted violation and passes, unbypassed, on legitimate unusual input: git's and GitHub's revert and merge subjects, git's reapply subject, and "Initial commit". *Gates the slice PRs.* *Changed (ruling 28):* it covered produced repositories' checks too. They have none.
3. **Agents follow the process untold.** In a clean environment (no user- or org-level instructions, skills, plugins or memory; linked Okja documents reachable), an agent given only the workspace and "create a repository called X", or "adopt repository Y", completes every stage, asking what it can't tell, stopping at each checkpoint and taking no reserved decision. In a produced repository, an agent prompted only with a change produces just what it needs: a PR for a doc fix; for a bug fix, an issue with intent and validation method, a failing test, then a PR with evidence; for a capability, the changes to the document set it needs, through an ADR where it amends the spec, each decided by a person, none begun while a `[NEEDS CLARIFICATION]` is open. A person grades against a prewritten rubric, recording agent, version and configuration; Claude Code (current) must pass, one other cross-agent-file reader is reported; rerun on process changes. *Gates launch.* *Changed:* adoption is added (ruling 31); a capability amends the document set instead of opening a work folder's intent, spec and plan (ruling 29).
4. **Claims and rules trace to a source.** In the workspace's and produced repositories' own files (not linked or work-in-progress documents), rule-stating sentences name their check or say they're unenforced; agent rules link to human text. Pass: zero exceptions; counting checks flag planted bad cases. Limits: matching is by wording; enforcement and agreement go unverified. *Gates the slice PRs.* *Changed (ruling 28):* in a produced or adopted repository, verify judges this from outside.
5. **Same inputs, same files.** Two runs given identical answers and identical approved text for every file the agent drafts or edits, and, adopting, the same commit of the existing repository, produce identical files, apart from fields the spec lists as run-specific. The agent's text covers the four documents and, adopting, each existing file it updates, `CONTRIBUTING.md` and `AGENTS.md` among them. *Changed (ruling 32):* was "identical questionnaire answers". The agent now writes files, and two drafts are never byte-identical, so whatever text it writes becomes an approved input beside the answers. The person who approves that text judges it; the measure judges everything after. What it gates is left to the spec: 0001 had it gate the slice PRs, and ruling 25 deferred `m5`, its check across platforms (decision 234).
6. **A cold reader can answer the basics.** A senior engineer outside Okja, chosen by the decider and unnamed here, answers from a produced repository and its linked documents: which change needs which artifact, who decides, what is enforced, and how AI-assisted contributions are handled. Pass: answers match a prewritten key, graded by someone else. *Reports after launch.*
7. **It is used.** Every Okja repository created after launch records that the workflow produced it or says why not in its first issue; counted at 3 and 6 months. None qualifying is no result. *Reports after launch.*
8. **PR templates get filled in.** From launch, in produced repositories with outside PRs (first 20 or 6 months), count required sections deleted, empty or placeholder; above the spec's threshold fails; under 20, report without conclusion. *Reports after launch.*

## What this deliberately won't do

In v1 it won't restate the Okja process, ship shared principles text, add tooling beyond what the questionnaire selects, ship as a plugin (exportable means self-contained, runnable by any `AGENTS.md` reader), promise a full Scorecard score at creation (it and some GitHub features differ in private repositories), give agents reserved decisions, add large-project governance, or sync or track the version of produced or adopted repositories.

- *Changed (ruling 30):* no shared principles text. Each repository's principles are its own, drafted from a prompt drawn from the upstream AI-native SDLC process.
- *Changed (ruling 28):* "tooling" now includes the workspace's own checks: no produced or adopted repository gets `bin/` or `tests/`.
- *Changed (ruling 33):* adoption is one-time, through a pull request. A rerun is a fresh adoption, the same way. There is no version tracking and no sync.
- *Dropped (ruling 31):* "retrofit existing repositories", and with it decision 56's rejection of a retrofit stage.

## Left to the spec and plan

Questions, not answers:
1. **Verify from outside.** What does it judge in a produced repository, and in an adopted one whose own files it didn't write? reg-corpus's `AGENTS.md`, for one, runs past the 80-line budget. And does measure 1 keep a GitHub half? The foundation ships no workflow, so on a new repository nothing runs, and an adopted repository's own CI is outside the workflow's control.
2. **The workspace's own checks.** They call libraries in `foundation/bin/lib/`, and `foundation/tests/` tests them. Where do those live once `bin/` and `tests/` leave the product?
3. **The principles prompt.** How is it drawn from the upstream AI-native SDLC process without naming or linking it (ruling 19, decision 170), and where does it live?
4. **The agent's text.** Every file the agent drafts or edits, the four documents and, adopting, each existing file it updates, is an input to measure 5. Where is that text recorded and approved, so a render is a function of the answers and it? Does a script still do every write (ruling 15), or does ruling 31's "you just write it" let the agent write the files?
5. **The interview for an existing repository.** What does the agent read, what does it ask, and how does what it finds become answers?
6. **Adoption's shape.** Is it a mode of the existing stages or a stage of its own? How is a differing file updated in the pull request, where is the branch made, and does publish open the pull request?
7. **A repository's own tooling.** How do its check and test commands get into `CONTRIBUTING.md` and `AGENTS.md`: as answers, in the agent's draft, or not at all?
8. **What stays in the foundation.** Do `docs/templates/` and `docs/rfcs/` stay, and what does `CONTRIBUTING.md`'s table of what a change needs say once work folders go?
9. **This workspace.** Does it move to the document set too, or keep `docs/work/`?
10. **The order.** Does the foundation's new document set land before adoption, since adoption brings the foundation in?
