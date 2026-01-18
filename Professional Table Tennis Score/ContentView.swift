//
//  ContentView.swift
//  Professional Table Tennis Score
//
//  Created by Brian on 7/24/2025.
//  Swift 5 / iOS 16+
//  Refactored modular architecture with sport extensibility
//

import SwiftUI
import AVFoundation
import Photos
import UIKit

// Legacy function support for backward compatibility during transition
// These functions maintain the original behavior for existing tests
func checkWinner(player1score: Int, player2score: Int) -> Int {
    let game = TableTennisGame()
    return game.checkWinner(player1Score: player1score, player2Score: player2score).intValue
}

func calculateCurrentServer(player1score: Int, player2score: Int, gameStartingServer: Int) -> Bool {
    let game = TableTennisGame()
    return game.calculateCurrentServer(player1Score: player1score, player2Score: player2score, gameStartingServer: gameStartingServer)
}

func buildSegments(from stamps: [ScoreStamp], duration: CMTime) -> [ScoreSegment] {
    return ScoreSegmentBuilder.buildSegments(from: stamps, duration: duration)
}

func getAppTempDirectory() -> URL {
    return FileManagementService.shared.getAppTempDirectory()
}

func clearTempDirectoryContents() {
    FileManagementService.shared.clearTempDirectoryContents()
}

// MARK: - Main Content View

struct ContentView: View {
    @State private var selectedTab = 1

    @StateObject private var gameState = TableTennisGameState()
    @StateObject private var cameraService = CameraService()
    @StateObject private var permissionService = PermissionService()
    
    private let videoExportService = VideoExportService.shared

    var body: some View {
        TabView(selection: $selectedTab) {
            GameResultsView(
                gameState: gameState,
                isRecording: cameraService.isRecording,
                onGameReset: handleGameReset
            )
            .tag(0)

            ScoreboardView(
                gameState: gameState,
                isRecording: cameraService.isRecording,
                onScoreChange: handleScoreChange
            )
            .tag(1)

            VideoRecorderView(
                cameraService: cameraService,
                gameState: gameState,
                permissionService: permissionService
            )
            .tag(2)
        }
        .tabViewStyle(.page(indexDisplayMode: .never))
        .ignoresSafeArea()
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.didEnterBackgroundNotification)) { _ in
            videoExportService.cancelActiveExport()
        }
        .onAppear {
            setupServices()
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
    
    private func setupServices() {
        permissionService.checkAndRequestAllPermissions()
        
        cameraService.onRecordingStop = { rawURL in
            cameraService.isSaving = true
            videoExportService.exportWithOverlay(
                rawURL: rawURL,
                stamps: cameraService.scoreStamps,
                overlayBuilder: { seg, size in
                    let view = ExportScoreboardView(
                        player1Name: gameState.player1Name,
                        player2Name: gameState.player2Name,
                        player1Score: seg.p1,
                        player2Score: seg.p2,
                        player1Set: seg.p1Sets,
                        player2Set: seg.p2Sets,
                        p1Serving: seg.p1Serving
                    )
                    return VideoUtilities.renderSwiftUIViewToImage(view, size: size)
                }
            ) { result in
                switch result {
                case .success(let outURL):
                    cameraService.saveVideoToLibrary(from: outURL)

                case .failure(let err):
                    cameraService.isSaving = false
                    cameraService.alertMessage = "Overlay export failed: \(err.localizedDescription)"
                    cameraService.showAlert = true
                }
                
                cameraService.scoreStamps.removeAll()
                cameraService.recordingStartTime = nil

                do {
                    try FileManager.default.removeItem(at: rawURL)
                } catch {
                    print("⚠️ Couldn't delete raw .mov: \(error)")
                }
            }
        }
    }
    
    private func handleScoreChange(_ updatedGameState: TableTennisGameState) {
        let serveP1 = updatedGameState.getCurrentServer()
        cameraService.logScoreIfRecording(
            p1: updatedGameState.player1Score,
            p2: updatedGameState.player2Score,
            s1: updatedGameState.player1Sets,
            s2: updatedGameState.player2Sets,
            p1Serving: serveP1
        )
    }
    
    private func handleGameReset() {
        cameraService.scoreStamps.removeAll()
        cameraService.recordingStartTime = nil
    }
}

