import SwiftUI

struct GraphView: View {
    @EnvironmentObject var manager: PressureManager

    private var readings: [PressureReading] {
        manager.readings.suffix(60)
    }

    private var pressures: [Double] {
        readings.map { $0.altitudeCorrectedPressure }
    }

    private var minP: Double { (pressures.min() ?? 1010) - 1 }
    private var maxP: Double { (pressures.max() ?? 1015) + 1 }
    private var range: Double { max(maxP - minP, 1) }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Pressure (1h)")
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(.secondary)
                .padding(.horizontal, 8)
                .padding(.top, 6)

            if readings.count < 2 {
                Spacer()
                Text("Collecting data...")
                    .font(.system(size: 12))
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                Spacer()
            } else {
                GeometryReader { geo in
                    ZStack(alignment: .topLeading) {
                        ForEach(0..<3, id: \.self) { i in
                            let y = geo.size.height * CGFloat(i) / 2
                            Path { p in
                                p.move(to: CGPoint(x: 0, y: y))
                                p.addLine(to: CGPoint(x: geo.size.width, y: y))
                            }
                            .stroke(Color.secondary.opacity(0.2),
                                    style: StrokeStyle(lineWidth: 0.5, dash: [3]))
                        }
                        pressureLine(size: geo.size)
                            .stroke(lineColor,
                                    style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
                        pressureFill(size: geo.size)
                            .fill(lineColor.opacity(0.15))
                        Text(String(format: "%.0f", maxP))
                            .font(.system(size: 8))
                            .foregroundColor(.secondary)
                            .position(x: 18, y: 6)
                        Text(String(format: "%.0f", minP))
                            .font(.system(size: 8))
                            .foregroundColor(.secondary)
                            .position(x: 18, y: geo.size.height - 6)
                    }
                }
                .frame(height: 80)
                .padding(.horizontal, 8)

                HStack {
                    Text("-60m")
                    Spacer()
                    Text("now")
                }
                .font(.system(size: 9))
                .foregroundColor(.secondary)
                .padding(.horizontal, 8)

                statsRow
                    .padding(.horizontal, 8)
                    .padding(.bottom, 4)
            }
        }
    }

    private var lineColor: Color {
        switch manager.analysis.risk {
        case .clear:  return .green
        case .breeze: return .yellow
        case .gale:   return .orange
        case .storm:  return .red
        }
    }

    private func y(for pressure: Double, height: CGFloat) -> CGFloat {
        let normalized = (pressure - minP) / range
        return height * CGFloat(1 - normalized)
    }

    private func pressureLine(size: CGSize) -> Path {
        var path = Path()
        let step = size.width / CGFloat(max(readings.count - 1, 1))
        for (i, reading) in readings.enumerated() {
            let pt = CGPoint(x: CGFloat(i) * step,
                             y: y(for: reading.altitudeCorrectedPressure, height: size.height))
            if i == 0 { path.move(to: pt) } else { path.addLine(to: pt) }
        }
        return path
    }

    private func pressureFill(size: CGSize) -> Path {
        var path = pressureLine(size: size)
        path.addLine(to: CGPoint(x: size.width, y: size.height))
        path.addLine(to: CGPoint(x: 0, y: size.height))
        path.closeSubpath()
        return path
    }

    private var statsRow: some View {
        let drop  = manager.analysis.totalDrop
        let rate  = manager.analysis.dropRate
        let trend = manager.analysis.trend.rawValue
        return HStack(spacing: 0) {
            statCell(label: "Drop",  value: String(format: "%.1f", drop), unit: "hPa")
            Divider().frame(height: 24)
            statCell(label: "Rate",  value: String(format: "%.2f", rate), unit: "/hr")
            Divider().frame(height: 24)
            statCell(label: "Trend", value: trend, unit: "")
        }
        .background(Color.secondary.opacity(0.1))
        .cornerRadius(6)
    }

    private func statCell(label: String, value: String, unit: String) -> some View {
        VStack(spacing: 1) {
            Text(label)
                .font(.system(size: 8))
                .foregroundColor(.secondary)
            HStack(alignment: .firstTextBaseline, spacing: 1) {
                Text(value)
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                Text(unit)
                    .font(.system(size: 8))
                    .foregroundColor(.secondary)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 4)
    }
}
