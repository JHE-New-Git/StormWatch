// ExtensionDelegate.swift
// StormWatch WatchKit Extension
//
// Handles background refresh tasks so that when the complication is active
// the app wakes every ~60 seconds to record a pressure reading, building
// the three-hour history needed for the Beaufort rule analysis even when
// the app itself is not in the foreground.
//
// Wire-up: add WKExtensionDelegateClassName = ExtensionDelegate to your
// WatchKit Extension's Info.plist, or set it as the delegate class in
// Xcode's target settings.

import WatchKit
import ClockKit

class ExtensionDelegate: NSObject, WKExtensionDelegate {

    // Single shared PressureManager — must outlive individual app sessions
    // so that the reading history accumulates across background wakes.
    static let shared = PressureManager()

    // MARK: - App lifecycle

    func applicationDidFinishLaunching() {
        scheduleNextRefresh()
    }

    func applicationWillResignActive() {
        // Hand off to background tasks; kill the foreground timer to avoid
        // double-recording when the background task fires.
        Task { @MainActor in
            ExtensionDelegate.shared.pauseForegroundTimer()
        }
    }

    func applicationDidBecomeActive() {
        // Foreground timer resumes; background tasks will keep self-scheduling
        // but the system suppresses them while the app is active.
        Task { @MainActor in
            ExtensionDelegate.shared.resumeForegroundTimer()
        }
        scheduleNextRefresh()
    }

    // MARK: - Background task handling

    func handle(_ backgroundTasks: Set<WKRefreshBackgroundTask>) {
        for task in backgroundTasks {
            switch task {

            case let refreshTask as WKApplicationRefreshBackgroundTask:
                // Record a reading, then reschedule before completing.
                Task { @MainActor in
                    if self.complicationIsActive {
                        await ExtensionDelegate.shared.recordBackgroundReading()
                        self.scheduleNextRefresh()
                    }
                    refreshTask.setTaskCompletedWithSnapshot(false)
                }

            case let snapshotTask as WKSnapshotRefreshBackgroundTask:
                snapshotTask.setTaskCompleted(
                    restoredDefaultState: true,
                    estimatedSnapshotExpiration: Date().addingTimeInterval(3600),
                    userInfo: nil
                )

            case let connectivityTask as WKWatchConnectivityRefreshBackgroundTask:
                connectivityTask.setTaskCompletedWithSnapshot(false)

            case let urlSessionTask as WKURLSessionRefreshBackgroundTask:
                urlSessionTask.setTaskCompletedWithSnapshot(false)

            default:
                task.setTaskCompletedWithSnapshot(false)
            }
        }
    }

    // MARK: - Schedule next background wake

    func scheduleNextRefresh() {
        guard complicationIsActive else { return }
        let fireDate = Date().addingTimeInterval(60)
        WKExtension.shared().scheduleBackgroundRefresh(
            withPreferredDate: fireDate,
            userInfo: nil
        ) { error in
            if let error {
                print("StormWatch: background refresh scheduling error — \(error)")
            }
        }
    }

    // MARK: - Complication check

    var complicationIsActive: Bool {
        let server = CLKComplicationServer.sharedInstance()
        return !(server.activeComplications?.isEmpty ?? true)
    }
}
