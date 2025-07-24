// Swift 5 / iOS 16+
// Live overlay unchanged size. Export overlay is wider to fit double‑digit scores.
// Both live & export reserve space for the server dot so widths don’t jump.

import SwiftUI
import AVFoundation
import Photos
import UIKit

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

                ZStack {
                    HStack(spacing: 0.036 * deviceWidth) {
                        Button {
                            if player1score > 0 { player1score -= 1; checkEnd() }
                        } label: {
                            Text("—")
                                .font(.system(size: 0.04 * deviceWidth * fontConstant, weight: .bold))
                                .frame(width: 0.08 * deviceWidth, height: 0.08 * deviceWidth)
                                .background(Color.red).foregroundColor(.white)
                                .clipShape(Circle())
                        }.buttonStyle(.plain)

                        Button {
                            if isStartState {
                                gameStartingServer = 1; serverSelected = true
                            } else {
                                player1score += 1; checkEnd()
                            }
                        } label: {
                            Text(isStartState ? "Starting\nServer" : "\(player1score)")
                                .font(isPad ? .system(size: 0.2 * deviceWidth * fontConstant)
                                            : .system(size: 0.237 * deviceWidth * fontConstant))
                                .lineLimit(2).minimumScaleFactor(0.01)
                                .frame(width: isPad ? 0.25*deviceWidth : 0.3*deviceWidth,
                                       height: isPad ? 0.5*deviceHeight : 0.65*deviceHeight)
                        }
                        .tint(.pink).buttonStyle(.borderedProminent)

                        Button {
                            if isStartState {
                                gameStartingServer = 2; serverSelected = true
                            } else {
                                player2score += 1; checkEnd()
                            }
                        } label: {
                            Text(isStartState ? "Starting\nServer" : "\(player2score)")
                                .font(isPad ? .system(size: 0.2 * deviceWidth * fontConstant)
                                            : .system(size: 0.237 * deviceWidth * fontConstant))
                                .lineLimit(2).minimumScaleFactor(0.01)
                                .frame(width: isPad ? 0.25*deviceWidth : 0.3*deviceWidth,
                                       height: isPad ? 0.5*deviceHeight : 0.65*deviceHeight)
                        }
                        .tint(.red).buttonStyle(.borderedProminent)

                        Button {
                            if player2score > 0 { player2score -= 1; checkEnd() }
                        } label: {
                            Text("—")
                                .font(.system(size: 0.04 * deviceWidth * fontConstant, weight: .bold))
                                .frame(width: 0.08 * deviceWidth, height: 0.08 * deviceWidth)
                                .background(Color.red).foregroundColor(.white)
                                .clipShape(Circle())
                        }.buttonStyle(.plain)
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
            .alert("End set?", isPresented: $showEndSetAlert, actions: {
                Button("Cancel", role: .cancel) {
                    if pendingWinner == 1 { player1score -= 1 }
                    else if pendingWinner == 2 { player2score -= 1 }
                }
                Button("End Set", role: .destructive) {
                    if pendingWinner == 1 { player1set += 1 } else if pendingWinner == 2 { player2set += 1 }
                    setScores.append([player1score, player2score])
                    player1score = 0; player2score = 0
                    gameStartingServer = (gameStartingServer == 1 ? 2 : 1)
                    pendingWinner = nil
                }
            }, message: { Text("Are you sure you want to end the set?") })

            Circle().fill(isRecording ? Color.red : Color.blue)
                .frame(width: isRecording ? 20 : 12, height: isRecording ? 20 : 12)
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
    private var serverDot: some View { Circle().fill(Color.black).frame(width: 20, height: 20) }
    private var serverDotPlaceholder: some View { Circle().fill(Color.clear).frame(width: 20, height: 20) }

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
                Text("Game Results").font(.largeTitle).foregroundColor(.white)
                    .padding(.bottom, deviceHeight*0.025)

                if setScores.isEmpty {
                    Text("No sets played yet.")
                        .font(.title2)
                        .foregroundColor(.white.opacity(0.7))
                        .padding(.top, deviceHeight*0.025)
                } else {
                    HStack(spacing: 0.1*deviceWidth) {
                        Text("P1").font(.headline).foregroundColor(.white)
                        Text("P2").font(.headline).foregroundColor(.white)
                    }.padding(.horizontal).padding(.bottom, 5)

                    ForEach(setScores.indices, id: \.self) { i in
                        let p1 = setScores[i][0]
                        let p2 = setScores[i][1]
                        HStack(spacing: 0.05*deviceWidth) {
                            Text("\(p1)")
                                .font(.title2).foregroundColor(.white)
                                .fontWeight(p1 > p2 ? .bold : .regular)
                                .padding(.horizontal, deviceWidth * 0.023)
                                .padding(.vertical, deviceHeight * 0.026)
                                .background(p1 > p2 ? Color.pink.opacity(0.2) : Color.clear)
                                .cornerRadius(p1 > p2 ? 12 : 0)
                                .lineLimit(1).minimumScaleFactor(0.01)

                            Text("\(p2)")
                                .font(.title2).foregroundColor(.white)
                                .fontWeight(p2 > p1 ? .bold : .regular)
                                .padding(.horizontal, deviceWidth * 0.023)
                                .padding(.vertical, deviceHeight * 0.026)
                                .background(p2 > p1 ? Color.red.opacity(0.2) : Color.clear)
                                .cornerRadius(p2 > p1 ? 12 : 0)
                                .lineLimit(1).minimumScaleFactor(0.01)
                        }
                        .padding(.horizontal)
                        .padding(.vertical, isPad ? 2 : -5)
                    }
                }
            }.padding()

            Button("Reset All") { showResetAlert = true }
                .font(.title2).foregroundColor(.white)
                .padding().background(Color.red).cornerRadius(10)
                .alert("Reset Game?", isPresented: $showResetAlert) {
                    Button("Cancel", role: .cancel) {}
                    Button("Reset", role: .destructive) {
                        player1score = 0; player2score = 0
                        player1set = 0;  player2set = 0
                        setScores = []
                        gameStartingServer = 1
                        serverSelected = false
                    }
                } message: {
                    Text("Are you sure you want to reset all scores and sets?")
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
                .padding(20)

            Circle().fill(isRecording ? Color.red : Color.blue)
                .frame(width: isRecording ? 20 : 12, height: isRecording ? 20 : 12)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                .padding(20)
        }
    }
}

