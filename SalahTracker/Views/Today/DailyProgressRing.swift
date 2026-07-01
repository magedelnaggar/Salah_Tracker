import SwiftUI

/// Circular progress ring showing how many of the day's prayers are complete.
struct DailyProgressRing: View {
    let completed: Int
    let total: Int

    private var progress: Double {
        total == 0 ? 0 : Double(completed) / Double(total)
    }

    var body: some View {
        ZStack {
            Circle()
                .stroke(Color.secondary.opacity(0.15), lineWidth: 12)

            Circle()
                .trim(from: 0, to: progress)
                .stroke(Theme.accent, style: StrokeStyle(lineWidth: 12, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.easeInOut, value: progress)

            VStack(spacing: 2) {
                Text("\(completed)/\(total)")
                    .font(.title.bold())
                    .contentTransition(.numericText())
                    .accessibilityIdentifier("dailyProgressCount")
                Text("prayers")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}
