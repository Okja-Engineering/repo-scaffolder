#!/usr/bin/env bash
# bin/verify (AC37, AC39): on a fixture workspace whose foundation holds no
# bin/check and no tests/run-all.sh, a first run judges the result with the
# workspace's own rules and commits the render as COMMIT_IDENTITY on
# refs/verify/root; a rerun after a pass adds no commit; a target edited
# after render is refused; and each rule refuses its planted violation with
# no commit, while its legitimate unusual case passes.
# shellcheck disable=SC2016,SC2088 # defaults hold a literal {{OWNER}} and ~; Markdown holds backticks
set -u
set -o pipefail
export LC_ALL=C
TEST_DIR=$(CDPATH='' cd -- "$(dirname "$0")" && pwd)
# shellcheck source-path=SCRIPTDIR source=../foundation/tests/lib/assert.sh
. "$TEST_DIR/../foundation/tests/lib/assert.sh"
# shellcheck source-path=SCRIPTDIR source=fixtures/workspace.sh
. "$TEST_DIR/fixtures/workspace.sh"

SCRATCH=$(mktemp -d)
SCRATCH=$(CDPATH='' cd -P -- "$SCRATCH" && pwd -P)
trap 'chmod -R u+rwx "$SCRATCH" 2>/dev/null; rm -rf "$SCRATCH"' EXIT
T='	'
ROOT="$SCRATCH/targets"
IDENTITY='Okja-Engineering <Okja-Engineering@users.noreply.github.com>'

row() { # the cells, joined by tabs
  local IFS="$T"
  printf '%s\n' "$*"
}
put() { # FILE LINE...: under the workspace R
  mkdir -p "$(dirname "$R/$1")" && {
    local f=$1
    shift
    printf '%s\n' "$@" >"$R/$f"
  }
}
lines() { awk -v n="$1" 'BEGIN { for (i = 1; i <= n; i++) print "line " i }'; }

# The fixture workspace, built once: bin/ask, bin/render and bin/verify, a
# schema holding COMMIT_IDENTITY, and a foundation of documents alone, with
# no bin/, tests/ or .githooks/, that every rule passes.
R="$SCRATCH/base"
ws_fixture "$R"
cp -p "$WS_ROOT/bin/ask" "$WS_ROOT/bin/render" "$WS_ROOT/bin/verify" "$R/bin/"
{
  row field scope type render selects pattern default question
  row NAME run name yes - - - 'What is the repository called?'
  row OWNER setup owner no - - Okja-Engineering 'Which GitHub account owns it?'
  row TARGET_ROOT setup path no - - '~/Development/{{OWNER}}' 'Which directory holds the targets?'
  row COMMIT_IDENTITY setup identity no - - '{{OWNER}} <{{OWNER}}@users.noreply.github.com>' 'Who makes the first commit?'
} >"$SCRATCH/answers.tsv"
mkdir -p "$R/shared" && mv "$SCRATCH/answers.tsv" "$R/shared/answers.tsv"
put foundation/README.md.tmpl '# {{NAME}}' '' 'See [CONTRIBUTING.md](CONTRIBUTING.md#tests).'
put foundation/CLAUDE.md '@AGENTS.md'
put foundation/AGENTS.md.tmpl '# {{NAME}}' '' 'Do not push untested work ([CONTRIBUTING.md](CONTRIBUTING.md#tests)).'
put foundation/CONTRIBUTING.md '# Contributing' '' '## Tests' '' 'Every change must have a test; not enforced.'
(cd "$R" && bin/ask setup "TARGET_ROOT=$ROOT" >/dev/null && bin/ask questionnaire >/dev/null)
fixture_commit "$R" "test: a fixture workspace to verify"

