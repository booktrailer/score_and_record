import SwiftUI
import UIKit
import AVFoundation
import Photos
import ReplayKit

func checkWinner(player1score: Int, player2score: Int) -> Int {
    if player1score >= 11 && player1score - player2score >= 2 {
        return 1 // Player 1 wins
    } else if player2score >= 11 && player2score - player1score >= 2 {
        return 2 // Player 2 wins
    } else {
        return 0 // No winner yet
    }
}

struct ScoreboardView: View {
    var isPad: Bool {
        UIDevice.current.userInterfaceIdiom == .pad
    }
    
    // These are now @Binding as they are owned by ContentView
    @Binding var player1score: Int
    @Binding var player2score: Int
    @Binding var player1set: Int
    @Binding var player2set: Int
    @Binding var setScores:Array<Array<Int>>
    let isRecording: Bool
    
    @State private var showEndSetAlert = false
    @State private var pendingWinner: Int? = nil
    
    var body: some View {
        // screen size
        let screenSize = UIScreen.main.bounds
        let devWidth = max(screenSize.width, screenSize.height)
        let devHeight = min(screenSize.width, screenSize.height)
        
        let deviceWidth = isPad ? devWidth * 1.2 : devWidth
        let deviceHeight = isPad ? devHeight * 1.2 : devHeight
        let fontConstant = isPad ? 1.1 : 1.0
        
        ZStack {
            Color(red: 20/255, green: 25/255, blue: 45/255)
                .ignoresSafeArea() // Ensure the background color fills the safe area
            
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
                
                // points
                HStack(spacing: 0.036 * deviceWidth) {
                    // Minus button for Player 1
                    Button {
                        if player1score > 0 {
                            player1score -= 1
                            let result = checkWinner(player1score: player1score, player2score: player2score)
                            if result != 0 {
                                pendingWinner = result
                                showEndSetAlert = true
                            }
                        }
                    } label: {
                        // Changed label to em dash
                        Text("—")
                            // Adjusted font size for visibility in a circle
                            .font(.system(size: 0.04 * deviceWidth * fontConstant, weight: .bold))
                            // Fixed frame for circular shape
                            .frame(width: 0.08 * deviceWidth, height: 0.08 * deviceWidth)
                            // Set background to bright red
                            .background(Color.red)
                            // Set text color to white for contrast
                            .foregroundColor(.white)
                            // Clip to a circular shape
                            .clipShape(Circle())
                    }
                    .buttonStyle(.plain)
                    .tint(.clear)

                    // Player 1 Score Button - Height adjusted to make it longer on iPad only
                    Button {
                        player1score += 1
                        let result = checkWinner(player1score: player1score, player2score: player2score)
                        if result != 0 {
                            pendingWinner = result
                            showEndSetAlert = true
                        }
                    } label: {
                        Text("\(player1score)")
                            .font(isPad ? .system(size: 0.2 * deviceWidth * fontConstant) : .system(size: 0.237 * deviceWidth * fontConstant))
                            .lineLimit(1) // Ensures text stays on one line
                            .minimumScaleFactor(0.01) // Allows text to shrink to 1% of its original size
                            .frame(width: isPad ? 0.25*deviceWidth : 0.3 * deviceWidth, height: isPad ? 0.5 * deviceHeight : 0.65 * deviceHeight) // Conditional height
                    }
                    .tint(.pink)
                    .buttonStyle(.borderedProminent)
                    
                    // Player 2 Score Button - Height adjusted to make it longer on iPad only
                    Button {
                        player2score += 1
                        let result = checkWinner(player1score: player1score, player2score: player2score)
                        if result != 0 {
                            pendingWinner = result
                            showEndSetAlert = true
                        }
                    } label: {
                        Text("\(player2score)")
                            .font(isPad ? .system(size: 0.2 * deviceWidth * fontConstant) : .system(size: 0.237 * deviceWidth * fontConstant))
                            .lineLimit(1) // Ensures text stays on one line
                            .minimumScaleFactor(0.01) // Allows text to shrink to 1% of its original size
                            .frame(width: isPad ? 0.25*deviceWidth : 0.3 * deviceWidth, height: isPad ? 0.5 * deviceHeight : 0.65 * deviceHeight) // Conditional height
                    }
                    .tint(.red)
                    .buttonStyle(.borderedProminent)

                    // Minus button for Player 2
                    Button {
                        if player2score > 0 {
                            player2score -= 1
                            let result = checkWinner(player1score: player1score, player2score: player2score)
                            if result != 0 {
                                pendingWinner = result
                                showEndSetAlert = true
                            }
                        }
                    } label: {
                        // Changed label to em dash
                        Text("—")
                            // Adjusted font size for visibility in a circle
                            .font(.system(size: 0.04 * deviceWidth * fontConstant, weight: .bold))
                            // Fixed frame for circular shape
                            .frame(width: 0.08 * deviceWidth, height: 0.08 * deviceWidth)
                            // Set background to bright red
                            .background(Color.red)
                            // Set text color to white for contrast
                            .foregroundColor(.white)
                            // Clip to a circular shape
                            .clipShape(Circle())
                    }
                    .buttonStyle(.plain)
                    .tint(.clear)
                }
            }
            .alert("End set?", isPresented: $showEndSetAlert, actions: {
                Button("Cancel", role: .cancel) {
                    if pendingWinner == 1 {
                        player1score -= 1
                    } else if pendingWinner == 2 {
                        player2score -= 1
                    }
                }
                
                Button("End Set", role: .destructive) {
                    if pendingWinner == 1 {
                        player1set += 1
                    } else if pendingWinner == 2 {
                        player2set += 1
                    }
                    setScores.append([player1score,player2score])
                    player1score = 0
                    player2score = 0
                    pendingWinner = nil
                }
            }, message: {
                Text("Are you sure you want to end the set?")
            })
            
            // Recording indicator in top-right corner
            Circle()
                .fill(isRecording ? Color.red : Color.blue)
                .frame(width: isRecording ? 20 : 12, height: isRecording ? 20 : 12)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                .padding(20)
        }
    }
}

