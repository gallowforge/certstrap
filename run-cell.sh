#!/usr/bin/env bash
# One cell of the table: the test binaries, compiled earlier with the real
# clock, run with the runner clock at "$1" ("now" leaves the clock alone).
# The clock is put back before this script ends.
set -u
AT="$1"; LABEL="$2"; OUT="$3"
mkdir -p "$OUT"
SRC="$PWD/src"; TB="$PWD/tb"; CLOCK="$PWD/clockbin"

restore() { :; }
if [ "$AT" != now ]; then
  REAL0=$(date +%s); UP0=$(cut -d. -f1 /proc/uptime)
  sudo timedatectl set-ntp false || true
  sudo date -u -s "$AT" >/dev/null
  restore() {
    sudo date -u -s "@$(( REAL0 + $(cut -d. -f1 /proc/uptime) - UP0 ))" >/dev/null
    sudo timedatectl set-ntp true || true
    echo "clock put back: $("$CLOCK")"
  }
  trap restore EXIT
fi
echo "cell $LABEL, before the tests: $("$CLOCK")" | tee "$OUT/$LABEL-clock.txt"

run() { # name, package dir, binary, extra args
  local name="$1" dir="$2" bin="$3"; shift 3
  ( cd "$SRC/$dir" && "$bin" -test.v -test.count=1 "$@" ) > "$OUT/$LABEL-$name.log" 2>&1
  local rc=$?
  local p f
  p=$(grep -c '^--- PASS' "$OUT/$LABEL-$name.log"); f=$(grep -c '^--- FAIL' "$OUT/$LABEL-$name.log")
  local names
  names=$(grep '^--- FAIL' "$OUT/$LABEL-$name.log" | awk '{print $3}' | paste -sd, -)
  echo "RESULT $LABEL $name: pass=$p fail=$f exit=$rc failed=[${names}]" | tee -a "$OUT/results.txt"
}

run two-tests pkix "$TB/pkix.test" -test.run '^(TestCertificateAuthority|TestCertificateVerify)$'
run pkix      pkix "$TB/pkix.test"
run cmd       cmd  "$TB/cmd.test"
run depot     depot "$TB/depot.test"
run root      .    "$TB/certstrap.test"
run integration tests "$PWD/tbi/tests.test"

echo "cell $LABEL, after the tests: $("$CLOCK")" | tee -a "$OUT/$LABEL-clock.txt"
grep -h -E '^(--- FAIL|    cert_test.go)' "$OUT/$LABEL-pkix.log" || true
exit 0
