//
//  VideoExportService.swift
//  Professional Table Tennis Score
//
//  Video export and processing service
//

import Foundation
import AVFoundation
import UIKit
import SwiftUI

/// Service responsible for exporting videos with score overlays burned in
/// Handles video composition, overlay rendering, and background task management
public final class VideoExportService {
    /// Shared singleton instance
    public static let shared = VideoExportService()
    
    /// Currently active export session for cancellation support
    private var activeExporter: AVAssetExportSession?
    /// Background task identifier to continue processing when app is backgrounded
    private var backgroundTaskID: UIBackgroundTaskIdentifier = .invalid
    /// File management service for temp directory operations
    private let fileService = FileManagementService.shared
    
    /// State structure for persisting export information across app restarts
    private struct ExportState: Codable {
        let rawURL: URL          // Original recorded video file
        let outputURL: URL       // Final output file path
        let startTime: Date      // When export began
    }
    
    /// UserDefaults key for storing export state
    private let exportStateKey = "com.tabletennisscore.activeExport"
    
    /// Private initializer for singleton pattern
    private init() {}
    
    /// Main export function that adds score overlays to recorded video
    /// - Parameters:
    ///   - rawURL: Path to the original recorded .mov file
    ///   - stamps: Array of score timestamps recorded during game
    ///   - overlayBuilder: Closure that generates overlay images for each score segment
    ///   - completion: Result callback with success URL or error
    public func exportWithOverlay(rawURL: URL,
                                  stamps: [ScoreStamp],
                                  overlayBuilder: @escaping (_ seg: ScoreSegment, _ size: CGSize) -> CGImage?,
                                  completion: @escaping (Result<URL, Error>) -> Void) {
        
        // Begin background task to continue processing if app is backgrounded
        // This is critical for long video exports that may take several minutes
        backgroundTaskID = UIApplication.shared.beginBackgroundTask(withName: "VideoExport") {
            // Background task expiration handler - iOS gives us ~30 seconds to clean up
            print("Background task expired, cancelling export")
            self.activeExporter?.cancelExport()
            self.activeExporter = nil
            self.clearExportState()
            self.endBackgroundTask()
        }
        
        Task {
            do {
                // STEP 1: Load and analyze the source video asset
                let asset = AVURLAsset(url: rawURL)
                let videoTracks = try await asset.loadTracks(withMediaType: .video)
                guard let vTrackOrig = videoTracks.first else {
                    completion(.failure(NSError(domain: "NoVideoTrack", code: -1)))
                    return
                }
                let audioTracks = try await asset.loadTracks(withMediaType: .audio)
                let duration = try await asset.load(.duration)        // Total video length
                let naturalSize = try await vTrackOrig.load(.naturalSize)  // Original video dimensions

                // STEP 2: Create mutable composition to combine video and audio tracks
                let comp = AVMutableComposition()
                
                // Add video track from source
                let vTrack = comp.addMutableTrack(withMediaType: .video, preferredTrackID: kCMPersistentTrackID_Invalid)!
                try vTrack.insertTimeRange(CMTimeRange(start: .zero, duration: duration),
                                           of: vTrackOrig, at: .zero)

                // Add audio track if present (table tennis videos should have audio)
                if let aTrackOrig = audioTracks.first {
                    let aTrack = comp.addMutableTrack(withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid)!
                    try aTrack.insertTimeRange(CMTimeRange(start: .zero, duration: duration),
                                               of: aTrackOrig, at: .zero)
                }

                // STEP 3: Create video composition instructions for overlay rendering
                let instruction = AVMutableVideoCompositionInstruction()
                instruction.timeRange = CMTimeRange(start: .zero, duration: duration)  // Apply to entire video
                let layerInstruction = AVMutableVideoCompositionLayerInstruction(assetTrack: vTrack)
                instruction.layerInstructions = [layerInstruction]

                // Configure the video composition settings
                let vc = AVMutableVideoComposition()
                vc.instructions = [instruction]
                vc.frameDuration = CMTime(value: 1, timescale: 30)  // 30 FPS output
                vc.renderSize = naturalSize                         // Maintain original resolution

                // STEP 4: Set up Core Animation layer hierarchy for overlay composition
                let parent = CALayer()      // Root layer containing video + overlays
                let videoLayer = CALayer()  // Video content layer
                parent.frame = CGRect(origin: .zero, size: vc.renderSize)
                videoLayer.frame = parent.frame
                parent.addSublayer(videoLayer)  // Video goes on bottom

                // STEP 5: Convert score timestamps into time segments with consistent scores
                let segments = ScoreSegmentBuilder.buildSegments(from: stamps, duration: duration)

                // STEP 6: Configure scoreboard overlay dimensions and positioning
                // Smaller size for better performance and positioning
                let baseSize = CGSize(width: 440, height: 240)
                let scoreboardSize = CGSize(width: baseSize.width,
                                            height: baseSize.height)
                // Position overlay in top-left corner of video
                let scoreboardFrame = CGRect(x: 0, y: 0,
                                             width: scoreboardSize.width,
                                             height: scoreboardSize.height)

                // STEP 7: Generate overlay layers for each score segment
                for seg in segments {
                    // Render SwiftUI scoreboard view to CGImage on main thread
                    // This is required because SwiftUI rendering must happen on main actor
                    let maybeImage: CGImage? = await MainActor.run {
                        overlayBuilder(seg, scoreboardSize)
                    }
                    
                    if let img = maybeImage {
                        // Convert segment time range to seconds for Core Animation
                        let start = CMTimeGetSeconds(seg.start)
                        let end   = CMTimeGetSeconds(seg.end)
                        
                        // Create timed layer that displays this score overlay
                        let layer = VideoUtilities.makeImageLayer(image: img,
                                                   frame: scoreboardFrame,
                                                   start: start,
                                                   duration: end - start)
                        parent.addSublayer(layer)  // Add to composition
                    }
                }

                // STEP 8: Create animation tool to composite layers onto video
                // This tool renders the CALayer hierarchy onto each video frame
                vc.animationTool = AVVideoCompositionCoreAnimationTool(
                    postProcessingAsVideoLayer: videoLayer,  // Video content
                    in: parent                               // Complete layer tree
                )

                // STEP 9: Set up output file and export session
                let outURL = fileService.getAppTempDirectory()
                    .appendingPathComponent(UUID().uuidString)
                    .appendingPathExtension("mp4")

                // Save export state for potential recovery if app crashes/restarts
                let exportState = ExportState(rawURL: rawURL, outputURL: outURL, startTime: Date())
                saveExportState(exportState)

                // Create export session with highest quality preset
                // This ensures maximum video quality for the final output
                guard let exporter = AVAssetExportSession(asset: comp,
                                                          presetName: AVAssetExportPresetHighestQuality)
                else {
                    completion(.failure(NSError(domain: "ExporterInit", code: -2)))
                    clearExportState()
                    return
                }
                
                // Store reference for potential cancellation via cancelActiveExport()
                activeExporter = exporter

                // Configure export parameters
                exporter.outputURL = outURL                    // Where to save final video
                exporter.outputFileType = .mp4                // MP4 format for compatibility
                exporter.videoComposition = vc                // Our composition with overlays

                // STEP 10: Set up timeout protection (5 minutes max)
                // Large video exports can take a long time, but we don't want to hang forever
                let timeoutTimer = Timer.scheduledTimer(withTimeInterval: 300.0, repeats: false) { _ in
                    if exporter.status == .exporting {
                        exporter.cancelExport()
                        DispatchQueue.main.async {
                            // Clean up failed output file to avoid leaving temp files
                            try? FileManager.default.removeItem(at: outURL)
                            completion(.failure(NSError(domain: "ExportTimeout", code: -3, 
                                                       userInfo: [NSLocalizedDescriptionKey: "Export timed out after 5 minutes"])))
                        }
                    }
                }

                // STEP 11: Begin async export and handle completion
                exporter.exportAsynchronously {
                    timeoutTimer.invalidate() // Cancel timeout timer since export finished
                    self.activeExporter = nil // Clear reference to allow cleanup
                    
                    // Return to main thread for UI updates and completion callback
                    DispatchQueue.main.async {
                        if exporter.status == .completed {
                            // Success! Return the output URL to caller
                            completion(.success(outURL))
                        } else {
                            // Export failed - clean up and return error
                            try? FileManager.default.removeItem(at: outURL)
                            let error = exporter.error ?? NSError(domain: "ExportFailed", code: -2,
                                                                 userInfo: [NSLocalizedDescriptionKey: "Video export failed"])
                            completion(.failure(error))
                        }
                        
                        // Always clean up state and background task
                        self.clearExportState()
                        self.endBackgroundTask()
                    }
                }
            } catch {
                // Handle any errors during setup (asset loading, composition creation, etc.)
                DispatchQueue.main.async {
                    completion(.failure(error))
                    self.clearExportState()
                    self.endBackgroundTask()
                }
            }
        }
    }
    
