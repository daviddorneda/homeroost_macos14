import AppKit
import SwiftUI

struct SystemInfo {
    var osVersion: String = "Unknown"
    var arch: String = "Unknown"
    var model: String = "Unknown"
    var sipEnabled: Bool? = nil
    var sipRaw: String = "Checking..."
    var dylibInstalled: Bool = false
    var persistInstalled: Bool = false
}

@MainActor
final class HomeRoostViewModel: ObservableObject {
    @Published var info = SystemInfo()
    @Published var output: String = ""
    @Published var persistOnReboot: Bool = false
    @Published var isBusy: Bool = false

    init() {
        refresh()
    }

    private func resourceURL(_ subpath: String) -> URL? {
        guard let res = Bundle.main.resourceURL else { return nil }
        let url = res.appendingPathComponent(subpath)
        return FileManager.default.fileExists(atPath: url.path) ? url : nil
    }

    private func runShell(_ cmd: String) -> (status: Int32, text: String) {
        let task = Process()
        let pipe = Pipe()
        task.executableURL = URL(fileURLWithPath: "/bin/bash")
        task.arguments = ["-lc", cmd]
        task.standardOutput = pipe
        task.standardError = pipe
        do {
            try task.run()
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            task.waitUntilExit()
            return (task.terminationStatus, String(data: data, encoding: .utf8) ?? "")
        } catch {
            return (-1, error.localizedDescription)
        }
    }

    private func shellQuote(_ s: String) -> String {
        "'" + s.replacingOccurrences(of: "'", with: "'\\''") + "'"
    }

    func refresh() {
        var next = SystemInfo()
        next.osVersion = runShell("sw_vers -productVersion").text.trimmingCharacters(in: .whitespacesAndNewlines)
        next.arch = runShell("uname -m").text.trimmingCharacters(in: .whitespacesAndNewlines)
        next.model = runShell("sysctl -n hw.model").text.trimmingCharacters(in: .whitespacesAndNewlines)

        let sip = runShell("/usr/bin/csrutil status").text.trimmingCharacters(in: .whitespacesAndNewlines)
        next.sipRaw = sip
        if sip.localizedCaseInsensitiveContains("disabled") {
            next.sipEnabled = false
        } else if sip.localizedCaseInsensitiveContains("enabled") {
            next.sipEnabled = true
        } else {
            next.sipEnabled = nil
        }

        next.dylibInstalled = FileManager.default.fileExists(atPath: "/Library/Apple/usr/lib/libhomeroost.dylib")
        let loaderPath = (NSHomeDirectory() as NSString).appendingPathComponent("Library/LaunchAgents/dev.anhpham.homeroost.loader.plist")
        next.persistInstalled = FileManager.default.fileExists(atPath: loaderPath)
        info = next

        if let statusScript = resourceURL("scripts/status.sh") {
            let res = runShell("/bin/bash \(shellQuote(statusScript.path))")
            output = res.text
        } else {
            output = "Bundled scripts/status.sh not found."
        }
    }

    func runAction(title: String, admin: Bool, scriptName: String, extraArgs: [String] = []) {
        guard let scriptURL = resourceURL("scripts/\(scriptName)") else {
            output = "Missing bundled script: \(scriptName)"
            return
        }
        isBusy = true
        output = "[\(title)] Running...\n"

        var parts = ["/bin/bash", shellQuote(scriptURL.path)]
        for a in extraArgs {
            parts.append(shellQuote(a))
        }
        let command = parts.joined(separator: " ")

        let useAdmin = admin
        let actionTitle = title
        Task {
            let res = await Task.detached(priority: .userInitiated) { () -> (Int32, String) in
                let task = Process()
                let pipe = Pipe()
                if useAdmin {
                    let escaped = command
                        .replacingOccurrences(of: "\\", with: "\\\\")
                        .replacingOccurrences(of: "\"", with: "\\\"")
                    task.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
                    task.arguments = ["-e", "do shell script \"\(escaped)\" with administrator privileges"]
                } else {
                    task.executableURL = URL(fileURLWithPath: "/bin/bash")
                    task.arguments = ["-lc", command]
                }
                task.standardOutput = pipe
                task.standardError = pipe
                do {
                    try task.run()
                    let data = pipe.fileHandleForReading.readDataToEndOfFile()
                    task.waitUntilExit()
                    return (task.terminationStatus, String(data: data, encoding: .utf8) ?? "")
                } catch {
                    return (-1, error.localizedDescription)
                }
            }.value
            self.isBusy = false
            self.output = "[\(actionTitle)] exit=\(res.0)\n\n\(res.1)"
            self.refresh()
        }
    }

