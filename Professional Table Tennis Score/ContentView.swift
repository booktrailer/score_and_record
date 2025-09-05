//
//  ContentView.swift
//  Professional Table Tennis Score
//
//  Created by Brian on 7/24/2025.
//  Swift 5 / iOS 16+
//  Live overlay unchanged size. Export overlay is wider and 2× larger to fit double‑digit scores,
//  placed margin from left = margin from top.
//

import SwiftUI
import AVFoundation
import Photos
import UIKit

// MARK: - Permission Manager
final class PermissionManager: ObservableObject {
    @Published var allPermissionsGranted = false
    @Published var showPermissionAlert = false
    @Published var permissionDeniedMessage = ""
    
    private var hasRequestedPermissions = false
    
    func checkAndRequestAllPermissions() {
        guard !hasRequestedPermissions else { return }
        hasRequestedPermissions = true
        
        Task {
            await requestAllPermissions()
        }
    }
    
    @MainActor
    private func requestAllPermissions() async {
        var cameraGranted = false
        var photoGranted = false
        var microphoneGranted = false
        
        // Request camera permission
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            cameraGranted = true
        case .notDetermined:
            cameraGranted = await withCheckedContinuation { continuation in
                AVCaptureDevice.requestAccess(for: .video) { granted in
                    continuation.resume(returning: granted)
                }
            }
        default:
            cameraGranted = false
        }
        
        // Request microphone permission
        switch AVCaptureDevice.authorizationStatus(for: .audio) {
        case .authorized:
            microphoneGranted = true
        case .notDetermined:
            microphoneGranted = await withCheckedContinuation { continuation in
                AVCaptureDevice.requestAccess(for: .audio) { granted in
                    continuation.resume(returning: granted)
                }
            }
        default:
            microphoneGranted = false
        }
        
        // Request photo library permission
        let photoStatus = PHPhotoLibrary.authorizationStatus(for: .addOnly)
        switch photoStatus {
        case .authorized, .limited:
            photoGranted = true
        case .notDetermined:
            photoGranted = await withCheckedContinuation { continuation in
                PHPhotoLibrary.requestAuthorization(for: .addOnly) { status in
                    continuation.resume(returning: status == .authorized || status == .limited)
                }
            }
        default:
            photoGranted = false
        }
        
        allPermissionsGranted = cameraGranted && photoGranted && microphoneGranted
        
        if !allPermissionsGranted {
            var deniedPermissions: [String] = []
            if !cameraGranted { deniedPermissions.append("Camera") }
            if !microphoneGranted { deniedPermissions.append("Microphone") }
            if !photoGranted { deniedPermissions.append("Photo Library") }
            
            permissionDeniedMessage = "The following permissions are required for the app to function properly: \(deniedPermissions.joined(separator: ", ")). Please go to Settings to enable them."
            showPermissionAlert = true
        }
    }
    
    func openAppSettings() {
        guard let settingsUrl = URL(string: UIApplication.openSettingsURLString) else { return }
        if UIApplication.shared.canOpenURL(settingsUrl) {
            UIApplication.shared.open(settingsUrl)
        }
    }
}

// MARK: - File Management Helpers
func getAppTempDirectory() -> URL {
    let tempDir = FileManager.default.temporaryDirectory
        .appendingPathComponent("TableTennisScore")
    
    // Ensure directory exists
    if !FileManager.default.fileExists(atPath: tempDir.path) {
        try? FileManager.default.createDirectory(at: tempDir, 
                                                withIntermediateDirectories: true)
    }
    
    return tempDir
}

