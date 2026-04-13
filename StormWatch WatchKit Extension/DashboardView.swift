import SwiftUI

struct DashboardView: View {
    @EnvironmentObject var manager: PressureManager

    private var analysis: StormAnalysis { manager.analysis }

    private var riskColor: Color {
        switch analysis.risk {
        case .clear:  return .green
        case .breeze: return .yellow
        case .gale:   return .orange
        case .storm:  return .red
        }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 8) {

                // Risk badge
                ZStack {
                    Circle()
                        .fill(riskColor.opacity(0.2))
                        .frame(width: 70, height: 70)
                    VStack(spacing: 2) {
                        Image(systemName: analysis.risk.sfSymbol)
                            .font(.system(size: 26))
                            .foregroundColor(riskColor)
                        Text(analysis.risk.rawValue.uppercased())
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundColor(riskColor)
                    }
                }
                .padding(.top, 4)
                .accessibilityLabel("Storm risk: \(analysis.risk.rawValue)")

                // Current pressure + trend
                VStack(spacing: 1) {
                    HStack(spacing: 6) {
                        Text(String(format: "%.1f hPa", analysis.currentPressure))
                            .font(.system(size: 18, weight: .bold, design: .rounded))
                            .foregroundColor(.primary)
                        Text(analysis.trend.rawValue)
                            .font(.system(size: 18, weight: .bold))
                            .foregroundColor(riskColor)
                    }
                    Text("sea-level adjusted")
                        .font(.system(size: 9))
                        .foregroundColor(.secondary)
                }

                // Beaufort rule banner
                if let rule = analysis.triggeredRule {
                    VStack(spacing: 2) {
                        Text(rule.force)
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(riskColor)
                        Text(rule.name)
                            .font(.system(size: 10))
                            .foregroundColor(.secondary)
                        Text(String(format: "%.1f mb / %.0f hr",
                                    rule.drop, rule.windowHours))
                            .font(.system(size: 10, weight: .medium))
                            .foregroundColor(riskColor)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(riskColor.opacity(0.15))
                    .cornerRadius(8)
                }

                // Drop rate
                if analysis.windowMinutes > 0 {
                    HStack(spacing: 4) {
                        Image(systemName: analysis.dropRate > 0
                              ? "arrow.down.circle.fill"
                              : "arrow.up.circle.fill")
                            .foregroundColor(analysis.dropRate > 1.0 ? riskColor : .secondary)
                            .font(.system(size: 12))
                        Text(String(format: "%+.2f hPa/hr", -analysis.dropRate))
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(analysis.dropRate > 1.0 ? riskColor : .primary)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Color.secondary.opacity(0.15))
                    .cornerRadius(8)
                }

                // Message
                Text(analysis.message)
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 8)

                // Altitude
                if manager.altitude != 0 {
                    Text(String(format: "Altitude: %.0f m", manager.altitude))
                        .font(.system(size: 10))
                        .foregroundColor(.secondary)
                }

                if !manager.isMonitoring {
                    Button("Start Monitoring") {
                        manager.startMonitoring()
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.blue)
                }

                if let error = manager.sensorError {
                    Text(error)
                        .font(.system(size: 10))
                        .foregroundColor(.red)
                        .multilineTextAlignment(.center)
                }
            }
            .padding(.horizontal, 8)
        }
        .navigationTitle("StormWatch")
    }
}
