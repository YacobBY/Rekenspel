#!/usr/bin/env bash
# tools/test.sh — the headless test suite (architecture.md §2.4, §14.3).
#
# A thin wrapper around godot/dierenhotel/tools/test.sh, which owns the suite
# and its stderr gate (W5).  It is deliberately not duplicated here: CI and a
# developer must run the one command that also fails on a runtime SCRIPT ERROR
# inside a test.
#
#   tools/test.sh
#   GODOT=/path/to/godot tools/test.sh
set -uo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
PROJ="$ROOT/godot/dierenhotel"
GODOT="${GODOT:-godot}"
SUITE="$PROJ/tools/test.sh"

command -v "$GODOT" >/dev/null 2>&1 || { echo "FOUT: godot niet gevonden (zet GODOT=)"; exit 127; }
[ -f "$SUITE" ] || { echo "FOUT: $SUITE ontbreekt (hoort bij W5)"; exit 1; }

export GODOT
# On GitHub the whole suite goes in pieces side by side (`tools/suite.sh`: the
# same tests, the same gate, each piece through this very script).  One after the
# other the 1889 tests take 82 min (2026-12-22) and the job is cancelled at 90 — a
# cancelled job is a Pages deploy that never runs.  A piece that fails runs once
# more: red twice is red; red and then green is printed as WANKEL and does not stop
# the run (such a timing flake held a deploy back on 2026-12-20).
if [ -n "${CI:-}" ] && [ -z "${DH_TEST_FILTER:-}" ]; then
  export TEGELIJK="${TEGELIJK:-6}" WANKEL_MAG="${WANKEL_MAG:-1}"
  exec bash "$ROOT/tools/suite.sh"
fi
if [ -x "$SUITE" ]; then
  exec "$SUITE" "$@"
else
  exec bash "$SUITE" "$@"
fi