func clearTempDirectoryContents() {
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



// MARK: - Game Helpers
func checkWinner(player1score: Int, player2score: Int) -> Int {
    if player1score >= 11 && player1score - player2score >= 2 { return 1 }
    if player2score >= 11 && player2score - player1score >= 2 { return 2 }
    return 0
}

func calculateCurrentServer(player1score: Int, player2score: Int, gameStartingServer: Int) -> Bool {
    let total = player1score + player2score
    if player1score >= 10 && player2score >= 10 {
        return gameStartingServer == 1 ? (total % 2 == 0) : (total % 2 == 1)
    } else {
        let changes = total / 2
        return gameStartingServer == 1 ? (changes % 2 == 0) : (changes % 2 == 1)
    }
}

// MARK: - Models
struct ScoreStamp: Identifiable {
    let id = UUID()
    let time: Double
    let p1Score: Int
    let p2Score: Int
    let p1Sets:  Int
    let p2Sets:  Int
    let p1Serving: Bool
}

struct ScoreSegment {
    let start: CMTime
    let end:   CMTime
    let p1, p2, p1Sets, p2Sets: Int
    let p1Serving: Bool
}

func buildSegments(from stamps: [ScoreStamp], duration: CMTime) -> [ScoreSegment] {
    let sorted = stamps.sorted { $0.time < $1.time }
    guard !sorted.isEmpty else {
        return [ScoreSegment(start: .zero, end: duration,
                             p1: 0, p2: 0, p1Sets: 0, p2Sets: 0, p1Serving: true)]
    }
    var segs: [ScoreSegment] = []
    for (i, s) in sorted.enumerated() {
        let start = CMTime(seconds: s.time, preferredTimescale: 600)
        let end   = (i + 1 < sorted.count)
            ? CMTime(seconds: sorted[i+1].time, preferredTimescale: 600)
            : duration
        segs.append(.init(start: start, end: end,
                          p1: s.p1Score, p2: s.p2Score,
                          p1Sets: s.p1Sets, p2Sets: s.p2Sets,
                          p1Serving: s.p1Serving))
    }
    return segs
}

// MARK: - Main Scoreboard Views (LIVE UI)
struct ScoreboardView: View {
    var isPad: Bool { UIDevice.current.userInterfaceIdiom == .pad }
    @Binding var player1score: Int
    @Binding var player2score: Int
    @Binding var player1set: Int
    @Binding var player2set: Int
    @Binding var setScores: [[Int]]
    @Binding var gameStartingServer: Int
    @Binding var serverSelected: Bool
    @Binding var player1Name: String
    @Binding var player2Name: String
    let isRecording: Bool

    @State private var showEndSetAlert = false
    @State private var pendingWinner: Int? = nil

    var body: some View {
        let screen = UIScreen.main.bounds
        let devWidth = max(screen.width, screen.height)
        let devHeight = min(screen.width, screen.height)
        let deviceWidth = isPad ? devWidth * 1.2 : devWidth
        let deviceHeight = isPad ? devHeight * 1.2 : devHeight
        let fontConstant = isPad ? 1.1 : 1.0

        ZStack {
            Color(red: 20/255, green: 25/255, blue: 45/255).ignoresSafeArea()

            VStack(spacing: deviceHeight * 0.05) {
                ZStack {
                    HStack(spacing: deviceWidth * 0.01) {
                        Text("\(player1set)")
                            .padding(.horizontal, deviceWidth * 0.023)
                            .padding(.vertical, deviceHeight * 0.026)
                            .background(Color.pink.opacity(0.2))
                            .cornerRadius(12)
                            .foregroundColor(.white)
                        Text("\(player2set)")
                            .padding(.horizontal, deviceWidth * 0.023)
                            .padding(.vertical, deviceHeight * 0.026)
                            .background(Color.red.opacity(0.2))
                            .cornerRadius(12)
                            .foregroundColor(.white)
                    }
                    .font(isPad ? .system(size: 0.057 * deviceWidth * fontConstant) : .largeTitle)
                    
                    HStack(spacing: isPad ? deviceWidth * 0.3 : deviceWidth * 0.2) {
                        TextField("Player 1", text: $player1Name)
                            .font(.system(size: isPad ? 0.02 * deviceWidth * fontConstant : 0.025 * deviceWidth * fontConstant, weight: .medium))
                            .foregroundColor(.white)
                            .multilineTextAlignment(.center)
                            .textFieldStyle(PlainTextFieldStyle())
                            .padding(.horizontal, 8)
                            .padding(.vertical, 6)
                            .background(Color.white.opacity(0.1))
                            .overlay(
                                RoundedRectangle(cornerRadius: 6)
                                    .stroke(Color.white.opacity(0.3), lineWidth: 1)
                            )
                            .cornerRadius(6)
                            .frame(maxWidth: deviceWidth * 0.2)
                        TextField("Player 2", text: $player2Name)
                            .font(.system(size: isPad ? 0.02 * deviceWidth * fontConstant : 0.025 * deviceWidth * fontConstant, weight: .medium))
                            .foregroundColor(.white)
                            .multilineTextAlignment(.center)
                            .textFieldStyle(PlainTextFieldStyle())
                            .padding(.horizontal, 8)
                            .padding(.vertical, 6)
                            .background(Color.white.opacity(0.1))
                            .overlay(
                                RoundedRectangle(cornerRadius: 6)
                                    .stroke(Color.white.opacity(0.3), lineWidth: 1)
                            )
                            .cornerRadius(6)
                            .frame(maxWidth: deviceWidth * 0.2)
                    }
                    .offset(y: deviceHeight * 0.04)
                }

                ZStack {
                    HStack(spacing: 0.036 * deviceWidth) {
                        Button {
                            if player1score > 0 { player1score -= 1; checkEnd() }
                        } label: {
                            Text("—")
                                .font(.system(size: 0.04 * deviceWidth * fontConstant, weight: .bold))
                                .frame(width: 0.08 * deviceWidth, height: 0.08 * deviceWidth)
                                .background(Color.red)
                                .foregroundColor(.white)
                                .clipShape(Circle())
                        }

                        Button {
                            if isStartState {
                                gameStartingServer = 1; serverSelected = true
                            } else {
                                player1score += 1; checkEnd()
                            }
                        } label: {
                            Text(isStartState ? "Starting\nServer" : "\(player1score)")
                                .font(isPad
                                    ? .system(size: 0.2 * deviceWidth * fontConstant)
                                    : .system(size: 0.237 * deviceWidth * fontConstant))
                                .lineLimit(2)
                                .minimumScaleFactor(0.01)
                                .frame(width: isPad ? 0.25*deviceWidth : 0.3*deviceWidth,
                                       height: isPad ? 0.5*deviceHeight : 0.65*deviceHeight)
                        }
                        .tint(.pink)
                        .buttonStyle(.borderedProminent)

                        Button {
                            if isStartState {
                                gameStartingServer = 2; serverSelected = true
                            } else {
                                player2score += 1; checkEnd()
                            }
                        } label: {
                            Text(isStartState ? "Starting\nServer" : "\(player2score)")
                                .font(isPad
                                    ? .system(size: 0.2 * deviceWidth * fontConstant)
                                    : .system(size: 0.237 * deviceWidth * fontConstant))
                                .lineLimit(2)
                                .minimumScaleFactor(0.01)
                                .frame(width: isPad ? 0.25*deviceWidth : 0.3*deviceWidth,
                                       height: isPad ? 0.5*deviceHeight : 0.65*deviceHeight)
                        }
                        .tint(.red)
                        .buttonStyle(.borderedProminent)

                        Button {
                            if player2score > 0 { player2score -= 1; checkEnd() }
                        } label: {
                            Text("—")
                                .font(.system(size: 0.04 * deviceWidth * fontConstant, weight: .bold))
                                .frame(width: 0.08 * deviceWidth, height: 0.08 * deviceWidth)
                                .background(Color.red)
                                .foregroundColor(.white)
                                .clipShape(Circle())
                        }
                    }

                    HStack(spacing: 0.036 * deviceWidth) {
                        Spacer().frame(width: 0.08 * deviceWidth)
                        VStack { Spacer(); if currentServerIsP1 { serverDot } else { serverDotPlaceholder } }
                            .frame(width: isPad ? 0.25*deviceWidth : 0.3*deviceWidth,
                                   height: isPad ? 0.5*deviceHeight : 0.65*deviceHeight)
                        VStack { Spacer(); if !currentServerIsP1 { serverDot } else { serverDotPlaceholder } }
                            .frame(width: isPad ? 0.25*deviceWidth : 0.3*deviceWidth,
                                   height: isPad ? 0.5*deviceHeight : 0.65*deviceHeight)
                        Spacer().frame(width: 0.08 * deviceWidth)
                    }
                }
            }
            .alert("End set?", isPresented: $showEndSetAlert) {
                Button("Cancel", role: .cancel) {
                    if pendingWinner == 1 { player1score -= 1 }
                    else if pendingWinner == 2 { player2score -= 1 }
                }
                Button("End Set", role: .destructive) {
                    if pendingWinner == 1 { player1set += 1 }
                    else if pendingWinner == 2 { player2set += 1 }
                    setScores.append([player1score, player2score])
                    player1score = 0; player2score = 0
                    gameStartingServer = (gameStartingServer == 1 ? 2 : 1)
                    pendingWinner = nil
                }
            } message: {
                Text("Are you sure you want to end the set?")
            }

            HStack(spacing: 8) {
                if isRecording {
                    Text("REC")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(.red)
                }
                Circle()
                    .fill(isRecording ? Color.red : Color.blue)
                    .frame(width: isRecording ? 20 : 12, height: isRecording ? 20 : 12)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
            .padding(20)
        }
    }

    private var isStartState: Bool {
        player1score == 0 && player2score == 0 && player1set == 0 && player2set == 0 && !serverSelected
    }
    private var currentServerIsP1: Bool {
        calculateCurrentServer(player1score: player1score, player2score: player2score, gameStartingServer: gameStartingServer)
    }
    private var serverDot: some View {
        Circle().fill(Color.black).frame(width: 20, height: 20)
    }
    private var serverDotPlaceholder: some View {
        Circle().fill(Color.clear).frame(width: 20, height: 20)
    }

    private func checkEnd() {
        let result = checkWinner(player1score: player1score, player2score: player2score)
        if result != 0 { pendingWinner = result; showEndSetAlert = true }
    }
}

struct GameResults: View {
    @Binding var setScores: [[Int]]
    @Binding var player1score: Int
    @Binding var player2score: Int
    @Binding var player1set: Int
    @Binding var player2set: Int
    @Binding var gameStartingServer: Int
    @Binding var serverSelected: Bool
    let isRecording: Bool

    @State private var showResetAlert = false
    var isPad: Bool { UIDevice.current.userInterfaceIdiom == .pad }

    var body: some View {
        let screen = UIScreen.main.bounds
        let devWidth = max(screen.width, screen.height)
        let devHeight = min(screen.width, screen.height)
        let deviceWidth = isPad ? devWidth * 1.2 : devWidth
        let deviceHeight = isPad ? devHeight * 1.2 : devHeight

        ZStack {
            Color.gray.ignoresSafeArea()
            VStack {
                Text("Game Results")
                    .font(.largeTitle)
                    .foregroundColor(.white)
                    .padding(.bottom, deviceHeight * 0.025)

                if setScores.isEmpty {
                    Text("No sets played yet.")
                        .font(.title2)
                        .foregroundColor(.white.opacity(0.7))
                        .padding(.top, deviceHeight * 0.025)
                } else {
                    HStack(spacing: 0.1 * deviceWidth) {
                        Text("P1").font(.headline).foregroundColor(.white)
                        Text("P2").font(.headline).foregroundColor(.white)
                    }
                    .padding(.horizontal)
                    .padding(.bottom, 5)

                    ForEach(setScores.indices, id: \.self) { i in
                        let p1 = setScores[i][0]
                        let p2 = setScores[i][1]
                        HStack(spacing: 0.05 * deviceWidth) {
                            Text("\(p1)")
                                .font(.title2)
                                .foregroundColor(.white)
                                .fontWeight(p1 > p2 ? .bold : .regular)
                                .padding(.horizontal, deviceWidth * 0.023)
                                .padding(.vertical, deviceHeight * 0.026)
                                .background(p1 > p2 ? Color.pink.opacity(0.2) : Color.clear)
                                .cornerRadius(p1 > p2 ? 12 : 0)
                                .lineLimit(1)
                                .minimumScaleFactor(0.01)

                            Text("\(p2)")
                                .font(.title2)
                                .foregroundColor(.white)
                                .fontWeight(p2 > p1 ? .bold : .regular)
                                .padding(.horizontal, deviceWidth * 0.023)
                                .padding(.vertical, deviceHeight * 0.026)
                                .background(p2 > p1 ? Color.red.opacity(0.2) : Color.clear)
                                .cornerRadius(p2 > p1 ? 12 : 0)
                                .lineLimit(1)
                                .minimumScaleFactor(0.01)
                        }
                        .padding(.horizontal)
                        .padding(.vertical, isPad ? 2 : -5)
                    }
                }
            }
            .padding()

            Button("Reset All") {
                showResetAlert = true
            }
            .font(.title2)
            .foregroundColor(.white)
            .padding()
            .background(Color.red)
            .cornerRadius(10)
            .alert("Reset Game?", isPresented: $showResetAlert) {
                Button("Cancel", role: .cancel) {}
                Button("Reset", role: .destructive) {
                    player1score = 0
                    player2score = 0
                    player1set = 0
                    player2set = 0
                    setScores = []
                    gameStartingServer = 1
                    serverSelected = false
                }
            } message: {
                Text("Are you sure you want to reset all scores and sets?")
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
            .padding(20)

            HStack(spacing: 8) {
                if isRecording {
                    Text("REC")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(.red)
                }
                Circle()
                    .fill(isRecording ? Color.red : Color.blue)
                    .frame(width: isRecording ? 20 : 12, height: isRecording ? 20 : 12)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
            .padding(20)
        }
    }
}

// MARK: - Live Overlay
struct ScoreOverlayView: View {
    let player1Name: String
    let player2Name: String
    let player1Score: Int
    let player2Score: Int
    let player1Set: Int
    let player2Set: Int
    let p1Serving: Bool

    private let dotSize: CGFloat = 14

    var body: some View {
        VStack(spacing: 2) {
            row(name: player1Name, set: player1Set, score: player1Score, showDot: p1Serving, bg: .pink)
            row(name: player2Name, set: player2Set, score: player2Score, showDot: !p1Serving, bg: .red)
        }
        .shadow(color: .black.opacity(0.3), radius: 2, x: 1, y: 1)
    }

    private func row(name: String, set: Int, score: Int, showDot: Bool, bg: Color) -> some View {
        HStack(spacing: 8) {
            serverDot(show: showDot)
            Text(name).font(.system(size: 12, weight: .semibold)).foregroundColor(.white)
                .lineLimit(1).minimumScaleFactor(0.5)
            Text("\(set)").font(.system(size: 14, weight: .bold)).foregroundColor(.white)
            Text("\(score)").font(.system(size: 18, weight: .bold)).foregroundColor(.white)
                .lineLimit(1).minimumScaleFactor(0.5)
        }
        .padding(.horizontal, 8).padding(.vertical, 4)
        .background(bg.opacity(0.9))
    }

    private func serverDot(show: Bool) -> some View {
        Circle()
            .fill(show ? Color.yellow : Color.clear)
            .frame(width: dotSize, height: dotSize)
            .overlay(Circle().stroke(Color.black, lineWidth: show ? 1 : 0))
    }
}

// MARK: - Export-only Overlay
struct ExportScoreboardView: View {
    let player1Name: String
    let player2Name: String
    let player1Score: Int
    let player2Score: Int
    let player1Set: Int
    let player2Set: Int
    let p1Serving: Bool

    private let dotSize: CGFloat = 14

    var body: some View {
        VStack(spacing: 2) {
            row(name: player1Name, set: player1Set, score: player1Score, showDot: p1Serving, bg: .pink)
            row(name: player2Name, set: player2Set, score: player2Score, showDot: !p1Serving, bg: .red)
        }
        .shadow(color: .black.opacity(0.3), radius: 2, x: 1, y: 1)
    }

    private func row(name: String, set: Int, score: Int, showDot: Bool, bg: Color) -> some View {
        HStack(spacing: 6) {
            serverDot(show: showDot)
            Text(name).font(.system(size: 18, weight: .semibold)).foregroundColor(.white)
            Text("\(set)").font(.system(size: 20, weight: .bold)).foregroundColor(.white)
            Text("\(score)").font(.system(size: 26, weight: .bold)).foregroundColor(.white)
        }
        .padding(.horizontal, 10).padding(.vertical, 6)
        .background(bg.opacity(0.9))
    }

    private func serverDot(show: Bool) -> some View {
        Circle()
            .fill(show ? Color.yellow : Color.clear)
            .frame(width: dotSize, height: dotSize)
            .overlay(Circle().stroke(Color.black, lineWidth: show ? 1 : 0))
    }
}

// MARK: - Camera Model
final class CameraModel: NSObject, ObservableObject, AVCaptureFileOutputRecordingDelegate {
    @Published var isRecording = false
    @Published var isSaving = false
    @Published var showAlert = false
    @Published var alertMessage = ""

    @Published var player1Score = 0
    @Published var player2Score = 0
    @Published var player1Set = 0
    @Published var player2Set = 0
    @Published var gameStartingServer = 1

    var scoreStamps: [ScoreStamp] = []
    var recordingStartTime: Date?

    var onRecordingStop: ((_ rawURL: URL) -> Void)?

    let session = AVCaptureSession()
    let movieOutput = AVCaptureMovieFileOutput()
    var previewLayer: AVCaptureVideoPreviewLayer!

    func setupSessionIfAuthorized() {
        guard AVCaptureDevice.authorizationStatus(for: .video) == .authorized else {
            alertMessage = "Camera access is required for recording."
            showAlert = true
            return
        }
        setupSession()
    }

    func setupSession() {
        session.beginConfiguration()

        guard let videoDevice = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
              let videoInput = try? AVCaptureDeviceInput(device: videoDevice),
              session.canAddInput(videoInput) else {
            alertMessage = "Unable to access back camera."
            showAlert = true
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

        DispatchQueue.main.async { self.updatePreviewOrientation() }
        DispatchQueue.global(qos: .background).async { self.session.startRunning() }
    }

    func updatePreviewOrientation() {
        guard let previewLayer = previewLayer,
              let connection = previewLayer.connection,
              connection.isVideoOrientationSupported else { return }

        switch UIDevice.current.orientation {
        case .landscapeLeft:  connection.videoOrientation = .landscapeRight
        case .landscapeRight: connection.videoOrientation = .landscapeLeft
        default:              connection.videoOrientation = .landscapeRight
        }
    }

    func toggleRecording() {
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

            let tempURL = getAppTempDirectory()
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
        DispatchQueue.main.async { self.isRecording.toggle() }
    }

    func fileOutput(_ output: AVCaptureFileOutput,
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
        }
        onRecordingStop?(outputFileURL)
    }

    func logScoreIfRecording(p1: Int, p2: Int, s1: Int, s2: Int, p1Serving: Bool) {
        guard isRecording, let start = recordingStartTime else { return }
        let t = Date().timeIntervalSince(start)
        scoreStamps.append(ScoreStamp(time: t,
                                      p1Score: p1, p2Score: p2,
                                      p1Sets: s1, p2Sets: s2,
                                      p1Serving: p1Serving))
    }

    // MARK: – Photo‑library save
    func saveVideoToLibrary(from url: URL) {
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
                        clearTempDirectoryContents()
                    }
                }
            }
        }
    }
}

