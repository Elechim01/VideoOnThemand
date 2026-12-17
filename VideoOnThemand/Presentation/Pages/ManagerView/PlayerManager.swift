//
//  PlayerManager.swift
//  VideoOnThemand
//
//  Created by Michele Manniello on 02/04/26.
//

import Foundation
import SwiftUI
import AVKit
import Combine
import ElechimCore

@MainActor
final class PlayerManager: ObservableObject {
    
    let player = AVPlayer()
    @Published var errorPlayer: Bool = false
    private var statusCancellables: AnyCancellable?
    private var diagnostic = Set<AnyCancellable>()
    
    init() {
        observePlayback()
    }
    
    func load(_ item: AVPlayerItem) {
        CustomLog.debug(category: .VM, "\(#function)")
        errorPlayer = false
        activateAudioSession()
        player.replaceCurrentItem(with: item)
        statusCancellables = item.publisher(for: \.status)
            .receive(on: DispatchQueue.main)
            .sink(receiveValue: { [weak self] status in
                guard let self else { return }
                switch status {
                case .readyToPlay:
                    player.play()
                case .failed:
                    CustomLog.error(category: .VM, "Item fallito: \(String(describing: item.error))")
                    errorPlayer = true
                default:
                    break
                }
            })
    }
    
    func stop() {
        CustomLog.debug(category: .VM, "\(#function)")
        statusCancellables = nil
        player.pause()
        player.replaceCurrentItem(with: nil)
    }
    
    private func activateAudioSession() {
        do {
            try AVAudioSession.sharedInstance().setActive(true)
        } catch  {
            CustomLog.error(category: .VM, "Attivazione audio: \(error.localizedDescription)")
        }
    }
    
    // Registra cosa succede quando l'audio salta
    private func observePlayback() {
        let names: [Notification.Name] = [
            AVPlayerItem.playbackStalledNotification,
                        AVAudioSession.interruptionNotification,
                        AVAudioSession.routeChangeNotification,
                        AVAudioSession.mediaServicesWereResetNotification
        ]
        
        for name in names {
            NotificationCenter.default.publisher(for: name)
                .sink { notification in
                    CustomLog.error(category: .VM, "\(name.rawValue): \(String(describing: notification.userInfo))")
                }
                .store(in: &diagnostic)
        }
        
        player.publisher(for: \.timeControlStatus)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] status in
                let reason = self?.player.reasonForWaitingToPlay?.rawValue ?? "-"
                CustomLog.debug(category: .VM, "timeControlStatus: \(status.rawValue), attesa: \(reason)")
            }
            .store(in: &diagnostic)
    }
    
}
