import SwiftUI

struct ContentView: View {
    var body: some View {
        ScrollView {
            VStack(spacing: 28) {

                // MARK: - Header
                VStack(spacing: 12) {
                    Image(systemName: "cloud.bolt.rain.fill")
                        .font(.system(size: 64))
                        .foregroundColor(.blue)

                    Text("StormWatch")
                        .font(.largeTitle)
                        .fontWeight(.bold)

                    Text("Open the app on your Apple Watch to monitor barometric pressure and predict incoming storms.")
                        .multilineTextAlignment(.center)
                        .foregroundColor(.secondary)
                        .padding(.horizontal)
                }

                Divider()
                    .padding(.horizontal)

                // MARK: - Beaufort Rules
                VStack(alignment: .leading, spacing: 16) {
                    Text("How It Works")
                        .font(.headline)
                        .frame(maxWidth: .infinity, alignment: .center)

                    Text("StormWatch applies three classic Beaufort-scale pressure rules used by mariners to detect deteriorating conditions early:")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity, alignment: .center)

                    RuleRow(
                        symbol:     "cloud.fill",
                        color:      .yellow,
                        title:      "The 2 mb Rule  ·  Force 6+",
                        description: "A drop of 2 mb per hour is the first early warning that strong winds are on the way."
                    )

                    RuleRow(
                        symbol:     "cloud.rain.fill",
                        color:      .orange,
                        title:      "The Gale Threshold  ·  Force 8",
                        description: "A drop of 3.5 mb or more in 3 hours is a definitive warning to expect gale-force winds."
                    )

                    RuleRow(
                        symbol:     "cloud.bolt.rain.fill",
                        color:      .red,
                        title:      "The Storm Threshold  ·  Force 10",
                        description: "A drop of 6 mb in 3 hours almost certainly indicates storm-force winds are imminent or already present."
                    )
                }
                .padding(.horizontal)

                Spacer(minLength: 20)
            }
            .padding(.vertical)
        }
    }
}

// MARK: - Rule Row

private struct RuleRow: View {
    let symbol:      String
    let color:       Color
    let title:       String
    let description: String

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: symbol)
                .font(.title2)
                .foregroundColor(color)
                .frame(width: 32)

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                Text(description)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
        }
        .padding(14)
        .background(Color(.secondarySystemBackground))
        .cornerRadius(12)
    }
}

#Preview {
    ContentView()
}
