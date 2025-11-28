import SwiftUI

struct MultiChannelWaveformView: View {
    let data: [DownsampledChannelData]
    let height: CGFloat
    let color: Color
    var strategy: WaveformStrategy = .joinedLines

    var body: some View {
        VStack(spacing: 4) {
            let waveformHeight = height / CGFloat(data.count)
            ForEach(data) {
                WaveformView(
                    buckets: $0.samples.enumerated().map(Bucket.init),
                    absMax: $0.max,
                    height: waveformHeight,
                    color: color,
                    strategy: strategy
                )
            }
        }
    }
}
