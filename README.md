<p align="center">
  <img src="docs/assets/logo.png" width="160" height="160" alt="HomeRoost logo">
</p>

<h1 align="center">🪺 HomeRoost</h1>

<p align="center">Use an always-on Mac as your Apple Home hub, with remote access and automations.<br>Apple normally requires an Apple TV or HomePod for this.</p>

> [!WARNING]
> **The hub Mac must have System Integrity Protection (SIP) turned off.** That weakens the security of the whole Mac. Use a spare machine, not your main one. Your iPhone, iPad and other Macs stay unmodified.

HomeRoost is an early, independent project. It is not affiliated with or endorsed by Apple, and it is not MFi certified. A macOS update can break it at any time.

## ✨ What it does

- 🏠 **Acts as a home hub.** The Mac becomes the resident hub for homes you own that have no hub.
- 🌍 **Works away from home.** Control accessories from another network.
- ⏰ **Unlocks automations.** The Automation tab appears in the Home app.
- 🤝 **Leaves existing hubs alone.** Homes with an Apple TV or HomePod are skipped by default.
- 🛟 **Easy to undo.** It has a kill switch, backups and an uninstaller.

## 🖼️ Screenshots

Taken on a MacBook Air with SIP on, using a Mac mini as the hub. The device owner's name is hidden.

<p align="center">
  <strong>The Mac mini listed as the home hub</strong><br><br>
  <img src="docs/screenshots/home-hub.png" width="560" alt="Home Settings in the Home app. Under Home Hub it lists a Mac mini with the status Software Update Required.">
</p>

<p align="center">
  <strong>The Automation tab</strong><br><br>
  <img src="docs/screenshots/automation-tab.png" width="560" alt="The Home app on a Mac with the Automation tab open">
</p>

## 🧪 Tested on

| Mac | macOS | Result |
| :--- | :--- | :--- |
| Mac mini M2 | 15.8.1 | Became the primary hub. Remote control and automations worked from another Wi-Fi network. |
| AMD Ryzen 7 4800HS (x86_64 Hackintosh) | 15.8.3 | Loads and passes the tests. Not tested as a live hub. |

No real Intel Mac has been tested yet. These results come from the code before it was renamed to HomeRoost. Other macOS versions are untested. Starting again by itself after a reboot (`--persist`) is also untested.

### ⚠️ Known issue

The Home app on macOS 26 shows the hub as "Software Update Required" instead of "Connected".

## 🚀 Quick start

You need macOS 15.8.x, SIP off on the hub Mac, and Xcode on the Mac that builds it.

```bash
make universal          # build for Intel and Apple Silicon
make test               # run the tests (macOS 15 only)
./scripts/backup.sh     # save the current state
./scripts/install.sh    # install until the next reboot
./scripts/status.sh     # check that it is running
```

To remove it, run `./scripts/uninstall.sh`.

## 📚 Docs

- 📦 [Install](docs/INSTALL.md)
- 🎛️ [Use and settings](docs/USAGE.md)
- 💾 [Back up and restore](docs/BACKUP-RESTORE.md)
- 🧹 [Uninstall](docs/UNINSTALL.md)
- 🩺 [Troubleshooting](docs/TROUBLESHOOTING.md)
- 🧩 [How it works](docs/HOW-IT-WORKS.md)

## 🤝 Contributing

Read [CONTRIBUTING.md](CONTRIBUTING.md) before you open an issue or pull request. AI agents must also follow [AGENTS.md](AGENTS.md). Submissions that skip the rules are closed without review.

Found a security problem? See [SECURITY.md](SECURITY.md).

## 🙏 Credits

- **[Elias Limneos](https://github.com/limneos)** made HomeKit Remote Hub Enabler (`net.limneos.homekithub`), the iOS tweak that first showed this idea. HomeRoost is a separate macOS implementation and includes none of its files.
- **[u/Fantastic-Proposal11](https://www.reddit.com/r/HomeKit/comments/1y9muto/)** showed a Mac mini working as a home hub on Reddit, which inspired this project.

Made by Anh Pham · [anhpham.dev](https://anhpham.dev)

## 📄 License

[Apache-2.0](LICENSE). See [NOTICE](NOTICE).
