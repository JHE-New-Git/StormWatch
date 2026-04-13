import Foundation
import CoreMotion
import CoreLocation
import Combine
import WatchKit

// MARK: - Data Models

struct PressureReading: Identifiable, Codable {
    let id: UUID
    let timestamp: Date
    let rawPressure: Double                   // hPa from sensor
    let altitudeCorrectedPressure: Double     // Adjusted to sea-level equivalent
    let altitude: Double                      // metres

    init(rawPressure: Double, altitude: Double) {
        self.id        = UUID()
        self.timestamp = Date()
        self.rawPressure = rawPressure
        self.altitude    = altitude
        let exponent = (9.80665 * 0.0289644 * altitude) / (8.31447 * 288.15)
        self.altitudeCorrectedPressure = rawPressure * exp(exponent)
    }
}

// MARK: - Storm Risk

enum StormRisk: String, CaseIterable {
    case clear  = "Clear"   // No rule fired  — Green
    case breeze = "Breeze"  // Force 6+       — Yellow
    case gale   = "Gale"    // Force 8        — Amber
    case storm  = "Storm"   // Force 10       — Red

    var color: String {
        switch self {
        case .clear:  return "green"
        case .breeze: return "yellow"
        case .gale:   return "orange"
        case .storm:  return "red"
        }
    }

    var sfSymbol: String {
        switch self {
        case .clear:  return "sun.max.fill"
        case .breeze: return "cloud.fill"
        case .gale:   return "cloud.rain.fill"
        case .storm:  return "cloud.bolt.rain.fill"
        }
    }

    var hapticType: WKHapticType {
        switch self {
        case .clear:  return .success
        case .breeze: return .notification
        case .gale:   return .directionUp
        case .storm:  return .failure
        }
    }
}

// MARK: - Trend

enum PressureTrend: String {
    case risingFast  = "↑↑"
    case rising      = "↑"
    case stable      = "→"
    case falling     = "↓"
    case fallingFast = "↓↓"

    /// Derive trend from drop rate (positive = falling, negative = rising)
    static func from(dropRate: Double) -> PressureTrend {
        switch dropRate {
        case let r where r >= 2.0:  return .fallingFast
        case let r where r >= 0.5:  return .falling
        case let r where r <= -2.0: return .risingFast
        case let r where r <= -0.5: return .rising
        default:                    return .stable
        }
    }
}

// MARK: - Rule Trigger

struct RuleTrigger {
    let name:        String
    let drop:        Double
    let windowHours: Double
    let force:       String
    let message:     String
}

// MARK: - Storm Analysis

struct StormAnalysis {
    let risk:            StormRisk
    let dropRate:        Double        // hPa/hr over active window (positive = falling)
    let totalDrop:       Double        // hPa drop over active window
    let windowMinutes:   Int
    let currentPressure: Double
    let message:         String
    let triggeredRule:   RuleTrigger?
    let trend:           PressureTrend

    // Minimum readings before any storm/trend analysis is shown.
    // At one reading per minute this is ~10 minutes of history.
    static let minimumReadingsForAnalysis = 10

