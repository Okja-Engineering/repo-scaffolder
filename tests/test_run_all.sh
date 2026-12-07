#!/usr/bin/env bash
# The workspace's runner (decision 233) runs the suites of the workspace's
# tests/ directory, and no others, through tests/lib/runner.sh, at most
# RUN_ALL_JOBS at a time. Its output is a serial run's: each suite's whole,
# in the suites' order. It must fail when a suite fails, when none ran, and
# when a suite git tracks did not run: a green runner hiding a red suite is
# worse than no runner.
# shellcheck disable=SC2016 # the generated suites' lines expand when they run, not here
set -u
set -o pipefail
export LC_ALL=C
# The suite's verdict is its own: no caller's RUN_ALL_JOBS reaches a run
# that does not set its own, so the default is what is under test (the
# tests lens's N1 of S2's third ship gate).
unset RUN_ALL_JOBS
TEST_DIR=$(CDPATH='' cd -- "$(dirname "$0")" && pwd)
FIXTURES="$TEST_DIR/fixtures/runner"
# shellcheck source-path=SCRIPTDIR source=lib/assert.sh
. "$TEST_DIR/lib/assert.sh"

SCRATCH=$(mktemp -d)
SCRATCH=$(CDPATH='' cd -P -- "$SCRATCH" && pwd -P)
trap 'chmod -R u+rwx "$SCRATCH" 2>/dev/null; rm -rf "$SCRATCH"' EXIT

# write_suite FILE NAME: a suite with one passing assertion. The runner
# gives a suite no arguments, so it finds the assertion library through
# ASSERT_LIB, never through a path pasted into its source.
export ASSERT_LIB="$TEST_DIR/lib/assert.sh"
write_suite() {
  printf '%s\n' '#!/usr/bin/env bash' 'set -u' '. "$ASSERT_LIB"' "assert_eq a a '$2'" 'assert_done' >"$1"
}
# suite FILE LINE...: a suite of these lines, after the assertion library.
suite() {
  local f=$1
  shift
  printf '%s\n' '#!/usr/bin/env bash' 'set -u' '. "$ASSERT_LIB"' "$@" >"$f"
}
# block OUT SUITE: the lines the runner printed for SUITE, from its === line
# through its PASS or FAIL line.
block() {
  printf '%s\n' "$1" | awk -v s="$2" '
    $0 == "=== " s { on = 1 }
    on { print }
    on && ($0 == "PASS " s || $0 == "FAIL " s) { exit }'
}
# wait_for FILE [TENTHS]: until FILE exists, for TENTHS of a second at most,
# a minute by default; exit 1 when it never does. A case that orders
# suites run side by side does it by such a handshake, each wait bounded
# and failing loudly, never by a sleep.
wait_for() {
  local i=0
  while [ ! -e "$1" ]; do
    [ "$i" -lt "${2:-600}" ] || return 1
    sleep 0.1
    i=$((i + 1))
  done
}
export -f wait_for

# A copy of the workspace layout: tests/run-all.sh beside its library, and a
# suite in a fixture directory below it.
W="$SCRATCH/ws"
mkdir -p "$W/tests/lib" "$W/tests/fixtures"
cp "$TEST_DIR/run-all.sh" "$W/tests/run-all.sh" 2>/dev/null
cp "$TEST_DIR/lib/runner.sh" "$TEST_DIR/lib/assert.sh" "$W/tests/lib/" 2>/dev/null
write_suite "$W/tests/test_workspace.sh" workspace
write_suite "$W/tests/fixtures/test_fixture.sh" fixture
RUN_ALL="$W/tests/run-all.sh"

out=$(cd "$SCRATCH" && bash "$RUN_ALL" 2>&1)
status=$?
assert_status 0 "$status" "tests/run-all.sh with no argument passes on tests/"
assert_contains "$out" "$W/tests/test_workspace.sh" "it ran the workspace suite"
assert_not_contains "$out" "test_fixture.sh" "it did not run a suite in a fixture directory"
assert_contains "$out" "1 suites passed" "it counted one suite"
out=$(cd "$SCRATCH" && CDPATH=.:/nonexistent bash ws/tests/run-all.sh 2>&1)
assert_status 0 "$?" "run by a relative path under CDPATH it passes"
assert_contains "$out" "1 suites passed" "  on its own directory"

