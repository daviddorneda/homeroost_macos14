#!/usr/bin/env bash
set -euo pipefail

# --homes: only list homes that already have a hub, with names (read by the app, not for pasting).
HOMES_ONLY=0
[[ "${1:-}" == "--homes" ]] && HOMES_ONLY=1

UID_NUM="$(id -u)"

hub_homes() {
  local pid start window
  pid="$(pgrep -u "${UID_NUM}" -x homed || true)"
  [[ -z "$pid" ]] && return 0
  start="$(LC_ALL=C date -j -f "%a %b %d %T %Y" "$(LC_ALL=C ps -o lstart= -p "${pid}")" "+%Y-%m-%d %H:%M:%S" 2>/dev/null || true)"
  window=(--last 1h)
  [[ -n "$start" ]] && window=(--start "$start")
  /usr/bin/log show --predicate 'subsystem == "dev.anhpham.homeroost" AND eventMessage CONTAINS "home-with-hub"' \
    "${window[@]}" --style compact 2>/dev/null | grep -o '\[homeroost\] home-with-hub.*' | sort -u || true
}

if [[ "$HOMES_ONLY" -eq 1 ]]; then
  hub_homes
  exit 0
fi

echo "=== homed process ==="
PID="$(pgrep -u "${UID_NUM}" -x homed || true)"
if [[ -z "$PID" ]]; then
  echo "homed is NOT running!"
else
  echo "homed PID: ${PID}"
  ps -o pid,ppid,etime,rss,comm -p "${PID}"
fi

echo ""
echo "=== launchctl environment ==="
launchctl print "gui/${UID_NUM}/com.apple.homed" 2>&1 | grep -E "path =|state =|runs =|pid =|last exit code|DYLD_INSERT_LIBRARIES|HOMEROOST_ALL_HOMES" || true

echo ""
echo "=== mapped libhomeroost.dylib ==="
if [[ -n "$PID" ]]; then
  lsof -p "${PID}" 2>/dev/null | grep -i homeroost || echo "(not mapped in lsof)"
fi

echo ""
echo "=== homes that already have a hub (since homed started, names hidden) ==="
hub_homes | sed -E 's/ name=.*$//'

echo ""
echo "=== recent crash reports (homed) ==="
ls -lt "${HOME}/Library/Logs/DiagnosticReports"/homed* /Library/Logs/DiagnosticReports/homed* 2>/dev/null | head -n 5 || echo "(none)"

echo ""
echo "=== os_log (dev.anhpham.homeroost, last 10m) ==="
/usr/bin/log show --predicate 'subsystem == "dev.anhpham.homeroost"' --last 10m --style compact 2>&1 | tail -n 30 || true

echo ""
echo "=== os_log (homed resident/gateway/hub, last 5m) ==="
/usr/bin/log show --predicate 'process == "homed" AND (composedMessage CONTAINS[c] "resident" OR composedMessage CONTAINS[c] "gateway" OR composedMessage CONTAINS[c] "HomeHub" OR composedMessage CONTAINS[c] "StatusKit")' --last 5m --style compact 2>&1 | tail -n 30 || true
