import SwiftUI

/// A simple rounded horizontal progress bar.
struct ProgressBarView: View {
    /// Progress value, clamped to 0...1.
    let value: Double
    var color: Color = Theme.accent
    var height: CGFloat = 10

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Color.secondary.opacity(0.15))
                Capsule()
                    .fill(color)
                    .frame(width: max(0, min(1, value)) * geometry.size.width)
                    .animation(.easeInOut, value: value)
            }
        }
        .frame(height: height)
    }
}
