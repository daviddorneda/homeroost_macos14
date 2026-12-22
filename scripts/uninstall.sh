#!/usr/bin/env bash
set -euo pipefail

# Uninstall libhomeroost.dylib and restore stock /System/Library/LaunchAgents/com.apple.homed.plist
# Usage: ./uninstall.sh [--clean-persisted]

CLEAN_PERSISTED=0
for arg in "$@"; do
  case "$arg" in
    --clean-persisted) CLEAN_PERSISTED=1 ;;
    -h|--help)
      echo "Usage: $0 [--clean-persisted]"
      exit 0
      ;;
    *)
      echo "ERROR: unknown argument: $arg" >&2
      exit 1
      ;;
  esac
done

INSTALL_PATH="/Library/Apple/usr/lib/libhomeroost.dylib"
SUPPORT_DIR="/Library/Application Support/homeroost"
OVERRIDE_PLIST="${SUPPORT_DIR}/com.apple.homed.plist"
STOCK_PLIST="/System/Library/LaunchAgents/com.apple.homed.plist"
LOADER_PLIST="${HOME}/Library/LaunchAgents/dev.anhpham.homeroost.loader.plist"
UID_NUM="$(id -u)"
# The app runs this script as root; target the logged-in user's session instead.
if [[ "$UID_NUM" -eq 0 ]]; then
  UID_NUM="$(stat -f %u /dev/console)"
  [[ "$UID_NUM" -ne 0 ]] || { echo "ERROR: no user is logged in" >&2; exit 1; }
  HOME="$(dscl . -read "/Users/$(id -un "$UID_NUM")" NFSHomeDirectory | sed 's/^NFSHomeDirectory: //')"
fi

if [[ "$CLEAN_PERSISTED" -eq 1 && -f "${INSTALL_PATH}" && -f "${OVERRIDE_PLIST}" ]]; then
  echo "[homeroost] Cleaning persisted MKFResident / MKFAppleMediaAccessory records across homes..."
  TMP_PLIST="$(mktemp /tmp/com.apple.homed.cleanup.XXXXXX.plist)"
  trap 'rm -f "$TMP_PLIST"' EXIT
  cp "${OVERRIDE_PLIST}" "${TMP_PLIST}"
  PB="/usr/libexec/PlistBuddy"
  "$PB" -c "Delete :EnvironmentVariables:HOMEROOST_PERSIST_RESIDENT_HOME_UUID" "${TMP_PLIST}" 2>/dev/null || true
  "$PB" -c "Delete :EnvironmentVariables:HOMEROOST_REMOVE_PERSISTED_HOME_UUID" "${TMP_PLIST}" 2>/dev/null || true
  "$PB" -c "Add :EnvironmentVariables:HOMEROOST_REMOVE_PERSISTED_HOME_UUID string ALL" "${TMP_PLIST}"
  plutil -lint "${TMP_PLIST}" >/dev/null
  sudo install -m 0644 -o root -g wheel "${TMP_PLIST}" "${OVERRIDE_PLIST}"

  launchctl bootout "gui/${UID_NUM}" "${OVERRIDE_PLIST}" 2>/dev/null || true
  launchctl bootout "gui/${UID_NUM}" "${STOCK_PLIST}" 2>/dev/null || true
  sleep 1
  launchctl bootstrap "gui/${UID_NUM}" "${OVERRIDE_PLIST}"
  launchctl kickstart -k "gui/${UID_NUM}/com.apple.homed"
  echo "[homeroost] Waiting 6s for CoreData/CloudKit deletion to commit..."
  sleep 6
fi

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
