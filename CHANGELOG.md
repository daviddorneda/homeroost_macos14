# 📝 Changelog

## Unreleased

- Fixed StatusKit `Failed to create state domain data from record` error by default with a 1-byte empty OPACK `ddp` payload (opt out via `HOMEROOST_DISABLE_DDP_FIX=1`).
- Added opt-in CoreData/CloudKit persistence (`HOMEROOST_PERSIST_RESIDENT_HOME_UUID`) and reversal (`HOMEROOST_REMOVE_PERSISTED_HOME_UUID`, `scripts/uninstall.sh --clean-persisted`) linking `MKFResident` and `MKFAppleMediaAccessory` so unmodified macOS 26 clients show the hub as reachable with the Apple TV icon (`hasCapableResident = YES`, no `"Software Update Required"`, no `"No Response"`).
- Verified live on Mac mini M2 (`15.8.1`) that once persisted, stock unmodified `homed` stayed primary resident across a full reboot without loading `libhomeroost.dylib`.
- Added opt-in A/B environment variables `HOMEROOST_SPOOF_VERSION` and `HOMEROOST_HK_VERSION`.
- Added native universal SwiftUI Mac app source and packaging script (`mac-app/` → `build/HomeRoost.dmg`).
- Replaced the `python3` plist edit in `scripts/install.sh` with `/usr/libexec/PlistBuddy` + `plutil -lint`.
- Expanded test suite to 7/7 scenarios (231/231 assertions).
- Corrected tested x86_64 machine description from Intel to AMD Ryzen 7 4800HS Hackintosh.
- First public version: the library, tests, scripts and docs.
