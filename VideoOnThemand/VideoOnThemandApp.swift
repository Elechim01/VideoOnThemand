//
//  VideoOnThemandApp.swift
//  VideoOnThemand
//
//  Created by Michele Manniello on 09/08/22.
//

import SwiftUI
import Firebase
import AVFAudio
import ElechimCore
import Services


class AppDelegate: NSObject,UIApplicationDelegate {
    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey : Any]? = nil) -> Bool {
        FirebaseApp.configure()
        return true
    }
}


@main
struct VideoOnThemandApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var delegate
    
    @StateObject private var coordinator = Coordinator()
    
    
    init() {
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .moviePlayback)
        } catch {
            CustomLog.error(category: .VM, "Categoria audio: \(error.localizedDescription)")
            Reporter.shared.report(error, category: .VM)
        }
    }
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(coordinator)
                .onAppear {
                    Task {
                        await coordinator.restoreSession()
                    }
                }
        }
    }
}
