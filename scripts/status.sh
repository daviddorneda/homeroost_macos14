#!/usr/bin/env bash
set -euo pipefail

UID_NUM="$(id -u)"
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
launchctl print "gui/${UID_NUM}/com.apple.homed" 2>&1 | grep -E "path =|state =|runs =|pid =|last exit code|DYLD_INSERT_LIBRARIES" || true

echo ""
echo "=== mapped libhomeroost.dylib ==="
if [[ -n "$PID" ]]; then
  lsof -p "${PID}" 2>/dev/null | grep -i homeroost || echo "(not mapped in lsof)"
fi

echo ""
echo "=== recent crash reports (homed) ==="
ls -lt "${HOME}/Library/Logs/DiagnosticReports"/homed* /Library/Logs/DiagnosticReports/homed* 2>/dev/null | head -n 5 || echo "(none)"

echo ""
echo "=== os_log (dev.anhpham.homeroost, last 10m) ==="
/usr/bin/log show --predicate 'subsystem == "dev.anhpham.homeroost"' --last 10m --style compact 2>&1 | tail -n 30 || true

echo ""
echo "=== os_log (homed resident/gateway/hub, last 5m) ==="
/usr/bin/log show --predicate 'process == "homed" AND (composedMessage CONTAINS[c] "resident" OR composedMessage CONTAINS[c] "gateway" OR composedMessage CONTAINS[c] "HomeHub" OR composedMessage CONTAINS[c] "StatusKit")' --last 5m --style compact 2>&1 | tail -n 30 || true
