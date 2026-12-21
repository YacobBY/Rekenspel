#!/usr/bin/env bash
# tools/amd.sh — run a heavy command (suite, export, screenshots) on the AMD box
# instead of this PC (owner 2026-12-21: "i see a lot of work is done on the host
# pc cant you use the amd box").
#
#   tools/amd.sh 'DH_TEST_FILTER=zwembad tools/test.sh'
#   tools/amd.sh 'tools/export.sh && node tools/kiek.js --kamer tuin --viewport s23 --uit tmp/uit/tuin'
#   HAAL=tmp/uit tools/amd.sh '...'      # also copy this folder back
#   tools/amd.sh --klaarzetten           # once: node + playwright onto the box
#
# It mirrors THIS checkout to ~/Documents/xnw/<naam> on the box (naam = the
# folder's name, or DOOS=<naam>; a worktree gets its own, so two can run side by
# side), runs the command there from the repository root as a systemd user unit
# (it survives a dropped line, has an end: DUUR, default 3h, and a memory cap),
# prints its output and returns its exit code.  tmp/ and build/ are not sent,
# .godot/ neither: the box keeps its own, so an export there stays there and a
# later call can screenshot it.
#
# Take a claim first for anything longer than a few minutes:
#   cshare request amd-cpu --host amd --task "Rekenspel: ..." --eta 1h
set -u
DOOS_SSH="${DOOS_SSH:-pc@192.168.100.1}"
WORTEL="$(cd "$(dirname "$0")/.." && pwd)"
NAAM="${DOOS:-$(basename "$WORTEL")}"
VER="Documents/xnw/$NAAM"
GER="Documents/xnw/gereedschap"
SSH=(ssh -o BatchMode=yes -o ConnectTimeout=8 "$DOOS_SSH")

if [ "${1:-}" = "--klaarzetten" ]; then
  PW="${PLAYWRIGHT_PAD:-/home/pc/work/ergomouse/node_modules/playwright}"
  "${SSH[@]}" "mkdir -p $GER/bin $GER/node_modules $GER/browsers" || exit 1
  # `node` on the box is a queue in front of the real one: at most 12 browsers
  # (kiek, speel, probe) at a time over ALL checkouts, at a lower priority, so
  # seven agents with screenshots do not make each other's tests time out
  rsync -aL "$(command -v node)" "$DOOS_SSH:$GER/bin/node.echt" || exit 1
  "${SSH[@]}" "cat > $GER/bin/node && chmod +x $GER/bin/node" <<'RIJ' || exit 1
#!/usr/bin/env bash
E=$(dirname "$(readlink -f "$0")")/node.echt
case "$*" in *kiek.js*|*speel.js*|*probe.js*) ;; *) exec "$E" "$@";; esac
MAX=${BROWSERS:-12}; D=/run/user/$(id -u)/rekenspel-slots; mkdir -p "$D"
while :; do for i in $(seq $MAX); do exec 9>"$D/$i"
  if flock -n 9; then exec nice -n 8 "$E" "$@"; fi; done; sleep 0.$((RANDOM % 8 + 2)); done
RIJ
  rsync -a "$PW" "$(dirname "$PW")/playwright-core" "$DOOS_SSH:$GER/node_modules/" || exit 1
  rsync -a ~/.cache/ms-playwright/ "$DOOS_SSH:$GER/browsers/" || exit 1
  "${SSH[@]}" "$GER/bin/node -v; ls $GER/browsers"
  exit
fi
[ $# -ge 1 ] || { sed -n '2,24p' "$0"; exit 2; }

"${SSH[@]}" "mkdir -p $VER/tmp/log" || { echo "FOUT: de AMD-box antwoordt niet ($DOOS_SSH)"; exit 5; }
rsync -a --delete --exclude .git --exclude /tmp --exclude .godot/ \
  --exclude godot/dierenhotel/build/web/ --exclude .claude/worktrees \
  "$WORTEL/" "$DOOS_SSH:$VER/" || exit 5

UNIT="rekenspel-$(echo "$NAAM" | tr -c 'A-Za-z0-9\n' '-')-$$"
STUUR=$(printf '%q' "export PATH=\$HOME/$GER/bin:/usr/local/bin:\$PATH \
PLAYWRIGHT_PAD=\$HOME/$GER/node_modules/playwright PLAYWRIGHT_BROWSERS_PATH=\$HOME/$GER/browsers \
DH_LOG_DIR=\$HOME/$VER/tmp/log XDG_CONFIG_HOME=\$HOME/$VER/tmp/godot-config; mkdir -p \$XDG_CONFIG_HOME; $1")
"${SSH[@]}" "cd $VER && systemd-run --user --quiet --collect --wait --pipe --unit $UNIT \
  -p RuntimeMaxSec=${DUUR:-3h} -p MemoryMax=${GEHEUGEN:-32G} -p Nice=5 \
  --working-directory=\$HOME/$VER bash -c $STUUR"
RC=$?
if [ -n "${HAAL:-}" ]; then
  mkdir -p "$WORTEL/$HAAL"
  rsync -a "$DOOS_SSH:$VER/$HAAL/" "$WORTEL/$HAAL/" || echo "LET OP: $HAAL niet teruggehaald"
fi
exit $RC