struct GameResults: View {
    @Binding var setScores: Array<Array<Int>>
    // Add bindings for the scores and sets to reset them
    @Binding var player1score: Int
    @Binding var player2score: Int
    @Binding var player1set: Int
    @Binding var player2set: Int
    let isRecording: Bool
    
    @State private var showResetAlert = false // State for the new reset alert
    
    var isPad: Bool {
        UIDevice.current.userInterfaceIdiom == .pad
    }
    
    var body: some View {
        // screen size
        let screenSize = UIScreen.main.bounds
        let devWidth = max(screenSize.width, screenSize.height)
        let devHeight = min(screenSize.width, screenSize.height)
        let deviceWidth = isPad ? devWidth * 1.2 : devWidth
        let deviceHeight = isPad ? devHeight * 1.2 : devHeight
        
        ZStack {
            Color.gray.ignoresSafeArea() // Ensure the background color fills the safe area
            
            // Main content VStack
            VStack {
                Text("Game Results")
                    .font(.largeTitle)
                    .foregroundColor(.white)
                    .padding(.bottom, deviceHeight*0.025) // Add space below the title

                // Check if setScores is empty and display a message
                if setScores.isEmpty {
                    Text("No sets played yet.")
                        .font(.title2)
                        .foregroundColor(.white.opacity(0.7))
                        .padding(.top, deviceHeight*0.025)
                } else {
                    // Header for the columns
                    HStack(spacing: 0.1*deviceWidth) {
                        Text("P1")
                            .font(.headline)
                            .foregroundColor(.white)
                            
                        Text("P2")
                            .font(.headline)
                            .foregroundColor(.white)
                            
                    }
                    .padding(.horizontal)
                    .padding(.bottom, 5)

                    // Iterate over setScores to display each set's result in two columns
                    ForEach(setScores.indices, id: \.self) { index in
                        let player1Score = setScores[index][0]
                        let player2Score = setScores[index][1]
                        
                        HStack(spacing: 0.05*deviceWidth) {
                            Text("\(player1Score)")
                                .font(.title2)
                                .foregroundColor(.white)
                                .fontWeight(player1Score > player2Score ? .bold : .regular) // Make P1 score bold if P1 wins the set
                                .padding(.horizontal, deviceWidth * 0.023) // Added horizontal padding for bubble
                                .padding(.vertical, deviceHeight * 0.026) // Added vertical padding for bubble
                                // Apply background and cornerRadius ONLY if P1 is the winner
                                .background(player1Score > player2Score ? Color.pink.opacity(0.2) : Color.clear)
                                .cornerRadius(player1Score > player2Score ? 12 : 0)
                                .lineLimit(1) // Ensures text stays on one line
                                .minimumScaleFactor(0.01) // Allows text to shrink to 1% of its original size
                            
                            Text("\(player2Score)")
                                .font(.title2)
                                .foregroundColor(.white)
                                .fontWeight(player2Score > player1Score ? .bold : .regular) // Make P2 score bold if P2 wins the set
                                .padding(.horizontal, deviceWidth * 0.023) // Added horizontal padding for bubble
                                .padding(.vertical, deviceHeight * 0.026) // Added vertical padding for bubble
                                // Apply background and cornerRadius ONLY if P2 is the winner
                                .background(player2Score > player1Score ? Color.red.opacity(0.2) : Color.clear)
                                .cornerRadius(player2Score > player1Score ? 12 : 0)
                                .lineLimit(1) // Ensures text stays on one line
                                .minimumScaleFactor(0.01) // Allows text to shrink to 1% of its original size
                        }
                        .padding(.horizontal)
                        .padding(.vertical, isPad ? 2 : -5) // Reduced vertical padding for compactness
                    }
                }
            }
            .padding() // Add overall padding to the VStack content
            
            // Reset button as an overlay, positioned at bottomLeading
            Button("Reset All") {
                showResetAlert = true
            }
            .font(.title2)
            .foregroundColor(.white)
            .padding()
            .background(Color.red) // Red background
            .cornerRadius(10)
            .alert("Reset Game?", isPresented: $showResetAlert) {
                Button("Cancel", role: .cancel) { }
                Button("Reset", role: .destructive) {
                    // Reset all scores and sets
                    player1score = 0
                    player2score = 0
                    player1set = 0
                    player2set = 0
                    setScores = [] // Clear all recorded sets
                }
            } message: {
                Text("Are you sure you want to reset all scores and sets?")
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading) // Position in bottom-left
            .padding(20) // Add padding from the edges of the screen
            
            // Recording indicator in top-right corner
            Circle()
                .fill(isRecording ? Color.red : Color.blue)
                .frame(width: isRecording ? 20 : 12, height: isRecording ? 20 : 12)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                .padding(20)
        }
    }
}

