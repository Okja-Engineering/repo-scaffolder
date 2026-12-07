#!/usr/bin/env bash
# agents.sh, AC39's rule 1 (TAC10, AC1): CLAUDE.md is exactly @AGENTS.md and
# AGENTS.md is at most 80 lines, judged through the tree reader; and
# agents_judge_run judges the pair only when either is one of a run's files.
set -u
set -o pipefail
export LC_ALL=C
TEST_DIR=$(CDPATH='' cd -- "$(dirname "$0")" && pwd)
# shellcheck source-path=SCRIPTDIR source=lib/assert.sh
. "$TEST_DIR/lib/assert.sh"
# shellcheck source-path=SCRIPTDIR source=lib/fixture.sh
. "$TEST_DIR/lib/fixture.sh"
# shellcheck source-path=SCRIPTDIR source=../bin/lib/tree.sh
. "$TEST_DIR/../bin/lib/tree.sh"
# shellcheck source-path=SCRIPTDIR source=../bin/lib/agents.sh
. "$TEST_DIR/../bin/lib/agents.sh"

SCRATCH=$(mktemp -d)
trap 'rm -rf "$SCRATCH"' EXIT
n=0

# fresh: a new fixture repository in $R.
fresh() {
  n=$((n + 1))
  R="$SCRATCH/repo$n"
  fixture_repo "$R"
}
# judge [SOURCE]: agents_judge on R, the working tree by default.
judge() { OUT=$(cd "$R" && agents_judge "${1:-worktree}" 80 2>&1); ST=$?; }
lines() { awk -v n="$1" 'BEGIN { for (i = 1; i <= n; i++) print "line " i }'; }

fresh
judge
assert_status 0 "$ST" "the fixture passes"

# --- CLAUDE.md ---------------------------------------------------------------
fixture_append "$R/CLAUDE.md" "Also read the docs."
judge
assert_status 1 "$ST" "CLAUDE.md with extra content is refused"
assert_contains "$OUT" "CLAUDE.md" "the refusal names CLAUDE.md"

fresh
fixture_write "$R/CLAUDE.md" "@README.md"
judge
assert_status 1 "$ST" "CLAUDE.md importing another file is refused"

fresh
printf '@AGENTS.md' >"$R/CLAUDE.md"
judge
assert_status 0 "$ST" "CLAUDE.md without a final newline passes"

fresh
fixture_remove "$R/CLAUDE.md"
judge
assert_status 1 "$ST" "a missing CLAUDE.md is refused"

# --- AGENTS.md ---------------------------------------------------------------
fresh
lines 80 >"$R/AGENTS.md"
judge
assert_status 0 "$ST" "an 80-line AGENTS.md passes"
fixture_append "$R/AGENTS.md" "line 81"
judge
assert_status 1 "$ST" "an 81-line AGENTS.md is refused"
assert_contains "$OUT" "81" "the refusal gives the count"
fresh
lines 80 >"$R/AGENTS.md"
printf 'line 81, without a newline' >>"$R/AGENTS.md"
judge
assert_status 1 "$ST" "a final line without a newline counts: 80 lines and one more is refused"

fresh
fixture_remove "$R/AGENTS.md"
judge
assert_status 1 "$ST" "a missing AGENTS.md is refused"

# --- judged through the tree reader ------------------------------------------
fresh
lines 81 >"$R/AGENTS.md"
judge commit:HEAD
assert_status 0 "$ST" "a commit source ignores an uncommitted 81-line AGENTS.md"
git -C "$R" add AGENTS.md
judge index
assert_status 1 "$ST" "the index source sees it once staged"

# The index source judges what the commit will hold: an intent-to-add
# AGENTS.md is not in it.
fresh
git -C "$R" rm -q --cached AGENTS.md
git -C "$R" add -N AGENTS.md
judge index
assert_status 1 "$ST" "the index source: an intent-to-add AGENTS.md is missing from the commit"
assert_contains "$OUT" "AGENTS.md is missing" "and is reported missing"

# The working tree source judges what git add -A would stage: an ignored
# file is not in it.
fresh
git -C "$R" rm -q --cached CLAUDE.md
fixture_write "$R/.git/info/exclude" "CLAUDE.md"
judge
assert_status 1 "$ST" "the working tree source: an ignored, untracked CLAUDE.md is missing"

# A failed count cannot be judged: with the stage that counts AGENTS.md's
# lines failing, through a stub first on PATH, the judgement exits 2 rather
# than judge an empty count.
fresh
fixture_failing "$R-stub" awk 'END { print NR }' 1
OUT=$(cd "$R" && PATH="$R-stub:$PATH" agents_judge worktree 80 2>&1)
assert_status 2 "$?" "AGENTS.md's lines that cannot be counted cannot be judged"

# --- the pair, judged when either is a run file ------------------------------
fresh
lines 81 >"$R/AGENTS.md"
OUT=$(cd "$R" && agents_judge_run worktree 80 'README.md
docs/adr/README.md' 2>&1)
assert_status 0 "$?" "the pair is not judged when neither is a run file"
assert_eq "" "$OUT" "  and nothing is said"
OUT=$(cd "$R" && agents_judge_run worktree 80 'AGENTS.md
README.md' 2>&1)
assert_status 1 "$?" "the pair is judged when AGENTS.md is a run file"
OUT=$(cd "$R" && agents_judge_run worktree 80 'CLAUDE.md' 2>&1)
assert_status 1 "$?" "  and when CLAUDE.md alone is, judging AGENTS.md beside it"
assert_contains "$OUT" "AGENTS.md has 81 lines, over 80" "  saying so"

assert_done
