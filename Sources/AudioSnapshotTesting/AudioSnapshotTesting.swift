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
    /// - Parameters:
    ///    - width: The width of the resulting image.
    ///    - height: The height of the resulting image.
    ///    - strategy: The strategy to use when generating the waveform. Defaults to `.joinedLines`.
    static func waveform(width: Int, height: Int, strategy: WaveformStrategy = .joinedLines) -> Snapshotting {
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
                    color: .red,
                    strategy: strategy
                )
                let waveform2 = WaveformView(
                    buckets: data2,
                    absMax: max2,
                    height: waveformHeight,
                    color: .green,
                    strategy: strategy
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
    /// - Parameters:
    ///    - width: The width of the resulting image.
    ///    - height: The height of the resulting image.
    ///    - strategy: The strategy to use when generating the waveform. Defaults to `.joinedLines`.
    static func waveform(width: Int, height: Int, strategy: WaveformStrategy = .joinedLines) -> Snapshotting {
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
                    color: .red,
                    strategy: strategy
                )
                .padding(.vertical, verticalPadding)
                .background(Color.black)
                return PlatformHostingView(rootView: waveform.environment(\.colorScheme, .light))
            }
    }

    /// Generates a frequency spectrum of the given `AVAudioPCMBuffer`.
    /// - Parameters:
    ///    - width: The width of the resulting image.
    ///    - height: The height of the resulting image.
    ///    - window: An optional array of floats representing the window function to apply before computing the FFT. If not provided, a Hann window will be used by default.
    ///    - threshold: A float value between 0 and 1 that determines the minimum amplitude required for a frequency bin to be included in the resulting image.
    @available(iOS 16, macOS 13, *)
    static func spectrum(
        width: Int,
        height: Int,
        window: [Float]? = nil,
        threshold: Float = 0.005
    ) -> Snapshotting {
        Snapshotting<PlatformView, PlatformImage>.image(size: .init(width: width, height: height))
            .pullback { buffer in
                let fallbackWindow = vDSP.window(
                    ofType: Float.self,
                    usingSequence: .hanningNormalized,
                    count: Int(buffer.frameLength),
                    isHalfWindow: false
                )
                let data = buffer
                    .spectrum(window: window ?? fallbackWindow)
                    .filter { $0.amplitude > threshold }
                let spectrum = SpectrumView(data: data, height: CGFloat(height))
                return PlatformHostingView(rootView: spectrum.environment(\.colorScheme, .light))
            }
    }
}
