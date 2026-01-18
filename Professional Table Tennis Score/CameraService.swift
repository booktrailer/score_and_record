//
//  CameraService.swift
//  Professional Table Tennis Score
//
//  Camera and recording service
//

import Foundation
import AVFoundation
import Photos
import UIKit
import Combine

@MainActor
public final class CameraService: NSObject, ObservableObject, AVCaptureFileOutputRecordingDelegate {
    @Published public var isRecording = false
    @Published public var isSaving = false
    @Published public var showAlert = false
    @Published public var alertMessage = ""
    
    public var scoreStamps: [ScoreStamp] = []
    public var recordingStartTime: Date?
    
    public var onRecordingStop: ((_ rawURL: URL) -> Void)?
    
    public let session = AVCaptureSession()
    public let movieOutput = AVCaptureMovieFileOutput()
    public var previewLayer: AVCaptureVideoPreviewLayer!
    
    private let fileService = FileManagementService.shared
    
    public override init() {
        super.init()
    }
    
    public func setupSessionIfAuthorized() {
        //guard AVCaptureDevice.authorizationStatus(for: .video) == .authorized else {
            //alertMessage = "Camera access is required for recording."
            //showAlert = true
            //return
        //}
        setupSession()
    }
    
    private func setupSession() {
        session.beginConfiguration()

        guard let videoDevice = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
              let videoInput = try? AVCaptureDeviceInput(device: videoDevice),
              session.canAddInput(videoInput) else {
            // trying to make it not crash by removing unecessary alerts
            //alertMessage = "Unable to access back camera."
            //showAlert = true
            session.commitConfiguration()
            return
        }
        session.addInput(videoInput)

        if let audioDevice = AVCaptureDevice.default(for: .audio),
           let audioInput = try? AVCaptureDeviceInput(device: audioDevice),
           session.canAddInput(audioInput) {
            session.addInput(audioInput)
        }

        if session.canAddOutput(movieOutput) {
            session.addOutput(movieOutput)
        }

        session.commitConfiguration()

        updatePreviewOrientation()
        DispatchQueue.global(qos: .background).async { self.session.startRunning() }
    }
    
    public func updatePreviewOrientation() {
        guard let previewLayer = previewLayer,
              let connection = previewLayer.connection,
              connection.isVideoOrientationSupported else { return }

        switch UIDevice.current.orientation {
        case .landscapeLeft:  connection.videoOrientation = .landscapeRight
        case .landscapeRight: connection.videoOrientation = .landscapeLeft
        default:              connection.videoOrientation = .landscapeRight
        }
    }
    
    public func toggleRecording() {
        if movieOutput.isRecording {
            movieOutput.stopRecording()
            DispatchQueue.main.async {
                UIApplication.shared.isIdleTimerDisabled = false
            }
        } else {
            DispatchQueue.main.async {
                UIApplication.shared.isIdleTimerDisabled = true
            }
            scoreStamps.removeAll()
            recordingStartTime = Date()

            let tempURL = fileService.getAppTempDirectory()
                .appendingPathComponent(UUID().uuidString)
                .appendingPathExtension("mov")

            if let connection = movieOutput.connection(with: .video),
               connection.isVideoOrientationSupported {
                switch UIDevice.current.orientation {
                case .landscapeLeft:  connection.videoOrientation = .landscapeRight
                case .landscapeRight: connection.videoOrientation = .landscapeLeft
                default:              connection.videoOrientation = .landscapeRight
                }
            }
            movieOutput.startRecording(to: tempURL, recordingDelegate: self)
        }
        isRecording.toggle()
    }
    
    public func logScoreIfRecording(p1: Int, p2: Int, s1: Int, s2: Int, p1Serving: Bool) {
        guard isRecording, let start = recordingStartTime else { return }
        let t = Date().timeIntervalSince(start)
        scoreStamps.append(ScoreStamp(time: t,
                                      p1Score: p1, p2Score: p2,
                                      p1Sets: s1, p2Sets: s2,
                                      p1Serving: p1Serving))
    }
    
    // MARK: - AVCaptureFileOutputRecordingDelegate
    
    nonisolated public func fileOutput(_ output: AVCaptureFileOutput,
                    didFinishRecordingTo outputFileURL: URL,
                    from connections: [AVCaptureConnection],
                    error: Error?) {
        if let error = error {
            DispatchQueue.main.async {
                self.isRecording = false
                UIApplication.shared.isIdleTimerDisabled = false
                self.alertMessage = "Error recording video: \(error.localizedDescription)"
                self.showAlert = true
            }
            return
        }
        DispatchQueue.main.async {
            UIApplication.shared.isIdleTimerDisabled = false
            self.onRecordingStop?(outputFileURL)
        }
    }
    
    // MARK: - Photo Library Save
    
    public func saveVideoToLibrary(from url: URL) {
        let status = PHPhotoLibrary.authorizationStatus(for: .addOnly)
        guard status == .authorized || status == .limited else {
            DispatchQueue.main.async {
                self.alertMessage = "Photo library access is required to save videos."
                self.showAlert = true
                self.isSaving = false
            }
            return
        }
        
        PHPhotoLibrary.shared().performChanges {
            PHAssetChangeRequest.creationRequestForAssetFromVideo(atFileURL: url)
        } completionHandler: { success, error in
            DispatchQueue.main.async {
                if let error = error {
                    self.isSaving = false
                    self.alertMessage = "Save failed: \(error.localizedDescription)"
                    self.showAlert = true
                } else {
                    // Video saved successfully to Photos
                    self.isSaving = false
                    self.alertMessage = "Video saved to Photos successfully!"
                    self.showAlert = true
                    
                    // Clean temp directory on background queue
                    DispatchQueue.global(qos: .utility).async {
                        self.fileService.clearTempDirectoryContents()
                    }
                }
            }
        }
    }
}