n=0
# fresh: a new copy of the fixture in R, ROOT emptied.
fresh() {
  n=$((n + 1))
  ws_copy "$SCRATCH/base" "$SCRATCH/ws$n"
  R="$SCRATCH/ws$n"
  O="$R/stages/03-verify/output/widget"
  chmod -R u+rwx "$ROOT" 2>/dev/null
  rm -rf "$ROOT"
}
# render_run: R's foundation committed as it stands, then a run of widget
# asked, confirmed and rendered.
render_run() {
  git -C "$R" add -A && git -C "$R" commit -q --allow-empty -m "test: the foundation to verify"
  (cd "$R" && bin/ask run widget >/dev/null && bin/ask confirm widget --by 'A Person' >/dev/null &&
    bin/render widget >/dev/null) || assert_fail "a rendered run of widget"
}
verify() { OUT=$(cd "$R" && bin/verify "$@" 2>&1); ST=$?; }
commits() { # the commits repo.git holds, by object, reachable or not
  git --git-dir="$O/repo.git" cat-file --batch-all-objects --batch-check='%(objecttype)' 2>/dev/null | grep -c '^commit$'
}
fingerprint() { awk 'index($0, "fingerprint: ") == 1 { print substr($0, 14); exit }' "$R/stages/02-render/output/widget/render.md"; }
# refused WHAT WANT: verify refuses the rendered run, saying WANT and
# recording it in verify.md, with no commit.
refused() {
  verify widget
  assert_status 1 "$ST" "refused: $1"
  assert_contains "$OUT" "$2" "  saying $2"
  assert_contains "$(cat "$O/verify.md" 2>/dev/null)" "$2" "  recorded in verify.md"
  assert_eq "0" "$(commits)" "  with no commit"
}
# passes WHAT: verify passes the rendered run.
passes() {
  verify widget
  assert_status 0 "$ST" "passes: $1"
  [ "$ST" = 0 ] || printf '# %s\n' "$OUT"
}

# --- a first run, of a target holding no bin/check ----------------------------
fresh
render_run
assert_eq "no" "$([ -e "$ROOT/widget/bin/check" ] && echo yes || echo no)" "(the target holds no bin/check)"
verify widget
assert_status 0 "$ST" "a first run of a target holding no bin/check passes"
SHA=$(git --git-dir="$O/repo.git" rev-parse -q --verify refs/verify/root 2>/dev/null)
assert_eq "yes" "$([ -n "$SHA" ] && echo yes)" "  and repo.git holds refs/verify/root"
assert_eq "$(fingerprint)" "$(git --git-dir="$O/repo.git" rev-parse "$SHA^{tree}" 2>/dev/null)" "  whose tree is the render's fingerprint"
assert_eq "$IDENTITY
$IDENTITY" "$(git --git-dir="$O/repo.git" log -1 --format='%an <%ae>%n%cn <%ce>' "$SHA" 2>/dev/null)" \
  "  authored and committed as COMMIT_IDENTITY"
assert_eq "Initial commit" "$(git --git-dir="$O/repo.git" log -1 --format=%s "$SHA" 2>/dev/null)" "  with the message Initial commit"
assert_eq "refs/verify" "$(git --git-dir="$O/repo.git" config receive.hideRefs)" "  with receive.hideRefs hiding it from pushes"
assert_eq "1" "$(commits)" "  and repo.git holds that one commit"
assert_contains "$(cat "$O/verify.md")" "sha: $SHA" "verify.md records the pass and its SHA"
for rule in '1, CLAUDE.md and AGENTS.md: pass' '2, claims: pass' '3, trace: pass' '4, links: pass' '6, tooling paths: pass'; do
  assert_contains "$(cat "$O/verify.md")" "rule $rule" "  and rule $rule"
done
assert_contains "$(cat "$O/verify.md")" "    CONTRIBUTING.md" "  and the run's files it judged"
assert_eq "" "$(cd "$O" && ls -d judge 2>/dev/null)" "  and no judge/, since no produced code runs"
assert_contains "$OUT" "git -C <dir> checkout -B main $SHA" "it prints the clone command at the recorded SHA"

