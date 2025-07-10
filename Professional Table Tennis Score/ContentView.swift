import SwiftUI
import UIKit
import AVFoundation // Import AVFoundation for camera functionality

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
        }
    }
}

// MARK: - CameraPreviewView (Helper for UIViewRepresentable)
struct CameraPreviewView: UIViewRepresentable {
    // Session is now non-optional, ensuring it's always provided
    let session: AVCaptureSession

    func makeUIView(context: Context) -> UIView {
        let view = UIView(frame: .zero)
        let previewLayer = AVCaptureVideoPreviewLayer(session: session) // Use the provided session
        previewLayer.videoGravity = .resizeAspectFill
        view.layer.addSublayer(previewLayer)
        return view
    }

    func updateUIView(_ uiView: UIView, context: Context) {
        // Ensure the preview layer's frame updates with the UIView's bounds
        if let layer = uiView.layer.sublayers?.first(where: { $0 is AVCaptureVideoPreviewLayer }) as? AVCaptureVideoPreviewLayer {
            layer.frame = uiView.bounds
        }
    }
}

// MARK: - VideoRecorderView (Main Camera View)
struct VideoRecorderView: View {
    @State private var session: AVCaptureSession? // Optional during setup, then becomes non-nil
    @State private var movieOutput: AVCaptureMovieFileOutput?
    @State private var isRecording = false
    @State private var showingPermissionAlert = false
    @State private var permissionGranted = false
    @State private var recordedVideoURL: URL?

    var body: some View {
        ZStack {
            // Camera Preview
            if permissionGranted, let session = session { // Only show preview if session is ready
                CameraPreviewView(session: session)
                    .edgesIgnoringSafeArea(.all)
            } else {
                Text("Camera access denied. Please enable it in Settings.")
                    .foregroundColor(.white)
            }

            VStack {
                Spacer()

                HStack {
                    Spacer()

                    Button(action: {
                        if isRecording {
                            stopRecording()
                        } else {
                            startRecording()
                        }
                    }) {
                        Image(systemName: isRecording ? "stop.circle.fill" : "record.circle.fill")
                            .resizable()
                            .frame(width: 70, height: 70)
                            .foregroundColor(isRecording ? .red : .blue)
                    }
                    .padding(.bottom, 30)

                    Spacer()
                }
            }
        }
        .onAppear {
            setupCamera()
        }
        .onDisappear {
            session?.stopRunning() // Stop the session when the view disappears
        }
        .alert(isPresented: $showingPermissionAlert) {
            Alert(
                title: Text("Camera Access Required"),
                message: Text("Please enable camera access in Settings to use this feature."),
                primaryButton: .default(Text("Settings"), action: {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                }),
                secondaryButton: .cancel()
            )
        }
    }

    private func setupCamera() {
        // Request permissions
        AVCaptureDevice.requestAccess(for: .video) { videoGranted in
            AVCaptureDevice.requestAccess(for: .audio) { audioGranted in
                DispatchQueue.main.async {
                    self.permissionGranted = videoGranted && audioGranted
                    if !self.permissionGranted {
                        self.showingPermissionAlert = true
                        return
                    }

                    let newSession = AVCaptureSession() // Create session here
                    self.session = newSession // Assign to state

                    newSession.beginConfiguration()

                    // Add video input
                    if let videoDevice = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back) {
                        do {
                            let videoInput = try AVCaptureDeviceInput(device: videoDevice)
                            if newSession.canAddInput(videoInput) {
                                newSession.addInput(videoInput)
                            }
                        } catch {
                            print("Could not create video input: \(error)")
                        }
                    }

                    // Add audio input
                    if let audioDevice = AVCaptureDevice.default(for: .audio) {
                        do {
                            let audioInput = try AVCaptureDeviceInput(device: audioDevice)
                            if newSession.canAddInput(audioInput) {
                                newSession.addInput(audioInput)
                            }
                        } catch {
                            print("Could not create audio input: \(error)")
                        }
                    }

                    // Add movie file output
                    let newMovieOutput = AVCaptureMovieFileOutput() // Create output here
                    self.movieOutput = newMovieOutput // Assign to state
                    if newSession.canAddOutput(newMovieOutput) {
                        newSession.addOutput(newMovieOutput)
                    }

                    newSession.commitConfiguration()
                    newSession.startRunning() // Start session after configuration
                }
            }
        }
    }

    private func startRecording() {
        guard let movieOutput = movieOutput, let session = session else { return } // Ensure session is also available
        
        // Ensure the session is running before starting recording
        if !session.isRunning {
            session.startRunning()
        }

        let outputFileName = NSUUID().uuidString
        let outputFilePath = (NSTemporaryDirectory() as NSString).appendingPathComponent((outputFileName as NSString).appendingPathExtension("mov")!)
        let outputURL = URL(fileURLWithPath: outputFilePath)

        movieOutput.startRecording(to: outputURL, recordingDelegate: Coordinator(parent: self))
        isRecording = true
    }

    private func stopRecording() {
        movieOutput?.stopRecording()
        isRecording = false
    }

    class Coordinator: NSObject, AVCaptureFileOutputRecordingDelegate {
        var parent: VideoRecorderView

        init(parent: VideoRecorderView) {
            self.parent = parent
        }

        func fileOutput(_ output: AVCaptureFileOutput, didFinishRecordingTo outputFileURL: URL, from connections: [AVCaptureConnection], error: Error?) {
            if let error = error {
                print("Error recording movie: \(error.localizedDescription)")
                return
            }

            // Save video to Photos library
            UISaveVideoAtPathToSavedPhotosAlbum(outputFileURL.path, nil, nil, nil)
            print("Video saved to: \(outputFileURL.path)")
            parent.recordedVideoURL = outputFileURL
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
    
    var body: some View {
        TabView(selection: $selectedTab) {
            // Pass all necessary bindings to GameResults
            GameResults(setScores: $setScores, player1score: $player1score, player2score: $player2score, player1set: $player1set, player2set: $player2set)
                .tag(0)
            // Pass all necessary bindings to ScoreboardView
            ScoreboardView(player1score: $player1score, player2score: $player2score, player1set: $player1set, player2set: $player2set, setScores: $setScores)
                .tag(1)
            VideoRecorderView() // RightPage is replaced by VideoRecorderView
                .tag(2)
        }
        .tabViewStyle(.page)
        .indexViewStyle(.page(backgroundDisplayMode: .never)) // This hides the three dots
        .ignoresSafeArea() // This is the key to making the TabView itself fill the entire screen
    }
}
