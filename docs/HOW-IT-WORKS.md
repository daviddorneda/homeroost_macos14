# 🧩 How it works

macOS already contains the code that runs a home hub. It stays off because a Mac does not report itself as a device that can be one.

1. `install.sh` starts Apple's home service, `homed`, from a copy of its launch settings. The copy also loads `libhomeroost.dylib`.
2. The library checks that it is inside `homed` and that the kill switch is off. Otherwise it does nothing.
3. Once the HomeKit framework has loaded, the library replaces a small set of Objective-C methods while the service runs. This Mac then reports that it can be a hub. Other devices are still reported as they are.
4. For a home you own that has no hub, the library adds this Mac as a hub candidate. Apple's own code does the rest.

No Apple file is changed on disk. With the default install, a reboot brings back the normal service.

## Why SIP must be off

`homed` is part of macOS. With SIP on, macOS does not load outside libraries into it. We have not found a way around this with SIP on.

## Where to look

| Path | What it holds |
| :--- | :--- |
| `src/homeroost.m` | The library |
| `tests/test_shim.m` | The tests |
| `scripts/` | Install, status, backup, restore, uninstall |
