// ComplicationController.swift
// StormWatch WatchKit Extension
//
// Complication design:
//
//   utilitarianLarge  →  "↓↓ Gale · 998 hPa · -3.2/hr"      (full info, one line)
//   graphicRectangular→  "🟠 Gale · 998 hPa" / "↓↓ -3.2 hPa/hr"  (two lines)
//   graphicBezel      →  symbol in circle, "Gale · 998 · -3.2/hr" around bezel
//   graphicCorner     →  symbol + "998 hPa" outer / "-3.2/hr" inner
//   graphicCircular   →  symbol + word only  (no room for numbers)
//   graphicExtraLarge →  symbol only (large)
//   modularSmall      →  symbol + pressure
//   utilitarianSmall  →  symbol + word
//   circularSmall     →  symbol + word

import ClockKit

class ComplicationController: NSObject, CLKComplicationDataSource {
    
    // MARK: - Descriptor
    
    func getComplicationDescriptors(
        handler: @escaping ([CLKComplicationDescriptor]) -> Void
    ) {
        let descriptor = CLKComplicationDescriptor(
            identifier: "com.hatton-edge.stormwatch.complication",
            displayName: "StormWatch",
            supportedFamilies: [
                .graphicCircular,
                .graphicCorner,
                .graphicBezel,
                .graphicRectangular,
                .graphicExtraLarge,
                .modularSmall,
                .utilitarianSmall,
                .utilitarianLarge,
                .circularSmall,
            ]
        )
        handler([descriptor])
    }
    
    // MARK: - Privacy
    
    func getPrivacyBehavior(
        for complication: CLKComplication,
        withHandler handler: @escaping (CLKComplicationPrivacyBehavior) -> Void
    ) {
        handler(.showOnLockScreen)
    }
    
    // MARK: - Timeline
    
    func getCurrentTimelineEntry(
        for complication: CLKComplication,
        withHandler handler: @escaping (CLKComplicationTimelineEntry?) -> Void
    ) {
        handler(makeEntry(for: complication, date: Date()))
    }
    
    func getTimelineEntries(
        for complication: CLKComplication,
        after date: Date,
        limit: Int,
        withHandler handler: @escaping ([CLKComplicationTimelineEntry]?) -> Void
    ) {
        handler(nil)
    }
    
    // MARK: - Placeholder / Preview
    
    func getPlaceholderTemplate(
        for complication: CLKComplication,
        withHandler handler: @escaping (CLKComplicationTemplate?) -> Void
    ) {
        handler(makeTemplate(for: complication, risk: .breeze,
                             pressure: 1013.0, dropRate: -1.2, trend: .falling))
    }
    
    func getLocalizableSampleTemplate(
        for complication: CLKComplication,
        withHandler handler: @escaping (CLKComplicationTemplate?) -> Void
    ) {
        handler(makeTemplate(for: complication, risk: .gale,
                             pressure: 998.0, dropRate: -3.2, trend: .fallingFast))
    }
    
    // MARK: - Scheduled refresh
    
    func getNextRequestedUpdateDate(handler: @escaping (Date?) -> Void) {
        handler(Date(timeIntervalSinceNow: 60))
    }
    
    func requestedUpdateDidBegin() {
        let server = CLKComplicationServer.sharedInstance()
        server.activeComplications?.forEach { server.reloadTimeline(for: $0) }
    }
    
    // MARK: - Entry factory
    
    private func makeEntry(for complication: CLKComplication, date: Date) -> CLKComplicationTimelineEntry? {
        let risk     = SharedDefaults.risk
        let pressure = SharedDefaults.pressure
        let dropRate = SharedDefaults.dropRate
        let trend    = SharedDefaults.trend
        guard let template = makeTemplate(for: complication, risk: risk,
                                          pressure: pressure, dropRate: dropRate,
                                          trend: trend)
        else { return nil }
        return CLKComplicationTimelineEntry(date: date, complicationTemplate: template)
    }
    
    // MARK: - Template factory
    
