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

// MARK: - Camera Manager (Handles all camera logic)
class CameraManager: NSObject, ObservableObject {
    @Published var isRecording = false
    @Published var permissionGranted = false
    @Published var showingPermissionAlert = false
    
    private var captureSession: AVCaptureSession?
    private var movieOutput: AVCaptureMovieFileOutput?
    private var videoDeviceInput: AVCaptureDeviceInput?
    private var audioDeviceInput: AVCaptureDeviceInput?
    
    override init() {
        super.init()
        setupCamera()
    }
    
    private func setupCamera() {
        print("🚀 Setting up camera...")
        checkPermissions { [weak self] granted in
            DispatchQueue.main.async {
                print("📋 Permission check completed. Granted: \(granted)")
                self?.permissionGranted = granted
                if granted {
                    print("✅ Proceeding to configure capture session")
                    self?.configureCaptureSession()
                } else {
                    print("❌ Showing permission alert")
                    self?.showingPermissionAlert = true
                }
            }
        }
    }
    
    private func checkPermissions(completion: @escaping (Bool) -> Void) {
        let videoStatus = AVCaptureDevice.authorizationStatus(for: .video)
        let audioStatus = AVCaptureDevice.authorizationStatus(for: .audio)
        
        print("📋 Video permission status: \(videoStatus.rawValue)")
        print("📋 Audio permission status: \(audioStatus.rawValue)")
        
        // Check video permission first
        if videoStatus == .authorized {
            // Video authorized, now check audio
            if audioStatus == .authorized {
                completion(true)
            } else if audioStatus == .notDetermined {
                AVCaptureDevice.requestAccess(for: .audio) { audioGranted in
                    completion(audioGranted)
                }
            } else {
                completion(false)
            }
        } else if videoStatus == .notDetermined {
            // Request video permission
            AVCaptureDevice.requestAccess(for: .video) { videoGranted in
                if videoGranted {
                    // Now check audio
                    if audioStatus == .authorized {
                        completion(true)
                    } else if audioStatus == .notDetermined {
                        AVCaptureDevice.requestAccess(for: .audio) { audioGranted in
                            completion(audioGranted)
                        }
                    } else {
                        completion(false)
                    }
                } else {
                    completion(false)
                }
            }
        } else {
            completion(false)
        }
    }
    
    private func configureCaptureSession() {
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self = self else { return }
            
            print("🔧 Creating minimal recording session...")
            
            let session = AVCaptureSession()
            
            // Don't use begin/commit configuration - this can cause conflicts
            // Set a compatible preset for recording
            if session.canSetSessionPreset(.medium) {
                session.sessionPreset = .medium
                print("📹 Using medium preset")
            } else {
                print("📹 Using default preset")
            }
            
            // Add video input
            guard let videoDevice = AVCaptureDevice.default(for: .video) else {
                print("❌ No video device available")
                return
            }
            
            do {
                let videoInput = try AVCaptureDeviceInput(device: videoDevice)
                if session.canAddInput(videoInput) {
                    session.addInput(videoInput)
                    self.videoDeviceInput = videoInput
                    print("✅ Video input added")
                } else {
                    print("❌ Cannot add video input")
                    return
                }
            } catch {
                print("❌ Video input error: \(error)")
                return
            }
            
            // Add audio input - required for movie recording
            guard let audioDevice = AVCaptureDevice.default(for: .audio) else {
                print("❌ No audio device available")
                return
            }
            
            do {
                let audioInput = try AVCaptureDeviceInput(device: audioDevice)
                if session.canAddInput(audioInput) {
                    session.addInput(audioInput)
                    self.audioDeviceInput = audioInput
                    print("✅ Audio input added")
                } else {
                    print("❌ Cannot add audio input")
                    return
                }
            } catch {
                print("❌ Audio input error: \(error)")
                return
            }
            
            // Add movie output AFTER inputs are established
            let movieOutput = AVCaptureMovieFileOutput()
            
            // Important: Check compatibility before adding
            guard session.canAddOutput(movieOutput) else {
                print("❌ Movie output not compatible with current session")
                return
            }
            
            session.addOutput(movieOutput)
            self.movieOutput = movieOutput
            print("✅ Movie output added")
            
            // Verify connections are established
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                if let videoConnection = movieOutput.connection(with: .video) {
                    print("✅ Video connection established: \(videoConnection.isActive)")
                } else {
                    print("❌ No video connection")
                }
                
                if let audioConnection = movieOutput.connection(with: .audio) {
                    print("✅ Audio connection established: \(audioConnection.isActive)")
                } else {
                    print("❌ No audio connection")
                }
            }
            
            // Start session
            session.startRunning()
            print("🎬 Session started")
            
