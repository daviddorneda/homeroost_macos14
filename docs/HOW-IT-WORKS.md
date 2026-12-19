# 🧩 How it works

macOS already contains the code that runs a home hub. It stays off because a Mac does not report itself as a device that can be one.

1. `install.sh` starts Apple's home service, `homed`, from a copy of its launch settings. The copy also loads `libhomeroost.dylib`.
2. The library checks that it is inside `homed` and that the kill switch is off. Otherwise it does nothing.
3. Once the HomeKit framework has loaded, the library replaces a small set of Objective-C methods while the service runs. This Mac then reports that it can be a hub. Other devices are still reported as they are.
4. For a home you own that has no hub, the library adds this Mac as a hub candidate. Apple's own code does the rest.

No Apple file is changed on disk. With the default install, a reboot brings back the normal service.

## Persisted mode & post-reboot behavior

By default, HomeRoost only injects an in-memory `HMDResidentDevice`. Because HH2 clients check `[resident hf_linkedAccessory]` and `rawCapabilities` from CloudKit/CoreData, unmodified clients may display a `?` icon, "No Response", or "Software Update Required".

When `HOMEROOST_PERSIST_RESIDENT_HOME_UUID=<UUID|ALL>` is set, HomeRoost writes a linked `MKFResident` + `MKFAppleMediaAccessory` pair through Apple's own `materializeOrCreate*` helpers so CloudKit syncs full capabilities to unmodified clients. On Mac mini M2 (`15.8.1`), stock `homed` continued acting as primary resident across a reboot even without `libhomeroost.dylib` loaded. Remove these records cleanly with `./scripts/uninstall.sh --clean-persisted`.

## Why SIP must be off (at least for setup)

`homed` is part of macOS. With SIP on, macOS does not load outside libraries into it. Whether SIP can be turned back on permanently after one-time persistence is currently being tested (see the README roadmap).

## Where to look

| Path | What it holds |
| :--- | :--- |
| `src/homeroost.m` | The library (26 Objective-C runtime hooks) |
| `tests/test_shim.m` | The 7-scenario test harness |
| `mac-app/` | Native universal SwiftUI app + `.dmg` packaging script |
| `scripts/` | Install, status, backup, restore, uninstall |
