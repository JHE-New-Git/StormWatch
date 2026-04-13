// PressureManager+Complication.swift
// StormWatch WatchKit Extension

import ClockKit

extension PressureManager {

    func pushToComplication(_ analysis: StormAnalysis) {
        SharedDefaults.save(
            risk:     analysis.risk,
            pressure: analysis.currentPressure,
            dropRate: analysis.dropRate,
            trend:    analysis.trend
        )

        let server = CLKComplicationServer.sharedInstance()
        guard let active = server.activeComplications, !active.isEmpty else { return }
        for complication in active {
            server.reloadTimeline(for: complication)
        }
    }
}