    private func makeTemplate(
        for complication: CLKComplication,
        risk: StormRisk,
        pressure: Double,
        dropRate: Double,
        trend: PressureTrend
    ) -> CLKComplicationTemplate? {
        
        let tint     = uiColor(for: risk)
        let word     = risk.rawValue          // "Clear" / "Breeze" / "Gale" / "Storm"
        let symName  = risk.sfSymbol
        let arrow    = trend.rawValue          // ↑↑ ↑ → ↓ ↓↓
        let pressStr = String(format: "%.0f hPa", pressure)
        let rateStr  = String(format: "%+.1f/hr", -dropRate)  // negative = falling displayed as negative
        
        // Full-colour image (graphic families)
        let colorImg = CLKFullColorImageProvider(
            fullColorImage: sfImage(symName, pointSize: 22, color: tint)
        )
        
        // Tinted mono image (non-graphic families)
        let monoImg = CLKImageProvider(
            onePieceImage: sfImage(symName, pointSize: 14, color: tint)
        )
        monoImg.tintColor = tint
        
        switch complication.family {
            
            // ── Graphic Circular ─────────────────────────────────────────────
            // Symbol + word only — no room for numbers
        case .graphicCircular:
            let t = CLKComplicationTemplateGraphicCircularStackImage()
            t.line1ImageProvider = colorImg
            t.line2TextProvider  = CLKSimpleTextProvider(text: word)
            t.tintColor          = tint
            return t
            
            // ── Graphic Corner ────────────────────────────────────────────────
            // Symbol + pressure outer + rate inner
        case .graphicCorner:
            let t = CLKComplicationTemplateGraphicCornerStackText()
            t.innerTextProvider = CLKSimpleTextProvider(text: word)
            t.outerTextProvider = CLKSimpleTextProvider(text: "\(arrow) \(pressStr)")
            t.tintColor         = tint
            return t
            
            // ── Graphic Bezel ─────────────────────────────────────────────────
            // Symbol in circle, full info round the bezel
        case .graphicBezel:
            let inner = CLKComplicationTemplateGraphicCircularImage()
            inner.imageProvider = colorImg
            
            let t = CLKComplicationTemplateGraphicBezelCircularText()
            t.circularTemplate = inner
            t.textProvider = CLKSimpleTextProvider(
                text:      "\(word) · \(pressStr) · \(arrow) \(rateStr)",
                shortText: "\(word) · \(pressStr)"
            )
            return t
            
            // ── Graphic Rectangular ───────────────────────────────────────────
            // Two lines: risk+pressure / arrow+rate
        case .graphicRectangular:
            let t = CLKComplicationTemplateGraphicRectangularStandardBody()
            t.headerImageProvider = CLKFullColorImageProvider(
                fullColorImage: sfImage(symName, pointSize: 14, color: tint)
            )
            t.headerTextProvider = CLKSimpleTextProvider(text: "\(word) · \(pressStr)")
            t.body1TextProvider  = CLKSimpleTextProvider(text: "\(arrow)  \(rateStr)")
            t.body2TextProvider  = CLKSimpleTextProvider(text: "")
            t.tintColor          = tint
            return t
            
            // ── Graphic Extra Large ───────────────────────────────────────────
        case .graphicExtraLarge:
            let t = CLKComplicationTemplateGraphicExtraLargeCircularImage()
            t.imageProvider = CLKFullColorImageProvider(
                fullColorImage: sfImage(symName, pointSize: 36, color: tint)
            )
            return t
            
            // ── Modular Small ─────────────────────────────────────────────────
            // Symbol + pressure
        case .modularSmall:
            let t = CLKComplicationTemplateModularSmallStackImage()
            t.line1ImageProvider = monoImg
            t.line2TextProvider  = CLKSimpleTextProvider(
                text: String(format: "%.0f", pressure)
            )
            return t
            
            // ── Utilitarian Small ─────────────────────────────────────────────
            // Symbol + word
        case .utilitarianSmall:
            let t = CLKComplicationTemplateUtilitarianSmallFlat()
            t.imageProvider = monoImg
            t.textProvider  = CLKSimpleTextProvider(text: word)
            return t
            
            // ── Utilitarian Large ─────────────────────────────────────────────
            // Full single line: "↓↓ Gale · 998 hPa · -3.2/hr"
        case .utilitarianLarge:
            let t = CLKComplicationTemplateUtilitarianLargeFlat()
            t.imageProvider = monoImg
            t.textProvider  = CLKSimpleTextProvider(
                text:      "\(arrow) \(word) · \(pressStr) · \(rateStr)",
                shortText: "\(arrow) \(word) · \(pressStr)"
            )
            t.tintColor = tint
            return t
            
            // ── Circular Small ────────────────────────────────────────────────
        case .circularSmall:
            let t = CLKComplicationTemplateCircularSmallStackImage()
            t.line1ImageProvider = monoImg
            t.line2TextProvider  = CLKSimpleTextProvider(text: word)
            return t
            
        default:
            return nil
        }
    }
    
    // MARK: - Helpers
    
    private func sfImage(_ name: String, pointSize: CGFloat, color: UIColor) -> UIImage {
        let config = UIImage.SymbolConfiguration(pointSize: pointSize, weight: .medium)
        return (UIImage(systemName: name, withConfiguration: config)?
            .withTintColor(color, renderingMode: .alwaysOriginal))
        ?? UIImage(systemName: "questionmark.circle", withConfiguration: config)!
    }
    
    private func uiColor(for risk: StormRisk) -> UIColor {
        switch risk {
        case .clear:  return UIColor(red: 0.2,  green: 0.8, blue: 0.2, alpha: 1)
        case .breeze: return UIColor(red: 1.0,  green: 0.85, blue: 0.0, alpha: 1)
        case .gale:   return UIColor(red: 1.0,  green: 0.6,  blue: 0.0, alpha: 1)
        case .storm:  return UIColor(red: 1.0,  green: 0.2,  blue: 0.2, alpha: 1)
        }
    }
}