out=$(bash "$TEST_DIR/run-all.sh" "$FIXTURES/failing" 2>&1)
status=$?
assert_status 1 "$status" "tests/run-all.sh fails on the failing fixture"
assert_contains "$out" "FAIL" "  marking the failing suite FAIL"
assert_contains "$out" "1 of 1 suites failed" "  and saying how many failed"
out=$(bash "$TEST_DIR/run-all.sh" "$FIXTURES/passing" 2>&1)
assert_status 0 "$?" "tests/run-all.sh passes the passing fixture"
assert_contains "$out" "PASS" "  marking the passing suite PASS"
assert_contains "$out" "1 suites passed" "  and saying how many passed"
mkdir -p "$SCRATCH/empty"
out=$(bash "$RUN_ALL" "$SCRATCH/empty" 2>&1)
assert_status 1 "$?" "a directory holding no suite fails the run"
assert_contains "$out" "no test suites found" "  and the run says so"
out=$(bash "$RUN_ALL" "$SCRATCH/no-such-dir" 2>&1)
assert_status 1 "$?" "a directory that does not exist fails the run"
assert_contains "$out" "not a directory" "  and the run says so"

# --- a failing suite among passing ones ----------------------------------------------------
D="$SCRATCH/mixed"
mkdir -p "$D"
write_suite "$D/test_a.sh" a
suite "$D/test_b.sh" 'echo "b, before"' 'assert_eq x y "b fails"' 'echo "b, after"' 'assert_done'
write_suite "$D/test_c.sh" c
mkdir -p "$SCRATCH/tmp"
out=$(RUN_ALL_JOBS=3 TMPDIR="$SCRATCH/tmp" bash "$RUN_ALL" "$D" 2>&1)
assert_status 1 "$?" "a failing suite among passing ones fails the run"
assert_eq "" "$(ls -A "$SCRATCH/tmp")" "  leaving no private directory"
assert_eq "=== $D/test_b.sh
b, before
not ok 1 - b fails
#   expected: x
#   actual:   y
b, after
# 1 assertions, 1 failed
FAIL $D/test_b.sh" "$(block "$out" "$D/test_b.sh")" "  its output printed whole, then FAIL"
assert_contains "$out" "PASS $D/test_a.sh" "  the suite before it passes"
assert_contains "$out" "PASS $D/test_c.sh" "  and the one after"
assert_contains "$out" "run-all: 1 of 3 suites failed: $D/test_b.sh" "  and the run names it"

# --- the suites' order, though they finish out of order -----------------------------------
# Run side by side, b ends first: by a handshake, test_b starts its work
# only once test_a has started, and test_a ends only once test_b has; a
# wait that times out fails its suite, saying so.
D="$SCRATCH/order"
mkdir -p "$D"
export ORDER_LOG="$SCRATCH/order.log"
suite "$D/test_a.sh" ': >"$ORDER_LOG.a"' \
  'wait_for "$ORDER_LOG.b" || assert_fail "a waited a minute for b to end"' \
  'echo a >>"$ORDER_LOG"' 'assert_eq a a "a ends after b"' 'assert_done'
suite "$D/test_b.sh" 'wait_for "$ORDER_LOG.a" || assert_fail "b waited a minute for a to start"' \
  'echo b >>"$ORDER_LOG"' ': >"$ORDER_LOG.b"' 'assert_eq b b "b ends first"' 'assert_done'
out=$(RUN_ALL_JOBS=2 bash "$RUN_ALL" "$D" 2>&1)
assert_status 0 "$?" "suites that finish out of order pass"
assert_eq "b
a" "$(cat "$ORDER_LOG" 2>/dev/null)" "  b finished before a"
assert_eq "=== $D/test_a.sh
=== $D/test_b.sh" "$(printf '%s\n' "$out" | grep '^=== ')" "  and the output keeps the suites' order"
assert_eq "=== $D/test_a.sh
ok 1 - a ends after b
# 1 assertions, 0 failed
PASS $D/test_a.sh" "$(block "$out" "$D/test_a.sh")" "  each suite's output whole, under its own name"

