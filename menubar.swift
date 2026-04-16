import AppKit
import Foundation

let configURL = FileManager.default.homeDirectoryForCurrentUser
    .appendingPathComponent(".break_reminder_interval")

func loadInterval() -> Int {
    if let s = try? String(contentsOf: configURL, encoding: .utf8),
       let n = Int(s.trimmingCharacters(in: .whitespacesAndNewlines)), n > 0 {
        return n
    }
    return 45
}

func saveInterval(_ mins: Int) {
    try? "\(mins)".write(to: configURL, atomically: true, encoding: .utf8)
}

func osNotify(_ msg: String) {
    let t = Process()
    t.launchPath = "/usr/bin/osascript"
    t.arguments = ["-e", "display notification \"\(msg)\" with title \"Break Reminder\""]
    try? t.run()
}

class AppDelegate: NSObject, NSApplicationDelegate {
    var statusItem: NSStatusItem!
    var timer: Timer!
    var lastBreak = Date()
    var isBreaking = false
    var intervalMins: Int = loadInterval()

    let pythonPath: String
    let scriptPath: String

    override init() {
        pythonPath = ProcessInfo.processInfo.environment["PYTHON_PATH"]
            ?? "/usr/bin/python3"
        scriptPath = ProcessInfo.processInfo.environment["SCRIPT_PATH"]
            ?? URL(fileURLWithPath: CommandLine.arguments[0])
                .deletingLastPathComponent()
                .appendingPathComponent("break_reminder.py").path
        super.init()
    }

    func applicationDidFinishLaunching(_ n: Notification) {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        statusItem.button?.title = "👀 \(intervalMins)m"

        let menu = NSMenu()
        menu.addItem(menuItem("Set Interval…",   #selector(setInterval)))
        menu.addItem(.separator())
        menu.addItem(menuItem("Take Break Now",  #selector(takeBreak)))
        menu.addItem(menuItem("Skip Next Break", #selector(skipBreak)))
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Quit",
                                action: #selector(NSApplication.terminate(_:)),
                                keyEquivalent: "q"))
        statusItem.menu = menu

        timer = Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { [weak self] _ in
            self?.tick()
        }

        osNotify("Break Reminder started — you'll be nudged every \(intervalMins) minutes.")
    }

    func menuItem(_ title: String, _ sel: Selector) -> NSMenuItem {
        let i = NSMenuItem(title: title, action: sel, keyEquivalent: "")
        i.target = self
        return i
    }

    // Called on main thread by Timer
    func tick() {
        guard !isBreaking else { return }
        let elapsed = Date().timeIntervalSince(lastBreak)
        let interval = TimeInterval(intervalMins * 60)
        if elapsed >= interval {
            isBreaking = true
            DispatchQueue.global().async { self.runBreakProcess() }
        } else {
            statusItem.button?.title = "👀 \(Int((interval - elapsed) / 60))m"
        }
    }

    // Always called on a background thread
    func runBreakProcess() {
        DispatchQueue.main.async {
            self.statusItem.button?.title = "👀 Break!"
            osNotify("Time for a 45-second eye break!")
        }
        let t = Process()
        t.launchPath = pythonPath
        t.arguments = [scriptPath, "--break"]
        try? t.run()
        t.waitUntilExit()
        DispatchQueue.main.async {
            self.lastBreak = Date()
            self.isBreaking = false
            self.statusItem.button?.title = "👀 \(self.intervalMins)m"
        }
    }

    @objc func takeBreak() {
        guard !isBreaking else { return }
        isBreaking = true
        DispatchQueue.global().async { self.runBreakProcess() }
    }

    @objc func skipBreak() {
        lastBreak = Date()
        statusItem.button?.title = "👀 \(intervalMins)m"
    }

    @objc func setInterval() {
        let alert = NSAlert()
        alert.messageText = "Set Break Interval"
        alert.informativeText = "Remind me every … minutes:"
        alert.addButton(withTitle: "OK")
        alert.addButton(withTitle: "Cancel")

        let field = NSTextField(frame: NSRect(x: 0, y: 0, width: 120, height: 24))
        field.stringValue = "\(intervalMins)"
        alert.accessoryView = field
        alert.window.initialFirstResponder = field

        NSApp.activate(ignoringOtherApps: true)
        if alert.runModal() == .alertFirstButtonReturn,
           let mins = Int(field.stringValue), mins > 0 {
            intervalMins = mins
            lastBreak = Date()
            statusItem.button?.title = "👀 \(mins)m"
            saveInterval(mins)
        }
    }
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let delegate = AppDelegate()
app.delegate = delegate
app.run()
