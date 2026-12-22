#!/usr/bin/env bash
set -euo pipefail

# Install libhomeroost.dylib into the sandbox-allowed /Library/Apple/usr/lib path
# and swap gui/$UID/com.apple.homed to load it via DYLD_INSERT_LIBRARIES.
# Usage: ./install.sh [--persist] [/path/to/libhomeroost.dylib]

PERSIST=0
DYLIB_SRC=""

for arg in "$@"; do
  case "$arg" in
    --persist) PERSIST=1 ;;
    *) DYLIB_SRC="$arg" ;;
  esac
done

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
UID_NUM="$(id -u)"
# The app runs this script as root; target the logged-in user's session instead.
if [[ "$UID_NUM" -eq 0 ]]; then
  UID_NUM="$(stat -f %u /dev/console)"
  [[ "$UID_NUM" -ne 0 ]] || { echo "ERROR: no user is logged in" >&2; exit 1; }
  HOME="$(dscl . -read "/Users/$(id -un "$UID_NUM")" NFSHomeDirectory | sed 's/^NFSHomeDirectory: //')"
fi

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
plutil -lint "${TMP_PLIST}" >/dev/null

sudo install -m 0644 -o root -g wheel "${TMP_PLIST}" "${OVERRIDE_PLIST}"

echo "[homeroost] Swapping gui/${UID_NUM}/com.apple.homed..."
launchctl bootout "gui/${UID_NUM}" "${STOCK_PLIST}" 2>/dev/null || true
launchctl bootout "gui/${UID_NUM}" "${OVERRIDE_PLIST}" 2>/dev/null || true
sleep 1
launchctl bootstrap "gui/${UID_NUM}" "${OVERRIDE_PLIST}"
launchctl kickstart -k "gui/${UID_NUM}/com.apple.homed"

if [[ "$PERSIST" -eq 1 ]]; then
  LOADER_PLIST="${HOME}/Library/LaunchAgents/dev.anhpham.homeroost.loader.plist"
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
  mkdir -p "${HOME}/Library/LaunchAgents"
  cat << EOF > "${LOADER_PLIST}"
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
  [[ "$(id -u)" -ne 0 ]] || chown "${UID_NUM}" "${LOADER_PLIST}"
  launchctl bootout "gui/${UID_NUM}" "${LOADER_PLIST}" 2>/dev/null || true
  launchctl bootstrap "gui/${UID_NUM}" "${LOADER_PLIST}"
  echo "[homeroost] Persistence LaunchAgent installed at ${LOADER_PLIST}"
fi

echo "[homeroost] Done. Run status.sh to verify."
