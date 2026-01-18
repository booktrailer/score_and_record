//
//  CameraPreviewView.swift
//  Professional Table Tennis Score
//
//  Camera preview with overlay
//

import SwiftUI
import UIKit
import AVFoundation

public struct CameraPreviewView: UIViewRepresentable {
    @ObservedObject private var cameraService: CameraService
    @ObservedObject private var gameState: TableTennisGameState
    
    public init(cameraService: CameraService, gameState: TableTennisGameState) {
        self.cameraService = cameraService
        self.gameState = gameState
    }

    public func makeUIView(context: Context) -> UIView {
        let view = UIView(frame: UIScreen.main.bounds)
        cameraService.previewLayer = AVCaptureVideoPreviewLayer(session: cameraService.session)
        cameraService.previewLayer.frame = view.frame
        cameraService.previewLayer.videoGravity = .resizeAspectFill
        view.layer.addSublayer(cameraService.previewLayer)
        cameraService.setupSessionIfAuthorized()
        return view
    }

    public func updateUIView(_ uiView: UIView, context: Context) {
        uiView.subviews.forEach { $0.removeFromSuperview() }

        let p1Serve = gameState.getCurrentServer()

        let overlay = UIHostingController(rootView: ScoreOverlayView(
            player1Name: gameState.player1Name, 
            player2Name: gameState.player2Name,
            player1Score: gameState.player1Score, 
            player2Score: gameState.player2Score,
            player1Set: gameState.player1Sets,     
            player2Set: gameState.player2Sets,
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