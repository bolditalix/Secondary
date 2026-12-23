import AppKit

/// An app made by Secondary. Its Info.plist is the only record of it.
public struct SecondApp: Identifiable, Equatable {
    public static let idPrefix = "io.github.bolditalix.secondary."

    /// Its bundle identifier, and the name of its data folder.
    public let id: String
    public let name: String
    public let originalID: String
    public let originalPath: String

    public init(id: String, name: String, originalID: String, originalPath: String) {
        self.id = id
        self.name = name
        self.originalID = originalID
        self.originalPath = originalPath
    }

    public init?(at url: URL) {
        guard let info = NSDictionary(contentsOf: url.appendingPathComponent("Contents/Info.plist")),
              let id = info["CFBundleIdentifier"] as? String,
              id.hasPrefix(Self.idPrefix), !id.contains("/"), // so the data folder can't be somewhere else
              let originalID = info["SecondaryOriginalID"] as? String,
              let originalPath = info["SecondaryOriginalPath"] as? String
        else { return nil }
        // The file name, because people rename apps in Finder.
        self.init(id: id, name: url.deletingPathExtension().lastPathComponent,
                  originalID: originalID, originalPath: originalPath)
    }

    public var data: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Application Support/Secondary/\(id)")
    }

    /// The original app, even if it has been moved.
    public var original: URL? {
        Bundle(path: originalPath)?.bundleIdentifier == originalID
            ? URL(fileURLWithPath: originalPath)
            : NSWorkspace.shared.urlForApplication(withBundleIdentifier: originalID)
    }

    // MARK: Running

    // Once open, macOS can't tell this app from the original. So the launcher writes down
    // its process, which stays the same when it becomes the original.
    private var processFile: URL { data.appendingPathComponent(".process") }

    /// The process this app is running as, if it's open.
    public var process: pid_t? {
        guard let saved = try? String(contentsOf: processFile, encoding: .utf8),
              let pid = saved.split(separator: " ").first.flatMap({ pid_t($0) }),
              saved == Self.fingerprint(of: pid)
        else { return nil }
        return pid
    }

    public func saveProcess() throws {
        try Self.fingerprint(of: getpid())?.write(to: processFile, atomically: true, encoding: .utf8)
    }

    /// Process numbers get reused, so this includes the start time.
    private static func fingerprint(of pid: pid_t) -> String? {
        var info = proc_bsdinfo()
        let size = Int32(MemoryLayout<proc_bsdinfo>.size)
        guard proc_pidinfo(pid, PROC_PIDTBSDINFO, 0, &info, size) == size else { return nil }
        return "\(pid) \(info.pbi_start_tvsec) \(info.pbi_start_tvusec)"
    }
}
