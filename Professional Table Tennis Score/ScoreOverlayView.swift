//
//  ScoreOverlayView.swift
//  Professional Table Tennis Score
//
//  Score overlay views for live recording and export
//

import SwiftUI

// MARK: - Live Recording Overlay
public struct ScoreOverlayView: View {
    public let player1Name: String
    public let player2Name: String
    public let player1Score: Int
    public let player2Score: Int
    public let player1Set: Int
    public let player2Set: Int
    public let p1Serving: Bool

    private let dotSize: CGFloat = 14
    
    public init(player1Name: String, player2Name: String, player1Score: Int, player2Score: Int, player1Set: Int, player2Set: Int, p1Serving: Bool) {
        self.player1Name = player1Name
        self.player2Name = player2Name
        self.player1Score = player1Score
        self.player2Score = player2Score
        self.player1Set = player1Set
        self.player2Set = player2Set
        self.p1Serving = p1Serving
    }

    public var body: some View {
        VStack(spacing: 2) {
            row(name: player1Name, set: player1Set, score: player1Score, showDot: p1Serving, bg: .pink)
            row(name: player2Name, set: player2Set, score: player2Score, showDot: !p1Serving, bg: .red)
        }
        .shadow(color: .black.opacity(0.3), radius: 2, x: 1, y: 1)
    }

    private func row(name: String, set: Int, score: Int, showDot: Bool, bg: Color) -> some View {
        HStack(spacing: 8) {
            serverDot(show: showDot)
            Text(name).font(.system(size: 12, weight: .semibold)).foregroundColor(.white)
                .lineLimit(1).minimumScaleFactor(0.5)
            Text("\(set)").font(.system(size: 14, weight: .bold)).foregroundColor(.white)
            Text("\(score)").font(.system(size: 18, weight: .bold)).foregroundColor(.white)
                .lineLimit(1).minimumScaleFactor(0.5)
        }
        .padding(.horizontal, 8).padding(.vertical, 4)
        .background(bg.opacity(0.9))
    }

    private func serverDot(show: Bool) -> some View {
        Circle()
            .fill(show ? Color.yellow : Color.clear)
            .frame(width: dotSize, height: dotSize)
            .overlay(Circle().stroke(Color.black, lineWidth: show ? 1 : 0))
    }
}

// MARK: - Export-only Overlay
public struct ExportScoreboardView: View {
    public let player1Name: String
    public let player2Name: String
    public let player1Score: Int
    public let player2Score: Int
    public let player1Set: Int
    public let player2Set: Int
    public let p1Serving: Bool

    private let dotSize: CGFloat = 14
    
    public init(player1Name: String, player2Name: String, player1Score: Int, player2Score: Int, player1Set: Int, player2Set: Int, p1Serving: Bool) {
        self.player1Name = player1Name
        self.player2Name = player2Name
        self.player1Score = player1Score
        self.player2Score = player2Score
        self.player1Set = player1Set
        self.player2Set = player2Set
        self.p1Serving = p1Serving
    }

    public var body: some View {
        VStack(spacing: 2) {
            row(name: player1Name, set: player1Set, score: player1Score, showDot: p1Serving, bg: .pink)
            row(name: player2Name, set: player2Set, score: player2Score, showDot: !p1Serving, bg: .red)
        }
        .shadow(color: .black.opacity(0.3), radius: 2, x: 1, y: 1)
    }

    private func row(name: String, set: Int, score: Int, showDot: Bool, bg: Color) -> some View {
        HStack(spacing: 6) {
            serverDot(show: showDot)
            Text(name).font(.system(size: 18, weight: .semibold)).foregroundColor(.white)
            Text("\(set)").font(.system(size: 20, weight: .bold)).foregroundColor(.white)
            Text("\(score)").font(.system(size: 26, weight: .bold)).foregroundColor(.white)
        }
        .padding(.horizontal, 10).padding(.vertical, 6)
        .background(bg.opacity(0.9))
    }

    private func serverDot(show: Bool) -> some View {
        Circle()
            .fill(show ? Color.yellow : Color.clear)
            .frame(width: dotSize, height: dotSize)
            .overlay(Circle().stroke(Color.black, lineWidth: show ? 1 : 0))
    }
}