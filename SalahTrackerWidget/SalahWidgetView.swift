import WidgetKit
import SwiftUI

struct SalahWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: SalahEntry

    private var completed: Set<Salah> {
        Set(entry.snapshot.completedRaw.compactMap { Salah(rawValue: $0) })
    }

    private var times: [Salah: Date] {
        var result: [Salah: Date] = [:]
        for (key, value) in entry.snapshot.times {
            if let salah = Salah(rawValue: key) { result[salah] = value }
        }
        return result
    }

    private var nextPrayer: (salah: Salah, date: Date)? {
        times.filter { $0.value > entry.date }
            .sorted { $0.value < $1.value }
            .first
            .map { ($0.key, $0.value) }
    }

    var body: some View {
        switch family {
        case .systemSmall: smallView
        default: mediumView
        }
    }

    private var header: some View {
        HStack(spacing: 4) {
            Image(systemName: "moon.stars.fill").foregroundStyle(Theme.accent)
            Text("Salah").font(.caption.bold())
            Spacer()
            Text("\(completed.count)/\(Salah.allCases.count)")
                .font(.caption.bold())
                .foregroundStyle(Theme.accent)
        }
    }

    private var smallView: some View {
        VStack(alignment: .leading, spacing: 8) {
            header
            Spacer(minLength: 0)
            HStack(spacing: 6) {
                ForEach(Salah.ordered) { salah in
                    Image(systemName: completed.contains(salah) ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 15))
                        .foregroundStyle(completed.contains(salah) ? Theme.color(for: salah) : Color.secondary.opacity(0.4))
                }
            }
            Spacer(minLength: 0)
            if let next = nextPrayer {
                VStack(alignment: .leading, spacing: 1) {
                    Text("Next • \(next.salah.displayName)")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    Text(next.date, style: .time)
                        .font(.footnote.bold())
                }
            } else if completed.count == Salah.allCases.count {
                Text("All prayers done").font(.caption2).foregroundStyle(.secondary)
            } else {
                Text("Open the app to sync").font(.caption2).foregroundStyle(.secondary)
            }
        }
    }

    private var mediumView: some View {
        VStack(alignment: .leading, spacing: 10) {
            header
            HStack(spacing: 8) {
                ForEach(Salah.ordered) { salah in
                    VStack(spacing: 5) {
                        Image(systemName: salah.systemImage)
                            .font(.system(size: 16))
                            .foregroundStyle(completed.contains(salah) ? Theme.color(for: salah) : .secondary)
                        Text(salah.displayName)
                            .font(.system(size: 9))
                            .foregroundStyle(.secondary)
                        Image(systemName: completed.contains(salah) ? "checkmark.circle.fill" : "circle")
                            .font(.system(size: 12))
                            .foregroundStyle(completed.contains(salah) ? Theme.color(for: salah) : Color.secondary.opacity(0.4))
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            if let next = nextPrayer {
                HStack(spacing: 4) {
                    Image(systemName: "clock.fill").font(.caption2).foregroundStyle(.secondary)
                    Text("Next: \(next.salah.displayName) at \(next.date.formatted(date: .omitted, time: .shortened))")
                        .font(.caption)
                    Spacer()
                }
            } else {
                HStack(spacing: 4) {
                    Image(systemName: "checkmark.seal.fill").font(.caption2).foregroundStyle(.secondary)
                    Text(completed.count == Salah.allCases.count ? "All prayers done today" : "Open the app to sync")
                        .font(.caption)
                    Spacer()
                }
            }
        }
    }
}
