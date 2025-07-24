import SwiftUI

@main
struct Professional_Table_Tennis_ScoreApp: App {
    init() {
        pruneOldTempFiles()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }

    private func pruneOldTempFiles() {
        let fm = FileManager.default
        let tmp = fm.temporaryDirectory
        let caches = fm
            .urls(for: .cachesDirectory, in: .userDomainMask)
            .first!
        let oneDayAgo = Date().addingTimeInterval(-86_400)

        [tmp, caches].forEach { folder in
            guard let items = try? fm.contentsOfDirectory(
                    at: folder,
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
}
