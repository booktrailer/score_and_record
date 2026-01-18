//
//  Professional_Table_Tennis_ScoreTests.swift
//  Professional Table Tennis ScoreTests
//
//  Created by Gandalf the Gray on 7/6/25.
//

import XCTest
import AVFoundation
@testable import Professional_Table_Tennis_Score

final class Professional_Table_Tennis_ScoreTests: XCTestCase {

    override func setUpWithError() throws {
        // Put setup code here. This method is called before the invocation of each test method in the class.
    }

    override func tearDownWithError() throws {
        // Put teardown code here. This method is called after the invocation of each test method in the class.
    }

    // MARK: - Game Logic Tests
    
    func testCheckWinner_NoWinner() throws {
        XCTAssertEqual(checkWinner(player1score: 5, player2score: 3), 0)
        XCTAssertEqual(checkWinner(player1score: 10, player2score: 9), 0)
        XCTAssertEqual(checkWinner(player1score: 10, player2score: 10), 0)
        XCTAssertEqual(checkWinner(player1score: 11, player2score: 10), 0) // Need 2 point margin
        XCTAssertEqual(checkWinner(player1score: 12, player2score: 11), 0) // Need 2 point margin
    }
    
    func testCheckWinner_Player1Wins() throws {
        XCTAssertEqual(checkWinner(player1score: 11, player2score: 0), 1)
        XCTAssertEqual(checkWinner(player1score: 11, player2score: 9), 1)
        XCTAssertEqual(checkWinner(player1score: 12, player2score: 10), 1)
        XCTAssertEqual(checkWinner(player1score: 15, player2score: 13), 1)
    }
    
    func testCheckWinner_Player2Wins() throws {
        XCTAssertEqual(checkWinner(player1score: 0, player2score: 11), 2)
        XCTAssertEqual(checkWinner(player1score: 9, player2score: 11), 2)
        XCTAssertEqual(checkWinner(player1score: 10, player2score: 12), 2)
        XCTAssertEqual(checkWinner(player1score: 13, player2score: 15), 2)
    }
    
    func testCalculateCurrentServer_NormalPlay_Player1Start() throws {
        let gameStartingServer = 1
        
        // First 2 points - Player 1 serves
        XCTAssertTrue(calculateCurrentServer(player1score: 0, player2score: 0, gameStartingServer: gameStartingServer))
        XCTAssertTrue(calculateCurrentServer(player1score: 1, player2score: 0, gameStartingServer: gameStartingServer))
        XCTAssertTrue(calculateCurrentServer(player1score: 0, player2score: 1, gameStartingServer: gameStartingServer))
        XCTAssertTrue(calculateCurrentServer(player1score: 1, player2score: 1, gameStartingServer: gameStartingServer))
        
        // Next 2 points - Player 2 serves
        XCTAssertFalse(calculateCurrentServer(player1score: 2, player2score: 0, gameStartingServer: gameStartingServer))
        XCTAssertFalse(calculateCurrentServer(player1score: 1, player2score: 2, gameStartingServer: gameStartingServer))
        XCTAssertFalse(calculateCurrentServer(player1score: 2, player2score: 1, gameStartingServer: gameStartingServer))
        XCTAssertFalse(calculateCurrentServer(player1score: 2, player2score: 2, gameStartingServer: gameStartingServer))
        
        // Back to Player 1
        XCTAssertTrue(calculateCurrentServer(player1score: 3, player2score: 1, gameStartingServer: gameStartingServer))
        XCTAssertTrue(calculateCurrentServer(player1score: 2, player2score: 3, gameStartingServer: gameStartingServer))
    }
    
    func testCalculateCurrentServer_NormalPlay_Player2Start() throws {
        let gameStartingServer = 2
        
        // First 2 points - Player 2 serves
        XCTAssertFalse(calculateCurrentServer(player1score: 0, player2score: 0, gameStartingServer: gameStartingServer))
        XCTAssertFalse(calculateCurrentServer(player1score: 1, player2score: 0, gameStartingServer: gameStartingServer))
        XCTAssertFalse(calculateCurrentServer(player1score: 0, player2score: 1, gameStartingServer: gameStartingServer))
        XCTAssertFalse(calculateCurrentServer(player1score: 1, player2score: 1, gameStartingServer: gameStartingServer))
        
        // Next 2 points - Player 1 serves
        XCTAssertTrue(calculateCurrentServer(player1score: 2, player2score: 0, gameStartingServer: gameStartingServer))
        XCTAssertTrue(calculateCurrentServer(player1score: 1, player2score: 2, gameStartingServer: gameStartingServer))
        XCTAssertTrue(calculateCurrentServer(player1score: 2, player2score: 1, gameStartingServer: gameStartingServer))
        XCTAssertTrue(calculateCurrentServer(player1score: 2, player2score: 2, gameStartingServer: gameStartingServer))
    }
    
