//
//  FileManagementService.swift
//  Professional Table Tennis Score
//
//  File management service for temporary files
//

import Foundation

public final class FileManagementService {
    public static let shared = FileManagementService()
    
    private init() {}
    
    public func getAppTempDirectory() -> URL {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("TableTennisScore")
        
        // Ensure directory exists
        if !FileManager.default.fileExists(atPath: tempDir.path) {
            try? FileManager.default.createDirectory(at: tempDir, 
                                                    withIntermediateDirectories: true)
        }
        
        return tempDir
    }
    
    public func clearTempDirectoryContents() {
        print("Cleaning temp dir")
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("TableTennisScore")
        
        guard let contents = try? FileManager.default.contentsOfDirectory(
            at: tempDir, 
            includingPropertiesForKeys: nil
        ) else { return }
        
        for file in contents {
            // Check if file is accessible before trying to delete
            let coordinator = NSFileCoordinator()
            var error: NSError?
            
            coordinator.coordinate(writingItemAt: file, options: [], error: &error) { (url) in
                // If we can coordinate writing, file is not in use
                try? FileManager.default.removeItem(at: url)
            }
            
            if let error = error {
                print("⚠️ File in use, skipping: \(file.lastPathComponent) - \(error.localizedDescription)")
            }
        }
    }
    
    public func pruneOldTempFiles() {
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