import Foundation
import Security
import Shared

/// An app to make a second one of.
struct Original {
    let url: URL
    let id: String
    let name: String

    init(_ file: URL) throws {
        url = file.resolvingSymlinksInPath()
        name = url.deletingPathExtension().lastPathComponent
        guard url.pathExtension == "app", let id = Bundle(url: url)?.bundleIdentifier else {
            throw Problem("\(name) isn’t a Mac app.")
        }
        self.id = id
        if SecondApp(at: url) != nil {
            throw Problem("\(name) is already a second app. Use the original.")
        }
        // Chromium can be told where to keep its data. Other apps would share
        // settings and passwords with the original, whatever folder they're given.
        if !Self.isChromium(url) || Self.isSandboxed(url) {
            throw Problem("\(name) can’t keep two accounts apart. Secondary works with apps built on Chromium, such as Chrome and Claude.")
        }
    }

    private static func isChromium(_ app: URL) -> Bool {
        let frameworks = app.appendingPathComponent("Contents/Frameworks")
        let names = (try? FileManager.default.contentsOfDirectory(atPath: frameworks.path)) ?? []
        return names.contains {
            // Apps with only this one use Chromium for part of a window.
            $0 != "Chromium Embedded Framework.framework"
                && FileManager.default.fileExists(atPath: frameworks.appendingPathComponent("\($0)/Resources/icudtl.dat").path)
        }
    }

    /// macOS decides where sandboxed apps keep their data.
    private static func isSandboxed(_ app: URL) -> Bool {
        var code: SecStaticCode?
        var info: CFDictionary?
        guard SecStaticCodeCreateWithPath(app as CFURL, [], &code) == errSecSuccess, let code,
              SecCodeCopySigningInformation(code, SecCSFlags(rawValue: kSecCSSigningInformation), &info) == errSecSuccess,
              let entitlements = (info as? [String: Any])?[kSecCodeInfoEntitlementsDict as String] as? [String: Any]
        else { return false }
        return entitlements["com.apple.security.app-sandbox"] as? Bool == true
    }
}
