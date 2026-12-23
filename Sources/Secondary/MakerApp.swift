import SwiftUI

@main
struct MakerApp: App {
    @StateObject private var model = Model()

    var body: some Scene {
        Window("Secondary", id: "main") {
            MainView()
                .environmentObject(model)
                .onOpenURL(perform: model.make) // an app dropped on the Dock icon
        }
        .windowResizability(.contentSize)
        .commands {
            CommandGroup(replacing: .newItem) {
                Button("Choose App…", action: model.chooseApp).keyboardShortcut("o")
            }
        }
    }
}
