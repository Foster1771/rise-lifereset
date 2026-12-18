import SwiftUI

/// Полоса опыта внутри уровня.
struct XPBarView: View {
    var progress: Double
    var xp: Int
    var xpToNext: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Theme.surfaceAlt)
                    Capsule()
                        .fill(
                            AppPerformance.shared.gradientsEnabled
                                ? AnyShapeStyle(LinearGradient(
                                    colors: [Theme.accent, Theme.accentSoft],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                ))
                                : AnyShapeStyle(Theme.accent)
                        )
                        .frame(width: max(4, geometry.size.width * clamp(progress)))
                }
            }
            .frame(height: 10)

            HStack {
                Text("\(xp) XP")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.textSecondary)
                Spacer()
                Text("до уровня ещё \(xpToNext) XP")
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Опыт: \(xp). До следующего уровня \(xpToNext).")
    }

    private func clamp(_ value: Double) -> Double {
        min(1, max(0, value))
    }
}