    func installHub() {
        guard let dylibURL = resourceURL("libhomeroost.dylib") else {
            output = "Missing bundled libhomeroost.dylib"
            return
        }
        var args: [String] = []
        if persistOnReboot {
            args.append("--persist")
        }
        args.append(dylibURL.path)
        runAction(title: "Install HomeRoost", admin: true, scriptName: "install.sh", extraArgs: args)
    }
}

struct ContentView: View {
    @StateObject private var vm = HomeRoostViewModel()

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("HomeRoost")
                        .font(.largeTitle.bold())
                    Text("Use an always-on spare Mac as an Apple Home hub")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button("Refresh Status") {
                    vm.refresh()
                }
                .disabled(vm.isBusy)
            }

            GroupBox("This Mac") {
                Grid(alignment: .leading, horizontalSpacing: 16, verticalSpacing: 6) {
                    GridRow {
                        Text("Model / Arch").foregroundStyle(.secondary)
                        Text("\(vm.info.model) (\(vm.info.arch))")
                    }
                    GridRow {
                        Text("macOS").foregroundStyle(.secondary)
                        Text(vm.info.osVersion)
                    }
                    GridRow {
                        Text("SIP Status").foregroundStyle(.secondary)
                        HStack(spacing: 6) {
                            Image(systemName: vm.info.sipEnabled == false ? "lock.open.fill" : "lock.fill")
                                .foregroundStyle(vm.info.sipEnabled == false ? .orange : .green)
                            Text(vm.info.sipRaw)
                        }
                    }
                    GridRow {
                        Text("Hub Library").foregroundStyle(.secondary)
                        Text(vm.info.dylibInstalled ? "Installed (/Library/Apple/usr/lib/libhomeroost.dylib)" : "Not installed")
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(6)
            }

            if vm.info.sipEnabled != false {
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(.orange)
                    Text("System Integrity Protection (SIP) is enabled on this Mac. HomeRoost requires SIP off on the hub Mac and will not attempt to modify com.apple.homed while SIP is enabled. You can still use this Mac as an Apple Home client.")
                        .font(.callout)
                }
                .padding(10)
                .background(Color.orange.opacity(0.12))
                .clipShape(RoundedRectangle(cornerRadius: 8))
            }

            HStack(spacing: 12) {
                Toggle("Restart after reboot (--persist)", isOn: $vm.persistOnReboot)
                    .disabled(vm.info.sipEnabled != false || vm.isBusy)
                Spacer()
                Button("Back Up") {
                    vm.runAction(title: "Back Up", admin: false, scriptName: "backup.sh")
                }
                .disabled(vm.isBusy)

                Button("Uninstall", role: .destructive) {
                    vm.runAction(title: "Uninstall", admin: true, scriptName: "uninstall.sh")
                }
                .disabled(vm.isBusy || !vm.info.dylibInstalled)

                Button("Install Hub") {
                    vm.installHub()
                }
                .buttonStyle(.borderedProminent)
                .disabled(vm.isBusy || vm.info.sipEnabled != false)
            }

            GroupBox("Status & Output") {
                ScrollView {
                    Text(vm.output.isEmpty ? "No output yet." : vm.output)
                        .font(.system(.caption, design: .monospaced))
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(6)
                }
                .frame(minHeight: 190)
            }

            HStack {
                Text("Unsigned / ad-hoc signed build. Tested on macOS 15.8.x.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                if let url = URL(string: "https://github.com/phuanh004/homeroost") {
                    Link("GitHub", destination: url)
                        .font(.caption)
                }
            }
        }
        .padding(18)
        .frame(minWidth: 660, minHeight: 490)
    }
}

@main
struct HomeRoostApp: App {
    var body: some Scene {
        WindowGroup("HomeRoost") {
            ContentView()
        }
        .windowResizability(.contentSize)
    }
}
