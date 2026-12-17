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
import Services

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
                    if let error = item.error {
                        Reporter.shared.report(error, category: .VM)
                    }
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
            Reporter.shared.report(error, category: .VM)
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
                .receive(on: DispatchQueue.main)
                .sink { notification in
                    let message = "\(name.rawValue): \(String(describing: notification.userInfo))"
                    CustomLog.error(category: .VM, message )
                    Reporter.shared.report(message, category: .VM)
                }
                .store(in: &diagnostic)
        }
        
        player.publisher(for: \.timeControlStatus)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] status in
                let reason = self?.player.reasonForWaitingToPlay?.rawValue ?? "-"
                let message = "timeControlStatus: \(status.rawValue), attesa: \(reason)"
                CustomLog.debug(category: .VM, message)
                Reporter.shared.report(message, category: .VM)
            }
            .store(in: &diagnostic)
    }
    
}

struct SystemPlayerView: UIViewControllerRepresentable {
    let player: AVPlayer

    func makeUIViewController(context: Context) -> AVPlayerViewController {
        let controller = AVPlayerViewController()
        controller.player = player
        return controller
    }

    func updateUIViewController(_ controller: AVPlayerViewController, context: Context) {}
}