            // Wait for session to stabilize
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                if session.isRunning {
                    self.captureSession = session
                    print("📱 Session ready and running")
                } else {
                    print("❌ Session failed to start")
                }
            }
        }
    }
    
    func startRecording() {
        guard let movieOutput = movieOutput,
              let session = captureSession else {
            print("❌ Recording components not available")
            return
        }
        
        guard session.isRunning else {
            print("❌ Session not running")
            return
        }
        
        // Verify connections are active
        guard let videoConnection = movieOutput.connection(with: .video),
              videoConnection.isActive else {
            print("❌ Video connection not active")
            return
        }
        
        guard let audioConnection = movieOutput.connection(with: .audio),
              audioConnection.isActive else {
            print("❌ Audio connection not active")
            return
        }
        
        print("🎬 Starting validated recording...")
        print("📊 Video connection: \(videoConnection.isActive)")
        print("📊 Audio connection: \(audioConnection.isActive)")
        
        // Create output URL in temporary directory for reliability
        let fileName = "tennis_\(UUID().uuidString).mov"
        let tempURL = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent(fileName)
        
        print("📁 Recording to: \(tempURL.path)")
        
        // Clean up any existing file
        try? FileManager.default.removeItem(at: tempURL)
        
        // Start recording
        movieOutput.startRecording(to: tempURL, recordingDelegate: self)
        isRecording = true
        print("✅ Recording started with active connections")
    }
    
    private func checkStorageSpace() -> Bool {
        guard let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else {
            return false
        }
        
        do {
            let resourceValues = try documentsPath.resourceValues(forKeys: [.volumeAvailableCapacityKey])
            if let availableCapacity = resourceValues.volumeAvailableCapacity {
                let requiredSpace: Int64 = 50 * 1024 * 1024 // 50MB minimum
                print("💾 Available storage: \(availableCapacity / 1024 / 1024)MB")
                return availableCapacity > requiredSpace
            }
        } catch {
            print("⚠️ Could not check storage space: \(error)")
        }
        
        return true // Default to allowing recording if we can't check
    }
    
    func stopRecording() {
        print("🛑 Stopping camera recording...")
        
        movieOutput?.stopRecording()
        isRecording = false
        print("✅ Recording stopped")
    }
    
    private func setOrientation(for connection: AVCaptureConnection) {
        guard connection.isVideoOrientationSupported else { return }
        
        if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene {
            switch windowScene.interfaceOrientation {
            case .landscapeLeft:
                connection.videoOrientation = .landscapeLeft
            case .landscapeRight:
                connection.videoOrientation = .landscapeRight
            case .portraitUpsideDown:
                connection.videoOrientation = .portraitUpsideDown
            default:
                connection.videoOrientation = .portrait
            }
        }
    }
    
    func getPreviewLayer() -> AVCaptureVideoPreviewLayer? {
        guard let session = captureSession else { return nil }
        let previewLayer = AVCaptureVideoPreviewLayer(session: session)
        previewLayer.videoGravity = .resizeAspectFill
        return previewLayer
    }
    
    deinit {
        captureSession?.stopRunning()
    }
}

// MARK: - ReplayKit Delegate
extension CameraManager: RPPreviewViewControllerDelegate {
    func previewControllerDidFinish(_ previewController: RPPreviewViewController) {
        previewController.dismiss(animated: true)
        print("✅ Preview controller dismissed")
    }
}

// MARK: - Recording Delegate (Legacy)
extension CameraManager: AVCaptureFileOutputRecordingDelegate {
    func fileOutput(_ output: AVCaptureFileOutput, didFinishRecordingTo outputFileURL: URL, from connections: [AVCaptureConnection], error: Error?) {
        print("📹 Recording finished")
        
        if let error = error {
            let nsError = error as NSError
            print("❌ Recording error: \(error.localizedDescription)")
            print("Error code: \(nsError.code)")
            print("Error domain: \(nsError.domain)")
            
            // Handle specific error codes
            if nsError.code == -11818 {
                print("💾 Error -11818: This usually indicates insufficient storage space or file system issues")
                print("📁 Check available storage and file permissions")
            }
            
            // Clean up the file if it exists but has errors
            if FileManager.default.fileExists(atPath: outputFileURL.path) {
                try? FileManager.default.removeItem(at: outputFileURL)
                print("🗑️ Cleaned up failed recording file")
            }
            
            return
        }
        
        print("✅ Recording completed successfully")
        if let fileSize = getFileSize(url: outputFileURL) {
            print("📁 File size: \(fileSize)")
        }
        saveVideoToPhotos(url: outputFileURL)
    }
    
    private func getFileSize(url: URL) -> String? {
        do {
            let attrs = try FileManager.default.attributesOfItem(atPath: url.path)
            let size = attrs[.size] as? Int64 ?? 0
            return "\(size / 1024 / 1024)MB"
        } catch {
            print("⚠️ Could not get file size: \(error)")
            return nil
        }
    }
    