    static func analyze(readings: [PressureReading]) -> StormAnalysis {
        let p = readings.last?.altitudeCorrectedPressure ?? 1013.25
        guard readings.count >= minimumReadingsForAnalysis else {
            let gathered = readings.count
            let needed   = minimumReadingsForAnalysis
            return StormAnalysis(risk: .clear, dropRate: 0, totalDrop: 0,
                                 windowMinutes: 0, currentPressure: p,
                                 message: "Gathering data… (\(gathered)/\(needed) readings)",
                                 triggeredRule: nil, trend: .stable)
        }

        let sorted   = readings.sorted { $0.timestamp < $1.timestamp }
        let newest   = sorted.last!
        let currentP = newest.altitudeCorrectedPressure
        let now      = newest.timestamp

        // Drop over a given window — nil if less than 50% covered
        func drop(overHours hours: Double) -> Double? {
            let windowStart = now.addingTimeInterval(-hours * 3600)
            let inWindow    = sorted.filter { $0.timestamp >= windowStart }
            guard let oldest = inWindow.first else { return nil }
            let coverage = now.timeIntervalSince(oldest.timestamp) / (hours * 3600)
            guard coverage >= 0.5 else { return nil }
            return oldest.altitudeCorrectedPressure - currentP  // positive = falling
        }

        let drop3h = drop(overHours: 3)
        let drop1h = drop(overHours: 1)

        // Evaluate Beaufort rules worst-first
        var triggeredRule: RuleTrigger?
        var risk: StormRisk = .clear

        if let d = drop3h, d >= 6.0 {
            triggeredRule = RuleTrigger(
                name: "Storm Threshold", drop: d, windowHours: 3, force: "Force 10",
                message: String(format: "%.1f mb in 3 hrs — storm-force winds imminent.", d)
            )
            risk = .storm

        } else if let d = drop3h, d >= 3.5 {
            triggeredRule = RuleTrigger(
                name: "Gale Threshold", drop: d, windowHours: 3, force: "Force 8",
                message: String(format: "%.1f mb in 3 hrs — gale-force winds expected.", d)
            )
            risk = .gale

        } else if let d = drop1h, d >= 2.0 {
            triggeredRule = RuleTrigger(
                name: "2mb Rule", drop: d, windowHours: 1, force: "Force 6+",
                message: String(format: "%.1f mb in 1 hr — strong breeze developing.", d)
            )
            risk = .breeze

        } else {
            risk = .clear
        }

        // Display message
        let message: String
        if let rule = triggeredRule {
            message = "⚠️ \(rule.force): \(rule.message)"
        } else if let d = drop3h, d > 0 {
            message = String(format: "Pressure falling slowly (%.1f mb / 3 hr). Monitoring.", d)
        } else if currentP > 1020 {
            message = "High pressure. Fair weather conditions."
        } else {
            message = "Stable pressure. Conditions normal."
        }

        // Drop rate for complication: prefer 3h window
        let activeWindow  = drop3h != nil ? 3.0 : 1.0
        let activeDrop    = drop3h ?? drop1h ?? 0.0
        let dropRate      = activeDrop / activeWindow
        let windowMinutes = Int(min(
            now.timeIntervalSince(sorted.first!.timestamp) / 60,
            activeWindow * 60
        ))

        let trend = PressureTrend.from(dropRate: dropRate)

        return StormAnalysis(
            risk:            risk,
            dropRate:        dropRate,
            totalDrop:       activeDrop,
            windowMinutes:   windowMinutes,
            currentPressure: currentP,
            message:         message,
            triggeredRule:   triggeredRule,
            trend:           trend
        )
    }
}

// MARK: - Pressure Manager

@MainActor
class PressureManager: NSObject, ObservableObject, CLLocationManagerDelegate {

    @Published var readings:     [PressureReading] = []
    @Published var analysis:     StormAnalysis = StormAnalysis(
        risk: .clear, dropRate: 0, totalDrop: 0,
        windowMinutes: 0, currentPressure: 1013.25,
        message: "Waiting for sensor…", triggeredRule: nil, trend: .stable
    )
    @Published var isMonitoring: Bool    = false
    @Published var sensorError:  String? = nil
    @Published var altitude:     Double  = 0.0

    private let altimeter               = CMAltimeter()
    private let locationManager         = CLLocationManager()
    private var updateTimer:            Timer?
    private let maxReadings             = 180
    let readingIntervalSeconds: TimeInterval = 60

    private var latestRawPressure:        Double = 1013.25
    private var hasReceivedFirstPressure: Bool   = false

    override init() {
        super.init()
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyBest
        loadSavedReadings()
    }

    // MARK: - Start / Stop