// MARK: - Preview Wrapper
struct CameraPreview: UIViewRepresentable {
    @ObservedObject var camera: CameraModel
    let player1Name: String
    let player2Name: String

    func makeUIView(context: Context) -> UIView {
        let view = UIView(frame: UIScreen.main.bounds)
        camera.previewLayer = AVCaptureVideoPreviewLayer(session: camera.session)
        camera.previewLayer.frame = view.frame
        camera.previewLayer.videoGravity = .resizeAspectFill
        view.layer.addSublayer(camera.previewLayer)
        camera.setupSessionIfAuthorized()
        return view
    }

    func updateUIView(_ uiView: UIView, context: Context) {
        uiView.subviews.forEach { $0.removeFromSuperview() }

        let p1Serve = calculateCurrentServer(player1score: camera.player1Score,
                                             player2score: camera.player2Score,
                                             gameStartingServer: camera.gameStartingServer)

        let overlay = UIHostingController(rootView: ScoreOverlayView(
            player1Name: player1Name, player2Name: player2Name,
            player1Score: camera.player1Score, player2Score: camera.player2Score,
            player1Set: camera.player1Set,     player2Set: camera.player2Set,
            p1Serving: p1Serve
        )).view!
        overlay.backgroundColor = .clear
        overlay.translatesAutoresizingMaskIntoConstraints = false
        uiView.addSubview(overlay)
        NSLayoutConstraint.activate([
            overlay.leadingAnchor.constraint(equalTo: uiView.leadingAnchor, constant: 20),
            overlay.bottomAnchor.constraint(equalTo: uiView.bottomAnchor, constant: -20)
        ])
    }
}