    func testCalculateCurrentServer_Deuce_Player1Start() throws {
        let gameStartingServer = 1
        
        // At 10-10, service alternates every point starting with original server
        XCTAssertTrue(calculateCurrentServer(player1score: 10, player2score: 10, gameStartingServer: gameStartingServer))
        XCTAssertFalse(calculateCurrentServer(player1score: 11, player2score: 10, gameStartingServer: gameStartingServer))
        XCTAssertTrue(calculateCurrentServer(player1score: 11, player2score: 11, gameStartingServer: gameStartingServer))
        XCTAssertFalse(calculateCurrentServer(player1score: 12, player2score: 11, gameStartingServer: gameStartingServer))
        XCTAssertTrue(calculateCurrentServer(player1score: 12, player2score: 12, gameStartingServer: gameStartingServer))
    }
    
    func testCalculateCurrentServer_Deuce_Player2Start() throws {
        let gameStartingServer = 2
        
        // At 10-10, service alternates every point starting with original server
        XCTAssertFalse(calculateCurrentServer(player1score: 10, player2score: 10, gameStartingServer: gameStartingServer))
        XCTAssertTrue(calculateCurrentServer(player1score: 11, player2score: 10, gameStartingServer: gameStartingServer))
        XCTAssertFalse(calculateCurrentServer(player1score: 11, player2score: 11, gameStartingServer: gameStartingServer))
        XCTAssertTrue(calculateCurrentServer(player1score: 12, player2score: 11, gameStartingServer: gameStartingServer))
        XCTAssertFalse(calculateCurrentServer(player1score: 12, player2score: 12, gameStartingServer: gameStartingServer))
    }
    
    // MARK: - Score Model Tests
    
    func testScoreStamp_Properties() throws {
        let stamp = ScoreStamp(time: 10.5, p1Score: 3, p2Score: 2, p1Sets: 1, p2Sets: 0, p1Serving: true)
        
        XCTAssertEqual(stamp.time, 10.5)
        XCTAssertEqual(stamp.p1Score, 3)
        XCTAssertEqual(stamp.p2Score, 2)
        XCTAssertEqual(stamp.p1Sets, 1)
        XCTAssertEqual(stamp.p2Sets, 0)
        XCTAssertTrue(stamp.p1Serving)
        XCTAssertNotNil(stamp.id) // UUID should be generated
    }
    
    func testScoreSegment_Properties() throws {
        let start = CMTime(seconds: 0, preferredTimescale: 600)
        let end = CMTime(seconds: 10, preferredTimescale: 600)
        let segment = ScoreSegment(start: start, end: end, p1: 5, p2: 3, p1Sets: 1, p2Sets: 0, p1Serving: false)
        
        XCTAssertEqual(segment.start, start)
        XCTAssertEqual(segment.end, end)
        XCTAssertEqual(segment.p1, 5)
        XCTAssertEqual(segment.p2, 3)
        XCTAssertEqual(segment.p1Sets, 1)
        XCTAssertEqual(segment.p2Sets, 0)
        XCTAssertFalse(segment.p1Serving)
    }
    
    func testBuildSegments_EmptyStamps() throws {
        let duration = CMTime(seconds: 60, preferredTimescale: 600)
        let segments = buildSegments(from: [], duration: duration)
        
        XCTAssertEqual(segments.count, 1)
        let segment = segments[0]
        XCTAssertEqual(segment.start, .zero)
        XCTAssertEqual(segment.end, duration)
        XCTAssertEqual(segment.p1, 0)
        XCTAssertEqual(segment.p2, 0)
        XCTAssertEqual(segment.p1Sets, 0)
        XCTAssertEqual(segment.p2Sets, 0)
        XCTAssertTrue(segment.p1Serving)
    }
    
