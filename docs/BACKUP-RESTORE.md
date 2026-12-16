# Backup & Restore Guide

`scripts/backup.sh` and `scripts/restore.sh` snapshot and restore your `homeroost` runtime files (`libhomeroost.dylib`, `/Library/Application Support/homeroost/`, `dev.anhpham.homeroost.loader.plist`, and `com.apple.homed` user defaults) with SHA-256 verification.

> **Security note:** Backups export `com.apple.homed` user defaults locally (`~/homeroost-backups/<timestamp>/`). Never commit backup directories to Git.

---

## Backup

### Preview (Dry-Run)
```bash
./scripts/backup.sh --dry-run
```

### Create a Timestamped Backup
```bash
./scripts/backup.sh
# Or specify a custom directory:
./scripts/backup.sh --out ~/my-homeroost-backup
```

Default destination: `~/homeroost-backups/YYYYMMDD-HHMMSS/` containing:
- `dylib/libhomeroost.dylib`
- `support/com.apple.homed.plist` (and `reload_homed.sh` if `--persist` was used)
- `launchagents/dev.anhpham.homeroost.loader.plist` (if `--persist` was used)
- `com.apple.homed.defaults.plist`
- `launchctl_homed.txt`
- `SHA256SUMS`

---

## Restore

### Preview (Dry-Run)
```bash
./scripts/restore.sh --dry-run ~/homeroost-backups/YYYYMMDD-HHMMSS
```

### Restore Shim & LaunchAgent Override
Verifies `SHA256SUMS`, reinstalls `libhomeroost.dylib` and the LaunchAgent plist(s), and restarts `gui/$UID/com.apple.homed`:

```bash
./scripts/restore.sh ~/homeroost-backups/YYYYMMDD-HHMMSS
```

### Also Restore `com.apple.homed` Defaults
Pass `--with-defaults` to also import `com.apple.homed.defaults.plist`:

```bash
./scripts/restore.sh --with-defaults ~/homeroost-backups/YYYYMMDD-HHMMSS
```

*(If a backup was taken while stock `homed` was running without `libhomeroost.dylib`, `restore.sh` cleanly restores stock `/System/Library/LaunchAgents/com.apple.homed.plist`.)*
