#!/usr/bin/env bash
set -euo pipefail

# Install libhomeroost.dylib into the sandbox-allowed /Library/Apple/usr/lib path
# and swap gui/$UID/com.apple.homed to load it via DYLD_INSERT_LIBRARIES.
# Usage: ./install.sh [--persist] [--all-homes=<UUID,UUID|ALL> --accept-risk] [/path/to/libhomeroost.dylib]
#   --all-homes  also join these homes that already have an Apple TV or HomePod (experimental).

PERSIST=0
ALL_HOMES=""
ACCEPT_RISK=0
DYLIB_SRC=""

for arg in "$@"; do
  case "$arg" in
    --persist) PERSIST=1 ;;
    --all-homes=*) ALL_HOMES="${arg#--all-homes=}" ;;
    --accept-risk) ACCEPT_RISK=1 ;;
    --*) echo "ERROR: unknown option $arg" >&2; exit 1 ;;
    *) DYLIB_SRC="$arg" ;;
  esac
done

UUID_RE='[0-9A-Fa-f]{8}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{12}'
if [[ -n "$ALL_HOMES" && ! "$ALL_HOMES" =~ ^(ALL|${UUID_RE}(,${UUID_RE})*)$ ]]; then
  echo "ERROR: --all-homes takes ALL or home UUIDs separated by commas" >&2
  exit 1
fi
if [[ -n "$ALL_HOMES" ]]; then
  cat >&2 << 'TXT'
WARNING (experimental, untested): --all-homes makes this Mac one more hub in homes that
already have an Apple TV or HomePod, and Apple Home may make it the main one. If this Mac
sleeps, restarts or loses HomeRoost, remote access and automations there can stop until
another hub takes over. Everyone in those homes is affected. Please report what happens.
TXT
  if [[ "$ACCEPT_RISK" -ne 1 ]]; then
    echo "ERROR: add --accept-risk to continue." >&2
    exit 1
  fi
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [[ -z "$DYLIB_SRC" ]]; then
  DYLIB_SRC="${SCRIPT_DIR}/../build/libhomeroost.dylib"
fi

if [[ ! -f "$DYLIB_SRC" ]]; then
  echo "ERROR: dylib not found at $DYLIB_SRC" >&2
  exit 1
fi

INSTALL_DIR="/Library/Apple/usr/lib"
INSTALL_PATH="${INSTALL_DIR}/libhomeroost.dylib"
SUPPORT_DIR="/Library/Application Support/homeroost"
OVERRIDE_PLIST="${SUPPORT_DIR}/com.apple.homed.plist"
STOCK_PLIST="/System/Library/LaunchAgents/com.apple.homed.plist"
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/target-user.sh"
resolve_target_user
UID_NUM="${TARGET_UID}"

echo "[homeroost] Installing dylib to ${INSTALL_PATH}..."
sudo mkdir -p "${INSTALL_DIR}" "${SUPPORT_DIR}"
sudo install -m 0755 -o root -g wheel "${DYLIB_SRC}" "${INSTALL_PATH}"
sudo codesign -f -s - --timestamp=none "${INSTALL_PATH}"

echo "[homeroost] Generating LaunchAgent override plist at ${OVERRIDE_PLIST}..."
TMP_PLIST="$(mktemp /tmp/com.apple.homed.XXXXXX.plist)"
trap 'rm -f "$TMP_PLIST"' EXIT
cp "${STOCK_PLIST}" "${TMP_PLIST}"
plutil -convert xml1 "${TMP_PLIST}"

PB="/usr/libexec/PlistBuddy"
"$PB" -c "Delete :EnvironmentVariables:DYLD_INSERT_LIBRARIES" "${TMP_PLIST}" 2>/dev/null || true
if ! "$PB" -c "Print :EnvironmentVariables" "${TMP_PLIST}" >/dev/null 2>&1; then
  "$PB" -c "Add :EnvironmentVariables dict" "${TMP_PLIST}"
fi
"$PB" -c "Add :EnvironmentVariables:DYLD_INSERT_LIBRARIES string ${INSTALL_PATH}" "${TMP_PLIST}"
"$PB" -c "Delete :EnvironmentVariables:HOMEROOST_ALL_HOMES" "${TMP_PLIST}" 2>/dev/null || true
if [[ -n "$ALL_HOMES" ]]; then
  "$PB" -c "Add :EnvironmentVariables:HOMEROOST_ALL_HOMES string ${ALL_HOMES}" "${TMP_PLIST}"
  echo "[homeroost] Also joining homes that already have a hub: ${ALL_HOMES}"
fi
plutil -lint "${TMP_PLIST}" >/dev/null

sudo install -m 0644 -o root -g wheel "${TMP_PLIST}" "${OVERRIDE_PLIST}"

echo "[homeroost] Swapping gui/${UID_NUM}/com.apple.homed..."
launchctl bootout "gui/${UID_NUM}" "${STOCK_PLIST}" 2>/dev/null || true
launchctl bootout "gui/${UID_NUM}" "${OVERRIDE_PLIST}" 2>/dev/null || true
sleep 1
launchctl bootstrap "gui/${UID_NUM}" "${OVERRIDE_PLIST}"
launchctl kickstart -k "gui/${UID_NUM}/com.apple.homed"
launchctl print "gui/${UID_NUM}/com.apple.homed" 2>&1 | grep -E "^\s*(path|pid) =|DYLD_INSERT_LIBRARIES|HOMEROOST_ALL_HOMES" || true

if [[ "$PERSIST" -eq 1 ]]; then
  LOADER_PLIST="${TARGET_HOME}/Library/LaunchAgents/dev.anhpham.homeroost.loader.plist"
  LOADER_SCRIPT="${SUPPORT_DIR}/reload_homed.sh"
  cat << 'SH' | sudo tee "${LOADER_SCRIPT}" >/dev/null
#!/bin/sh
UID_NUM="$(id -u)"
launchctl bootout "gui/${UID_NUM}" "/System/Library/LaunchAgents/com.apple.homed.plist" 2>/dev/null || true
launchctl bootout "gui/${UID_NUM}" "/Library/Application Support/homeroost/com.apple.homed.plist" 2>/dev/null || true
sleep 1
launchctl bootstrap "gui/${UID_NUM}" "/Library/Application Support/homeroost/com.apple.homed.plist"
launchctl kickstart -k "gui/${UID_NUM}/com.apple.homed"
SH
  sudo chmod 0755 "${LOADER_SCRIPT}"
  as_target_user mkdir -p "${TARGET_HOME}/Library/LaunchAgents"
  as_target_user tee "${LOADER_PLIST}" >/dev/null << EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key>
  <string>dev.anhpham.homeroost.loader</string>
  <key>ProgramArguments</key>
  <array>
    <string>${LOADER_SCRIPT}</string>
  </array>
  <key>RunAtLoad</key>
  <true/>
</dict>
</plist>
EOF
  launchctl bootout "gui/${UID_NUM}" "${LOADER_PLIST}" 2>/dev/null || true
  launchctl bootstrap "gui/${UID_NUM}" "${LOADER_PLIST}"
  echo "[homeroost] Persistence LaunchAgent installed at ${LOADER_PLIST}"
fi

echo "[homeroost] Done. Run status.sh to verify."
