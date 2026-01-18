//
//  TableTennisGame.swift
//  Professional Table Tennis Score
//
//  Table tennis specific game implementation
//

import Foundation

public struct TableTennisGame: SportGame {
    public typealias GameResult = WinnerResult
    
    public let maxScore: Int = 11
    public let winMargin: Int = 2
    public let maxSets: Int = 7  // Best of 7 sets
    public let pointsPerService: Int = 2
    public let alternateServiceAtTie: Bool = true
    public let tieThreshold: (Int, Int) = (10, 10)
    
    public init() {}
    
    public func checkWinner(player1Score: Int, player2Score: Int) -> WinnerResult {
        if player1Score >= maxScore && player1Score - player2Score >= winMargin {
            return .player1
        }
        if player2Score >= maxScore && player2Score - player1Score >= winMargin {
            return .player2
        }
        return .noWinner
    }
    
    public func calculateCurrentServer(player1Score: Int, player2Score: Int, gameStartingServer: Int) -> Bool {
        let total = player1Score + player2Score
        
        if player1Score >= tieThreshold.0 && player2Score >= tieThreshold.1 {
            // Deuce: service alternates every point
            return gameStartingServer == 1 ? (total % 2 == 0) : (total % 2 == 1)
        } else {
            // Normal play: service alternates every 2 points
            let serviceChanges = total / pointsPerService
            return gameStartingServer == 1 ? (serviceChanges % 2 == 0) : (serviceChanges % 2 == 1)
        }
    }
    
    public func isSetComplete(player1Score: Int, player2Score: Int) -> Bool {
        return checkWinner(player1Score: player1Score, player2Score: player2Score) != .noWinner
    }
    
    public func isMatchComplete(player1Sets: Int, player2Sets: Int) -> Bool {
        let setsToWin = (maxSets + 1) / 2  // e.g., 4 sets for best of 7
        return player1Sets >= setsToWin || player2Sets >= setsToWin
    }
}

public class TableTennisGameState: GameState {
    @Published public var player1Score: Int = 0
    @Published public var player2Score: Int = 0
    @Published public var player1Sets: Int = 0
    @Published public var player2Sets: Int = 0
    @Published public var gameStartingServer: Int = 1
    @Published public var serverSelected: Bool = false
    @Published public var player1Name: String = "Player 1"
    @Published public var player2Name: String = "Player 2"
    @Published public var setScores: [[Int]] = []
    
    private let game = TableTennisGame()
    
    public init() {}
    
    public func incrementPlayer1Score() {
        player1Score += 1
    }
    
    public func incrementPlayer2Score() {
        player2Score += 1
    }
    
    public func decrementPlayer1Score() {
        if player1Score > 0 {
            player1Score -= 1
        }
    }
    
    public func decrementPlayer2Score() {
        if player2Score > 0 {
            player2Score -= 1
        }
    }
    
    public func resetGame() {
        player1Score = 0
        player2Score = 0
        player1Sets = 0
        player2Sets = 0
        setScores = []
        gameStartingServer = 1
        serverSelected = false
    }
    
    public func endSet() {
        let winner = game.checkWinner(player1Score: player1Score, player2Score: player2Score)
        if winner == .player1 {
            player1Sets += 1
        } else if winner == .player2 {
            player2Sets += 1
        }
        
        setScores.append([player1Score, player2Score])
        player1Score = 0
        player2Score = 0
        gameStartingServer = (gameStartingServer == 1 ? 2 : 1)
    }
    
    public func getCurrentWinner() -> WinnerResult {
        return game.checkWinner(player1Score: player1Score, player2Score: player2Score)
    }
    
    public func getCurrentServer() -> Bool {
        return game.calculateCurrentServer(player1Score: player1Score, player2Score: player2Score, gameStartingServer: gameStartingServer)
    }
    
    public func isSetComplete() -> Bool {
        return game.isSetComplete(player1Score: player1Score, player2Score: player2Score)
    }
    
    public func isMatchComplete() -> Bool {
        return game.isMatchComplete(player1Sets: player1Sets, player2Sets: player2Sets)
    }
}