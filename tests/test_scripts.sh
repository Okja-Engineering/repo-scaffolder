#!/usr/bin/env bash
# The workspace's scripts (decision 228): every tracked script outside
# foundation/ and tests/fixtures/, a file whose first line is a bash shebang,
# sets `set -o pipefail`, so no failure is lost at the head of a pipeline.
set -u
set -o pipefail
export LC_ALL=C
TEST_DIR=$(CDPATH='' cd -- "$(dirname "$0")" && pwd)
# shellcheck source-path=SCRIPTDIR source=lib/assert.sh
. "$TEST_DIR/lib/assert.sh"
# Git here reads the workspace alone, not a GIT_DIR or configuration of the
# caller's.
# shellcheck source-path=SCRIPTDIR source=lib/fixture.sh
. "$TEST_DIR/lib/fixture.sh"
WS=$(CDPATH='' cd -- "$TEST_DIR/.." && pwd)

scripts=$(cd "$WS" && git ls-files -z -- . ':!foundation/' ':!tests/fixtures/' | tr '\0' '\n') || {
  assert_fail "the tracked files can be listed"
  assert_done
}
count=0
while IFS= read -r f; do
  [ -n "$f" ] || continue
  [ "$(head -n 1 "$WS/$f" 2>/dev/null)" = '#!/usr/bin/env bash' ] || continue
  count=$((count + 1))
  if grep -qx 'set -o pipefail' "$WS/$f"; then
    assert_pass "$f sets -o pipefail"
  else
    assert_fail "$f sets -o pipefail"
  fi
done <<EOF
$scripts
EOF
assert_eq "yes" "$([ "$count" -ge 10 ] && echo yes)" "the scripts are found: $count"

# No workspace script sources or runs a path under foundation/'s former
# bin/ or tests/ (AC44): every tracked shell file outside foundation/, a
# script by its shebang or a library by its shellcheck directive, and CI's
# workflows, in each line that is not a comment, a shellcheck directive
# counted as a line. The patterns are built, so this file holds neither.
product_bin="foundation""/bin" product_tests="foundation""/tests"
files=$(cd "$WS" && git ls-files -z -- . ':!foundation/' | tr '\0' '\n') || {
  assert_fail "the tracked files can be listed"
  assert_done
}
named=""
shells=0
while IFS= read -r f; do
  [ -n "$f" ] || continue
  case "$f" in
    .github/workflows/*) ;;
    *)
      case "$(head -n 1 "$WS/$f" 2>/dev/null)" in
        '#!'*bash* | '#!'*/sh | '# shellcheck shell=bash') ;;
        *) continue ;;
      esac
      ;;
  esac
  shells=$((shells + 1))
  hits=$(awk -v a="$product_bin" -v b="$product_tests" -v f="$f" '
    { l = $0; sub(/^[ \t]+/, "", l) }
    l ~ /^#/ && l !~ /^# shellcheck / { next }
    index($0, a) || index($0, b) { print f ":" FNR }' "$WS/$f") || hits="$f: cannot be read"
  [ -z "$hits" ] || named="$named $hits"
done <<EOF
$files
EOF
assert_eq "yes" "$([ "$shells" -ge 30 ] && echo yes)" "the shell files and workflows are found: $shells"
assert_eq "" "$named" "no workspace script sources or runs $product_bin or $product_tests"

assert_done
