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

public final class VideoExportService {
    public static let shared = VideoExportService()
    
    private var activeExporter: AVAssetExportSession?
    private var backgroundTaskID: UIBackgroundTaskIdentifier = .invalid
    private let fileService = FileManagementService.shared
    
    private struct ExportState: Codable {
        let rawURL: URL
        let outputURL: URL
        let startTime: Date
    }
    
    private let exportStateKey = "com.tabletennisscore.activeExport"
    
    private init() {}
    
    public func exportWithOverlay(rawURL: URL,
                                  stamps: [ScoreStamp],
                                  overlayBuilder: @escaping (_ seg: ScoreSegment, _ size: CGSize) -> CGImage?,
                                  completion: @escaping (Result<URL, Error>) -> Void) {
        
        // Begin background task
        backgroundTaskID = UIApplication.shared.beginBackgroundTask(withName: "VideoExport") {
            // Background task expiration handler
            print("Background task expired, cancelling export")
            self.activeExporter?.cancelExport()
            self.activeExporter = nil
            self.clearExportState()
            self.endBackgroundTask()
        }
        
        Task {
            do {
                let asset = AVURLAsset(url: rawURL)
                let videoTracks = try await asset.loadTracks(withMediaType: .video)
                guard let vTrackOrig = videoTracks.first else {
                    completion(.failure(NSError(domain: "NoVideoTrack", code: -1)))
                    return
                }
                let audioTracks = try await asset.loadTracks(withMediaType: .audio)
                let duration = try await asset.load(.duration)
                let naturalSize = try await vTrackOrig.load(.naturalSize)

                let comp = AVMutableComposition()
                let vTrack = comp.addMutableTrack(withMediaType: .video, preferredTrackID: kCMPersistentTrackID_Invalid)!
                try vTrack.insertTimeRange(CMTimeRange(start: .zero, duration: duration),
                                           of: vTrackOrig, at: .zero)

                if let aTrackOrig = audioTracks.first {
                    let aTrack = comp.addMutableTrack(withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid)!
                    try aTrack.insertTimeRange(CMTimeRange(start: .zero, duration: duration),
                                               of: aTrackOrig, at: .zero)
                }

                let instruction = AVMutableVideoCompositionInstruction()
                instruction.timeRange = CMTimeRange(start: .zero, duration: duration)
                let layerInstruction = AVMutableVideoCompositionLayerInstruction(assetTrack: vTrack)
                instruction.layerInstructions = [layerInstruction]

                let vc = AVMutableVideoComposition()
                vc.instructions = [instruction]
                vc.frameDuration = CMTime(value: 1, timescale: 30)
                vc.renderSize = naturalSize

                let parent = CALayer()
                let videoLayer = CALayer()
                parent.frame = CGRect(origin: .zero, size: vc.renderSize)
                videoLayer.frame = parent.frame
                parent.addSublayer(videoLayer)

                let segments = ScoreSegmentBuilder.buildSegments(from: stamps, duration: duration)

                // Change from 1.5× to 3× size for high resolution
                let baseSize = CGSize(width: 480, height: 180)
                let scoreboardSize = CGSize(width: baseSize.width * 3.0,
                                            height: baseSize.height * 3.0)
                let scoreboardFrame = CGRect(x: -500, y: -190,
                                             width: scoreboardSize.width,
                                             height: scoreboardSize.height)

                for seg in segments {
                    let maybeImage: CGImage? = await MainActor.run {
                        overlayBuilder(seg, scoreboardSize)
                    }
                    if let img = maybeImage {
                        let start = CMTimeGetSeconds(seg.start)
                        let end   = CMTimeGetSeconds(seg.end)
                        let layer = VideoUtilities.makeImageLayer(image: img,
                                                   frame: scoreboardFrame,
                                                   start: start,
                                                   duration: end - start)
                        parent.addSublayer(layer)
                    }
                }

                vc.animationTool = AVVideoCompositionCoreAnimationTool(
                    postProcessingAsVideoLayer: videoLayer,
                    in: parent
                )

                let outURL = fileService.getAppTempDirectory()
                    .appendingPathComponent(UUID().uuidString)
                    .appendingPathExtension("mp4")

                // Save export state for potential recovery
                let exportState = ExportState(rawURL: rawURL, outputURL: outURL, startTime: Date())
                saveExportState(exportState)

                guard let exporter = AVAssetExportSession(asset: comp,
                                                          presetName: AVAssetExportPresetHighestQuality)
                else {
                    completion(.failure(NSError(domain: "ExporterInit", code: -2)))
                    clearExportState()
                    return
                }
                
                // Store reference for potential cancellation
                activeExporter = exporter

                exporter.outputURL = outURL
                exporter.outputFileType = .mp4
                exporter.videoComposition = vc

                // Add timeout handling (5 minutes max)
                let timeoutTimer = Timer.scheduledTimer(withTimeInterval: 300.0, repeats: false) { _ in
                    if exporter.status == .exporting {
                        exporter.cancelExport()
                        DispatchQueue.main.async {
                            // Clean up failed output file
                            try? FileManager.default.removeItem(at: outURL)
                            completion(.failure(NSError(domain: "ExportTimeout", code: -3, 
                                                       userInfo: [NSLocalizedDescriptionKey: "Export timed out after 5 minutes"])))
                        }
                    }
                }

                exporter.exportAsynchronously {
                    timeoutTimer.invalidate() // Cancel timeout timer
                    self.activeExporter = nil // Clear reference
                    DispatchQueue.main.async {
                        if exporter.status == .completed {
                            completion(.success(outURL))
                        } else {
                            // Clean up failed output file
                            try? FileManager.default.removeItem(at: outURL)
                            let error = exporter.error ?? NSError(domain: "ExportFailed", code: -2,
                                                                 userInfo: [NSLocalizedDescriptionKey: "Video export failed"])
                            completion(.failure(error))
                        }
                        self.clearExportState()
                        self.endBackgroundTask()
                    }
                }
            } catch {
                DispatchQueue.main.async {
                    completion(.failure(error))
                    self.clearExportState()
                    self.endBackgroundTask()
                }
            }
        }
    }
    
