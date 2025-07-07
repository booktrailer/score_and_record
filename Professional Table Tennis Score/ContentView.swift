//
//  ContentView.swift
//  Professional Table Tennis Score
//
//  Created by Gandalf the Gray on 7/6/25.
//

import SwiftUI

func checkWinner(player1score: Int, player2score: Int) -> Int {
    if player1score >= 11 && player1score - player2score >= 2 {
        return 1 // Player 1 wins
    } else if player2score >= 11 && player2score - player1score >= 2 {
        return 2 // Player 2 wins
    } else {
        return 0 // No winner yet
    }
}

struct ContentView: View {
    @State private var player1score = 0
    @State private var player2score = 0
    
    @State private var player1set = 0
    @State private var player2set = 0
    
    var body: some View {
            VStack(spacing: 20) {
                HStack(spacing: 10) {
                    Text("\(player1set)")
                        .padding(.horizontal, 20)
                        .padding(.vertical, 10)
                        .background(Color.pink.opacity(0.2))
                        .cornerRadius(12)

                    Text("\(player2set)")
                        .padding(.horizontal, 20)
                        .padding(.vertical, 10)
                        .background(Color.red.opacity(0.2))
                        .cornerRadius(12)
                }
                .font(.title)
                
                // points
                HStack(spacing: 30) {
                    Button {
                        player1score += 1
                        let result = checkWinner(player1score: player1score, player2score: player2score)
                        if result == 1 {player1set += 1}
                        if result == 2 {player2set += 1}
                        if result != 0 {player1score = 0;player2score = 0}
                        
                    } label: {
                        Text("\(player1score)")
                            .font(.system(size: 200))
                            .frame(width: 250)
                    }
                    .tint(.pink)
                    .buttonStyle(.borderedProminent)

                    Button {
                        player2score += 1
                        let result = checkWinner(player1score: player1score, player2score: player2score)
                        if result == 1 {player1set += 1}
                        if result == 2 {player2set += 1}
                        if result != 0 {player1score = 0;player2score = 0}

                    } label: {
                        Text("\(player2score)")
                            .font(.system(size: 200))
                            .frame(width: 250)
                    }
                    .tint(.red)
                    .buttonStyle(.borderedProminent)
                }
                // end points
                
                Button("Reset") {
                    player1score = 0
                    player2score = 0
                    player1set = 0
                    player2set = 0
                }
                .font(.system(size: 20))
                .tint(.blue)
                .buttonStyle(.bordered)
            }
        }
}