# --- each suite runs once, whatever mkdir(1) does in a race --------------------------------
# Two callers racing to make one directory need not see one of them refused
# by mkdir(1): Ubuntu 26.04's, uutils coreutils 0.10, lets both succeed most
# times. A mkdir that never refuses stands in for that race.
D="$SCRATCH/once"
mkdir -p "$D" "$SCRATCH/lax"
export ONCE_LOG="$SCRATCH/once.log"
for s in a b c; do
  suite "$D/test_$s.sh" "echo $s >>\"\$ONCE_LOG\"" 'assert_eq x x "ran"' 'assert_done'
done
printf '#!/bin/sh\nexec %s -p "$@"\n' "$(command -v mkdir)" >"$SCRATCH/lax/mkdir"
chmod +x "$SCRATCH/lax/mkdir"
out=$(PATH="$SCRATCH/lax:$PATH" RUN_ALL_JOBS=3 bash "$RUN_ALL" "$D" 2>&1)
assert_status 0 "$?" "suites side by side, under a mkdir that never refuses, pass"
assert_eq "a
b
c" "$(sort "$ONCE_LOG" 2>/dev/null)" "  each run once"

# --- a suite that ends without its plan, or cannot be started -----------------------------
D="$SCRATCH/noplan"
mkdir -p "$D"
suite "$D/test_exits.sh" 'echo "partial"' 'exit 0'
suite "$D/test_killed.sh" 'assert_eq a a "one"' 'kill -KILL $$'
write_suite "$D/test_fine.sh" fine
suite "$D/test_status.sh" "trap 'exit 3' EXIT" 'assert_eq a a "passes, then exits 3"' 'assert_done'
# The plan is a whole line that counts no failure (the tests lens's N5 and
# N10): one that counts a failure, or sits after other text, is no plan.
suite "$D/test_onefailed.sh" "echo '# 1 assertions, 1 failed'" 'exit 0'
suite "$D/test_midline.sh" "echo 'x # 1 assertions, 0 failed'" 'exit 0'
out=$(RUN_ALL_JOBS=2 bash "$RUN_ALL" "$D" 2>&1)
assert_status 1 "$?" "a suite that exits 0 without its plan fails the run"
assert_contains "$out" "partial
FAIL $D/test_exits.sh" "  marked FAIL after what it printed"
assert_contains "$out" "FAIL $D/test_killed.sh" "  and a suite killed before its plan is marked FAIL"
assert_contains "$out" "# 1 assertions, 0 failed
FAIL $D/test_status.sh" "  and one exiting 3 after a passing plan is marked FAIL"
assert_contains "$out" "FAIL $D/test_onefailed.sh" "  and one exiting 0 after a plan counting a failure"
assert_contains "$out" "FAIL $D/test_midline.sh" "  and one exiting 0 after a plan that is not a whole line"
assert_contains "$out" "run-all: 5 of 6 suites failed" "  and the run counts the five"
# A run that cannot make its private directory fails, running no suite (the
# tests lens's N4).
D="$SCRATCH/nomktemp"
mkdir -p "$D" "$SCRATCH/mktstub"
export RAN="$SCRATCH/nomktemp.ran"
suite "$D/test_runs.sh" ': >"$RAN"' 'assert_done'
printf '#!/bin/sh\nexit 1\n' >"$SCRATCH/mktstub/mktemp"
chmod +x "$SCRATCH/mktstub/mktemp"
out=$(PATH="$SCRATCH/mktstub:$PATH" bash "$RUN_ALL" "$D" 2>&1)
assert_status 1 "$?" "a run that cannot make its private directory fails"
assert_contains "$out" "cannot make a private directory" "  and says so"
assert_eq "no" "$([ -e "$RAN" ] && echo yes || echo no)" "  running no suite"
if [ "$(id -u)" != 0 ]; then
  D="$SCRATCH/unreadable"
  mkdir -p "$D"
  write_suite "$D/test_locked.sh" locked
  chmod 000 "$D/test_locked.sh"
  out=$(RUN_ALL_JOBS=2 bash "$RUN_ALL" "$D" 2>&1)
  assert_status 1 "$?" "a suite that cannot be started fails the run"
  assert_contains "$out" "FAIL $D/test_locked.sh" "  marked FAIL"
fi