    private func saveVideoToPhotos(url: URL) {
        print("🎥 Starting video save process...")
        print("📁 Video file exists: \(FileManager.default.fileExists(atPath: url.path))")
        
        // Check file size before saving
        if let fileSize = getFileSize(url: url) {
            print("📏 Video file size: \(fileSize)")
        }
        
        // Use PHPhotoLibrary for proper Photos integration
        let authStatus = PHPhotoLibrary.authorizationStatus()
        
        switch authStatus {
        case .authorized, .limited:
            performVideoSave(url: url)
        case .notDetermined:
            PHPhotoLibrary.requestAuthorization { status in
                if status == .authorized || status == .limited {
                    self.performVideoSave(url: url)
                } else {
                    print("❌ Photos permission denied")
                    self.cleanupTempFile(url: url)
                }
            }
        default:
            print("❌ Photos permission not granted")
            cleanupTempFile(url: url)
        }
    }
    
    private func performVideoSave(url: URL) {
        print("💾 Attempting to save video to Photos...")
        
        // Verify the video file is valid before saving
        guard FileManager.default.fileExists(atPath: url.path) else {
            print("❌ Video file does not exist at path: \(url.path)")
            return
        }
        
        PHPhotoLibrary.shared().performChanges({
            let request = PHAssetChangeRequest.creationRequestForAssetFromVideo(atFileURL: url)
            print("📝 Created change request for video")
            
            // Store the placeholder asset to verify later
            if let placeholderAsset = request?.placeholderForCreatedAsset {
                print("🆔 Placeholder asset ID: \(placeholderAsset.localIdentifier)")
            }
            
        }) { success, error in
            DispatchQueue.main.async {
                if success {
                    print("✅ Video successfully saved to Photos library!")
                    print("📱 Check your Photos app - the video should appear in Recents")
                } else {
                    print("❌ Failed to save video to Photos")
                    if let error = error {
                        print("Error details: \(error.localizedDescription)")
                        print("Error code: \((error as NSError).code)")
                        print("Error domain: \((error as NSError).domain)")
                        
                        // Specific error handling
                        let nsError = error as NSError
                        if nsError.domain == "PHPhotosErrorDomain" {
                            switch nsError.code {
                            case 3302: // PHPhotosErrorAccessUserDenied
                                print("📋 User denied Photos access")
                            case 3311: // PHPhotosErrorAccessRestricted
                                print("📋 Photos access is restricted")
                            default:
                                print("📋 Unknown Photos error")
                            }
                        }
                    }
                }
                self.cleanupTempFile(url: url)
            }
        }
    }
    
    private func cleanupTempFile(url: URL) {
        do {
            try FileManager.default.removeItem(at: url)
            print("🗑️ Temporary file cleaned up")
        } catch {
            print("⚠️ Failed to cleanup temp file: \(error)")
        }
    }
}

// MARK: - Camera Preview View
struct CameraPreviewView: UIViewRepresentable {
    @ObservedObject var cameraManager: CameraManager
    
    func makeUIView(context: Context) -> UIView {
        let view = UIView()
        view.backgroundColor = .black
        return view
    }
    
    func updateUIView(_ uiView: UIView, context: Context) {
        // Remove existing preview layer
        uiView.layer.sublayers?.removeAll { $0 is AVCaptureVideoPreviewLayer }
        
        // Add new preview layer if available
        if let previewLayer = cameraManager.getPreviewLayer() {
            previewLayer.frame = uiView.bounds
            
            // Set orientation for preview
            if let connection = previewLayer.connection {
                setPreviewOrientation(for: connection)
            }
            
            uiView.layer.addSublayer(previewLayer)
        }
    }
    
    private func setPreviewOrientation(for connection: AVCaptureConnection) {
        guard connection.isVideoOrientationSupported else { return }
        
        if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene {
            switch windowScene.interfaceOrientation {
            case .landscapeLeft:
                connection.videoOrientation = .landscapeLeft
            case .landscapeRight:
                connection.videoOrientation = .landscapeRight
            case .portraitUpsideDown:
                connection.videoOrientation = .portraitUpsideDown
            default:
                connection.videoOrientation = .portrait
            }
        }
    }
}

// MARK: - VideoRecorderView (Main Camera View)
struct VideoRecorderView: View {
    @StateObject private var cameraManager = CameraManager()

    var body: some View {
        ZStack {
            // Camera Preview
            if cameraManager.permissionGranted {
                CameraPreviewView(cameraManager: cameraManager)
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
                        if cameraManager.isRecording {
                            cameraManager.stopRecording()
                        } else {
                            cameraManager.startRecording()
                        }
                    }) {
                        Image(systemName: cameraManager.isRecording ? "stop.circle.fill" : "record.circle.fill")
                            .resizable()
                            .frame(width: 70, height: 70)
                            .foregroundColor(cameraManager.isRecording ? .red : .blue)
                    }
                    .padding(.bottom, 30)

                    Spacer()
                }
            }
        }
        .alert(isPresented: $cameraManager.showingPermissionAlert) {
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
