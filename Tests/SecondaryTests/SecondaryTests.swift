import AppKit
import Shared
import Testing
@testable import Secondary

/// Works on throwaway apps in a temporary folder.
final class SecondaryTests {
    let library: Library
    let icon = NSImage(size: NSSize(width: 64, height: 64), flipped: false) { square in
        NSColor.systemOrange.setFill()
        NSBezierPath(ovalIn: square).fill()
        return true
    }

    init() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        library = Library(folder: folder, launcher: URL(fileURLWithPath: "/usr/bin/true"))
    }

    deinit { try? FileManager.default.removeItem(at: library.folder) }

    private func fakeApp(_ name: String, framework: String) throws -> URL {
        let app = library.folder.appendingPathComponent("\(name).app")
        let resources = app.appendingPathComponent("Contents/Frameworks/\(framework).framework/Resources")
        try FileManager.default.createDirectory(at: resources, withIntermediateDirectories: true)
        try Data().write(to: resources.appendingPathComponent("icudtl.dat"))
        try (["CFBundleIdentifier": "test.\(name)"] as NSDictionary)
            .write(to: app.appendingPathComponent("Contents/Info.plist"))
        return app
    }

    private func makeSecondApp(_ name: String) throws -> SecondApp {
        try library.make(name, from: Original(fakeApp("Chat", framework: "Electron Framework")), icon: icon)
        return try #require(library.apps().first { $0.name == name })
    }

    @Test func refusesAppsItCannotSeparate() throws {
        #expect(throws: Problem.self) { try Original(URL(fileURLWithPath: "/etc/hosts")) }
        #expect(throws: Problem.self) { try Original(URL(fileURLWithPath: "/System/Applications/Calculator.app")) }
        #expect(throws: Problem.self) { try Original(self.fakeApp("Recorder", framework: "Chromium Embedded Framework")) }
        let second = try library.url(of: makeSecondApp("Work"))
        #expect(throws: Problem.self) { try Original(second) }
    }

    @Test func makesASignedApp() throws {
        let app = try makeSecondApp("Work")
        #expect(app.originalID == "test.Chat")
        #expect(NSImage(contentsOf: library.url(of: app).appendingPathComponent("Contents/Resources/AppIcon.icns")) != nil)

        var code: SecStaticCode?
        SecStaticCodeCreateWithPath(library.url(of: app) as CFURL, [], &code)
        #expect(SecStaticCodeCheckValidity(try #require(code), [], nil) == errSecSuccess)
    }

    @Test func neverReplacesAnotherApp() throws {
        let original = try Original(fakeApp("Chat", framework: "Electron Framework"))
        let app = try makeSecondApp("Chat Secondary")
        #expect(library.freeName(for: original) == "Chat Secondary 2")
        for name in ["Chat", "chat secondary", "", ".hidden", "a/b"] {
            #expect(throws: Problem.self) { try self.library.make(name, from: original, icon: self.icon) }
        }
        #expect(throws: Problem.self) { try self.library.change(app, name: "Chat", icon: self.icon) }
        #expect(library.apps() == [app])
    }

    @Test func renamingKeepsTheAccount() throws {
        let app = try makeSecondApp("Work")
        for name in ["Office", "office"] {
            try library.change(#require(library.apps().first), name: name, icon: icon)
            #expect(library.apps().map(\.name) == [name])
            #expect(library.apps().map(\.data) == [app.data])
        }

        let renamedInFinder = library.folder.appendingPathComponent("Home.app")
        try FileManager.default.moveItem(at: library.url(of: library.apps()[0]), to: renamedInFinder)
        #expect(library.apps().map { library.url(of: $0).lastPathComponent } == ["Home.app"])
    }

    @Test func ignoresAppsWithSomeoneElsesDataFolder() throws {
        let app = try library.url(of: makeSecondApp("Work"))
        let file = app.appendingPathComponent("Contents/Info.plist")
        let info = try #require(NSMutableDictionary(contentsOf: file))
        for id in ["", "..", SecondApp.idPrefix + "/../../..", "com.example.other"] {
            info["CFBundleIdentifier"] = id
            try info.write(to: file)
            #expect(SecondApp(at: app) == nil)
        }
    }

    @Test func tintingChangesTheColorOnly() throws {
        let tinted = try #require(Icon.tinted(icon, .systemBlue).representations.first as? NSBitmapImageRep)
        let middle = try #require(tinted.colorAt(x: 512, y: 512))
        #expect(middle.blueComponent > middle.redComponent)
        #expect(tinted.colorAt(x: 5, y: 5)?.alphaComponent == 0)
    }
}
