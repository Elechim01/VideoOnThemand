//
//  VideoPlayerView.swift
//  VideoOnThemand
//
//  Created by Michele Manniello on 11/08/22.
//

import SwiftUI
import AVKit
import Combine
import Services

struct VideoPlayerView: View {
    @StateObject private var playerManager = PlayerManager()
    var film: Film
    @EnvironmentObject var homeviewModel: HomeViewModel
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        SystemPlayerView(player: playerManager.player)
            .ignoresSafeArea(.all,edges: .all)
            .onAppear {
                guard playerManager.player.currentItem == nil,
                      let url = URL(string: film.url) else { return }
                
                let playerItem = AVPlayerItem(url: url)
                playerItem.externalMetadata = homeviewModel.createMetadata(title: film.nome)
                
                playerManager.load(playerItem)
                
                Task {
                    #if !DEBUG
                    await homeviewModel.updateData(selectedFilm: film)
                    #endif
                }
                print("onAppear: player.currentItem:", playerManager.player.currentItem != nil)
                
            }
            .onReceive(NotificationCenter.default.publisher(for: AVPlayerItem.didPlayToEndTimeNotification), perform: { notification in
                if let currentItem = notification.object as? AVPlayerItem,
                   currentItem == playerManager.player.currentItem {
                    dismiss()
                }
            })
            .onDisappear {
                playerManager.stop()
            }
            .alert("VIDEO.PLAYER.ERROR".localized(), isPresented: $playerManager.errorPlayer, actions: {
                Button {
                    playerManager.errorPlayer.toggle()
                    dismiss()
                } label: {
                    Text("CLOSE".localized())
                }
            })
    }
}

struct VideoPlayerView_Previews: PreviewProvider {
    static var previews: some View {
        VideoPlayerView(film: Film())
    }
}