    /// Cancels any currently running export operation
    /// Called when user manually cancels or app is backgrounded
    public func cancelActiveExport() {
        activeExporter?.cancelExport()
        activeExporter = nil
        endBackgroundTask()
    }
    
    /// Ends the iOS background task, allowing the app to be suspended
    private func endBackgroundTask() {
        if backgroundTaskID != .invalid {
            UIApplication.shared.endBackgroundTask(backgroundTaskID)
            backgroundTaskID = .invalid
        }
    }
    
    /// Saves export state to UserDefaults for crash recovery
    private func saveExportState(_ state: ExportState) {
        if let encoded = try? JSONEncoder().encode(state) {
            UserDefaults.standard.set(encoded, forKey: exportStateKey)
        }
    }
    
    /// Clears saved export state when export completes or is cancelled
    private func clearExportState() {
        UserDefaults.standard.removeObject(forKey: exportStateKey)
    }
    
    /// Retrieves any previously saved export state (for crash recovery)
    /// Currently unused but available for future implementation
    private func getStoredExportState() -> ExportState? {
        guard let data = UserDefaults.standard.data(forKey: exportStateKey),
              let state = try? JSONDecoder().decode(ExportState.self, from: data) else {
            return nil
        }
        return state
    }
}

// MARK: - Video Utilities

