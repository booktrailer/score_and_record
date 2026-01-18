//
//  GameResultsView.swift
//  Professional Table Tennis Score
//
//  Game results display
//

import SwiftUI

public struct GameResultsView: View {
    @ObservedObject private var gameState: TableTennisGameState
    public let isRecording: Bool
    public let onGameReset: () -> Void

    @State private var showResetAlert = false
    
    public init(gameState: TableTennisGameState, isRecording: Bool, onGameReset: @escaping () -> Void) {
        self.gameState = gameState
        self.isRecording = isRecording
        self.onGameReset = onGameReset
    }
    
    var isPad: Bool { UIDevice.current.userInterfaceIdiom == .pad }

    public var body: some View {
        let screen = UIScreen.main.bounds
        let devWidth = max(screen.width, screen.height)
        let devHeight = min(screen.width, screen.height)
        let deviceWidth = isPad ? devWidth * 1.2 : devWidth
        let deviceHeight = isPad ? devHeight * 1.2 : devHeight

        ZStack {
            Color.gray.ignoresSafeArea()
            VStack {
                Text("Game Results")
                    .font(.largeTitle)
                    .foregroundColor(.white)
                    .padding(.bottom, deviceHeight * 0.025)

                if gameState.setScores.isEmpty {
                    Text("No sets played yet.")
                        .font(.title2)
                        .foregroundColor(.white.opacity(0.7))
                        .padding(.top, deviceHeight * 0.025)
                } else {
                    HStack(spacing: 0.1 * deviceWidth) {
                        Text("P1").font(.headline).foregroundColor(.white)
                        Text("P2").font(.headline).foregroundColor(.white)
                    }
                    .padding(.horizontal)
                    .padding(.bottom, 5)

                    ForEach(gameState.setScores.indices, id: \.self) { i in
                        let p1 = gameState.setScores[i][0]
                        let p2 = gameState.setScores[i][1]
                        HStack(spacing: 0.05 * deviceWidth) {
                            Text("\(p1)")
                                .font(.title2)
                                .foregroundColor(.white)
                                .fontWeight(p1 > p2 ? .bold : .regular)
                                .padding(.horizontal, deviceWidth * 0.023)
                                .padding(.vertical, deviceHeight * 0.026)
                                .background(p1 > p2 ? Color.pink.opacity(0.2) : Color.clear)
                                .cornerRadius(p1 > p2 ? 12 : 0)
                                .lineLimit(1)
                                .minimumScaleFactor(0.01)

                            Text("\(p2)")
                                .font(.title2)
                                .foregroundColor(.white)
                                .fontWeight(p2 > p1 ? .bold : .regular)
                                .padding(.horizontal, deviceWidth * 0.023)
                                .padding(.vertical, deviceHeight * 0.026)
                                .background(p2 > p1 ? Color.red.opacity(0.2) : Color.clear)
                                .cornerRadius(p2 > p1 ? 12 : 0)
                                .lineLimit(1)
                                .minimumScaleFactor(0.01)
                        }
                        .padding(.horizontal)
                        .padding(.vertical, isPad ? 2 : -5)
                    }
                }
            }
            .padding()

            Button("Reset All") {
                showResetAlert = true
            }
            .font(.title2)
            .foregroundColor(.white)
            .padding()
            .background(Color.red)
            .cornerRadius(10)
            .alert("Reset Game?", isPresented: $showResetAlert) {
                Button("Cancel", role: .cancel) {}
                Button("Reset", role: .destructive) {
                    gameState.resetGame()
                    onGameReset()
                }
            } message: {
                Text("Are you sure you want to reset all scores and sets?")
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
            .padding(20)

            HStack(spacing: 8) {
                if isRecording {
                    Text("REC")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(.red)
                }
                Circle()
                    .fill(isRecording ? Color.red : Color.blue)
                    .frame(width: isRecording ? 20 : 12, height: isRecording ? 20 : 12)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
            .padding(20)
        }
    }
}