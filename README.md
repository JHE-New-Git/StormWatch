# StormWatch — Apple Watch Barometric Storm Predictor

A native watchOS app that monitors your Apple Watch barometer and predicts incoming storms by detecting rapid changes in altitude-corrected barometric pressure.

---

## How It Works

### Altitude Correction
Raw barometric pressure varies with altitude. StormWatch converts every reading to its sea-level equivalent using the hypsometric formula:

```
P_sea = P_raw × exp((g × M × altitude) / (R × T₀))
```

Where:
- `g` = 9.80665 m/s² (gravity)
- `M` = 0.0289644 kg/mol (molar mass of air)
- `R` = 8.31447 J/(mol·K) (universal gas constant)
- `T₀` = 288.15 K (standard sea-level temperature)

This gives you a normalized pressure value that can be meaningfully compared over time, regardless of whether you've moved up or down in elevation.

### Storm Detection Algorithm
Storm risk is assessed using NOAA / WMO standards for "rapid pressure change":

| Drop Rate (hPa/hr) | Risk Level |
|---|---|
| < 1.0 | ✅ Clear |
| ≥ 1.0 | 🟡 Watch |
| ≥ 2.0 | 🟠 Warning |
| ≥ 4.0 | 🔴 Storm Likely |

A pressure drop of ≥ 6 hPa over 3 hours (2 hPa/hr) is classified as "rapid" and strongly correlates with approaching storm systems.

Readings are taken **every 60 seconds** and stored for **3 hours** (180 readings max).

---

## Setup in Xcode

### Requirements
- Xcode 15 or later
- watchOS 9.0+ target
- A physical Apple Watch (Series 4 or later — barometer required)
- Apple Developer account (free works for personal use)

### Steps

1. **Open the project** in Xcode
   ```
   File → Open → select StormWatch.xcodeproj
   ```

2. **Set your Team**  
   In the project navigator, click `StormWatch` → Signing & Capabilities → Team → select your Apple ID.

3. **Update the Bundle ID**  
   Change `com.hatton-edge.stormwatch` to something unique (e.g. `com.johndoe.stormwatch`). Do this in:
   - The WatchKit App target
   - The WatchKit Extension target
   - `ComplicationController.swift` (the `suiteName` string)
   - `Info.plist`

4. **Connect your Apple Watch** via your paired iPhone.

5. **Select your Watch as the build target** and press ▶ Run.

6. When prompted on your iPhone, trust the developer certificate:  
   *Settings → General → VPN & Device Management → Trust*

### Complication
To add StormWatch to your watch face:
1. Long-press your watch face → Edit
2. Tap a complication slot
3. Scroll to StormWatch
4. Choose your preferred style

---

## App Structure

```
StormWatch/
├── StormWatch WatchKit App/
│   └── Info.plist                    (Watch app target)
└── StormWatch WatchKit Extension/
    ├── StormWatchApp.swift           (App entry point)
    ├── PressureManager.swift         (Barometer + altitude logic)
    ├── ContentView.swift             (Tab container)
    ├── DashboardView.swift           (Main risk screen)
    ├── GraphView.swift               (Pressure history chart)
    ├── SettingsView.swift            (Controls & thresholds)
    └── ComplicationController.swift  (Watch face complication)
```

---

## Permissions

The app requests:
- **Motion & Fitness** — access to the barometer (`CMAltimeter`)
- **Location (When In Use)** — GPS altitude for pressure correction

Altitude from GPS is significantly more accurate than the relative altitude from `CMAltimeter`, especially over long monitoring sessions.

---

## Notes & Limitations

- The Apple Watch barometer measures **relative** altitude changes, not absolute pressure, so GPS altitude is used for the sea-level correction formula.
- Readings require the app to be active or a background mode enabled. For all-day passive monitoring, consider adding a `HKWorkoutSession` to keep the extension running in the background (requires HealthKit entitlement).
- The app saves readings to the watch's local documents directory and reloads them on launch, so you won't lose data if you switch apps.
- Accuracy improves after ~10 minutes of data collection.

---

## License
MIT — free to use, modify, and distribute.
