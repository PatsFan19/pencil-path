import SwiftUI
import UIKit

@main
struct PencilPathApp: App {
    @StateObject private var store: ProgressStore
    @StateObject private var library = ContentLibrary()
    @Environment(\.scenePhase) private var scenePhase

    init() {
        let store = ProgressStore(fileURL: PencilPathApp.storeURL())
        #if DEBUG
        // Debug builds only: `-seedDemo` adds a sample writer with some progress, for screenshots.
        if ProcessInfo.processInfo.arguments.contains("-seedDemo"), store.profiles.isEmpty,
           let p = store.addProfile(name: "Robin", grade: 3, avatar: "turtle") {
            store.recordLesson(profileID: p.id, lessonID: "g3.u1.w1.d1", correct: 6, total: 6, missed: [])
            store.recordLesson(profileID: p.id, lessonID: "g3.u1.w1.d2", correct: 4, total: 6, missed: ["a", "b"])
        }
        #endif
        _store = StateObject(wrappedValue: store)
        // iOS 15's TextEditor draws an opaque background; clear it so the notebook paper shows through.
        UITextView.appearance().backgroundColor = .clear
        if ProcessInfo.processInfo.arguments.contains("-uiTesting") {
            UIView.setAnimationsEnabled(false)
        }
    }

    /// UI tests start from an empty, throwaway progress file.
    private static func storeURL() -> URL {
        guard ProcessInfo.processInfo.arguments.contains("-uiTesting") else { return ProgressStore.defaultURL }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("uitest-progress.json")
        try? FileManager.default.removeItem(at: url)
        return url
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .environmentObject(library)
        }
        .onChange(of: scenePhase) { phase in
            if phase != .active { store.saveNow() }
        }
    }
}