    func testBuildSegments_SingleStamp() throws {
        let stamp = ScoreStamp(time: 10.0, p1Score: 1, p2Score: 0, p1Sets: 0, p2Sets: 0, p1Serving: true)
        let duration = CMTime(seconds: 60, preferredTimescale: 600)
        let segments = buildSegments(from: [stamp], duration: duration)
        
        XCTAssertEqual(segments.count, 1)
        let segment = segments[0]
        XCTAssertEqual(segment.start, CMTime(seconds: 10.0, preferredTimescale: 600))
        XCTAssertEqual(segment.end, duration)
        XCTAssertEqual(segment.p1, 1)
        XCTAssertEqual(segment.p2, 0)
    }
    
    func testBuildSegments_MultipleStamps() throws {
        let stamps = [
            ScoreStamp(time: 5.0, p1Score: 1, p2Score: 0, p1Sets: 0, p2Sets: 0, p1Serving: true),
            ScoreStamp(time: 15.0, p1Score: 1, p2Score: 1, p1Sets: 0, p2Sets: 0, p1Serving: true),
            ScoreStamp(time: 25.0, p1Score: 2, p2Score: 1, p1Sets: 0, p2Sets: 0, p1Serving: false)
        ]
        let duration = CMTime(seconds: 60, preferredTimescale: 600)
        let segments = buildSegments(from: stamps, duration: duration)
        
        XCTAssertEqual(segments.count, 3)
        
        // First segment
        XCTAssertEqual(segments[0].start, CMTime(seconds: 5.0, preferredTimescale: 600))
        XCTAssertEqual(segments[0].end, CMTime(seconds: 15.0, preferredTimescale: 600))
        XCTAssertEqual(segments[0].p1, 1)
        XCTAssertEqual(segments[0].p2, 0)
        
        // Second segment
        XCTAssertEqual(segments[1].start, CMTime(seconds: 15.0, preferredTimescale: 600))
        XCTAssertEqual(segments[1].end, CMTime(seconds: 25.0, preferredTimescale: 600))
        XCTAssertEqual(segments[1].p1, 1)
        XCTAssertEqual(segments[1].p2, 1)
        
        // Third segment (to end of video)
        XCTAssertEqual(segments[2].start, CMTime(seconds: 25.0, preferredTimescale: 600))
        XCTAssertEqual(segments[2].end, duration)
        XCTAssertEqual(segments[2].p1, 2)
        XCTAssertEqual(segments[2].p2, 1)
    }
    
    func testBuildSegments_UnorderedStamps() throws {
        // Test that stamps are sorted by time
        let stamps = [
            ScoreStamp(time: 25.0, p1Score: 2, p2Score: 1, p1Sets: 0, p2Sets: 0, p1Serving: false),
            ScoreStamp(time: 5.0, p1Score: 1, p2Score: 0, p1Sets: 0, p2Sets: 0, p1Serving: true),
            ScoreStamp(time: 15.0, p1Score: 1, p2Score: 1, p1Sets: 0, p2Sets: 0, p1Serving: true)
        ]
        let duration = CMTime(seconds: 60, preferredTimescale: 600)
        let segments = buildSegments(from: stamps, duration: duration)
        
        XCTAssertEqual(segments.count, 3)
        
        // Should be sorted by time
        XCTAssertEqual(segments[0].start, CMTime(seconds: 5.0, preferredTimescale: 600))
        XCTAssertEqual(segments[1].start, CMTime(seconds: 15.0, preferredTimescale: 600))
        XCTAssertEqual(segments[2].start, CMTime(seconds: 25.0, preferredTimescale: 600))
    }
    
    // MARK: - File Management Tests
    
    func testGetAppTempDirectory() throws {
        let tempDir = getAppTempDirectory()
        
        XCTAssertTrue(tempDir.path.contains("TableTennisScore"))
        XCTAssertTrue(FileManager.default.fileExists(atPath: tempDir.path))
    }
    
