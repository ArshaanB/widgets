import SwiftUI

/// A smooth line that never rises above or dips below the real weigh-ins
/// (monotone cubic interpolation).
struct TrendCurve {
    let points: [CGPoint]
    private let slopes: [CGFloat]

    init(_ raw: [CGPoint]) {
        // Two weigh-ins at the same moment would divide by zero.
        var points: [CGPoint] = []
        for point in raw {
            if let last = points.last, point.x - last.x < 0.5 { points[points.count - 1] = point }
            else { points.append(point) }
        }
        self.points = points
        guard points.count > 1 else { slopes = points.map { _ in 0 }; return }
        let secants = zip(points, points.dropFirst()).map { ($1.y - $0.y) / ($1.x - $0.x) }
        var slopes = [secants[0]]
        for i in 1..<points.count - 1 {
            let (a, b) = (secants[i - 1], secants[i])
            slopes.append(a * b <= 0 ? 0 : 2 * a * b / (a + b))
        }
        slopes.append(secants[secants.count - 1])
        self.slopes = slopes
    }

    func line(offset: CGFloat = 0) -> Path {
        Path { path in
            guard let first = points.first else { return }
            path.move(to: CGPoint(x: first.x, y: first.y + offset))
            for i in 1..<max(points.count, 1) {
                let (a, b) = (points[i - 1], points[i])
                let third = (b.x - a.x) / 3
                path.addCurve(
                    to: CGPoint(x: b.x, y: b.y + offset),
                    control1: CGPoint(x: a.x + third, y: a.y + slopes[i - 1] * third + offset),
                    control2: CGPoint(x: b.x - third, y: b.y - slopes[i] * third + offset))
            }
        }
    }

    /// The line's height at `x`, between the first and the last point.
    private func height(at x: CGFloat) -> CGFloat? {
        guard points.count > 1, let i = (1..<points.count).first(where: { x <= points[$0].x }),
              x >= points[0].x else { return nil }
        let (a, b) = (points[i - 1], points[i])
        let width = b.x - a.x, t = (x - a.x) / width
        let (t2, t3) = (t * t, t * t * t)
        return (2 * t3 - 3 * t2 + 1) * a.y + (t3 - 2 * t2 + t) * width * slopes[i - 1]
            + (3 * t2 - 2 * t3) * b.y + (t3 - t2) * width * slopes[i]
    }

    /// The largest y the line reaches from the left edge to `x`.
    func lowest(upTo x: CGFloat) -> CGFloat? {
        stride(from: 0, through: x, by: 2).compactMap { height(at: $0) }.max()
    }

    /// Everything under the line, out to the right edge.
    func ground(offset: CGFloat = 0, width: CGFloat, bottom: CGFloat) -> Path {
        var path = line(offset: offset)
        guard let first = points.first, let last = points.last else { return path }
        path.addLine(to: CGPoint(x: width, y: last.y + offset))
        path.addLine(to: CGPoint(x: width, y: bottom))
        path.addLine(to: CGPoint(x: first.x, y: bottom))
        path.closeSubpath()
        return path
    }
}