// MARK: - Camera Model (Simple working implementation)
class CameraModel: NSObject, ObservableObject, AVCaptureFileOutputRecordingDelegate {
    @Published var isRecording = false
    @Published var showAlert = false
    @Published var alertMessage = ""

    var session = AVCaptureSession()
    var movieOutput = AVCaptureMovieFileOutput()
    var previewLayer: AVCaptureVideoPreviewLayer!

    func checkPermissionsAndSetup() {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            setupSession()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { granted in
                if granted {
                    self.setupSession()
                }
            }
        default:
            self.alertMessage = "Camera access was denied."
            self.showAlert = true
        }
    }

    func setupSession() {
        session.beginConfiguration()

        // Setting up the video input (camera)
        guard let videoDevice = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
              let videoInput = try? AVCaptureDeviceInput(device: videoDevice) else {
            alertMessage = "Unable to access back camera."
            showAlert = true
            session.commitConfiguration()
            return
        }
        if session.canAddInput(videoInput) {
            session.addInput(videoInput)
        }

        // Setting up the audio input (microphone)
        guard let audioDevice = AVCaptureDevice.default(for: .audio),
              let audioInput = try? AVCaptureDeviceInput(device: audioDevice) else {
            alertMessage = "Unable to access microphone."
            showAlert = true
            session.commitConfiguration()
            return
        }
        if session.canAddInput(audioInput) {
            session.addInput(audioInput)
        }

        // Setting up the video file output
        if session.canAddOutput(movieOutput) {
            session.addOutput(movieOutput)
        }

        session.commitConfiguration()

        // Set preview layer orientation after session is configured
        DispatchQueue.main.async {
            self.updatePreviewOrientation()
        }

        // Start the session on a background thread to avoid blocking the UI
        DispatchQueue.global(qos: .background).async {
            self.session.startRunning()
        }
    }
    
    func updatePreviewOrientation() {
        guard let previewLayer = previewLayer else { return }
        
        if let connection = previewLayer.connection {
            if connection.isVideoOrientationSupported {
                let currentOrientation = UIDevice.current.orientation
                switch currentOrientation {
                case .landscapeLeft:
                    connection.videoOrientation = .landscapeRight
                case .landscapeRight:
                    connection.videoOrientation = .landscapeLeft
                default:
                    // Default to landscapeRight if we can't determine orientation
                    connection.videoOrientation = .landscapeRight
                }
            }
        }
    }

    func toggleRecording() {
        if movieOutput.isRecording {
            movieOutput.stopRecording()
        } else {
            let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString).appendingPathExtension("mov")
            
            // Set the correct orientation for recording based on device orientation
            if let connection = movieOutput.connection(with: .video) {
                if connection.isVideoOrientationSupported {
                    let currentOrientation = UIDevice.current.orientation
                    switch currentOrientation {
                    case .landscapeLeft:
                        connection.videoOrientation = .landscapeRight
                    case .landscapeRight:
                        connection.videoOrientation = .landscapeLeft
                    default:
                        // Default to landscapeRight if we can't determine orientation
                        connection.videoOrientation = .landscapeRight
                    }
                }
            }
            
            movieOutput.startRecording(to: tempURL, recordingDelegate: self)
        }
        DispatchQueue.main.async {
            self.isRecording.toggle()
        }
    }

    func fileOutput(_ output: AVCaptureFileOutput, didFinishRecordingTo outputFileURL: URL, from connections: [AVCaptureConnection], error: Error?) {
        if let error = error {
            self.alertMessage = "Error recording video: \(error.localizedDescription)"
            self.showAlert = true
            return
        }
        
        UISaveVideoAtPathToSavedPhotosAlbum(outputFileURL.path, nil, nil, nil)
    }
}