# --- RUN_ALL_JOBS=1 is a serial run --------------------------------------------------------
# Each suite logs its start and end; one at a time, they never overlap.
D="$SCRATCH/serial"
mkdir -p "$D"
export SERIAL_LOG="$SCRATCH/serial.log"
for s in a b c; do
  suite "$D/test_$s.sh" "echo start $s >>\"\$SERIAL_LOG\"" 'sleep 0.2' "echo end $s >>\"\$SERIAL_LOG\"" \
    "echo 'to stderr, $s' >&2" "assert_eq $s $s '$s'" 'assert_done'
done
out=$(RUN_ALL_JOBS=1 bash "$RUN_ALL" "$D" 2>&1)
assert_status 0 "$?" "RUN_ALL_JOBS=1 runs the suites"
assert_eq "start a
end a
start b
end b
start c
end c" "$(cat "$SERIAL_LOG")" "  one at a time"
serial=$out
out=$(RUN_ALL_JOBS=3 bash "$RUN_ALL" "$D" 2>&1)
assert_eq "$serial" "$out" "three at a time print what one at a time prints"
# Unset, the CPU count, or sysctl's when getconf has none, or else 2.
mkdir -p "$SCRATCH/stub"
printf '#!/bin/sh\nexit 1\n' >"$SCRATCH/stub/getconf"
printf '#!/bin/sh\necho 1\n' >"$SCRATCH/stub/sysctl"
chmod +x "$SCRATCH/stub/getconf" "$SCRATCH/stub/sysctl"
rm -f "$SERIAL_LOG"
out=$(PATH="$SCRATCH/stub:$PATH" bash "$RUN_ALL" "$D" 2>&1)
assert_eq "start a
end a
start b
end b
start c
end c" "$(cat "$SERIAL_LOG")" "with getconf failing, sysctl's count, 1, is a serial run"
# Two at a time: test_a and test_b run side by side, each seeing the other
# start; then, for two seconds, each sees test_c not start; neither ends
# before both have looked.
D="$SCRATCH/two"
mkdir -p "$D"
export TWO="$SCRATCH/two-"
for s in a b; do
  o=$([ "$s" = a ] && echo b || echo a)
  suite "$D/test_$s.sh" ": >\"\${TWO}$s\"" "wait_for \"\${TWO}$o\" || assert_fail '$s waited a minute for $o'" \
    "assert_eq yes \"\$([ -e \"\${TWO}$o\" ] && echo yes)\" '$s runs beside $o'" \
    'wait_for "${TWO}c" 20' \
    "assert_eq no \"\$([ -e \"\${TWO}c\" ] && echo yes || echo no)\" 'c does not start beside a and b'" \
    ": >\"\${TWO}$s.looked\"" "wait_for \"\${TWO}$o.looked\" || assert_fail '$s waited a minute for $o to look'" \
    'assert_done'
done
suite "$D/test_c.sh" ': >"${TWO}c"' 'assert_eq c c "c runs"' 'assert_done'
printf '#!/bin/sh\necho undefined\n' >"$SCRATCH/stub/getconf"
printf '#!/bin/sh\nexit 1\n' >"$SCRATCH/stub/sysctl"
out=$(PATH="$SCRATCH/stub:$PATH" bash "$RUN_ALL" "$D" 2>&1)
assert_status 0 "$?" "with no count from getconf, undefined, nor sysctl, two run at a time"
# A count with leading zeros is that count: 01 is a serial run.
rm -f "$SERIAL_LOG"
D="$SCRATCH/serial"
out=$(RUN_ALL_JOBS=01 bash "$RUN_ALL" "$D" 2>&1)
assert_status 0 "$?" "RUN_ALL_JOBS=01 runs the suites"
assert_eq "start a
end a
start b
end b
start c
end c" "$(cat "$SERIAL_LOG")" "  one at a time"
for bad in 0 00 x -1 ''; do
  out=$(RUN_ALL_JOBS=$bad bash "$RUN_ALL" "$SCRATCH/serial" 2>&1)
  assert_status 1 "$?" "RUN_ALL_JOBS='$bad' is refused"
  assert_contains "$out" "RUN_ALL_JOBS must be a whole number above 0" "  and the refusal says so"
done

