//
//  SportGame.swift
//  Professional Table Tennis Score
//
//  Generic sport game protocol for extensible game rules
//

import Foundation

public protocol SportGame {
    associatedtype GameResult
    
    var maxScore: Int { get }
    var winMargin: Int { get }
    var maxSets: Int { get }
    var pointsPerService: Int { get }
    var alternateServiceAtTie: Bool { get }
    var tieThreshold: (Int, Int) { get }
    
    func checkWinner(player1Score: Int, player2Score: Int) -> GameResult
    func calculateCurrentServer(player1Score: Int, player2Score: Int, gameStartingServer: Int) -> Bool
    func isSetComplete(player1Score: Int, player2Score: Int) -> Bool
    func isMatchComplete(player1Sets: Int, player2Sets: Int) -> Bool
}

public enum WinnerResult: Equatable {
    case noWinner
    case player1
    case player2
}

extension WinnerResult {
    var intValue: Int {
        switch self {
        case .noWinner: return 0
        case .player1: return 1
        case .player2: return 2
        }
    }
}

public protocol GameState: ObservableObject {
    var player1Score: Int { get set }
    var player2Score: Int { get set }
    var player1Sets: Int { get set }
    var player2Sets: Int { get set }
    var gameStartingServer: Int { get set }
    var serverSelected: Bool { get set }
    var player1Name: String { get set }
    var player2Name: String { get set }
    var setScores: [[Int]] { get set }
    
    func incrementPlayer1Score()
    func incrementPlayer2Score()
    func decrementPlayer1Score()
    func decrementPlayer2Score()
    func resetGame()
    func endSet()
}