// MARK: - Recorder Screen
struct VideoRecorderView: View {
    @ObservedObject var camera: CameraModel
    let player1Name: String
    let player2Name: String

    var body: some View {
        ZStack {
            CameraPreview(camera: camera, player1Name: player1Name, player2Name: player2Name).ignoresSafeArea()
            
            // Saving overlay
            if camera.isSaving {
                Color.black.opacity(0.7).ignoresSafeArea()
                VStack(spacing: 20) {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                        .scaleEffect(2.0)
                    Text("Saving to Photos")
                        .font(.title2)
                        .foregroundColor(.white)
                    Text("Don't close app")
                        .font(.title3)
                        .foregroundColor(.white.opacity(0.8))
                }
            }
            
            VStack {
                Spacer()
                HStack {
                    Spacer()
                    Button { camera.toggleRecording() } label: {
                        Image(systemName: camera.isRecording ? "stop.circle.fill" : "record.circle.fill")
                            .resizable()
                            .frame(width: 70, height: 70)
                            .foregroundColor(camera.isRecording ? .red : .blue)
                    }
                    .disabled(camera.isSaving)
                    .padding(.bottom, 30)
                    Spacer()
                }
            }
        }
        .alert(isPresented: $camera.showAlert) {
            Alert(title: Text(camera.alertMessage.contains("successfully") ? "Success" : "Error"),
                  message: Text(camera.alertMessage),
                  dismissButton: .default(Text("OK")))
        }
    }
}