# --- a suite with no assertions is a failure -----------------------------------------------
D="$SCRATCH/silent"
mkdir -p "$D"
suite "$D/test_no_assertions.sh" 'assert_done'
out=$(bash "$RUN_ALL" "$D" 2>&1)
assert_status 1 "$?" "a suite that ran no assertions fails the run"
assert_contains "$out" "no assertions ran" "  the suite saying so"

# --- a tracked suite missing from the tree is a failure ------------------------------------
# Discovery is a glob, and a glob reports whatever is in front of it: deleting
# a suite would read as a smaller pass. The expectation comes from git.
REPO="$SCRATCH/repo"
mkdir "$REPO"
git -C "$REPO" init -q -b main
write_suite "$REPO/test_one.sh" one
write_suite "$REPO/test_two.sh" two
git -C "$REPO" add -A
git -C "$REPO" -c user.name=t -c user.email=t@example.invalid commit -q -m 'test: add two suites'
out=$(bash "$RUN_ALL" "$REPO" 2>&1)
assert_status 0 "$?" "two tracked suites, both present, pass"
assert_contains "$out" "2 suites passed" "  and the run counts both"
rm -f "$REPO/test_two.sh"
out=$(bash "$RUN_ALL" "$REPO" 2>&1)
assert_status 1 "$?" "a suite git tracks that did not run fails the run"
assert_contains "$out" "test_two.sh" "  the refusal naming the missing suite"
assert_not_contains "$out" "1 suites passed" "  and reporting no smaller pass"
# A new suite git does not track yet still runs and does not trip the check.
write_suite "$REPO/test_two.sh" two
write_suite "$REPO/test_three.sh" three
out=$(bash "$RUN_ALL" "$REPO" 2>&1)
assert_status 0 "$?" "an untracked new suite runs without tripping the check"
assert_contains "$out" "3 suites passed" "  and is counted"
# Outside a work tree the runner says it could not cross-check.
mkdir "$SCRATCH/nogit"
write_suite "$SCRATCH/nogit/test_x.sh" x
out=$(cd "$SCRATCH/nogit" && bash "$RUN_ALL" "$SCRATCH/nogit" 2>&1)
assert_contains "$out" "not cross-checked" "outside a work tree it says the list was not checked"

# --- tracked suites are matched by their literal names -------------------------------------
ODD="$SCRATCH/odd"
mkdir "$ODD"
git -C "$ODD" init -q -b main
write_suite "$ODD/test_a b.sh" spaced
write_suite "$ODD/test_caf$(printf '\303\251').sh" accented
git -C "$ODD" add -A
out=$(bash "$RUN_ALL" "$ODD" 2>&1)
assert_status 0 "$?" "tracked suites whose names hold a space or a non-ASCII letter pass"
assert_contains "$out" "2 suites passed" "  and both are counted"
assert_not_contains "$out" "did not run" "  and none is reported missing"
printf 'not an index' >"$ODD/.git/index"
out=$(bash "$RUN_ALL" "$ODD" 2>&1)
assert_status 1 "$?" "a git failure listing the tracked suites fails the run"
assert_contains "$out" "could not list" "  and says so"

# --- an open, silent stdin does not hang a suite -------------------------------------------
# A caller's stdin may be no terminal and never end (an agent's shell may
# give a command a socket), and a fixture_failing stub reads its input to the
# end. This shell holds the FIFO open and never writes to it; the command
# does not inherit that end, so if this shell dies, its input ends.
mkfifo "$SCRATCH/silent.in"
exec 9<>"$SCRATCH/silent.in"
# with_silent_stdin COMMAND...: run it, its output in OUT and its exit status
# in ST. After five seconds its process group is killed, and ST says so.
with_silent_stdin() {
  local pid i=0
  set -m
  "$@" <"$SCRATCH/silent.in" >"$SCRATCH/silent.out" 2>&1 9>&- &
  pid=$!
  set +m
  while kill -0 "$pid" 2>/dev/null && [ "$i" -lt 50 ]; do
    sleep 0.1
    i=$((i + 1))
  done
  if kill -0 "$pid" 2>/dev/null; then
    kill -KILL -- "-$pid"
    wait "$pid" 2>/dev/null
    ST="none, still running after 5 seconds"
  else
    wait "$pid"
    ST=$?
  fi
  OUT=$(cat "$SCRATCH/silent.out")
}
export FAILING_LIB="$TEST_DIR/lib/failing.sh" STUB="$SCRATCH/stdinstub"
mkdir "$SCRATCH/stdin"
suite "$SCRATCH/stdin/test_stub.sh" '. "$FAILING_LIB"' \
  'fixture_failing "$STUB" git version 1 3' 'PATH="$STUB:$PATH" git version' \
  'assert_status 3 "$?" "the stub failed"' 'assert_done'