    func startMonitoring() {
        guard CMAltimeter.isRelativeAltitudeAvailable() else {
            sensorError = "Barometer not available on this device."
            return
        }
        isMonitoring = true
        sensorError  = nil
        locationManager.requestWhenInUseAuthorization()
        startAltimeter()
        scheduleReadings()
    }

    func stopMonitoring() {
        isMonitoring = false
        altimeter.stopRelativeAltitudeUpdates()
        updateTimer?.invalidate()
        updateTimer = nil
    }

    func pauseForegroundTimer() {
        updateTimer?.invalidate()
        updateTimer = nil
    }

    func resumeForegroundTimer() {
        guard isMonitoring else { return }
        scheduleReadings()
    }

    // MARK: - Altimeter

    private func startAltimeter() {
        altimeter.startRelativeAltitudeUpdates(to: .main) { [weak self] data, error in
            guard let self, let data, error == nil else {
                Task { @MainActor [weak self] in
                    self?.sensorError = error?.localizedDescription ?? "Altimeter error"
                }
                return
            }
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.latestRawPressure        = data.pressure.doubleValue * 10.0
                self.hasReceivedFirstPressure = true
            }
        }
    }

    private func scheduleReadings() {
        recordReading()
        updateTimer = Timer.scheduledTimer(
            withTimeInterval: readingIntervalSeconds,
            repeats: true
        ) { [weak self] _ in
            Task { @MainActor [weak self] in self?.recordReading() }
        }
    }

    // MARK: - Record

    func recordReading() {
        guard hasReceivedFirstPressure else { return }

        let reading = PressureReading(rawPressure: latestRawPressure, altitude: altitude)
        readings.append(reading)

        if readings.count > maxReadings {
            readings.removeFirst(readings.count - maxReadings)
        }

        let windowStart    = Date().addingTimeInterval(-3 * 3600)
        let windowReadings = readings.filter { $0.timestamp >= windowStart }
        analysis = StormAnalysis.analyze(readings: windowReadings)

        if analysis.risk == .storm || analysis.risk == .gale {
            WKInterfaceDevice.current().play(analysis.risk.hapticType)
        }

        saveReadings()
        pushToComplication(analysis)
    }

    func recordBackgroundReading() async {
        if !hasReceivedFirstPressure {
            try? await Task.sleep(nanoseconds: 2_000_000_000)
        }
        recordReading()
    }

    // MARK: - Location

    nonisolated func locationManager(_ manager: CLLocationManager,
                                     didUpdateLocations locations: [CLLocation]) {
        guard let loc = locations.last else { return }
        Task { @MainActor [weak self] in self?.altitude = loc.altitude }
    }

    nonisolated func locationManager(_ manager: CLLocationManager,
                                     didChangeAuthorization status: CLAuthorizationStatus) {
        if status == .authorizedWhenInUse || status == .authorizedAlways {
            manager.startUpdatingLocation()
        }
    }

    // MARK: - Persistence

    private var saveURL: URL {
        FileManager.default
            .urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("pressure_readings.json")
    }

    private func saveReadings() {
        guard let data = try? JSONEncoder().encode(readings) else { return }
        try? data.write(to: saveURL)
    }

    private func loadSavedReadings() {
        guard let data  = try? Data(contentsOf: saveURL),
              let saved = try? JSONDecoder().decode([PressureReading].self, from: data)
        else { return }
        let cutoff = Date().addingTimeInterval(-3 * 3600)
        readings = saved.filter { $0.timestamp >= cutoff }
        if !readings.isEmpty {
            analysis = StormAnalysis.analyze(readings: readings)
        }
    }

    // MARK: - Helpers

    func clearHistory() {
        readings.removeAll()
        analysis = StormAnalysis(risk: .clear, dropRate: 0, totalDrop: 0,
                                 windowMinutes: 0, currentPressure: 1013.25,
                                 message: "History cleared.", triggeredRule: nil,
                                 trend: .stable)
        try? FileManager.default.removeItem(at: saveURL)
    }
}
