import SwiftUI

/// Круговой индикатор прогресса.
struct ProgressRing: View {
    var progress: Double
    var lineWidth: CGFloat = 10
    var tint: Color = Theme.accent
    var label: String?
    var caption: String?

    var body: some View {
        ZStack {
            Circle()
                .stroke(Theme.surfaceAlt, lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: min(1, max(0, progress)))
                .stroke(
                    AppPerformance.shared.gradientsEnabled
                        ? AnyShapeStyle(AngularGradient(
                            colors: [Theme.accent, Theme.accentSoft, Theme.accent],
                            center: .center
                        ))
                        : AnyShapeStyle(Theme.accent),
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
            VStack(spacing: 2) {
                if let label {
                    Text(label)
                        .font(.title2.weight(.bold))
                        .foregroundStyle(Theme.textPrimary)
                }
                if let caption {
                    Text(caption)
                        .font(.caption)
                        .foregroundStyle(Theme.textSecondary)
                }
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(caption ?? "Прогресс")
        .accessibilityValue("\(Int(min(1, max(0, progress)) * 100)) процентов")
    }
}