with_silent_stdin bash "$RUN_ALL" "$SCRATCH/stdin"
assert_status 0 "$ST" "a run whose stdin is open and silent finishes"
assert_contains "$OUT" "the stub failed" "  its suite's stub having failed as asked"
rm -rf "$STUB"
with_silent_stdin bash "$SCRATCH/stdin/test_stub.sh"
assert_status 0 "$ST" "a suite run directly, its stdin open and silent, finishes"
assert_contains "$OUT" "the stub failed" "  its stub having failed as asked"
exec 9>&-

# --- the real suite directory is cross-checked ---------------------------------------------
gone=""
while IFS= read -r -d '' t; do
  case "$t" in */*) continue ;; esac
  [ -f "$TEST_DIR/$t" ] || gone="$gone $t"
done < <(git -C "$TEST_DIR" ls-files -z -- 'test_*.sh')
assert_eq "" "$gone" "no suite git tracks beside this one is missing"

# --- an interrupt ends the suites and removes the private directory ------------------------
# The suite's EXIT trap takes two seconds, as a suite's that cleans its
# scratch may: run-all exits only once the suite has ended, its trap
# included, so no suite it started outlives it (the tests lens's T1 of S2's
# fourth ship gate).
D="$SCRATCH/slow"
mkdir -p "$D"
export SLOW_PID="$SCRATCH/slow.pid"
suite "$D/test_slow.sh" "trap 'sleep 2; : >\"\$SLOW_PID.cleaned\"' EXIT" \
  'echo $$ >"$SLOW_PID.x" && mv "$SLOW_PID.x" "$SLOW_PID"' 'sleep 30' \
  ': >"$SLOW_PID.finished"' 'assert_done'
# A signal ignored when this suite began cannot be trapped by any shell it
# starts (POSIX), as under nohup, which ignores HUP: such a case is
# skipped, saying so.
entry_ignored() { [ "$(sh -c "kill -s $1 \$\$; echo alive" 2>/dev/null)" = alive ]; }
# Each ends the run with 128 and its number (the tests lens's N6 and N10).
for sig in HUP INT TERM; do
  if entry_ignored "$sig"; then
    printf '# skipped: SIG%s was ignored when this suite began, so run-all cannot trap it\n' "$sig"
    continue
  fi
  rm -f "$SLOW_PID" "$SLOW_PID.finished" "$SLOW_PID.cleaned"
  set -m
  TMPDIR="$SCRATCH/tmp" bash "$RUN_ALL" "$D" >/dev/null 2>&1 &
  pid=$!
  set +m
  wait_for "$SLOW_PID" || assert_fail "the slow suite did not start within a minute"
  t0=$SECONDS
  kill -s "$sig" "$pid"
  wait "$pid"
  st=$?
  took=$((SECONDS - t0))
  assert_eq "$((128 + $(kill -l "$sig")))" "$st" "SIG$sig ends the run with 128 and its number"
  # The groups are waited on only while they hold a process, never to the
  # bound.
  assert_eq "within 30s" "$([ "$took" -lt 30 ] && echo "within 30s" || echo "${took}s")" "  and ends promptly"
  assert_eq "yes" "$([ -e "$SLOW_PID.cleaned" ] && echo yes || echo no)" \
    "  only once the running suite has ended, its EXIT trap done"
  spid=$(cat "$SLOW_PID" 2>/dev/null)
  assert_eq "ended" "$(if [ -n "$spid" ] && kill -0 "$spid" 2>/dev/null; then echo running; else echo ended; fi)" \
    "  the running suite ended"
  assert_eq "no" "$([ -e "$SLOW_PID.finished" ] && echo yes || echo no)" "  ended by the run, not finished"
  assert_eq "" "$(ls -A "$SCRATCH/tmp")" "  and the private directory removed"
done

assert_done