// MARK: - SwiftUI → CGImage
func renderSwiftUIViewToImage<V: View>(_ view: V, size: CGSize, scale: CGFloat = UIScreen.main.scale) -> CGImage? {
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

func makeImageLayer(image: CGImage, frame: CGRect, start: CFTimeInterval, duration: CFTimeInterval) -> CALayer {
    let l = CALayer()
    l.contents = image
    l.frame = frame
    l.contentsScale = UIScreen.main.scale
    l.beginTime = start
    l.duration  = duration
    return l
}

// MARK: - Video Exporter (with 2× processed scoreboard)
final class VideoExporter {
    private static var activeExporter: AVAssetExportSession?
    private static var backgroundTaskID: UIBackgroundTaskIdentifier = .invalid
    
    private struct ExportState: Codable {
        let rawURL: URL
        let outputURL: URL
        let startTime: Date
    }
    
    private static let exportStateKey = "com.tabletennisscore.activeExport"
    
    static func exportWithOverlay(rawURL: URL,
                                  stamps: [ScoreStamp],
                                  overlayBuilder: @escaping (_ seg: ScoreSegment, _ size: CGSize) -> CGImage?,
                                  completion: @escaping (Result<URL, Error>) -> Void) {
        
        // Begin background task
        backgroundTaskID = UIApplication.shared.beginBackgroundTask(withName: "VideoExport") {
            // Background task expiration handler
            print("Background task expired, cancelling export")
            activeExporter?.cancelExport()
            activeExporter = nil
            clearExportState()
            endBackgroundTask()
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

                let segments = buildSegments(from: stamps, duration: duration)

                // Change from 1.5× to 2× size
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
                        let layer = makeImageLayer(image: img,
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

                let outURL = getAppTempDirectory()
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
                    activeExporter = nil // Clear reference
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
                        clearExportState()
                        endBackgroundTask()
                    }
                }
            } catch {
                DispatchQueue.main.async {
                    completion(.failure(error))
                    clearExportState()
                    endBackgroundTask()
                }
            }
        }
    }
    
    static func cancelActiveExport() {
        activeExporter?.cancelExport()
        activeExporter = nil
        endBackgroundTask()
    }
    
    private static func endBackgroundTask() {
        if backgroundTaskID != .invalid {
            UIApplication.shared.endBackgroundTask(backgroundTaskID)
            backgroundTaskID = .invalid
        }
    }
    
    private static func saveExportState(_ state: ExportState) {
        if let encoded = try? JSONEncoder().encode(state) {
            UserDefaults.standard.set(encoded, forKey: exportStateKey)
        }
    }
    
    private static func clearExportState() {
        UserDefaults.standard.removeObject(forKey: exportStateKey)
    }
    
    private static func getStoredExportState() -> ExportState? {
        guard let data = UserDefaults.standard.data(forKey: exportStateKey),
              let state = try? JSONDecoder().decode(ExportState.self, from: data) else {
            return nil
        }
        return state
    }
}

