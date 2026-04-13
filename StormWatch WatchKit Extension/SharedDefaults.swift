// SharedDefaults.swift
// StormWatch — shared between WatchKit Extension and Complication

import Foundation

enum SharedDefaults {

    static let suiteName = "group.com.hatton-edge.stormwatch"

    private static var store: UserDefaults {
        UserDefaults(suiteName: suiteName) ?? .standard
    }

    private static let keyRisk     = "currentRisk"
    private static let keyPressure = "currentPressure"
    private static let keyDropRate = "currentDropRate"
    private static let keyTrend    = "currentTrend"
    private static let keyUpdated  = "lastUpdated"

    // MARK: - Write

    static func save(risk: StormRisk, pressure: Double, dropRate: Double, trend: PressureTrend) {
        store.set(risk.rawValue,  forKey: keyRisk)
        store.set(pressure,       forKey: keyPressure)
        store.set(dropRate,       forKey: keyDropRate)
        store.set(trend.rawValue, forKey: keyTrend)
        store.set(Date(),         forKey: keyUpdated)
    }

    // MARK: - Read

    static var risk: StormRisk {
        let raw = store.string(forKey: keyRisk) ?? StormRisk.clear.rawValue
        return StormRisk(rawValue: raw) ?? .clear
    }

    static var pressure: Double {
        let v = store.double(forKey: keyPressure)
        return v == 0 ? 1013.25 : v
    }

    static var dropRate: Double {
        store.double(forKey: keyDropRate)
    }

    static var trend: PressureTrend {
        let raw = store.string(forKey: keyTrend) ?? PressureTrend.stable.rawValue
        return PressureTrend(rawValue: raw) ?? .stable
    }

    static var lastUpdated: Date? {
        store.object(forKey: keyUpdated) as? Date
    }
}
