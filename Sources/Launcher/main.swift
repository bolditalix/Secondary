// The program inside every app Secondary makes.
//
// macOS opens it as an app with its own name and icon. It then turns into the original
// app with execv, which keeps the same process, and so the same place in the Dock.

import AppKit
import Shared

func stop(_ title: String, _ detail: String) -> Never {
    NSApplication.shared.setActivationPolicy(.regular)
    NSApp.activate(ignoringOtherApps: true)
    let alert = NSAlert()
    alert.messageText = title
    alert.informativeText = detail
    alert.runModal()
    exit(1)
}

func show(_ process: pid_t) {
    guard let running = NSRunningApplication(processIdentifier: process) else { return }
    NSApplication.shared.finishLaunching()
    NSApp.activate(ignoringOtherApps: true)
    if #available(macOS 14, *) { NSApp.yieldActivation(to: running) }

    // What a click in the Dock sends, so an app without windows opens one.
    let reopen = NSAppleEventDescriptor(
        eventClass: AEEventClass(kCoreEventClass), eventID: AEEventID(kAEReopenApplication),
        targetDescriptor: NSAppleEventDescriptor(processIdentifier: process),
        returnID: AEReturnID(kAutoGenerateReturnID), transactionID: AETransactionID(kAnyTransactionID))
    _ = try? reopen.sendEvent(options: .noReply, timeout: 1)

    // Switching apps takes a moment and the first request can be ignored.
    for _ in 0..<20 where !running.isActive {
        running.activate(options: .activateAllWindows)
        RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.1))
    }
}

guard let app = SecondApp(at: Bundle.main.bundleURL) else {
    stop("This app is damaged", "Make it again with Secondary.")
}
if let process = app.process {
    show(process)
    exit(0)
}
guard let original = app.original.flatMap(Bundle.init(url:)), let program = original.executablePath else {
    stop("\(app.name) can’t find the original app",
         "Put it back in your Applications folder, then open \(app.name) again.")
}
do {
    try FileManager.default.createDirectory(at: app.data, withIntermediateDirectories: true)
    try app.saveProcess()
} catch {
    stop("\(app.name) can’t use its data folder", error.localizedDescription)
}

// macOS sets these when it opens the original, so do the same.
for (name, value) in original.infoDictionary?["LSEnvironment"] as? [String: String] ?? [:] {
    setenv(name, value, 1)
}
execv(program, [strdup(program), strdup("--user-data-dir=\(app.data.path)"), nil])
stop("\(app.name) couldn’t open", String(cString: strerror(errno)))