/// Utility functions for video overlay rendering and layer management
public struct VideoUtilities {
    
    /// Renders a SwiftUI view to a CGImage for use in video overlays
    /// - Parameters:
    ///   - view: The SwiftUI view to render (typically ExportScoreboardView)
    ///   - size: Target size for the rendered image
    ///   - scale: Pixel scale factor (default: screen scale for crisp rendering)
    /// - Returns: CGImage suitable for Core Animation layers, or nil if rendering fails
    public static func renderSwiftUIViewToImage<V: View>(_ view: V, size: CGSize, scale: CGFloat = UIScreen.main.scale) -> CGImage? {
        // Create hosting controller to bridge SwiftUI -> UIKit
        let controller = UIHostingController(rootView: view)
        controller.view.bounds = CGRect(origin: .zero, size: size)
        controller.view.backgroundColor = .clear  // Transparent background for overlay

        // Set up high-quality rendering
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = scale  // Match device scale for crisp text
        
        let renderer = UIGraphicsImageRenderer(size: size, format: format)
        let img = renderer.image { _ in
            // Force view to update and then render to context
            controller.view.drawHierarchy(in: controller.view.bounds, afterScreenUpdates: true)
        }
        return img.cgImage
    }

    /// Creates a CALayer with timed visibility for video overlay
    /// - Parameters:
    ///   - image: The overlay image (from renderSwiftUIViewToImage)
    ///   - frame: Position and size within the video frame
    ///   - start: When to start showing this overlay (in seconds)
    ///   - duration: How long to show this overlay (in seconds)
    /// - Returns: Configured CALayer for addition to video composition
    public static func makeImageLayer(image: CGImage, frame: CGRect, start: CFTimeInterval, duration: CFTimeInterval) -> CALayer {
        let l = CALayer()
        l.contents = image                           // Set the overlay image
        l.frame = frame                              // Position in video
        l.contentsScale = UIScreen.main.scale        // Match device scale
        l.beginTime = start                          // When to appear
        l.duration = duration                        // How long to show
        return l
    }
}
