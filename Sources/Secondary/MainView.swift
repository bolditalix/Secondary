import Shared
import SwiftUI

struct MainView: View {
    @EnvironmentObject private var model: Model

    var body: some View {
        VStack(spacing: 0) {
            if !model.apps.isEmpty {
                ScrollView {
                    VStack(spacing: 0) {
                        ForEach(model.apps, id: \.name) { AppRow(app: $0) }
                    }
                }
                .frame(height: min(CGFloat(model.apps.count), 5) * AppRow.height)
                Divider()
            }
            DropArea()
        }
        .frame(width: 440)
        .frame(minHeight: 380) // room for the sheet
        .dropDestination(for: URL.self) { files, _ in
            guard let file = files.first else { return false }
            model.make(from: file)
            return true
        } isTargeted: {
            model.isDropTarget = $0
        }
        .sheet(item: $model.draft) { DraftSheet(draft: $0) }
        .alert(model.problem ?? "", isPresented: isSet($model.problem)) {}
        .alert("Remove this app?", isPresented: isSet($model.removing), presenting: model.removing) { app in
            Button("Remove", role: .destructive) { model.remove(app) }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("\($0.name) and its data, including its account, move to the Trash.")
        }
        .alert("Quit the other copies?", isPresented: isSet($model.signingIn), presenting: model.signingIn) { app in
            Button("Quit Them") { Task { await model.signIn(to: app) } }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Signing in through a browser can add your account to the wrong copy. \($0.name) will be the only one open.")
        }
    }
}

private struct AppRow: View {
    static let height: CGFloat = 60

    @EnvironmentObject private var model: Model
    let app: SecondApp

    var body: some View {
        HStack(spacing: 12) {
            Image(nsImage: model.icon(of: app)).resizable().frame(width: 40, height: 40)
            Text(app.name).fontWeight(.medium).lineLimit(1)
            Spacer()
            Button(app.process == nil ? "Open" : "Show") { model.open(app) }
            Menu {
                Button("Open the Original") { model.openOriginal(of: app) }
                Button("Sign In…") { model.signingIn = app }
                Divider()
                Button("Change Name or Icon…") { model.change(app) }
                Button("Remove…") { model.removing = app }
            } label: {
                Image(systemName: "ellipsis.circle")
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize()
            .accessibilityLabel("More for \(app.name)")
        }
        .padding(.horizontal, 20)
        .frame(height: Self.height)
    }
}

private struct DropArea: View {
    @EnvironmentObject private var model: Model

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: "plus.square.on.square")
                .font(.system(size: 34, weight: .light))
                .foregroundStyle(model.isDropTarget ? Color.accentColor : .secondary)
            Text("Drop an app here").font(.title3.weight(.semibold))
            Text("You’ll get a second one with its own account.").foregroundStyle(.secondary)
            Button("Choose App…", action: model.chooseApp).padding(.top, 4)
        }
        .padding(.vertical, 28)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background {
            RoundedRectangle(cornerRadius: 14)
                .strokeBorder(model.isDropTarget ? Color.accentColor : .secondary.opacity(0.35),
                              style: StrokeStyle(lineWidth: 1.5, dash: [6, 5]))
        }
        .padding(16)
    }
}

/// True while there is a value. Setting it to false clears the value.
private func isSet<Value>(_ value: Binding<Value?>) -> Binding<Bool> {
    Binding { value.wrappedValue != nil } set: { if !$0 { value.wrappedValue = nil } }
}
