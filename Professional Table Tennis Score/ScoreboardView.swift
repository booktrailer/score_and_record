//
//  ScoreboardView.swift
//  Professional Table Tennis Score
//
//  Main scoreboard interface
//

import SwiftUI

public struct ScoreboardView: View {
    @ObservedObject private var gameState: TableTennisGameState
    public let isRecording: Bool
    public let onScoreChange: (TableTennisGameState) -> Void
    
    @State private var showEndSetAlert = false
    @State private var pendingWinner: WinnerResult? = nil
    
    private let game = TableTennisGame()
    
    public init(gameState: TableTennisGameState, isRecording: Bool, onScoreChange: @escaping (TableTennisGameState) -> Void) {
        self.gameState = gameState
        self.isRecording = isRecording
        self.onScoreChange = onScoreChange
    }
    
    var isPad: Bool { UIDevice.current.userInterfaceIdiom == .pad }

    public var body: some View {
        let screen = UIScreen.main.bounds
        let devWidth = max(screen.width, screen.height)
        let devHeight = min(screen.width, screen.height)
        let deviceWidth = isPad ? devWidth * 1.2 : devWidth
        let deviceHeight = isPad ? devHeight * 1.2 : devHeight
        let fontConstant = isPad ? 1.1 : 1.0

        ZStack {
            Color(red: 20/255, green: 25/255, blue: 45/255).ignoresSafeArea()

            VStack(spacing: deviceHeight * 0.05) {
                ZStack {
                    HStack(spacing: deviceWidth * 0.01) {
                        Text("\(gameState.player1Sets)")
                            .padding(.horizontal, deviceWidth * 0.023)
                            .padding(.vertical, deviceHeight * 0.026)
                            .background(Color.pink.opacity(0.2))
                            .cornerRadius(12)
                            .foregroundColor(.white)
                        Text("\(gameState.player2Sets)")
                            .padding(.horizontal, deviceWidth * 0.023)
                            .padding(.vertical, deviceHeight * 0.026)
                            .background(Color.red.opacity(0.2))
                            .cornerRadius(12)
                            .foregroundColor(.white)
                    }
                    .font(isPad ? .system(size: 0.057 * deviceWidth * fontConstant) : .largeTitle)
                    
                    HStack(spacing: isPad ? deviceWidth * 0.3 : deviceWidth * 0.2) {
                        TextField("Player 1", text: $gameState.player1Name)
                            .font(.system(size: isPad ? 0.02 * deviceWidth * fontConstant : 0.025 * deviceWidth * fontConstant, weight: .medium))
                            .foregroundColor(.white)
                            .multilineTextAlignment(.center)
                            .textFieldStyle(PlainTextFieldStyle())
                            .padding(.horizontal, 8)
                            .padding(.vertical, 6)
                            .background(Color.white.opacity(0.1))
                            .overlay(
                                RoundedRectangle(cornerRadius: 6)
                                    .stroke(Color.white.opacity(0.3), lineWidth: 1)
                            )
                            .cornerRadius(6)
                            .frame(maxWidth: deviceWidth * 0.2)
                        TextField("Player 2", text: $gameState.player2Name)
                            .font(.system(size: isPad ? 0.02 * deviceWidth * fontConstant : 0.025 * deviceWidth * fontConstant, weight: .medium))
                            .foregroundColor(.white)
                            .multilineTextAlignment(.center)
                            .textFieldStyle(PlainTextFieldStyle())
                            .padding(.horizontal, 8)
                            .padding(.vertical, 6)
                            .background(Color.white.opacity(0.1))
                            .overlay(
                                RoundedRectangle(cornerRadius: 6)
                                    .stroke(Color.white.opacity(0.3), lineWidth: 1)
                            )
                            .cornerRadius(6)
                            .frame(maxWidth: deviceWidth * 0.2)
                    }
                    .offset(y: deviceHeight * 0.04)
                }

                ZStack {
                    HStack(spacing: 0.036 * deviceWidth) {
                        Button {
                            gameState.decrementPlayer1Score()
                            checkEnd()
                            onScoreChange(gameState)
                        } label: {
                            Text("—")
                                .font(.system(size: 0.04 * deviceWidth * fontConstant, weight: .bold))
                                .frame(width: 0.08 * deviceWidth, height: 0.08 * deviceWidth)
                                .background(Color.red)
                                .foregroundColor(.white)
                                .clipShape(Circle())
                        }

                        Button {
                            if isStartState {
                                gameState.gameStartingServer = 1
                                gameState.serverSelected = true
                            } else {
                                gameState.incrementPlayer1Score()
                                checkEnd()
                            }
                            onScoreChange(gameState)
                        } label: {
                            Text(isStartState ? "Starting\nServer" : "\(gameState.player1Score)")
                                .font(isPad
                                    ? .system(size: 0.2 * deviceWidth * fontConstant)
                                    : .system(size: 0.237 * deviceWidth * fontConstant))
                                .lineLimit(2)
                                .minimumScaleFactor(0.01)
                                .frame(width: isPad ? 0.25*deviceWidth : 0.3*deviceWidth,
                                       height: isPad ? 0.5*deviceHeight : 0.65*deviceHeight)
                        }
                        .tint(.pink)
                        .buttonStyle(.borderedProminent)

                        Button {
                            if isStartState {
                                gameState.gameStartingServer = 2
                                gameState.serverSelected = true
                            } else {
                                gameState.incrementPlayer2Score()
                                checkEnd()
                            }
                            onScoreChange(gameState)
                        } label: {
                            Text(isStartState ? "Starting\nServer" : "\(gameState.player2Score)")
                                .font(isPad
                                    ? .system(size: 0.2 * deviceWidth * fontConstant)
                                    : .system(size: 0.237 * deviceWidth * fontConstant))
                                .lineLimit(2)
                                .minimumScaleFactor(0.01)
                                .frame(width: isPad ? 0.25*deviceWidth : 0.3*deviceWidth,
                                       height: isPad ? 0.5*deviceHeight : 0.65*deviceHeight)
                        }
                        .tint(.red)
                        .buttonStyle(.borderedProminent)

                        Button {
                            gameState.decrementPlayer2Score()
                            checkEnd()
                            onScoreChange(gameState)
                        } label: {
                            Text("—")
                                .font(.system(size: 0.04 * deviceWidth * fontConstant, weight: .bold))
                                .frame(width: 0.08 * deviceWidth, height: 0.08 * deviceWidth)
                                .background(Color.red)
                                .foregroundColor(.white)
                                .clipShape(Circle())
                        }
                    }

                    HStack(spacing: 0.036 * deviceWidth) {
                        Spacer().frame(width: 0.08 * deviceWidth)
                        VStack { Spacer(); if currentServerIsP1 { serverDot } else { serverDotPlaceholder } }
                            .frame(width: isPad ? 0.25*deviceWidth : 0.3*deviceWidth,
                                   height: isPad ? 0.5*deviceHeight : 0.65*deviceHeight)
                        VStack { Spacer(); if !currentServerIsP1 { serverDot } else { serverDotPlaceholder } }
                            .frame(width: isPad ? 0.25*deviceWidth : 0.3*deviceWidth,
                                   height: isPad ? 0.5*deviceHeight : 0.65*deviceHeight)
                        Spacer().frame(width: 0.08 * deviceWidth)
                    }
                }
            }
            .alert("End set?", isPresented: $showEndSetAlert) {
                Button("Cancel", role: .cancel) {
                    if pendingWinner == .player1 { gameState.decrementPlayer1Score() }
                    else if pendingWinner == .player2 { gameState.decrementPlayer2Score() }
                    pendingWinner = nil
                }
                Button("End Set", role: .destructive) {
                    gameState.endSet()
                    pendingWinner = nil
                    onScoreChange(gameState)
                }
            } message: {
                Text("Are you sure you want to end the set?")
            }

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

    private var isStartState: Bool {
        gameState.player1Score == 0 && gameState.player2Score == 0 && gameState.player1Sets == 0 && gameState.player2Sets == 0 && !gameState.serverSelected
    }
    
    private var currentServerIsP1: Bool {
        gameState.getCurrentServer()
    }
    
    private var serverDot: some View {
        Circle().fill(Color.black).frame(width: 20, height: 20)
    }
    
    private var serverDotPlaceholder: some View {
        Circle().fill(Color.clear).frame(width: 20, height: 20)
    }

    private func checkEnd() {
        let result = gameState.getCurrentWinner()
        if result != .noWinner { 
            pendingWinner = result
            showEndSetAlert = true 
        }
    }
}