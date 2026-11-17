import SwiftUI

/// Shows the profile picker until a writer is chosen, then that writer's home screen.
struct RootView: View {
    @EnvironmentObject private var store: ProgressStore

    var body: some View {
        NavigationView {
            Group {
                if let profile = store.activeProfile {
                    HomeView(profileID: profile.id)
                } else {
                    ProfilePickerView()
                }
            }
        }
        // A single stack on iPad too, so lessons fill the screen instead of a sidebar layout.
        .navigationViewStyle(.stack)
        .tint(Theme.ink)
    }
}