// MARK: - Camera Preview (Simple working implementation)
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

    func updateUIView(_ uiView: UIView, context: Context) {}
}

// MARK: - VideoRecorderView (Main Camera View)
struct VideoRecorderView: View {
    @ObservedObject var camera: CameraModel

    var body: some View {
        ZStack {
            // Camera Preview
            CameraPreview(camera: camera)
                .edgesIgnoringSafeArea(.all)

            VStack {
                Spacer()

                HStack {
                    Spacer()

                    Button(action: {
                        camera.toggleRecording()
                    }) {
                        Image(systemName: camera.isRecording ? "stop.circle.fill" : "record.circle.fill")
                            .resizable()
                            .frame(width: 70, height: 70)
                            .foregroundColor(camera.isRecording ? .red : .blue)
                    }
                    .padding(.bottom, 30)

                    Spacer()
                }
            }
        }
        .alert(isPresented: $camera.showAlert) {
            Alert(
                title: Text("Camera Error"),
                message: Text(camera.alertMessage),
                dismissButton: .default(Text("OK"))
            )
        }
    }
}

struct ContentView: View {
    @State private var selectedTab = 1
    
    // Moved @State variables here to be global
    @State private var player1score = 0
    @State private var player2score = 0
    @State private var player1set = 0
    @State private var player2set = 0
    @State private var setScores:Array<Array<Int>> = []
    
    // Shared camera model to access recording state
    @StateObject private var sharedCamera = CameraModel()
    
    var body: some View {
        TabView(selection: $selectedTab) {
            // Pass all necessary bindings to GameResults
            GameResults(setScores: $setScores, player1score: $player1score, player2score: $player2score, player1set: $player1set, player2set: $player2set, isRecording: sharedCamera.isRecording)
                .tag(0)
            // Pass all necessary bindings to ScoreboardView
            ScoreboardView(player1score: $player1score, player2score: $player2score, player1set: $player1set, player2set: $player2set, setScores: $setScores, isRecording: sharedCamera.isRecording)
                .tag(1)
            VideoRecorderView(camera: sharedCamera) // Pass shared camera
                .tag(2)
        }
        .tabViewStyle(.page)
        .indexViewStyle(.page(backgroundDisplayMode: .never)) // This hides the three dots
        .ignoresSafeArea() // This is the key to making the TabView itself fill the entire screen
    }
}
