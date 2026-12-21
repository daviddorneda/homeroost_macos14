#!/usr/bin/env bash
set -euo pipefail

# Back up the current homeroost installation, LaunchAgent override,
# persistence loader, and com.apple.homed defaults to a timestamped directory.
# Usage: ./backup.sh [--dry-run] [--out <backup-dir>]

DRY_RUN=0
OUT_DIR=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --dry-run) DRY_RUN=1; shift ;;
    --out)
      OUT_DIR="${2:?ERROR: --out requires a directory path}"
      shift 2
      ;;
    -h|--help)
      echo "Usage: $0 [--dry-run] [--out <backup-dir>]"
      exit 0
      ;;
    *)
      echo "ERROR: unknown argument: $1" >&2
      exit 1
      ;;
  esac
done

TS="$(date +%Y%m%d-%H%M%S)"
if [[ -z "$OUT_DIR" ]]; then
  OUT_DIR="${HOME}/homeroost-backups/${TS}"
fi

INSTALL_PATH="/Library/Apple/usr/lib/libhomeroost.dylib"
SUPPORT_DIR="/Library/Application Support/homeroost"
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/target-user.sh"
resolve_target_user
UID_NUM="${TARGET_UID}"
LOADER_PLIST="${TARGET_HOME}/Library/LaunchAgents/dev.anhpham.homeroost.loader.plist"

echo "[homeroost] Backup target: ${OUT_DIR}"
if [[ "$DRY_RUN" -eq 1 ]]; then
  echo "[homeroost] DRY-RUN: would back up:"
  [[ -f "$INSTALL_PATH" ]] && echo "  - ${INSTALL_PATH}" || echo "  - (missing) ${INSTALL_PATH}"
  [[ -d "$SUPPORT_DIR" ]] && echo "  - ${SUPPORT_DIR}/" || echo "  - (missing) ${SUPPORT_DIR}/"
  [[ -f "$LOADER_PLIST" ]] && echo "  - ${LOADER_PLIST}" || echo "  - (not installed) ${LOADER_PLIST}"
  echo "  - defaults export com.apple.homed"
  echo "  - launchctl print gui/${UID_NUM}/com.apple.homed"
  exit 0
fi

mkdir -p "${OUT_DIR}/dylib" "${OUT_DIR}/support" "${OUT_DIR}/launchagents"

if [[ -f "$INSTALL_PATH" ]]; then
  cp -p "$INSTALL_PATH" "${OUT_DIR}/dylib/libhomeroost.dylib"
fi

if [[ -d "$SUPPORT_DIR" ]]; then
  cp -Rp "${SUPPORT_DIR}/." "${OUT_DIR}/support/"
fi

if [[ -f "$LOADER_PLIST" ]]; then
  cp -p "$LOADER_PLIST" "${OUT_DIR}/launchagents/dev.anhpham.homeroost.loader.plist"
fi

defaults export com.apple.homed "${OUT_DIR}/com.apple.homed.defaults.plist" 2>/dev/null || true
launchctl print "gui/${UID_NUM}/com.apple.homed" > "${OUT_DIR}/launchctl_homed.txt" 2>&1 || true

(
  cd "${OUT_DIR}"
  find . -type f ! -name "SHA256SUMS" -print0 | sort -z | xargs -0 shasum -a 256 > SHA256SUMS
)

echo "[homeroost] Backup complete at ${OUT_DIR}"
cat "${OUT_DIR}/SHA256SUMS"
