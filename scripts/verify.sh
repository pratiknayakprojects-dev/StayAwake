#!/bin/bash
# Checks for what unit tests can't reach. Run on a Mac with StayAwake installed in /Applications.
# Usage: scripts/verify.sh lid | kill | dup
set -u
APP=/Applications/StayAwake.app
pass() { echo "PASS: $1"; }
fail() { echo "FAIL: $1"; exit 1; }
sleep_disabled() { pmset -g | awk '/SleepDisabled/{print $2}'; }

case "${1:-}" in
lid)
  echo "In the StayAwake menu choose 'Keep Awake When Lid Closed', then press Return."; read -r
  LOG=$(mktemp)
  echo "Logging every 5s. Close the lid for about 90 seconds, reopen it, then press Ctrl-C."
  trap 'gap=$(awk "NR>1{g=\$1-p; if(g>m)m=g} {p=\$1} END{print m+0}" "$LOG"); echo; \
        [ "$gap" -le 15 ] && pass "no sleep gap (longest gap ${gap}s)" || fail "Mac slept: longest gap ${gap}s"; exit' INT
  while true; do date +%s >> "$LOG"; sleep 5; done ;;
kill)
  echo "In the StayAwake menu choose 'Keep Awake When Lid Closed', then press Return."; read -r
  [ "$(sleep_disabled)" = 1 ] || fail "closed-lid mode was not on (SleepDisabled=$(sleep_disabled))"
  pkill -9 -x StayAwake; sleep 4
  [ "$(sleep_disabled)" = 0 ] && pass "sleep restored after kill -9" || fail "SleepDisabled still 1 after kill -9"
  open "$APP" ;;
quit)
  echo "In the StayAwake menu choose 'Keep Awake When Lid Closed', then press Return."; read -r
  [ "$(sleep_disabled)" = 1 ] || fail "closed-lid mode was not on (SleepDisabled=$(sleep_disabled))"
  pkill -x StayAwake; sleep 6  # SIGTERM takes the same shutdown path as menu Quit
  [ "$(sleep_disabled)" = 0 ] && pass "sleep restored after a normal quit" || fail "SleepDisabled still 1 after a normal quit"
  open "$APP" ;;
dup)
  open -n "$APP"; sleep 4
  n=$(pgrep -x StayAwake | wc -l | tr -d ' ')
  [ "$n" = 1 ] && pass "one copy running" || fail "$n copies running" ;;
*) echo "usage: $0 lid | kill | quit | dup"; exit 2 ;;
esac
