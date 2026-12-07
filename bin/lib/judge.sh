# shellcheck shell=bash
# Verify's rules (AC39): the result judged from outside, with the
# workspace's own libraries, so no produced code runs (AC37).
#
#   judge_result SOURCE FILES
#       judge the result, the tree.sh source SOURCE, by AC39's rules 1 to 4
#       and 6, FILES being the run's files, one a line. Each rule judges the
#       run's files and reads the result, so a link, a check or a pair
#       member may be any file the result holds:
#         1. when CLAUDE.md or AGENTS.md is a run file, CLAUDE.md is exactly
#            @AGENTS.md and AGENTS.md is at most 80 lines (agents.sh);
#         2. each line of the run's Markdown holding a `claims` rule word
#            names a check or says it is not enforced (rules.sh);
#         3. each line of AGENTS.md or CLAUDE.md, when a run file, holding a
#            `trace` rule word links one of JUDGE_SOURCES (rules.sh);
#         4. every relative link and anchor in the run's Markdown resolves
#            (links.sh);
#         6. each code span, and each fenced line, of the run's Markdown
#            that starts with a tooling path names a path the result holds
#            (rules.sh).
#       Print one verdict line per rule, `rule N, WHAT: pass` or `rule N,
#       WHAT: refused`, each refusal after it indented two spaces; exit 0
#       when every rule passes, 1 when one refuses, 2 when SOURCE cannot be
#       read.
#
# Source tree.sh, links.sh, rules.sh and agents.sh first; the caller exports
# LC_ALL=C. Each status a guard reads is its own, never the caller's
# pipefail.

JUDGE_SOURCES='CONTRIBUTING.md GOVERNANCE.md docs/01-intent.md docs/02-principles.md docs/03-spec.md docs/04-plan.md'

judge_result() {
  local src=$1 files=$2 listing paths md agents
  JUDGE__REFUSED=0
  listing=$(tree_list "$src") || return 2
  paths=$(sed 's/^[^	]*	//' <<<"$listing") || return 2
  md=$(awk '/\.md$/' <<<"$files") || return 2
  agents=$(awk '$0 == "AGENTS.md" || $0 == "CLAUDE.md"' <<<"$files") || return 2
  judge__rule 1 'CLAUDE.md and AGENTS.md' agents_judge_run "$src" 80 "$files" &&
    judge__rule 2 claims judge__each rules_claims_file "$src" "$md" "$paths" &&
    judge__rule 3 trace judge__each rules_trace "$src" "$agents" "$JUDGE_SOURCES" &&
    judge__rule 4 links judge__each links_judge "$src" "$md" "$paths" &&
    judge__rule 6 'tooling paths' judge__each rules_tooling "$src" "$md" "$paths" ||
    return 2
  return "$JUDGE__REFUSED"
}

# judge__rule N WHAT CMD...: CMD's verdict as rule N's, its refusals after
# it; JUDGE__REFUSED set on a refusal. Exit 0, or 2 when CMD cannot judge.
judge__rule() {
  local n=$1 what=$2 out line
  shift 2
  out=$("$@")
  case $? in
    0) printf 'rule %s, %s: pass\n' "$n" "$what" ;;
    1)
      printf 'rule %s, %s: refused\n' "$n" "$what"
      while IFS= read -r line; do
        printf '  %s\n' "$line"
      done <<<"$out"
      JUDGE__REFUSED=1
      ;;
    *)
      printf 'rule %s, %s: cannot be judged\n' "$n" "$what"
      return 2
      ;;
  esac
}

# judge__each FN SRC FILES ARG: FN SRC FILE ARG for each of FILES, one a
# line; exit 0 when each passes, 1 when one refuses, 2 when one cannot
# judge.
judge__each() {
  local fn=$1 src=$2 files=$3 arg=$4 file refused=0
  while IFS= read -r file; do
    [ -n "$file" ] || continue
    "$fn" "$src" "$file" "$arg"
    case $? in
      0) ;;
      1) refused=1 ;;
      *) return 2 ;;
    esac
  done <<EOF
$files
EOF
  return "$refused"
}
