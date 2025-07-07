import SwiftUI
import UIKit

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
    // check screen code
    var isPad: Bool {
            UIDevice.current.userInterfaceIdiom == .pad
    }
    
    
    @State private var player1score = 0
    @State private var player2score = 0
    @State private var player1set = 0
    @State private var player2set = 0

    @State private var showEndSetAlert = false
    @State private var pendingWinner: Int? = nil

    var body: some View {
        // screen size
        let screenSize = UIScreen.main.bounds
        let devWidth = max(screenSize.width, screenSize.height) // width = 844 on 14 pro
        let devHeight = min(screenSize.width, screenSize.height)// height = 390 on 14 pro
        
        let deviceWidth = isPad ? devWidth * 1.2 : devWidth
        let deviceHeight = isPad ? devHeight * 1.2 : devHeight
        let fontConstant = isPad ? 1.1 : 1.0
            
        
        ZStack {
            Color(red: 20/255, green: 25/255, blue: 45/255) // dark blue background
                .ignoresSafeArea() // fills entire screen
            // for background color
            
            VStack(spacing: deviceHeight*0.05) {
                HStack(spacing: deviceWidth*0.01) {
                    Text("\(player1set)")
                        .padding(.horizontal, deviceWidth*0.023)
                        .padding(.vertical, deviceHeight*0.026)
                        .background(Color.pink.opacity(0.2))
                        .cornerRadius(12)
                        .foregroundColor(.white)
                    
                    Text("\(player2set)")
                        .padding(.horizontal, deviceWidth*0.023)
                        .padding(.vertical, deviceHeight*0.026)
                        .background(Color.red.opacity(0.2))
                        .cornerRadius(12)
                        .foregroundColor(.white)
                }
                .font(.title)
                
                // points
                HStack(spacing: 0.036*deviceWidth) {
                    Button {
                        player1score += 1
                        let result = checkWinner(player1score: player1score, player2score: player2score)
                        if result != 0 {
                            pendingWinner = result
                            showEndSetAlert = true
                        }
                    } label: {
                        Text("\(player1score)")
                            .font(.system(size: 0.237*deviceWidth*fontConstant))
                            .frame(width: 0.3*deviceWidth)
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
                            .font(.system(size: 0.237*deviceWidth*fontConstant))
                            .frame(width: 0.3*deviceWidth)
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
                .font(.system(size: 0.024*deviceWidth*fontConstant))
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
