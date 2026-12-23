import SwiftUI

/// Picks a name and icon, for a new app or one being changed.
struct DraftSheet: View {
    @EnvironmentObject private var model: Model
    @ObservedObject var draft: Draft

    var body: some View {
        VStack(spacing: 16) {
            Image(nsImage: draft.icon).resizable().frame(width: 96, height: 96)
            HStack(spacing: 10) {
                ForEach(Icon.colors, id: \.self) { color in
                    Button {
                        draft.icon = Icon.tinted(NSWorkspace.shared.icon(forFile: draft.original.path), color)
                    } label: {
                        Circle().fill(Color(nsColor: color)).frame(width: 20, height: 20)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(color.accessibilityName)
                }
                Button("Choose Picture…") {
                    if let picture = chooseFile(.image).flatMap(NSImage.init(contentsOf:)) {
                        draft.icon = Icon.fitted(picture)
                    }
                }
            }
            TextField("Name", text: $draft.name)
                .textFieldStyle(.roundedBorder)
                .multilineTextAlignment(.center)
            if let message = draft.message {
                Text(message).font(.callout).multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            HStack {
                Button("Cancel") { model.draft = nil }.keyboardShortcut(.cancelAction)
                Button("Save") { model.finish(draft) }.keyboardShortcut(.defaultAction)
            }
        }
        .padding(24)
        .frame(width: 340)
    }
}
