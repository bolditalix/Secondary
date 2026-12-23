import AppKit
import Shared

/// The second apps in a folder.
struct Library {
    var folder = URL(fileURLWithPath: "/Applications")
    var launcher = Bundle.main.bundleURL.appendingPathComponent("Contents/MacOS/Launcher")

    func apps() -> [SecondApp] {
        let names = (try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? []
        return names.filter { $0.hasSuffix(".app") }
            .compactMap { SecondApp(at: folder.appendingPathComponent($0)) }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    func url(of app: SecondApp) -> URL { url(named: app.name) }

    /// "Claude Secondary", then "Claude Secondary 2" and so on.
    func freeName(for original: Original) -> String {
        let base = "\(original.name) Secondary"
        var name = base
        var number = 2
        while isTaken(name) {
            name = "\(base) \(number)"
            number += 1
        }
        return name
    }

    func make(_ name: String, from original: Original, icon: NSImage) throws {
        try check(name)
        let app = SecondApp(id: SecondApp.idPrefix + UUID().uuidString.lowercased(), name: name,
                            originalID: original.id, originalPath: original.url.path)
        try build(app, icon: icon) { try FileManager.default.moveItem(at: $0, to: url(of: app)) }
    }

    func change(_ app: SecondApp, name: String, icon: NSImage) throws {
        if name.lowercased() != app.name.lowercased() { try check(name) }
        let changed = SecondApp(id: app.id, name: name, originalID: app.originalID, originalPath: app.originalPath)
        try build(changed, icon: icon) {
            _ = try FileManager.default.replaceItemAt(url(of: app), withItemAt: $0)
            if name != app.name { try FileManager.default.moveItem(at: url(of: app), to: url(of: changed)) }
        }
    }

    func remove(_ app: SecondApp) throws {
        if app.process != nil { throw Problem("Quit \(app.name) first.") }
        try FileManager.default.trashItem(at: url(of: app), resultingItemURL: nil)
        // A copy made in Finder uses the same data.
        let isShared = apps().contains { $0.id == app.id }
        if !isShared, FileManager.default.fileExists(atPath: app.data.path) {
            try FileManager.default.trashItem(at: app.data, resultingItemURL: nil)
        }
    }

    private func url(named name: String) -> URL { folder.appendingPathComponent("\(name).app") }

    private func isTaken(_ name: String) -> Bool {
        FileManager.default.fileExists(atPath: url(named: name).path)
    }

    private func check(_ name: String) throws {
        if name.isEmpty || name.hasPrefix(".") || name.contains("/") || name.contains(":") {
            throw Problem("That name can’t be used.")
        }
        if isTaken(name) { throw Problem("There’s already an app called \(name).") }
    }

    /// Builds the app in a temporary folder, so a failure leaves nothing half made.
    private func build(_ app: SecondApp, icon: NSImage, install: (URL) throws -> Void) throws {
        let files = FileManager.default
        let workspace = try files.url(for: .itemReplacementDirectory, in: .userDomainMask,
                                      appropriateFor: folder, create: true)
        defer { try? files.removeItem(at: workspace) }
        let bundle = workspace.appendingPathComponent("\(app.name).app")
        let programs = bundle.appendingPathComponent("Contents/MacOS")
        let resources = bundle.appendingPathComponent("Contents/Resources")
        try files.createDirectory(at: programs, withIntermediateDirectories: true)
        try files.createDirectory(at: resources, withIntermediateDirectories: true)

        // Copying the file would also copy the mark macOS puts on downloads, which blocks the new app.
        let program = programs.appendingPathComponent("Launcher")
        try Data(contentsOf: launcher).write(to: program)
        try files.setAttributes([.posixPermissions: 0o755], ofItemAtPath: program.path)
        try Icon.write(icon, to: resources.appendingPathComponent("AppIcon.icns"))

        let info: NSDictionary = [
            "CFBundleExecutable": "Launcher",
            "CFBundleIconFile": "AppIcon",
            "CFBundleIdentifier": app.id,
            "CFBundleName": app.name,
            "CFBundlePackageType": "APPL",
            "SecondaryOriginalID": app.originalID,
            "SecondaryOriginalPath": app.originalPath,
        ]
        try info.write(to: bundle.appendingPathComponent("Contents/Info.plist"))

        let codesign = try Process.run(URL(fileURLWithPath: "/usr/bin/codesign"),
                                       arguments: ["--force", "--sign", "-", bundle.path])
        codesign.waitUntilExit()
        if codesign.terminationStatus != 0 { throw Problem("The new app couldn’t be signed.") }
        try install(bundle)
    }
}
