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

func calculateCurrentServer(player1score: Int, player2score: Int, gameStartingServer: Int) -> Bool {
    let totalPoints = player1score + player2score
    
    if player1score >= 10 && player2score >= 10 {
        // After 10-10, switch every point
        let servesFromStart = totalPoints
        let serverChanges = servesFromStart
        return gameStartingServer == 1 ? (serverChanges % 2 == 0) : (serverChanges % 2 == 1)
    } else {
        // Normal serving: switch every 2 points
        let serverChanges = totalPoints / 2
        return gameStartingServer == 1 ? (serverChanges % 2 == 0) : (serverChanges % 2 == 1)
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
    @Binding var gameStartingServer: Int
    @Binding var serverSelected: Bool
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
                // Set scores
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
                ZStack {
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
                        if player1score == 0 && player2score == 0 && player1set == 0 && player2set == 0 && !serverSelected {
                            gameStartingServer = 1
                            serverSelected = true
                        } else {
                            player1score += 1
                            let result = checkWinner(player1score: player1score, player2score: player2score)
                            if result != 0 {
                                pendingWinner = result
                                showEndSetAlert = true
                            }
                        }
                    } label: {
                        Text(player1score == 0 && player2score == 0 && player1set == 0 && player2set == 0 && !serverSelected ? "Starting\nServer" : "\(player1score)")
                            .font(isPad ? .system(size: 0.2 * deviceWidth * fontConstant) : .system(size: 0.237 * deviceWidth * fontConstant))
                            .lineLimit(2) // Allow 2 lines for "Starting Server" text
                            .minimumScaleFactor(0.01) // Allows text to shrink to 1% of its original size
                            .frame(width: isPad ? 0.25*deviceWidth : 0.3 * deviceWidth, height: isPad ? 0.5 * deviceHeight : 0.65 * deviceHeight) // Conditional height
                    }
                    .tint(.pink)
                    .buttonStyle(.borderedProminent)
                    
                    // Player 2 Score Button - Height adjusted to make it longer on iPad only
                    Button {
                        if player1score == 0 && player2score == 0 && player1set == 0 && player2set == 0 && !serverSelected {
                            gameStartingServer = 2
                            serverSelected = true
                        } else {
                            player2score += 1
                            let result = checkWinner(player1score: player1score, player2score: player2score)
                            if result != 0 {
                                pendingWinner = result
                                showEndSetAlert = true
                            }
                        }
                    } label: {
                        Text(player1score == 0 && player2score == 0 && player1set == 0 && player2set == 0 && !serverSelected ? "Starting\nServer" : "\(player2score)")
                            .font(isPad ? .system(size: 0.2 * deviceWidth * fontConstant) : .system(size: 0.237 * deviceWidth * fontConstant))
                            .lineLimit(2) // Allow 2 lines for "Starting Server" text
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
                    
                    // Serving dots overlaid on score buttons
                    HStack(spacing: 0.036 * deviceWidth) {
                        Spacer().frame(width: 0.08 * deviceWidth) // Space for minus button
                        
                        // Left serving dot (for Player 1)
                        VStack {
                            Spacer()
                            if calculateCurrentServer(player1score: player1score, player2score: player2score, gameStartingServer: gameStartingServer) {
                                Circle()
                                    .fill(Color.black)
                                    .frame(width: 20, height: 20)
                            }
                        }
                        .frame(width: isPad ? 0.25*deviceWidth : 0.3 * deviceWidth, height: isPad ? 0.5 * deviceHeight : 0.65 * deviceHeight)
                        
                        // Right serving dot (for Player 2)
                        VStack {
                            Spacer()
                            if !calculateCurrentServer(player1score: player1score, player2score: player2score, gameStartingServer: gameStartingServer) {
                                Circle()
                                    .fill(Color.black)
                                    .frame(width: 20, height: 20)
                            }
                        }
                        .frame(width: isPad ? 0.25*deviceWidth : 0.3 * deviceWidth, height: isPad ? 0.5 * deviceHeight : 0.65 * deviceHeight)
                        
                        Spacer().frame(width: 0.08 * deviceWidth) // Space for minus button
                    }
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
                    // Change starting server for next game
                    gameStartingServer = gameStartingServer == 1 ? 2 : 1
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
    @Binding var gameStartingServer: Int
    @Binding var serverSelected: Bool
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
                    gameStartingServer = 1 // Reset to player 1 starting
                    serverSelected = false // Reset server selection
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

// MARK: - Camera Model
// This class manages all the camera functionality for recording videos
class CameraModel: NSObject, ObservableObject, AVCaptureFileOutputRecordingDelegate {
    // UI state variables that SwiftUI can observe and react to
    @Published var isRecording = false    // Shows red/blue recording indicator
    @Published var showAlert = false      // Shows error alerts to user
    @Published var alertMessage = ""      // The actual error message text
    
    // Callback for when recording stops
    var onRecordingStop: (() -> Void)?
    
    // Core camera components
    var session = AVCaptureSession()                    // Main camera session - coordinates everything
    var movieOutput = AVCaptureMovieFileOutput()       // Handles saving video files
    var previewLayer: AVCaptureVideoPreviewLayer!      // Shows live camera feed on screen
    
    // Score tracking - these get updated from the main app when scores change
    @Published var player1Score = 0
    @Published var player2Score = 0
    @Published var player1Set = 0
    @Published var player2Set = 0

    // STEP 1: Check if we have permission to use camera, ask if needed
    func checkPermissionsAndSetup() {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            // User already said yes, go ahead and set up camera
            setupSession()
        case .notDetermined:
            // User hasn't been asked yet, so ask them
            AVCaptureDevice.requestAccess(for: .video) { granted in
                if granted {
                    self.setupSession()
                }
            }
        default:
            // User said no or restricted, show error
            self.alertMessage = "Camera access was denied."
            self.showAlert = true
        }
    }

    // STEP 2: Set up the actual camera session
    func setupSession() {
        session.beginConfiguration()  // Start configuring the session

        // Connect the back camera for video input
        guard let videoDevice = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
              let videoInput = try? AVCaptureDeviceInput(device: videoDevice) else {
            // If we can't get the camera, show error and stop
            alertMessage = "Unable to access back camera."
            showAlert = true
            session.commitConfiguration()
            return
        }
        // Add the camera to our session if possible
        if session.canAddInput(videoInput) {
            session.addInput(videoInput)
        }

        // Connect the microphone for audio input
        guard let audioDevice = AVCaptureDevice.default(for: .audio),
              let audioInput = try? AVCaptureDeviceInput(device: audioDevice) else {
            // If we can't get the microphone, show error and stop
            alertMessage = "Unable to access microphone."
            showAlert = true
            session.commitConfiguration()
            return
        }
        // Add the microphone to our session if possible
        if session.canAddInput(audioInput) {
            session.addInput(audioInput)
        }

        // Set up the output - this is what saves the video file
        if session.canAddOutput(movieOutput) {
            session.addOutput(movieOutput)
        }

        session.commitConfiguration()  // Finish configuring the session

        // Fix the orientation of the preview (what you see on screen)
        DispatchQueue.main.async {
            self.updatePreviewOrientation()
        }

        // Start the camera running in the background (don't block the UI)
        DispatchQueue.global(qos: .background).async {
            self.session.startRunning()
        }
    }
    
    // Fix the orientation so the preview doesn't look sideways
    func updatePreviewOrientation() {
        guard let previewLayer = previewLayer else { return }
        
        if let connection = previewLayer.connection {
            if connection.isVideoOrientationSupported {
                let currentOrientation = UIDevice.current.orientation
                switch currentOrientation {
                case .landscapeLeft:
                    // Device tilted left, so correct by rotating right
                    connection.videoOrientation = .landscapeRight
                case .landscapeRight:
                    // Device tilted right, so correct by rotating left
                    connection.videoOrientation = .landscapeLeft
                default:
                    // Default to landscape right for table tennis
                    connection.videoOrientation = .landscapeRight
                }
            }
        }
    }

    // This gets called when user taps the record button
    func toggleRecording() {
        if movieOutput.isRecording {
            // Currently recording, so stop
            movieOutput.stopRecording()
        } else {
            // Not recording, so start
            // Create a temporary file path for the video
            let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString).appendingPathExtension("mov")
            
            // Make sure the recorded video has correct orientation
            if let connection = movieOutput.connection(with: .video) {
                if connection.isVideoOrientationSupported {
                    let currentOrientation = UIDevice.current.orientation
                    switch currentOrientation {
                    case .landscapeLeft:
                        connection.videoOrientation = .landscapeRight
                    case .landscapeRight:
                        connection.videoOrientation = .landscapeLeft
                    default:
                        connection.videoOrientation = .landscapeRight
                    }
                }
            }
            
            // Actually start recording to the temp file
            // This class (self) will be notified when recording finishes
            movieOutput.startRecording(to: tempURL, recordingDelegate: self)
        }
        
        // Update the UI to show recording state (red vs blue button)
        DispatchQueue.main.async {
            self.isRecording.toggle()
        }
    }

    // This gets called automatically when recording finishes
    // (Required by AVCaptureFileOutputRecordingDelegate)
    func fileOutput(_ output: AVCaptureFileOutput, didFinishRecordingTo outputFileURL: URL, from connections: [AVCaptureConnection], error: Error?) {
        if let error = error {
            // Something went wrong, show error to user
            self.alertMessage = "Error recording video: \(error.localizedDescription)"
            self.showAlert = true
            return
        }
        
        // Save the video to the user's Photos app
        UISaveVideoAtPathToSavedPhotosAlbum(outputFileURL.path, nil, nil, nil)
        
        // Notify that recording has stopped
        onRecordingStop?()
    }
}

// MARK: - Score Overlay View
// This creates the small scoreboard that appears on top of the camera view
struct ScoreOverlayView: View {
    let player1Name: String    // "Player 1"
    let player2Name: String    // "Player 2"
    let player1Score: Int      // Current game score for player 1
    let player2Score: Int      // Current game score for player 2
    let player1Set: Int        // Sets won by player 1
    let player2Set: Int        // Sets won by player 2
    
    var body: some View {
        VStack(spacing: 2) {
            // Player 1 row (pink background)
            HStack(spacing: 8) {
                Text(player1Name)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)  // Shrink text if needed
                
                Text("\(player1Set)")          // Set score
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(.white)
                    .lineLimit(1)
                
                Text("\(player1Score)")        // Game score (biggest)
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(Color.pink.opacity(0.9))   // Pink background for player 1
            
            // Player 2 row (red background)
            HStack(spacing: 8) {
                Text(player2Name)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                
                Text("\(player2Set)")          // Set score
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(.white)
                    .lineLimit(1)
                
                Text("\(player2Score)")        // Game score (biggest)
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(Color.red.opacity(0.9))    // Red background for player 2
        }
        .shadow(color: .black.opacity(0.3), radius: 2, x: 1, y: 1)  // Drop shadow for visibility
    }
}

// MARK: - Camera Preview
// This connects the camera session to the SwiftUI view so you can see the live camera feed
struct CameraPreview: UIViewRepresentable {
    @ObservedObject var camera: CameraModel   // Watch for changes in camera state

    // STEP 1: Create the UIView that will show the camera feed
    func makeUIView(context: Context) -> UIView {
        let view = UIView(frame: UIScreen.main.bounds)

        // Create the preview layer that shows live camera feed
        camera.previewLayer = AVCaptureVideoPreviewLayer(session: camera.session)
        camera.previewLayer.frame = view.frame                    // Fill the whole view
        camera.previewLayer.videoGravity = .resizeAspectFill      // Crop to fill, don't stretch
        view.layer.addSublayer(camera.previewLayer)               // Add to the view
        
        // Start up the camera session
        camera.checkPermissionsAndSetup()

        return view
    }

    // STEP 2: Update the view when scores change (called automatically by SwiftUI)
    func updateUIView(_ uiView: UIView, context: Context) {
        // Remove any existing score overlays (clean slate)
        uiView.subviews.forEach { $0.removeFromSuperview() }
        
        // Create a new score overlay with current scores
        let overlayView = UIHostingController(rootView: ScoreOverlayView(
            player1Name: "Player 1",
            player2Name: "Player 2", 
            player1Score: camera.player1Score,    // These get updated from main app
            player2Score: camera.player2Score,
            player1Set: camera.player1Set,
            player2Set: camera.player2Set
        )).view!
        
        // Make the overlay transparent and position it
        overlayView.backgroundColor = .clear
        overlayView.translatesAutoresizingMaskIntoConstraints = false
        uiView.addSubview(overlayView)
        
        // Pin the overlay to bottom-left corner with some padding
        NSLayoutConstraint.activate([
            overlayView.leadingAnchor.constraint(equalTo: uiView.leadingAnchor, constant: 20),
            overlayView.bottomAnchor.constraint(equalTo: uiView.bottomAnchor, constant: -20)
        ])
    }
}

// MARK: - VideoRecorderView (Main Camera View)
// This is the complete camera screen that users see
struct VideoRecorderView: View {
    @ObservedObject var camera: CameraModel   // Watch for camera state changes

    var body: some View {
        ZStack {
            // Background: Live camera feed with score overlay
            CameraPreview(camera: camera)
                .edgesIgnoringSafeArea(.all)    // Fill entire screen

            VStack {
                Spacer()    // Push the record button to bottom

                HStack {
                    Spacer()    // Center the record button horizontally

                    // Main record/stop button
                    Button(action: {
                        camera.toggleRecording()    // Start or stop recording
                    }) {
                        Image(systemName: camera.isRecording ? "stop.circle.fill" : "record.circle.fill")
                            .resizable()
                            .frame(width: 70, height: 70)
                            .foregroundColor(camera.isRecording ? .red : .blue)    // Red when recording
                    }
                    .padding(.bottom, 30)    // Some space from bottom edge

                    Spacer()    // Center the record button horizontally
                }
            }
        }
        // Show error alerts if camera setup fails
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
    @State private var scoreTimestamps: [(seconds: Int, p1Score: Int, p2Score: Int, p1Sets: Int, p2Sets: Int)] = []
    @State private var recordingStartTime: Date?
    @State private var isPlayer1Serving = true
    @State private var gameStartingServer = 1
    @State private var serverSelected = false
    
    // Shared camera model to access recording state
    @StateObject private var sharedCamera = CameraModel()
    
    var body: some View {
        TabView(selection: $selectedTab) {
            // Pass all necessary bindings to GameResults
            GameResults(setScores: $setScores, player1score: $player1score, player2score: $player2score, player1set: $player1set, player2set: $player2set, gameStartingServer: $gameStartingServer, serverSelected: $serverSelected, isRecording: sharedCamera.isRecording)
                .tag(0)
            // Pass all necessary bindings to ScoreboardView
            ScoreboardView(player1score: $player1score, player2score: $player2score, player1set: $player1set, player2set: $player2set, setScores: $setScores, gameStartingServer: $gameStartingServer, serverSelected: $serverSelected, isRecording: sharedCamera.isRecording)
                .tag(1)
            VideoRecorderView(camera: sharedCamera) // Pass shared camera
                .tag(2)
        }
        .tabViewStyle(.page)
        .indexViewStyle(.page(backgroundDisplayMode: .never)) // This hides the three dots
        .ignoresSafeArea() // This is the key to making the TabView itself fill the entire screen
        .onChange(of: player1score) { newValue in
            sharedCamera.player1Score = newValue
            if sharedCamera.isRecording, let startTime = recordingStartTime {
                let seconds = Int(Date().timeIntervalSince(startTime).rounded())
                scoreTimestamps.append((seconds: seconds, p1Score: newValue, p2Score: player2score, p1Sets: player1set, p2Sets: player2set))
            }
        }
        .onChange(of: player2score) { newValue in
            sharedCamera.player2Score = newValue
            if sharedCamera.isRecording, let startTime = recordingStartTime {
                let seconds = Int(Date().timeIntervalSince(startTime).rounded())
                scoreTimestamps.append((seconds: seconds, p1Score: player1score, p2Score: newValue, p1Sets: player1set, p2Sets: player2set))
            }
        }
        .onChange(of: player1set) { newValue in
            sharedCamera.player1Set = newValue
        }
        .onChange(of: player2set) { newValue in
            sharedCamera.player2Set = newValue
        }
        .onChange(of: sharedCamera.isRecording) { isRecording in
            if isRecording {
                recordingStartTime = Date()
            }
        }
        .onAppear {
            sharedCamera.onRecordingStop = {
                print("=== Recording Session Timestamps ===")
                for (index, entry) in scoreTimestamps.enumerated() {
                    print("\(index + 1). \(entry.seconds)s - P1: \(entry.p1Score) P2: \(entry.p2Score) Sets: \(entry.p1Sets)-\(entry.p2Sets)")
                }
                print("=== End of Timestamps ===")
                scoreTimestamps.removeAll()
                recordingStartTime = nil
            }
        }
    }
}
