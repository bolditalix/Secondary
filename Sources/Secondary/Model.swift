import AppKit
import Combine
import Shared
import UniformTypeIdentifiers

/// What the name and icon sheet is working on.
/// A class, because `@State` doesn't compile with only the Command Line Tools.
final class Draft: ObservableObject, Identifiable {
    let original: URL
    @Published var name: String
    @Published var icon: NSImage
    @Published var message: String?
    let save: (Draft) throws -> Void

    init(original: URL, name: String, icon: NSImage, message: String? = nil, save: @escaping (Draft) throws -> Void) {
        self.original = original
        self.name = name
        self.icon = icon
        self.message = message
        self.save = save
    }
}

@MainActor
final class Model: ObservableObject {
    @Published private(set) var apps: [SecondApp] = []
    @Published var draft: Draft?
    @Published var removing: SecondApp?
    @Published var signingIn: SecondApp?
    @Published var problem: String?
    @Published var isDropTarget = false

    private let library = Library()
    private var observer: AnyCancellable?

    init() {
        let workspace = NSWorkspace.shared.notificationCenter
        observer = Publishers.Merge3(
            workspace.publisher(for: NSWorkspace.didLaunchApplicationNotification),
            workspace.publisher(for: NSWorkspace.didTerminateApplicationNotification),
            NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)
        )
        .sink { [weak self] _ in self?.refresh() }
        refresh()
    }

    func refresh() { apps = library.apps() }

    func icon(of app: SecondApp) -> NSImage {
        // NSWorkspace remembers old icons after a change, so read the file.
        let file = library.url(of: app).appendingPathComponent("Contents/Resources/AppIcon.icns")
        return NSImage(contentsOf: file) ?? NSImage()
    }

    // MARK: Making, changing and removing

    func chooseApp() {
        if let app = chooseFile(.application, in: URL(fileURLWithPath: "/Applications")) { make(from: app) }
    }

    func make(from file: URL) {
        attempt {
            let original = try Original(file)
            let copies = apps.filter { $0.originalID == original.id }.count
            let icon = Icon.tinted(NSWorkspace.shared.icon(forFile: original.url.path),
                                   Icon.colors[copies % Icon.colors.count])
            let message = "If it opens already signed in, \(original.name) can’t keep two accounts apart. Remove the new app."
            draft = Draft(original: original.url, name: library.freeName(for: original), icon: icon,
                          message: message) { [library] in
                try library.make($0.name, from: original, icon: $0.icon)
            }
        }
    }

    func change(_ app: SecondApp) {
        guard let original = app.original else { return problem = Self.originalMissing }
        draft = Draft(original: original, name: app.name, icon: icon(of: app)) { [library] in
            try library.change(app, name: $0.name, icon: $0.icon)
        }
    }

    func finish(_ draft: Draft) {
        draft.name = draft.name.trimmingCharacters(in: .whitespaces)
        do {
            try draft.save(draft)
            self.draft = nil
        } catch {
            draft.message = error.localizedDescription
        }
        refresh()
    }

    func remove(_ app: SecondApp) {
        attempt { try library.remove(app) }
        refresh()
    }

    // MARK: Opening

    func open(_ app: SecondApp) { open(library.url(of: app)) }

    /// macOS sees the original and its second apps as the same app, so while only a second one
    /// is open, clicking the original shows that one. This always shows the original.
    func openOriginal(of app: SecondApp) {
        let secondProcesses = library.apps().compactMap(\.process)
        let original = NSRunningApplication.runningApplications(withBundleIdentifier: app.originalID)
            .first { !secondProcesses.contains($0.processIdentifier) }
        if let original {
            original.activate(options: .activateAllWindows)
        } else if let url = app.original {
            open(url, asNewInstance: true)
        } else {
            problem = Self.originalMissing
        }
    }

    /// Browsers hand a finished sign-in to any open copy, so leave only the right one open.
    func signIn(to app: SecondApp) async {
        let others = NSRunningApplication.runningApplications(withBundleIdentifier: app.originalID)
            .filter { $0.processIdentifier != app.process }
        others.forEach { $0.terminate() }
        for _ in 0..<50 where !others.allSatisfy(\.isTerminated) {
            try? await Task.sleep(for: .milliseconds(200))
        }
        if others.allSatisfy(\.isTerminated) {
            open(app)
        } else {
            problem = "Another copy is still open. Quit it, then try again."
        }
    }

    private func open(_ url: URL, asNewInstance: Bool = false) {
        let configuration = NSWorkspace.OpenConfiguration()
        configuration.createsNewApplicationInstance = asNewInstance
        NSWorkspace.shared.openApplication(at: url, configuration: configuration) { _, error in
            guard let error else { return }
            Task { @MainActor in self.problem = error.localizedDescription }
        }
    }

    private static let originalMissing = "The original app is missing. Put it back in your Applications folder, then try again."

    private func attempt(_ work: () throws -> Void) {
        do { try work() } catch { problem = error.localizedDescription }
    }
}

@MainActor
func chooseFile(_ type: UTType, in folder: URL? = nil) -> URL? {
    let panel = NSOpenPanel()
    panel.allowedContentTypes = [type]
    panel.directoryURL = folder
    return panel.runModal() == .OK ? panel.url : nil
}
