#!/usr/bin/env bash
# watchdog: <One line: what goes wrong, how it is noticed, what the watchdog does about it.>
# watchdog: <Optional further lines: where it keeps extra logs, what to compare with.>
# watchdog-cost: <Measured cost card in one line, filled in after install (see cost.md).>
# watchdog-reports: <Only when they are not in /var/log/NAME-watchdog, else delete this line (see conventions.md).>
#
#   NAME-watchdog check    look for the problem once (run by the trigger)
#   NAME-watchdog status   current state, last action, recent reports
#   NAME-watchdog test     make a report and notification now, without acting
set -euo pipefail

NAME=NAME-watchdog
LOG=${WD_LOG:-/var/log/$NAME}         # reports: $LOG/<event>-<date>/
STATE=${WD_STATE:-/var/lib/$NAME}     # cooldown stamp, lock
COOLDOWN=1800                         # don't act again within this many seconds
# Fake inputs for dry runs: WD_DRY_RUN=1 prints the action instead of doing it.

# --- Detection: replace with the real signal. Read it in one function so tests can fake it.
signal() {
  if [[ -n ${WD_FAKE_SIGNAL:-} ]]; then echo "$WD_FAKE_SIGNAL"; return; fi
  journalctl -b -k --since '2 minutes ago' --no-pager -o cat | grep -c 'SOME ERROR' || true
}
THRESHOLD=3

report() { # report <dir> <what happened>
  local dir=$1
  {
    echo "$2"                        # first line: what happened (watchdog-investigate relies on it)
    echo "Detected: $(date -Is)"
    echo "Signal: $(signal) (threshold $THRESHOLD)"
  } >"$dir/summary.txt"
  journalctl -b --since '-10min' --no-pager -o short-iso >"$dir/journal.log" 2>&1 || true
  # system.txt: state worth having at that moment (devices, config values, counters)
}

act() {
  : # the fix: reset a device, restart a service, hibernate... or nothing for report-only
}

check() {
  mkdir -p "$STATE" "$LOG"
  exec 9>"$STATE/lock"
  flock -n 9 || exit 0

  local n now last dir
  n=$(signal)
  ((n >= THRESHOLD)) || exit 0

  now=$(date +%s)
  last=$(cat "$STATE/last-action" 2>/dev/null || echo 0)
  [[ $last =~ ^[0-9]+$ ]] || last=0
  ((now - last >= COOLDOWN)) || exit 0

  dir="$LOG/event-$(date +%F_%H%M%S)"
  mkdir -p "$dir"
  report "$dir" "<What happened, in one sentence>"
  if [[ ${WD_DRY_RUN:-0} == 1 ]]; then
    echo "Would act; report: $dir"
    return 0
  fi
  echo "$now" >"$STATE/last-action"  # stamp before acting, so a failing action can't loop
  act >>"$dir/action.txt" 2>&1 && result=done || result=failed
  echo "Action: $result" >>"$dir/summary.txt"
  logger -t "$NAME" "<event> ($n), action $result, report: $dir" || true
  watchdog-notify -u normal "$NAME" "<Short title>" "<What happened and what was done>." "$dir"
}

case ${1:-check} in
check) check ;;
status)
  printf 'Signal now: %s (threshold %s)\n' "$(signal)" "$THRESHOLD"
  printf 'Last action: '
  [[ -r $STATE/last-action ]] && date -d "@$(cat "$STATE/last-action")" -Is || echo never
  echo "Reports in $LOG:"
  ls -dt "$LOG"/*/ 2>/dev/null | head -5 || true
  ;;
test)
  mkdir -p "$LOG"
  dir="$LOG/event-$(date +%F_%H%M%S)-test"
  mkdir -p "$dir"
  report "$dir" "Test report from '$NAME test', nothing was detected or done"
  watchdog-notify -u normal "$NAME" "$NAME test" "Test report saved in $dir." "$dir"
  echo "Report: $dir"
  ;;
*) echo "Usage: $NAME check|status|test" >&2; exit 2 ;;
esac
