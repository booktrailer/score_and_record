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

    @State private var showEndSetAlert = false
    @State private var pendingWinner: Int? = nil

    var body: some View {
        ZStack {
            Color(red: 20/255, green: 25/255, blue: 45/255) // dark blue background
                .ignoresSafeArea() // fills entire screen
            // for background color
            
            VStack(spacing: 20) {
                HStack(spacing: 10) {
                    Text("\(player1set)")
                        .padding(.horizontal, 20)
                        .padding(.vertical, 10)
                        .background(Color.pink.opacity(0.2))
                        .cornerRadius(12)
                        .foregroundColor(.white)
                    
                    Text("\(player2set)")
                        .padding(.horizontal, 20)
                        .padding(.vertical, 10)
                        .background(Color.red.opacity(0.2))
                        .cornerRadius(12)
                        .foregroundColor(.white)
                }
                .font(.title)
                
                // points
                HStack(spacing: 30) {
                    Button {
                        player1score += 1
                        let result = checkWinner(player1score: player1score, player2score: player2score)
                        if result != 0 {
                            pendingWinner = result
                            showEndSetAlert = true
                        }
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
                        if result != 0 {
                            pendingWinner = result
                            showEndSetAlert = true
                        }
                    } label: {
                        Text("\(player2score)")
                            .font(.system(size: 200))
                            .frame(width: 250)
                    }
                    .tint(.red)
                    .buttonStyle(.borderedProminent)
                }
                
                // reset all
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
            // alert stuff (i dont understand it)
            .alert("End set?", isPresented: $showEndSetAlert, actions: {
                Button("Cancel", role: .cancel) {
                    if pendingWinner == 1 {
                        player1score -= 1
                    } else if pendingWinner == 2 {
                        player2score -= 1
                    }
                }
                
                Button("End Set", role: .destructive) {
                    if pendingWinner == 1 {
                        player1set += 1
                    } else if pendingWinner == 2 {
                        player2set += 1
                    }
                    player1score = 0
                    player2score = 0
                    pendingWinner = nil
                }
            }, message: {
                Text("Are you sure you want to end the set?")
            })
        }
        
    }
}