// MARK: - Root View
struct ContentView: View {
    @State private var selectedTab = 1

    @State private var player1score = 0
    @State private var player2score = 0
    @State private var player1set = 0
    @State private var player2set = 0
    @State private var setScores: [[Int]] = []
    @State private var gameStartingServer = 1
    @State private var serverSelected = false
    @State private var player1Name = "Player 1"
    @State private var player2Name = "Player 2"

    @StateObject private var camera = CameraModel()
    @StateObject private var permissionManager = PermissionManager()

    var body: some View {
        TabView(selection: $selectedTab) {
            GameResults(setScores: $setScores,
                        player1score: $player1score,
                        player2score: $player2score,
                        player1set: $player1set,
                        player2set: $player2set,
                        gameStartingServer: $gameStartingServer,
                        serverSelected: $serverSelected,
                        isRecording: camera.isRecording)
                .tag(0)

            ScoreboardView(player1score: $player1score,
                           player2score: $player2score,
                           player1set: $player1set,
                           player2set: $player2set,
                           setScores: $setScores,
                           gameStartingServer: $gameStartingServer,
                           serverSelected: $serverSelected,
                           player1Name: $player1Name,
                           player2Name: $player2Name,
                           isRecording: camera.isRecording)
                .tag(1)

            VideoRecorderView(camera: camera, player1Name: player1Name, player2Name: player2Name)
                .tag(2)
        }
        .tabViewStyle(.page(indexDisplayMode: .never))
        .ignoresSafeArea()
        .onChange(of: player1score) { newVal in
            camera.player1Score = newVal
            let serveP1 = calculateCurrentServer(player1score: newVal,
                                                 player2score: player2score,
                                                 gameStartingServer: gameStartingServer)
            camera.logScoreIfRecording(p1: newVal, p2: player2score,
                                       s1: player1set, s2: player2set,
                                       p1Serving: serveP1)
        }
        .onChange(of: player2score) { newVal in
            camera.player2Score = newVal
            let serveP1 = calculateCurrentServer(player1score: player1score,
                                                 player2score: newVal,
                                                 gameStartingServer: gameStartingServer)
            camera.logScoreIfRecording(p1: player1score, p2: newVal,
                                       s1: player1set, s2: player2set,
                                       p1Serving: serveP1)
        }
        .onChange(of: player1set) { camera.player1Set = $0 }
        .onChange(of: player2set) { camera.player2Set = $0 }
        .onChange(of: gameStartingServer) { camera.gameStartingServer = $0 }
        .onChange(of: camera.isRecording) { rec in if rec { camera.recordingStartTime = Date() } }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.didEnterBackgroundNotification)) { _ in
            // Cancel any active exports when app goes to background to prevent resource leaks
            VideoExporter.cancelActiveExport()
        }
        .onAppear {
            // Request all permissions when app first opens
            permissionManager.checkAndRequestAllPermissions()
            
            camera.onRecordingStop = { rawURL in
                camera.isSaving = true
                VideoExporter.exportWithOverlay(
                    rawURL: rawURL,
                    stamps: camera.scoreStamps,
                    overlayBuilder: { seg, size in
                        let view = ExportScoreboardView(
                            player1Name: player1Name, player2Name: player2Name,
                            player1Score: seg.p1,    player2Score: seg.p2,
                            player1Set: seg.p1Sets,  player2Set: seg.p2Sets,
                            p1Serving: seg.p1Serving
                        )
                        return renderSwiftUIViewToImage(view, size: size)
                    }
                ) { result in
                    switch result {
                    case .success(let outURL):
                        // save & delete in completion
                        camera.saveVideoToLibrary(from: outURL)

                    case .failure(let err):
                        camera.isSaving = false
                        camera.alertMessage = "Overlay export failed: \(err.localizedDescription)"
                        camera.showAlert = true
                    }
                    // clear in‐memory stamps & times
                    camera.scoreStamps.removeAll()
                    camera.recordingStartTime = nil

                    // delete the raw .mov immediately
                    do {
                        try FileManager.default.removeItem(at: rawURL)
                    } catch {
                        print("⚠️ Couldn't delete raw .mov: \(error)")
                    }
                }
            }
        }
        .alert("Permissions Required", isPresented: $permissionManager.showPermissionAlert) {
            Button("Open Settings") {
                permissionManager.openAppSettings()
            }
            Button("Cancel", role: .cancel) { }
        } message: {
            Text(permissionManager.permissionDeniedMessage)
        }
    }
}
