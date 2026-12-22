#!/usr/bin/env bash
# tools/suite.sh — the WHOLE suite, one process per test file, many at once.
#
#   tools/amd.sh tools/suite.sh                 # on the AMD box
#   TEGELIJK=8 tools/suite.sh [filter]          # filter = part of a file's path
#
# Every test of tools/test.sh runs, with the same gate (each file goes through
# tools/test.sh, with its own user://); only the order across files differs: a
# file starts in a fresh world.  A file that fails is run ONCE more, in a quiet box, and
# both results are shown: "fout, daarna goed" is a timing flake under load and
# still worth a look, never a pass by itself (exit 1 unless WANKEL_MAG=1).
set -u
cd "$(dirname "$0")/.."
P=godot/dierenhotel; L=${DH_LOG_DIR:-tmp/log}/suite; rm -rf "$L"; mkdir -p "$L"
export L P
mapfile -t F < <(cd $P && ls -S games/*/test_*.gd tests/test_*.gd | grep -F -- "${1:-test_}")
# the slow files go in parts (`DH_TEST_DEEL`, one part per ~7 kB x 10 of test code)
D=(); for f in "${F[@]}"; do case $f in
  *_winkel*|*meubels*|*zwembad*|*/was/*|*hekjes*|*route*|*/foto/test_foto.gd|*feesttafel*) n=5;;
  *film*|*post*|*oogst*|*bouwplan*|*weeg*|*voerkar*|*ballon*|*band*|*snoeppot*|*nota*|*wekker*|*pakje*|*knikkers*|*groei*) n=3;;
  *) n=1;; esac; for k in $(seq $n); do D+=("$f@$k/$n"); done; done
F=("${D[@]}")
[ ${#F[@]} -gt 0 ] || { echo "FOUT: geen testbestand past bij '${1:-}'"; exit 2; }
[ -d $P/.godot ] || tools/import.sh > "$L/_import.log" 2>&1
een() { n=$(echo "$1" | tr / _); s=$SECONDS
  DH_TEST_FILTER="${1%@*}" DH_TEST_DEEL="${1#*@}" tools/test.sh > "$L/$n$2.log" 2>&1; rc=$?
  echo "$rc $1 $((SECONDS-s))s $(grep -aE '^[0-9]+ goed, ' "$L/$n$2.log" | tail -1)" > "$L/$n$2.uit"; }
export -f een
begin=$SECONDS
printf '%s\n' "${F[@]}" | xargs -P "${TEGELIJK:-20}" -I{} bash -c 'een {} ""'
goed=$(cat "$L"/*.uit | sed -n 's/.* \([0-9]*\) goed, .*/\1/p' | awk '{s+=$1} END {print s+0}')
fout=0; wankel=0; M=()
for f in "${F[@]}"; do read -r rc _ < "$L/$(echo "$f" | tr / _).uit"; [ "$rc" = 0 ] || M+=("$f"); done
[ ${#M[@]} -eq 0 ] || printf '%s\n' "${M[@]}" | xargs -P 6 -I{} bash -c 'een {} .weer'
for f in "${M[@]}"; do n=$(echo "$f" | tr / _); read -r rc2 _ < "$L/$n.weer.uit"
  if [ "$rc2" = 0 ]; then wankel=$((wankel+1)); echo "WANKEL $f (fout, daarna goed)"; else fout=$((fout+1)); echo "FOUT   $f"; fi
  grep -aE -A8 '^(FOUT|SCRIPT ERROR|ERROR)' "$L/$n.log" | head -60; [ "$rc2" = 0 ] || cat "$L/$n.weer.uit"
done
echo "langste: $(cat "$L"/*.uit | awk '{print $3, $2}' | sort -rn | head -4 | paste -sd'|')"
echo "SUITE: ${#F[@]} stukken, $goed tests goed, $fout stuk(ken) fout, $wankel wankel, $((SECONDS-begin)) s"
[ $fout -eq 0 ] && { [ $wankel -eq 0 ] || [ -n "${WANKEL_MAG:-}" ]; }
