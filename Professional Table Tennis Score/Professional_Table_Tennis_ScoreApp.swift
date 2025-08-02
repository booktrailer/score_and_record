import SwiftUI

@main
struct Professional_Table_Tennis_ScoreApp: App {
    @Environment(\.scenePhase) private var scenePhase
    
    init() {
        pruneOldTempFiles()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .onChange(of: scenePhase) { phase in
            switch phase {
            case .background:
                print("App entered background - video processing can continue")
            case .inactive:
                print("App became inactive")
            case .active:
                print("App became active")
            @unknown default:
                break
            }
        }
    }

    private func pruneOldTempFiles() {
        let fm = FileManager.default
        let appTempDir = fm.temporaryDirectory
            .appendingPathComponent("TableTennisScore")
        let oneDayAgo = Date().addingTimeInterval(-86_400)

        // Only clean our app-specific temp directory
        guard let items = try? fm.contentsOfDirectory(
                at: appTempDir,
                includingPropertiesForKeys: [.creationDateKey],
                options: []
        ) else { return }

        for url in items {
            if let created = try? url.resourceValues(
                    forKeys: [.creationDateKey]
                ).creationDate,
               created < oneDayAgo {
                try? fm.removeItem(at: url)
            }
        }
    }
}
