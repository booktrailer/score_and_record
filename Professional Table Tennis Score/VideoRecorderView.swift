//
//  VideoRecorderView.swift
//  Professional Table Tennis Score
//
//  Video recorder interface
//

import SwiftUI

public struct VideoRecorderView: View {
    @ObservedObject private var cameraService: CameraService
    @ObservedObject private var gameState: TableTennisGameState
    @ObservedObject private var permissionService: PermissionService
    
    public init(cameraService: CameraService, gameState: TableTennisGameState, permissionService: PermissionService) {
        self.cameraService = cameraService
        self.gameState = gameState
        self.permissionService = permissionService
    }

    public var body: some View {
        ZStack {
            CameraPreviewView(cameraService: cameraService, gameState: gameState)
                .ignoresSafeArea()
            
            // Saving overlay
            if cameraService.isSaving {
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
                    Button { 
                        if permissionService.allPermissionsGranted {
                            cameraService.toggleRecording() 
                        } else {
                            permissionService.showPermissionAlert = true
                        }
                    } label: {
                        if permissionService.allPermissionsGranted {
                            Image(systemName: cameraService.isRecording ? "stop.circle.fill" : "record.circle.fill")
                                .resizable()
                                .frame(width: 70, height: 70)
                                .foregroundColor(cameraService.isRecording ? .red : .blue)
                        } else {
                            Image(systemName: "lock.circle.fill")
                                .resizable()
                                .frame(width: 70, height: 70)
                                .foregroundColor(.gray)
                        }
                    }
                    .disabled(cameraService.isSaving)
                    .padding(.bottom, 30)
                    Spacer()
                }
            }
        }
        .alert(isPresented: $cameraService.showAlert) {
            Alert(title: Text(cameraService.alertMessage.contains("successfully") ? "Success" : "Error"),
                  message: Text(cameraService.alertMessage),
                  dismissButton: .default(Text("OK")))
        }
        .alert("Permissions Required", isPresented: $permissionService.showPermissionAlert) {
            Button("Open Settings") {
                permissionService.openAppSettings()
            }
            Button("Cancel", role: .cancel) { }
        } message: {
            Text(permissionService.permissionDeniedMessage)
        }
    }
}
