#!/usr/bin/env bash
set -euo pipefail

# Build universal HomeRoost.app (arm64 + x86_64) and package build/HomeRoost.dmg.
# Requires Xcode Command Line Tools on macOS 15+ and a built build/libhomeroost.dylib.

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BUILD_DIR="${ROOT}/build"
APP_DIR="${BUILD_DIR}/HomeRoost.app"
DMG_PATH="${BUILD_DIR}/HomeRoost.dmg"
STAGE_DIR="${BUILD_DIR}/dmg-stage"
SDK="$(xcrun --show-sdk-path)"

if [[ ! -f "${BUILD_DIR}/libhomeroost.dylib" ]]; then
  echo "ERROR: ${BUILD_DIR}/libhomeroost.dylib not found. Run 'make universal' first." >&2
  exit 1
fi

rm -rf "${APP_DIR}" "${DMG_PATH}" "${STAGE_DIR}"
mkdir -p "${APP_DIR}/Contents/MacOS" "${APP_DIR}/Contents/Resources/scripts"

echo "[mac-app] Compiling arm64..."
xcrun swiftc -O -parse-as-library -target arm64-apple-macosx15.0 -sdk "${SDK}" \
  -o "${BUILD_DIR}/HomeRoost_arm64" \
  "${ROOT}/mac-app/HomeRoostApp.swift"

echo "[mac-app] Compiling x86_64..."
xcrun swiftc -O -parse-as-library -target x86_64-apple-macosx15.0 -sdk "${SDK}" \
  -o "${BUILD_DIR}/HomeRoost_x86_64" \
  "${ROOT}/mac-app/HomeRoostApp.swift"

echo "[mac-app] Creating universal binary..."
lipo -create -output "${APP_DIR}/Contents/MacOS/HomeRoost" \
  "${BUILD_DIR}/HomeRoost_arm64" "${BUILD_DIR}/HomeRoost_x86_64"
rm -f "${BUILD_DIR}/HomeRoost_arm64" "${BUILD_DIR}/HomeRoost_x86_64"

cp "${ROOT}/mac-app/Info.plist" "${APP_DIR}/Contents/Info.plist"
cp "${BUILD_DIR}/libhomeroost.dylib" "${APP_DIR}/Contents/Resources/libhomeroost.dylib"
cp "${ROOT}/scripts/"*.sh "${APP_DIR}/Contents/Resources/scripts/"
chmod +x "${APP_DIR}/Contents/Resources/scripts/"*.sh

echo "[mac-app] Ad-hoc signing ${APP_DIR}..."
codesign --force --deep --sign - --timestamp=none "${APP_DIR}"

echo "[mac-app] Packaging ${DMG_PATH}..."
mkdir -p "${STAGE_DIR}"
cp -R "${APP_DIR}" "${STAGE_DIR}/HomeRoost.app"
ln -s /Applications "${STAGE_DIR}/Applications"
hdiutil create -volname "HomeRoost" -srcfolder "${STAGE_DIR}" -ov -format UDZO "${DMG_PATH}" >/dev/null
rm -rf "${STAGE_DIR}"

echo "[mac-app] Built ${DMG_PATH}"
ls -lh "${DMG_PATH}"
