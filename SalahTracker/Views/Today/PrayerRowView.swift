import SwiftUI

/// A single row in the daily prayer checklist. Tapping anywhere toggles it.
struct PrayerRowView: View {
    let salah: Salah
    let time: Date?
    let isCompleted: Bool
    let onToggle: () -> Void

    var body: some View {
        Button(action: onToggle) {
            HStack(spacing: 16) {
                ZStack {
                    Circle()
                        .fill(Theme.color(for: salah).opacity(0.15))
                        .frame(width: 44, height: 44)
                    Image(systemName: salah.systemImage)
                        .font(.system(size: 20))
                        .foregroundStyle(Theme.color(for: salah))
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(salah.displayName)
                        .font(.headline)
                    if let time {
                        Text(time, style: .time)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }

                Spacer()

                Text(salah.arabicName)
                    .font(.title3)
                    .foregroundStyle(.secondary)

                Image(systemName: isCompleted ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 26))
                    .foregroundStyle(isCompleted ? Theme.accent : Color.secondary.opacity(0.4))
                    .symbolEffect(.bounce, value: isCompleted)
            }
            .padding(.vertical, 10)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("prayerRow_\(salah.rawValue)")
    }
}
