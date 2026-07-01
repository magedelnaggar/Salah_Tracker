import SwiftUI
import CoreLocation

/// A compass that points toward the Qibla (direction of the Kaaba in Makkah).
struct QiblaView: View {
    @Environment(LocationManager.self) private var location

    private let makkah = CLLocation(latitude: 21.4225, longitude: 39.8262)

    private var qiblaBearing: Double {
        PrayerTimeService.qiblaDirection(from: location.effectiveCoordinate)
    }

    private var heading: Double { location.heading ?? 0 }
    private var needleRotation: Double { qiblaBearing - heading }

    private var distanceKm: Int {
        let here = CLLocation(
            latitude: location.effectiveCoordinate.latitude,
            longitude: location.effectiveCoordinate.longitude
        )
        return Int((here.distance(from: makkah) / 1000).rounded())
    }

    private var isAligned: Bool {
        let normalized = (needleRotation.truncatingRemainder(dividingBy: 360) + 360).truncatingRemainder(dividingBy: 360)
        return normalized < 6 || normalized > 354
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    compass
                    infoCard
                    Text(location.headingAvailable
                         ? "Hold your phone flat and turn until the arrow points up and turns green."
                         : "A live compass needs a real device. The arrow shows the Qibla measured clockwise from North.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                }
                .padding()
            }
            .background(Theme.groupedBackground)
            .navigationTitle("Qibla")
        }
        .onAppear { location.startHeading() }
        .onDisappear { location.stopHeading() }
    }

    private var compass: some View {
        ZStack {
            Circle().fill(Theme.cardBackground)
            Circle().stroke(Color.secondary.opacity(0.2), lineWidth: 2)

            compassRose
                .rotationEffect(.degrees(-heading))

            Image(systemName: "location.north.fill")
                .font(.system(size: 64))
                .foregroundStyle(isAligned ? .green : Theme.accent)
                .rotationEffect(.degrees(needleRotation))

            Image(systemName: "cube.fill")
                .font(.title3)
                .foregroundStyle(Theme.accent)
                .offset(y: -116)
                .rotationEffect(.degrees(needleRotation))
        }
        .frame(width: 290, height: 290)
        .padding(.top)
    }

    private var compassRose: some View {
        ZStack {
            ForEach(Array(["N", "E", "S", "W"].enumerated()), id: \.offset) { index, label in
                Text(label)
                    .font(.headline.bold())
                    .foregroundStyle(label == "N" ? .red : .secondary)
                    .offset(y: -128)
                    .rotationEffect(.degrees(Double(index) * 90))
            }
        }
    }

    private var infoCard: some View {
        VStack(spacing: 6) {
            Text("\(Int(qiblaBearing.rounded()))° from North")
                .font(.title2.bold())
            Text("\(distanceKm) km to Makkah")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            if let name = location.displayName {
                Label(name, systemImage: location.isManual ? "mappin.circle.fill" : "location.fill")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(Theme.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }
}

#Preview {
    QiblaView()
        .environment(LocationManager())
}
