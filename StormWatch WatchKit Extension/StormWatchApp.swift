// StormWatchApp.swift
// StormWatch WatchKit Extension

import SwiftUI

@main
struct StormWatchApp: App {

    // Use the single instance owned by ExtensionDelegate so that readings
    // recorded during background wakes are visible when the app opens.
    @WKExtensionDelegateAdaptor(ExtensionDelegate.self) var delegate

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(ExtensionDelegate.shared)
        }
    }
}
