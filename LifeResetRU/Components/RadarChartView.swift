import SwiftUI

/// Радар-диаграмма по атрибутам персонажа (ось = количество атрибутов).
struct RadarChart: View {
    var attributes: GameAttributes
    var size: CGFloat = 260

    private var points: [(kind: AttributeKind, value: Int)] {
        [
            (.wisdom, attributes.wisdom),
            (.confidence, attributes.confidence),
            (.strength, attributes.strength),
            (.discipline, attributes.discipline),
            (.focus, attributes.focus),
            (.recovery, attributes.recovery)
        ]
    }

    private var count: Int { points.count }

    var body: some View {
        VStack(spacing: 12) {
            ZStack {
                ForEach(1...4, id: \.self) { step in
                    polygonPath(fraction: CGFloat(step) / 4)
                        .stroke(Theme.border, lineWidth: 1)
                }
                ForEach(0..<count, id: \.int) { index in
                    axisPath(index: index)
                        .stroke(Theme.border.opacity(0.7), lineWidth: 1)
                }
                valuePath()
                    .fill(Theme.accent.opacity(0.28))
                valuePath()
                    .stroke(Theme.accent, lineWidth: 2)
                ForEach(0..<count, id: \.int) { index in
                    Circle()
                        .fill(Theme.accentSoft)
                        .frame(width: 8, height: 8)
                        .position(point(for: index, fraction: CGFloat(points[index].value) / 100))
                }
            }
            .frame(width: size, height: size)

            ZStack {
                ForEach(0..<count, id: \.int) { index in
                    Text(points[index].kind.title)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(Theme.textSecondary)
                        .frame(width: 92)
                        .position(labelPoint(for: index))
                }
            }
            .frame(width: size, height: 46)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibleText)
    }

    private var accessibleText: String {
        points.map { "\($0.kind.title): \($0.value) из 100" }.joined(separator: ", ")
    }

    private func center() -> CGPoint {
        CGPoint(x: size / 2, y: size / 2)
    }

    private func angle(for index: Int) -> Double {
        Double(index) * 2 * Double.pi / Double(count) - Double.pi / 2
    }

    private func point(for index: Int, fraction: CGFloat) -> CGPoint {
        let radius = size / 2 - 22
        let r = radius * fraction
        let a = angle(for: index)
        let center = center()
        return CGPoint(x: center.x + cos(a) * r, y: center.y + sin(a) * r)
    }

    private func labelPoint(for index: Int) -> CGPoint {
        let r = size / 2 + 16
        let a = angle(for: index)
        let center = center()
        return CGPoint(x: center.x + cos(a) * r, y: center.y + sin(a) * r)
    }

    private func axisPath(index: Int) -> Path {
        var path = Path()
        path.move(to: center())
        path.addLine(to: point(for: index, fraction: 1))
        return path
    }

    private func polygonPath(fraction: CGFloat) -> Path {
        var path = Path()
        for index in 0..<count {
            let p = point(for: index, fraction: fraction)
            if index == 0 {
                path.move(to: p)
            } else {
                path.addLine(to: p)
            }
        }
        path.closeSubpath()
        return path
    }

    private func valuePath() -> Path {
        var path = Path()
        for index in 0..<count {
            let fraction = CGFloat(points[index].value) / 100
            let p = point(for: index, fraction: fraction)
            if index == 0 {
                path.move(to: p)
            } else {
                path.addLine(to: p)
            }
        }
        path.closeSubpath()
        return path
    }
}
