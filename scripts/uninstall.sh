#!/usr/bin/env bash
set -euo pipefail

# Uninstall libhomeroost.dylib and restore stock /System/Library/LaunchAgents/com.apple.homed.plist

INSTALL_PATH="/Library/Apple/usr/lib/libhomeroost.dylib"
SUPPORT_DIR="/Library/Application Support/homeroost"
OVERRIDE_PLIST="${SUPPORT_DIR}/com.apple.homed.plist"
STOCK_PLIST="/System/Library/LaunchAgents/com.apple.homed.plist"
LOADER_PLIST="${HOME}/Library/LaunchAgents/dev.anhpham.homeroost.loader.plist"
UID_NUM="$(id -u)"

if [[ -f "${LOADER_PLIST}" ]]; then
  echo "[homeroost] Removing persistence loader..."
  launchctl bootout "gui/${UID_NUM}" "${LOADER_PLIST}" 2>/dev/null || true
  rm -f "${LOADER_PLIST}"
fi

echo "[homeroost] Restoring stock com.apple.homed..."
launchctl bootout "gui/${UID_NUM}" "${OVERRIDE_PLIST}" 2>/dev/null || true
launchctl bootout "gui/${UID_NUM}" "${STOCK_PLIST}" 2>/dev/null || true
sleep 1
launchctl bootstrap "gui/${UID_NUM}" "${STOCK_PLIST}"
launchctl kickstart -k "gui/${UID_NUM}/com.apple.homed"

echo "[homeroost] Removing installed files..."
sudo rm -f "${INSTALL_PATH}"
sudo rm -rf "${SUPPORT_DIR}"

echo "[homeroost] Stock com.apple.homed restored."
