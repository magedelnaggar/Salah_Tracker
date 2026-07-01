import SwiftUI
import SwiftData
import Charts

/// Progress dashboard with a selectable period (Month / 3 Months / 6 Months / Year),
/// overall completion percentage, streaks, a per-prayer chart, and a detailed breakdown.
struct StatisticsView: View {
    @Query(sort: \PrayerRecord.day) private var records: [PrayerRecord]
    @State private var period: StatsPeriod = .month

    private var stats: PeriodStats {
        StatisticsService.computeStats(records: records, period: period)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    periodPicker
                    overallCard
                    streakRow
                    chartCard
                    breakdownCard
                }
                .padding()
            }
            .background(Theme.groupedBackground)
            .navigationTitle("Statistics")
        }
    }

    private var periodPicker: some View {
        Picker("Period", selection: $period) {
            ForEach(StatsPeriod.allCases) { period in
                Text(period.rawValue).tag(period)
            }
        }
        .pickerStyle(.segmented)
        .accessibilityIdentifier("statsPeriodPicker")
    }

    private var overallCard: some View {
        VStack(spacing: 12) {
            Text("Overall Completion")
                .font(.headline)
            Text(stats.completionRate, format: .percent.precision(.fractionLength(0)))
                .font(.system(size: 52, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.accent)
                .contentTransition(.numericText())
            ProgressBarView(value: stats.completionRate, height: 14)
            Text("\(stats.totalCompleted) of \(stats.totalPossible) prayers")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding()
        .frame(maxWidth: .infinity)
        .background(Theme.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }

    private var streakRow: some View {
        HStack(spacing: 16) {
            statCard(title: "Current Streak", value: "\(stats.currentStreak)", icon: "flame.fill", color: .orange)
            statCard(title: "Best Streak", value: "\(stats.bestStreak)", icon: "trophy.fill", color: .yellow)
        }
    }

    private func statCard(title: String, value: String, icon: String, color: Color) -> some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(color)
            Text(value)
                .font(.title.bold())
            Text("days")
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(title)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(Theme.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }

    private var chartCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Completion by Prayer")
                .font(.headline)
            Chart(Salah.ordered) { salah in
                BarMark(
                    x: .value("Prayer", salah.displayName),
                    y: .value("Completion", rate(for: salah))
                )
                .foregroundStyle(Theme.color(for: salah))
                .cornerRadius(6)
                .annotation(position: .top) {
                    Text(rate(for: salah), format: .percent.precision(.fractionLength(0)))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            .chartYScale(domain: 0...1)
            .chartYAxis {
                AxisMarks(values: [0, 0.25, 0.5, 0.75, 1.0]) { value in
                    AxisGridLine()
                    AxisValueLabel {
                        if let number = value.as(Double.self) {
                            Text(number, format: .percent.precision(.fractionLength(0)))
                        }
                    }
                }
            }
            .frame(height: 200)
        }
        .padding()
        .frame(maxWidth: .infinity)
        .background(Theme.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }

    private var breakdownCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Detailed Breakdown")
                .font(.headline)
            ForEach(Salah.ordered) { salah in
                let data = stats.perSalah[salah] ?? (completed: 0, possible: 0)
                VStack(spacing: 6) {
                    HStack {
                        Image(systemName: salah.systemImage)
                            .foregroundStyle(Theme.color(for: salah))
                        Text(salah.displayName)
                            .font(.subheadline.weight(.medium))
                        Spacer()
                        Text("\(data.completed)/\(data.possible)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text(rate(for: salah), format: .percent.precision(.fractionLength(0)))
                            .font(.subheadline.weight(.semibold))
                            .frame(width: 52, alignment: .trailing)
                    }
                    ProgressBarView(value: rate(for: salah), color: Theme.color(for: salah))
                }
            }
        }
        .padding()
        .frame(maxWidth: .infinity)
        .background(Theme.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }

    private func rate(for salah: Salah) -> Double {
        guard let data = stats.perSalah[salah], data.possible > 0 else { return 0 }
        return Double(data.completed) / Double(data.possible)
    }
}

#Preview {
    StatisticsView()
        .modelContainer(for: PrayerRecord.self, inMemory: true)
}