// MARK: - Live Overlay (placeholders to keep width stable)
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

// MARK: - Export-only Overlay (wider, fixed size, placeholders)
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

    func checkPermissionsAndSetup() {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized: setupSession()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { granted in if granted { self.setupSession() } }
        default:
            self.alertMessage = "Camera access was denied."
            self.showAlert = true
        }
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

        if session.canAddOutput(movieOutput) { session.addOutput(movieOutput) }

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
        } else {
            scoreStamps.removeAll()
            recordingStartTime = Date()

            let tempURL = FileManager.default.temporaryDirectory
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
            self.alertMessage = "Error recording video: \(error.localizedDescription)"
            self.showAlert = true
            return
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
}

// MARK: - Preview Wrapper
struct CameraPreview: UIViewRepresentable {
    @ObservedObject var camera: CameraModel

    func makeUIView(context: Context) -> UIView {
        let view = UIView(frame: UIScreen.main.bounds)
        camera.previewLayer = AVCaptureVideoPreviewLayer(session: camera.session)
        camera.previewLayer.frame = view.frame
        camera.previewLayer.videoGravity = .resizeAspectFill
        view.layer.addSublayer(camera.previewLayer)
        camera.checkPermissionsAndSetup()
        return view
    }

    func updateUIView(_ uiView: UIView, context: Context) {
        uiView.subviews.forEach { $0.removeFromSuperview() }

        let p1Serve = calculateCurrentServer(player1score: camera.player1Score,
                                             player2score: camera.player2Score,
                                             gameStartingServer: camera.gameStartingServer)

        let overlay = UIHostingController(rootView: ScoreOverlayView(
            player1Name: "Player 1", player2Name: "Player 2",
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
    var body: some View {
        ZStack {
            CameraPreview(camera: camera).edgesIgnoringSafeArea(.all)
            VStack {
                Spacer()
                HStack {
                    Spacer()
                    Button { camera.toggleRecording() } label: {
                        Image(systemName: camera.isRecording ? "stop.circle.fill" : "record.circle.fill")
                            .resizable().frame(width: 70, height: 70)
                            .foregroundColor(camera.isRecording ? .red : .blue)
                    }
                    .padding(.bottom, 30)
                    Spacer()
                }
            }
        }
        .alert(isPresented: $camera.showAlert) {
            Alert(title: Text("Camera Error"),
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

// MARK: - Exporter
final class VideoExporter {
    static func exportWithOverlay(rawURL: URL,
                                  stamps: [ScoreStamp],
                                  overlayBuilder: (_ seg: ScoreSegment, _ size: CGSize) -> CGImage?,
                                  completion: @escaping (Result<URL, Error>) -> Void) {

        let asset = AVURLAsset(url: rawURL)
        guard let vTrackOrig = asset.tracks(withMediaType: .video).first else {
            completion(.failure(NSError(domain: "NoVideoTrack", code: -1)))
            return
        }

        let comp = AVMutableComposition()
        let vTrack = comp.addMutableTrack(withMediaType: .video,
                                          preferredTrackID: kCMPersistentTrackID_Invalid)!
        try? vTrack.insertTimeRange(CMTimeRange(start: .zero, duration: asset.duration),
                                    of: vTrackOrig, at: .zero)

        if let aTrackOrig = asset.tracks(withMediaType: .audio).first {
            let aTrack = comp.addMutableTrack(withMediaType: .audio,
                                              preferredTrackID: kCMPersistentTrackID_Invalid)!
            try? aTrack.insertTimeRange(CMTimeRange(start: .zero, duration: asset.duration),
                                        of: aTrackOrig, at: .zero)
        }

        let instruction = AVMutableVideoCompositionInstruction()
        instruction.timeRange = CMTimeRange(start: .zero, duration: asset.duration)
        let layerInstruction = AVMutableVideoCompositionLayerInstruction(assetTrack: vTrack)
        instruction.layerInstructions = [layerInstruction]

        let vc = AVMutableVideoComposition()
        vc.instructions = [instruction]
        vc.frameDuration = CMTime(value: 1, timescale: 30)
        vc.renderSize = vTrackOrig.naturalSize

        // Core Animation tree
        let parent = CALayer()
        let videoLayer = CALayer()
        parent.frame = CGRect(origin: .zero, size: vc.renderSize)
        videoLayer.frame = parent.frame
        parent.addSublayer(videoLayer)

        let segments = buildSegments(from: stamps, duration: asset.duration)

        // Wider overlay for double digits
        let scoreboardSize = CGSize(width: 600, height: 180)
        let scoreboardFrame = CGRect(x: 12,
                                     y: vc.renderSize.height - (scoreboardSize.height + 12),
                                     width: scoreboardSize.width,
                                     height: scoreboardSize.height)

        for seg in segments {
            if let img = overlayBuilder(seg, scoreboardSize) {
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

        let outURL = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension("mp4")

        let exporter = AVAssetExportSession(asset: comp,
                                            presetName: AVAssetExportPresetHighestQuality)!
        exporter.outputURL = outURL
        exporter.outputFileType = .mp4
        exporter.videoComposition = vc
        exporter.exportAsynchronously {
            DispatchQueue.main.async {
                if exporter.status == .completed {
                    completion(.success(outURL))
                } else {
                    completion(.failure(exporter.error ?? NSError(domain: "ExportFailed", code: -2)))
                }
            }
        }
    }
}

// MARK: - Root (no App Entry section here)
struct ContentView: View {
    @State private var selectedTab = 1

    @State private var player1score = 0
    @State private var player2score = 0
    @State private var player1set = 0
    @State private var player2set = 0
    @State private var setScores: [[Int]] = []
    @State private var gameStartingServer = 1
    @State private var serverSelected = false

    @StateObject private var camera = CameraModel()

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
                           isRecording: camera.isRecording)
                .tag(1)

            VideoRecorderView(camera: camera).tag(2)
        }
        .tabViewStyle(.page)
        .indexViewStyle(.page(backgroundDisplayMode: .never))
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
        .onAppear {
            camera.onRecordingStop = { rawURL in
                VideoExporter.exportWithOverlay(
                    rawURL: rawURL,
                    stamps: camera.scoreStamps,
                    overlayBuilder: { seg, size in
                        let view = ExportScoreboardView(
                            player1Name: "Player 1", player2Name: "Player 2",
                            player1Score: seg.p1,    player2Score: seg.p2,
                            player1Set: seg.p1Sets,  player2Set: seg.p2Sets,
                            p1Serving: seg.p1Serving
                        )
                        return renderSwiftUIViewToImage(view, size: size)
                    }
                ) { result in
                    switch result {
                    case .success(let url):
                        UISaveVideoAtPathToSavedPhotosAlbum(url.path, nil, nil, nil)
                    case .failure(let err):
                        camera.alertMessage = "Overlay export failed: \(err.localizedDescription)"
                        camera.showAlert = true
                    }
                    camera.scoreStamps.removeAll()
                    camera.recordingStartTime = nil
                }
            }
        }
    }
}


// MARK: - Add some cool lines
// MARK: - Add some cool lines
// MARK: - Add some cool lines
// MARK: - Add some cool lines
// MARK: - Add some cool lines
// MARK: - Add some cool lines
// MARK: - Add some cool lines
// MARK: - Add some cool lines
// MARK: - Add some cool lines
// MARK: - Add some cool lines