    public func cancelActiveExport() {
        activeExporter?.cancelExport()
        activeExporter = nil
        endBackgroundTask()
    }
    
    private func endBackgroundTask() {
        if backgroundTaskID != .invalid {
            UIApplication.shared.endBackgroundTask(backgroundTaskID)
            backgroundTaskID = .invalid
        }
    }
    
    private func saveExportState(_ state: ExportState) {
        if let encoded = try? JSONEncoder().encode(state) {
            UserDefaults.standard.set(encoded, forKey: exportStateKey)
        }
    }
    
    private func clearExportState() {
        UserDefaults.standard.removeObject(forKey: exportStateKey)
    }
    
    private func getStoredExportState() -> ExportState? {
        guard let data = UserDefaults.standard.data(forKey: exportStateKey),
              let state = try? JSONDecoder().decode(ExportState.self, from: data) else {
            return nil
        }
        return state
    }
}

// MARK: - Video Utilities

public struct VideoUtilities {
    public static func renderSwiftUIViewToImage<V: View>(_ view: V, size: CGSize, scale: CGFloat = UIScreen.main.scale) -> CGImage? {
        let controller = UIHostingController(rootView: view)
        controller.view.bounds = CGRect(origin: .zero, size: size)
        controller.view.backgroundColor = .clear

        let format = UIGraphicsImageRendererFormat.default()
        format.scale = scale
        let renderer = UIGraphicsImageRenderer(size: size, format: format)
        let img = renderer.image { _ in
            controller.view.drawHierarchy(in: controller.view.bounds, afterScreenUpdates: true)
        }
        return img.cgImage
    }

    public static func makeImageLayer(image: CGImage, frame: CGRect, start: CFTimeInterval, duration: CFTimeInterval) -> CALayer {
        let l = CALayer()
        l.contents = image
        l.frame = frame
        l.contentsScale = UIScreen.main.scale
        l.beginTime = start
        l.duration  = duration
        return l
    }
}