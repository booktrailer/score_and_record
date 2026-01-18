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
        FileManagementService.shared.pruneOldTempFiles()
    }
}