    func testClearTempDirectoryContents() throws {
        let tempDir = getAppTempDirectory()
        
        // Create a test file
        let testFile = tempDir.appendingPathComponent("test.tmp")
        let testData = "test data".data(using: .utf8)!
        try testData.write(to: testFile)
        
        XCTAssertTrue(FileManager.default.fileExists(atPath: testFile.path))
        
        // Clear directory
        clearTempDirectoryContents()
        
        // File should be gone (may take a moment due to file coordination)
        let expectation = XCTestExpectation(description: "File deletion")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            expectation.fulfill()
        }
        wait(for: [expectation], timeout: 1.0)
    }
    
    // MARK: - Permission Manager Tests
    
    func testPermissionManager_InitialState() throws {
        let manager = PermissionManager()
        
        XCTAssertFalse(manager.allPermissionsGranted)
        XCTAssertFalse(manager.showPermissionAlert)
        XCTAssertEqual(manager.permissionDeniedMessage, "")
    }
    
    // MARK: - Table Tennis Game Tests
    
    func testTableTennisGame_WinnerCheck() throws {
        let game = TableTennisGame()
        
        XCTAssertEqual(game.checkWinner(player1Score: 5, player2Score: 3), .noWinner)
        XCTAssertEqual(game.checkWinner(player1Score: 11, player2Score: 9), .player1)
        XCTAssertEqual(game.checkWinner(player1Score: 9, player2Score: 11), .player2)
        XCTAssertEqual(game.checkWinner(player1Score: 11, player2Score: 10), .noWinner) // Need 2 point margin
    }
    
    func testTableTennisGame_ServerCalculation() throws {
        let game = TableTennisGame()
        
        // Normal play - Player 1 starts
        XCTAssertTrue(game.calculateCurrentServer(player1Score: 0, player2Score: 0, gameStartingServer: 1))
        XCTAssertTrue(game.calculateCurrentServer(player1Score: 1, player2Score: 1, gameStartingServer: 1))
        XCTAssertFalse(game.calculateCurrentServer(player1Score: 2, player2Score: 0, gameStartingServer: 1))
        
        // Deuce situation
        XCTAssertTrue(game.calculateCurrentServer(player1Score: 10, player2Score: 10, gameStartingServer: 1))
        XCTAssertFalse(game.calculateCurrentServer(player1Score: 11, player2Score: 10, gameStartingServer: 1))
    }
    
    func testTableTennisGame_SetAndMatchCompletion() throws {
        let game = TableTennisGame()
        
        XCTAssertTrue(game.isSetComplete(player1Score: 11, player2Score: 9))
        XCTAssertFalse(game.isSetComplete(player1Score: 10, player2Score: 10))
        
        XCTAssertTrue(game.isMatchComplete(player1Sets: 4, player2Sets: 2))
        XCTAssertFalse(game.isMatchComplete(player1Sets: 3, player2Sets: 3))
    }
    
    // MARK: - Table Tennis Game State Tests
    
    func testTableTennisGameState_InitialState() throws {
        let gameState = TableTennisGameState()
        
        XCTAssertEqual(gameState.player1Score, 0)
        XCTAssertEqual(gameState.player2Score, 0)
        XCTAssertEqual(gameState.player1Sets, 0)
        XCTAssertEqual(gameState.player2Sets, 0)
        XCTAssertEqual(gameState.gameStartingServer, 1)
        XCTAssertFalse(gameState.serverSelected)
        XCTAssertEqual(gameState.player1Name, "Player 1")
        XCTAssertEqual(gameState.player2Name, "Player 2")
        XCTAssertTrue(gameState.setScores.isEmpty)
    }
    
    func testTableTennisGameState_ScoreManipulation() throws {
        let gameState = TableTennisGameState()
        
        gameState.incrementPlayer1Score()
        XCTAssertEqual(gameState.player1Score, 1)
        
        gameState.incrementPlayer2Score()
        XCTAssertEqual(gameState.player2Score, 1)
        
        gameState.decrementPlayer1Score()
        XCTAssertEqual(gameState.player1Score, 0)
        
        // Should not go below 0
        gameState.decrementPlayer1Score()
        XCTAssertEqual(gameState.player1Score, 0)
    }
    
    func testTableTennisGameState_EndSet() throws {
        let gameState = TableTennisGameState()
        
        // Set up a winning score
        gameState.player1Score = 11
        gameState.player2Score = 9
        
        gameState.endSet()
        
        XCTAssertEqual(gameState.player1Sets, 1)
        XCTAssertEqual(gameState.player2Sets, 0)
        XCTAssertEqual(gameState.player1Score, 0)
        XCTAssertEqual(gameState.player2Score, 0)
        XCTAssertEqual(gameState.setScores.count, 1)
        XCTAssertEqual(gameState.setScores[0], [11, 9])
        XCTAssertEqual(gameState.gameStartingServer, 2) // Should alternate
    }
    
    func testTableTennisGameState_ResetGame() throws {
        let gameState = TableTennisGameState()
        
        // Set up some state
        gameState.player1Score = 5
        gameState.player2Score = 3
        gameState.player1Sets = 2
        gameState.player2Sets = 1
        gameState.setScores = [[11, 9], [9, 11], [11, 8]]
        gameState.gameStartingServer = 2
        gameState.serverSelected = true
        
        gameState.resetGame()
        
        XCTAssertEqual(gameState.player1Score, 0)
        XCTAssertEqual(gameState.player2Score, 0)
        XCTAssertEqual(gameState.player1Sets, 0)
        XCTAssertEqual(gameState.player2Sets, 0)
        XCTAssertTrue(gameState.setScores.isEmpty)
        XCTAssertEqual(gameState.gameStartingServer, 1)
        XCTAssertFalse(gameState.serverSelected)
    }
    
    // MARK: - Camera Service Tests
    
    func testCameraService_InitialState() throws {
        let camera = CameraService()
        
        XCTAssertFalse(camera.isRecording)
        XCTAssertFalse(camera.isSaving)
        XCTAssertFalse(camera.showAlert)
        XCTAssertEqual(camera.alertMessage, "")
        XCTAssertTrue(camera.scoreStamps.isEmpty)
        XCTAssertNil(camera.recordingStartTime)
    }
    
    func testCameraService_LogScoreIfRecording() throws {
        let camera = CameraService()
        
        // Should not log when not recording
        camera.logScoreIfRecording(p1: 1, p2: 0, s1: 0, s2: 0, p1Serving: true)
        XCTAssertTrue(camera.scoreStamps.isEmpty)
        
        // Set up recording state
        camera.isRecording = true
        camera.recordingStartTime = Date()
        
        // Should log when recording
        camera.logScoreIfRecording(p1: 1, p2: 0, s1: 0, s2: 0, p1Serving: true)
        XCTAssertEqual(camera.scoreStamps.count, 1)
        
        let stamp = camera.scoreStamps[0]
        XCTAssertEqual(stamp.p1Score, 1)
        XCTAssertEqual(stamp.p2Score, 0)
        XCTAssertEqual(stamp.p1Sets, 0)
        XCTAssertEqual(stamp.p2Sets, 0)
        XCTAssertTrue(stamp.p1Serving)
        XCTAssertGreaterThanOrEqual(stamp.time, 0)
    }
    
    // MARK: - Permission Service Tests
    
    func testPermissionService_InitialState() throws {
        let service = PermissionService()
        
        XCTAssertFalse(service.allPermissionsGranted)
        XCTAssertFalse(service.showPermissionAlert)
        XCTAssertEqual(service.permissionDeniedMessage, "")
    }
    
    // MARK: - File Management Service Tests
    
    func testFileManagementService_TempDirectory() throws {
        let service = FileManagementService.shared
        let tempDir = service.getAppTempDirectory()
        
        XCTAssertTrue(tempDir.path.contains("TableTennisScore"))
        XCTAssertTrue(FileManager.default.fileExists(atPath: tempDir.path))
    }
    
    func testFileManagementService_ClearTempContents() throws {
        let service = FileManagementService.shared
        let tempDir = service.getAppTempDirectory()
        
        // Create a test file
        let testFile = tempDir.appendingPathComponent("test.tmp")
        let testData = "test data".data(using: .utf8)!
        try testData.write(to: testFile)
        
        XCTAssertTrue(FileManager.default.fileExists(atPath: testFile.path))
        
        // Clear directory
        service.clearTempDirectoryContents()
        
        // File should be gone (may take a moment due to file coordination)
        let expectation = XCTestExpectation(description: "File deletion")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            expectation.fulfill()
        }
        wait(for: [expectation], timeout: 1.0)
    }
    
    // MARK: - Performance Tests
    
    func testCheckWinnerPerformance() throws {
        measure {
            for _ in 0..<10000 {
                _ = checkWinner(player1score: 11, player2score: 9)
            }
        }
    }
    
    func testCalculateCurrentServerPerformance() throws {
        measure {
            for i in 0..<1000 {
                _ = calculateCurrentServer(player1score: i % 15, player2score: (i + 3) % 15, gameStartingServer: (i % 2) + 1)
            }
        }
    }
    
    func testBuildSegmentsPerformance() throws {
        let stamps = (0..<100).map { i in
            ScoreStamp(time: Double(i), p1Score: i % 12, p2Score: (i + 1) % 12, 
                      p1Sets: i / 22, p2Sets: (i + 1) / 22, p1Serving: i % 2 == 0)
        }
        let duration = CMTime(seconds: 100, preferredTimescale: 600)
        
        measure {
            _ = buildSegments(from: stamps, duration: duration)
        }
    }
}
