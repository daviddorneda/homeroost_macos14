#!/usr/bin/env bash
set -euo pipefail

# Restore a homeroost backup created by backup.sh.
# Usage: ./restore.sh [--dry-run] [--with-defaults] <backup-dir>

DRY_RUN=0
WITH_DEFAULTS=0
BACKUP_DIR=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --dry-run) DRY_RUN=1; shift ;;
    --with-defaults) WITH_DEFAULTS=1; shift ;;
    -h|--help)
      echo "Usage: $0 [--dry-run] [--with-defaults] <backup-dir>"
      exit 0
      ;;
    *)
      BACKUP_DIR="$1"
      shift
      ;;
  esac
done

if [[ -z "$BACKUP_DIR" || ! -d "$BACKUP_DIR" ]]; then
  echo "ERROR: valid <backup-dir> required" >&2
  exit 1
fi

if [[ -f "${BACKUP_DIR}/SHA256SUMS" ]]; then
  echo "[homeroost] Verifying backup checksums..."
  (cd "${BACKUP_DIR}" && shasum -a 256 -c SHA256SUMS >/dev/null)
fi

DYLIB_BAK="${BACKUP_DIR}/dylib/libhomeroost.dylib"
OVERRIDE_BAK="${BACKUP_DIR}/support/com.apple.homed.plist"
RELOAD_BAK="${BACKUP_DIR}/support/reload_homed.sh"
LOADER_BAK="${BACKUP_DIR}/launchagents/dev.anhpham.homeroost.loader.plist"
DEFAULTS_BAK="${BACKUP_DIR}/com.apple.homed.defaults.plist"

INSTALL_PATH="/Library/Apple/usr/lib/libhomeroost.dylib"
SUPPORT_DIR="/Library/Application Support/homeroost"
OVERRIDE_PLIST="${SUPPORT_DIR}/com.apple.homed.plist"
STOCK_PLIST="/System/Library/LaunchAgents/com.apple.homed.plist"
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/target-user.sh"
resolve_target_user
UID_NUM="${TARGET_UID}"
LOADER_PLIST="${TARGET_HOME}/Library/LaunchAgents/dev.anhpham.homeroost.loader.plist"

if [[ "$DRY_RUN" -eq 1 ]]; then
  echo "[homeroost] DRY-RUN: would restore from ${BACKUP_DIR}:"
  [[ -f "$DYLIB_BAK" ]] && echo "  - ${DYLIB_BAK} -> ${INSTALL_PATH}" || echo "  - (no dylib in backup; would restore stock homed)"
  [[ -f "$OVERRIDE_BAK" ]] && echo "  - ${OVERRIDE_BAK} -> ${OVERRIDE_PLIST}"
  [[ -f "$RELOAD_BAK" ]] && echo "  - ${RELOAD_BAK} -> ${SUPPORT_DIR}/reload_homed.sh"
  [[ -f "$LOADER_BAK" ]] && echo "  - ${LOADER_BAK} -> ${LOADER_PLIST}"
  [[ "$WITH_DEFAULTS" -eq 1 && -f "$DEFAULTS_BAK" ]] && echo "  - defaults import com.apple.homed ${DEFAULTS_BAK}"
  exit 0
fi

if [[ ! -f "$DYLIB_BAK" || ! -f "$OVERRIDE_BAK" ]]; then
  echo "[homeroost] Backup has no active shim; restoring stock com.apple.homed..."
  launchctl bootout "gui/${UID_NUM}" "${OVERRIDE_PLIST}" 2>/dev/null || true
  launchctl bootout "gui/${UID_NUM}" "${STOCK_PLIST}" 2>/dev/null || true
  sleep 1
  launchctl bootstrap "gui/${UID_NUM}" "${STOCK_PLIST}"
  launchctl kickstart -k "gui/${UID_NUM}/com.apple.homed"
else
  echo "[homeroost] Restoring dylib and LaunchAgent override..."
  sudo mkdir -p "/Library/Apple/usr/lib" "${SUPPORT_DIR}"
  sudo install -m 0755 -o root -g wheel "${DYLIB_BAK}" "${INSTALL_PATH}"
  sudo codesign -f -s - --timestamp=none "${INSTALL_PATH}"
  sudo install -m 0644 -o root -g wheel "${OVERRIDE_BAK}" "${OVERRIDE_PLIST}"

  if [[ -f "$RELOAD_BAK" ]]; then
    sudo install -m 0755 -o root -g wheel "${RELOAD_BAK}" "${SUPPORT_DIR}/reload_homed.sh"
  fi
  if [[ -f "$LOADER_BAK" ]]; then
    as_target_user mkdir -p "${TARGET_HOME}/Library/LaunchAgents"
    as_target_user install -m 0644 "$LOADER_BAK" "$LOADER_PLIST"
    launchctl bootout "gui/${UID_NUM}" "${LOADER_PLIST}" 2>/dev/null || true
    launchctl bootstrap "gui/${UID_NUM}" "${LOADER_PLIST}"
  fi

  launchctl bootout "gui/${UID_NUM}" "${STOCK_PLIST}" 2>/dev/null || true
  launchctl bootout "gui/${UID_NUM}" "${OVERRIDE_PLIST}" 2>/dev/null || true
  sleep 1
  launchctl bootstrap "gui/${UID_NUM}" "${OVERRIDE_PLIST}"
  launchctl kickstart -k "gui/${UID_NUM}/com.apple.homed"
fi

if [[ "$WITH_DEFAULTS" -eq 1 && -f "$DEFAULTS_BAK" ]]; then
  echo "[homeroost] Importing com.apple.homed defaults..."
  as_target_user defaults import com.apple.homed "${DEFAULTS_BAK}"
  launchctl kickstart -k "gui/${UID_NUM}/com.apple.homed"
fi

echo "[homeroost] Restore complete. Run status.sh to verify."
