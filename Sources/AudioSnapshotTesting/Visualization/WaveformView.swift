import SwiftUI

struct WaveformView: View {
    private let color: Color
    private let path: Path

    init(
        buckets: [Bucket],
        absMax: Float,
        height: CGFloat,
        color: Color,
        strategy: WaveformStrategy = .joinedLines
    ) {
        self.color = color
        let halfHeight = height / 2
        switch strategy {
        case .joinedLines:
            path = Path { path in
                path.move(to: CGPoint(x: 0, y: halfHeight))
                for (index, bucket) in buckets.enumerated() {
                    let sampleHeight = absMax > 0 ? (CGFloat(bucket.max) / CGFloat(absMax)) * halfHeight : 0
                    let point = CGPoint(x: CGFloat(index), y: halfHeight - sampleHeight)
                    path.addLine(to: point)
                }
            }
        case .individualLines:
            path = Path { path in
                for (index, bucket) in buckets.enumerated() {
                    let sampleHeight = absMax > 0 ? (CGFloat(bucket.max) / CGFloat(absMax)) * halfHeight : 0
                    let pointMax = CGPoint(x: CGFloat(index), y: halfHeight - sampleHeight)
                    let pointMin = CGPoint(x: CGFloat(index), y: halfHeight + sampleHeight)
                    path.move(to: pointMax)
                    path.addLine(to: pointMin)
                }
            }
        }
    }

    var body: some View {
        Canvas(opaque: true) { context, size in
            context.stroke(path, with: .color(color))
        }
    }
}

public enum WaveformStrategy: Sendable {
    case joinedLines
    case individualLines
}
