import SwiftUI

/// "For grown-ups" button: opens the parental gate, then the parent area.
struct GrownUpsButton: View {
    @EnvironmentObject private var store: ProgressStore
    @EnvironmentObject private var library: ContentLibrary
    @State private var showing = false

    var body: some View {
        Button {
            showing = true
        } label: {
            Label("For grown-ups", systemImage: "lock.fill")
                .font(Theme.font(.footnote, weight: .bold))
        }
        .buttonStyle(PillButtonStyle())
        .accessibilityHint("Opens the parent area after a question for adults")
        .accessibilityIdentifier("grownUps")
        .sheet(isPresented: $showing) {
            GrownUpsFlow { showing = false }
                .environmentObject(store)
                .environmentObject(library)
        }
    }
}

private struct GrownUpsFlow: View {
    let onClose: () -> Void
    @State private var unlocked = false

    var body: some View {
        if unlocked {
            ParentAreaView(onDone: onClose)
        } else {
            ParentalGateView(onPass: { unlocked = true }, onCancel: onClose)
        }
    }
}
