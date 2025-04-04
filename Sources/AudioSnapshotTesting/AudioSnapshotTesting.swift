import AVFAudio
import SwiftUI
import Accelerate

@_exported import SnapshotTesting

#if os(macOS)
public typealias PlatformImage = NSImage
typealias PlatformView = NSView
typealias PlatformHostingView = NSHostingView
#elseif os(iOS)
public typealias PlatformImage = UIImage
typealias PlatformView = UIView
typealias PlatformHostingView = _UIHostingView
#endif

@MainActor
public extension Snapshotting where Format == PlatformImage, Value == (AVAudioPCMBuffer, AVAudioPCMBuffer) {
    /// Generates a overlayed waveform snapshot of the given tuple of `AVAudioPCMBuffer`s.
    static func waveform(width: Int, height: Int) -> Snapshotting {
        Snapshotting<PlatformView, PlatformImage>.image(size: .init(width: width, height: height))
            .pullback { buffer1, buffer2 in
                let (buckets1, max1) = buffer1.reduce(bucketCount: width)
                let (buckets2, max2) = buffer2.reduce(bucketCount: width)
                let data1 = buckets1.enumerated().map(Bucket.init)
                let data2 = buckets2.enumerated().map(Bucket.init)
                let verticalPadding: CGFloat = 4
                let waveformHeight = CGFloat(height) - (verticalPadding * 2)
                let waveform1 = WaveformView(
                    buckets: data1,
                    absMax: max1,
                    height: waveformHeight,
                    color: .red
                )
                let waveform2 = WaveformView(
                    buckets: data2,
                    absMax: max2,
                    height: waveformHeight,
                    color: .green
                )
                let waveform = ZStack {
                    waveform1
                    waveform2
                }
                .padding(.vertical, verticalPadding)
                .background(Color.black)
                return PlatformHostingView(rootView: waveform.environment(\.colorScheme, .light))
            }
    }
}

@MainActor
public extension Snapshotting where Format == PlatformImage, Value == AVAudioPCMBuffer {
    /// Generates a waveform snapshot of the given `AVAudioPCMBuffer`.
    static func waveform(width: Int, height: Int) -> Snapshotting {
        Snapshotting<PlatformView, PlatformImage>.image(size: .init(width: width, height: height))
            .pullback { buffer in
                let verticalPadding: CGFloat = 4
                let waveformHeight = CGFloat(height) - (verticalPadding * 2)
                let (buckets, max) = buffer.reduce(bucketCount: width)
                let data = buckets.enumerated().map(Bucket.init)
                let waveform = WaveformView(
                    buckets: data,
                    absMax: max,
                    height: waveformHeight,
                    color: .red
                )
                .padding(.vertical, verticalPadding)
                .background(Color.black)
                return PlatformHostingView(rootView: waveform.environment(\.colorScheme, .light))
            }
    }
}