# --- a rerun after a pass adds no commit --------------------------------------
# A marker in repo.git, so a rerun that made it afresh, even in the same
# second and so with the same SHA, is seen.
: >"$O/repo.git/kept"
verify widget
assert_status 0 "$ST" "a rerun after a pass passes"
assert_eq "yes" "$([ -f "$O/repo.git/kept" ] && echo yes)" "  and leaves repo.git as the first run made it"
assert_eq "$SHA" "$(git --git-dir="$O/repo.git" rev-parse refs/verify/root 2>/dev/null)" "  refs/verify/root stays at the recorded SHA"
assert_eq "1" "$(commits)" "  and repo.git holds one commit, no other added"
assert_contains "$OUT" "git -C <dir> checkout -B main $SHA" "  and it prints the clone command again"

# --- a target edited after render is refused ------------------------------------
fresh
render_run
printf 'edited\n' >>"$ROOT/widget/README.md"
verify widget
assert_status 1 "$ST" "a target edited after render is refused"
assert_contains "$OUT" "bin/render widget --replace --remove \"$ROOT/widget\"" "  routed to the removal checkpoint"
assert_eq "0" "$(commits)" "  with no commit"

# --- rule 1: CLAUDE.md and AGENTS.md ----------------------------------------------
fresh
lines 81 >"$R/foundation/AGENTS.md.tmpl"
render_run
refused "an 81-line AGENTS.md" "AGENTS.md has 81 lines, over 80"
fresh
lines 80 >"$R/foundation/AGENTS.md.tmpl"
render_run
passes "an AGENTS.md of exactly 80 lines"
fresh
put foundation/CLAUDE.md '@AGENTS.md' 'Also read the docs.'
render_run
refused "a CLAUDE.md other than @AGENTS.md" "CLAUDE.md is not exactly the line @AGENTS.md"

# --- rule 2: claims ---------------------------------------------------------------
fresh
put foundation/CONTRIBUTING.md '# Contributing' '' '## Tests' '' 'Every change must pass `bin/check`.'
render_run
refused "a rule word naming bin/check, with no such file" \
  "CONTRIBUTING.md:5: a rule line that names no check and does not say it is not enforced"
fresh
put foundation/CONTRIBUTING.md '# Contributing' '' '## Tests' '' 'A word in code, `must`, is not a rule.' '' \
  '```' 'You must not.' '```' '' '## You must' '' 'A heading is not a sentence.'
render_run
passes "a rule word in a code span, in a fence and in a heading"

# --- rule 3: trace ------------------------------------------------------------------
fresh
put foundation/AGENTS.md.tmpl '# {{NAME}}' '' 'Always run the tests.'
render_run
refused "an AGENTS.md rule line linking no source" "AGENTS.md:3: a rule line that links none of"

# --- rule 4: links ------------------------------------------------------------------
fresh
put foundation/README.md.tmpl '# {{NAME}}' '' 'See [the guide](docs/guide.md) and [tests](CONTRIBUTING.md#no-such).'
render_run
refused "a link to a file the result lacks" "README.md:3: the link docs/guide.md does not resolve"
assert_contains "$OUT" "CONTRIBUTING.md has no heading #no-such" "  and an anchor it lacks, too"

# --- rule 6: tooling paths ------------------------------------------------------------
fresh
put foundation/CONTRIBUTING.md '# Contributing' '' '## Tests' '' 'Run `bin/check`; not enforced.'
render_run
refused "a code span naming bin/check, not enforced, with no such file" \
  "CONTRIBUTING.md:5: bin/check names a tooling path the result does not hold"
fresh
put foundation/README.md.tmpl '# {{NAME}}' '' '```' 'tests/run-all.sh   # the suites' '```'
render_run
refused "a fenced line naming tests/run-all.sh, with no such file" \
  "README.md:4: tests/run-all.sh names a tooling path the result does not hold"
fresh
put foundation/README.md.tmpl '# {{NAME}}' '' 'Run `make test`, or `./bin-tools`, before you push.'
render_run
passes "a code span naming no tooling path"

assert_done
