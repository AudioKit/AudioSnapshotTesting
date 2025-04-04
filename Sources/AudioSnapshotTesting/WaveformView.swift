import SwiftUI

struct WaveformView: View {
    private let color: Color
    private let path: Path

    init(
        buckets: [Bucket],
        absMax: Float,
        height: CGFloat,
        color: Color
    ) {
        self.color = color
        let halfHeight = height / 2
        path = Path { path in
            path.move(to: CGPoint(x: 0, y: halfHeight))
            for (index, bucket) in buckets.enumerated() {
                let sampleHeight = absMax > 0 ? (CGFloat(bucket.max) / CGFloat(absMax)) * halfHeight : 0
                let point = CGPoint(x: CGFloat(index), y: halfHeight - sampleHeight)
                path.addLine(to: point)
            }
        }
    }

    var body: some View {
        Canvas(opaque: true) { context, size in
            context.stroke(path, with: .color(color))
        }
    }
}
