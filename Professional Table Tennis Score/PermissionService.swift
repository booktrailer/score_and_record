//
//  PermissionService.swift
//  Professional Table Tennis Score
//
//  Permission management service
//

import Foundation
import AVFoundation
import Photos
import UIKit

@MainActor
public final class PermissionService: ObservableObject {
    @Published public var allPermissionsGranted = false
    @Published public var showPermissionAlert = false
    @Published public var permissionDeniedMessage = ""
    
    private var hasRequestedPermissions = false
    
    public init() {}
    
    public func checkAndRequestAllPermissions() {
        guard !hasRequestedPermissions else { return }
        hasRequestedPermissions = true
        
        Task {
            await requestAllPermissions()
        }
    }
    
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
    
    public func openAppSettings() {
        guard let settingsUrl = URL(string: UIApplication.openSettingsURLString) else { return }
        if UIApplication.shared.canOpenURL(settingsUrl) {
            UIApplication.shared.open(settingsUrl)
        }
    }
    
    // check if permisions enabled
    public func checkPermissions() -> Bool {
        return AVCaptureDevice.authorizationStatus(for: .video) == .authorized && AVCaptureDevice.authorizationStatus(for: .audio) == .authorized && PHPhotoLibrary.authorizationStatus() == .limited
    }
}
