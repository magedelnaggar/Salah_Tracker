import ActivityKit
import WidgetKit
import SwiftUI

/// Lock Screen + Dynamic Island live countdown to the next prayer.
struct SalahLiveActivity: Widget {
    private let accent = Color(red: 0.102, green: 0.549, blue: 0.361)

    var body: some WidgetConfiguration {
        ActivityConfiguration(for: SalahActivityAttributes.self) { context in
            SalahLockScreenView(state: context.state, accent: accent)
                .padding(16)
                .activityBackgroundTint(Color.black.opacity(0.45))
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Label(context.state.prayerName, systemImage: context.state.prayerSymbol)
                        .font(.subheadline.weight(.semibold))
                        .padding(.leading, 4)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text(timerInterval: context.state.start...context.state.target, countsDown: true)
                        .font(.title3.monospacedDigit())
                        .multilineTextAlignment(.trailing)
                        .frame(width: 84)
                        .padding(.trailing, 4)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    Text("Time until \(context.state.prayerName)")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            } compactLeading: {
                Image(systemName: context.state.prayerSymbol)
            } compactTrailing: {
                Text(timerInterval: context.state.start...context.state.target, countsDown: true)
                    .monospacedDigit()
                    .frame(width: 48)
            } minimal: {
                Image(systemName: context.state.prayerSymbol)
            }
            .keylineTint(accent)
        }
    }
}

private struct SalahLockScreenView: View {
    let state: SalahActivityAttributes.ContentState
    let accent: Color

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("Next Prayer")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                Label(state.prayerName, systemImage: state.prayerSymbol)
                    .font(.headline)
                    .foregroundStyle(accent)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                Text(timerInterval: state.start...state.target, countsDown: true)
                    .font(.title.bold().monospacedDigit())
                    .multilineTextAlignment(.trailing)
                    .frame(maxWidth: 140)
                Text(state.target, style: .time)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}
