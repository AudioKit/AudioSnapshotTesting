import AVFAudio
import SwiftUI
import Accelerate

@_exported import SnapshotTesting

/// Specifies the amplitude scaling method for spectrograms.
public enum AmplitudeScale {
    /// Linear amplitude scale (raw FFT magnitudes normalized to 0...1)
    case linear
    /// Logarithmic amplitude scale in decibels with specified dynamic range
    /// - Parameter range: The dB range from minimum to maximum (e.g., 120 means -120dB to 0dB)
    case logarithmic(range: Float)
}

#if os(macOS)
public typealias PlatformImage = NSImage
typealias PlatformView = NSView
typealias PlatformColor = NSColor
typealias PlatformHostingView = NSHostingView
#elseif os(iOS)
public typealias PlatformImage = UIImage
typealias PlatformView = UIView
typealias PlatformColor = UIColor
typealias PlatformHostingView = _UIHostingView
#endif

/// Generates a audio file snapshot of the given `AVAudioPCMBuffer.
extension Snapshotting where Value == AVAudioPCMBuffer, Format == Data {
    public static func audio() -> Snapshotting<AVAudioPCMBuffer, Data> {
        return Snapshotting<AVAudioPCMBuffer, Data>(
            pathExtension: "wav",
            diffing: Diffing(
                toData: { $0 },
                fromData: { $0 },
                diff: { old, new in
                    old == new ? nil : ("Audio buffers differ", [])
                }
            ),
            asyncSnapshot: { buffer in
                Async<Data> { callback in
                    let tempURL = URL(fileURLWithPath: NSTemporaryDirectory())
                        .appendingPathComponent(UUID().uuidString)
                        .appendingPathExtension("wav")

                    do {
                        let file = try AVAudioFile(forWriting: tempURL, settings: buffer.format.settings)
                        try file.write(from: buffer)
                        if #available(iOS 18.0, macOS 15, *) {
                            file.close()
                        }
                        defer {
                            try? FileManager.default.removeItem(at: tempURL)
                        }

                        let data = try Data(contentsOf: tempURL)
                        callback(data)
                    } catch {
                        fatalError("Failed to create audio snapshot: \(error)")
                    }
                }
            }
        )
    }
}

@MainActor
public extension Snapshotting where Format == PlatformImage, Value == (AVAudioPCMBuffer, AVAudioPCMBuffer) {
    /// Generates a overlayed waveform snapshot of the given tuple of `AVAudioPCMBuffer`s.
    /// - Parameters:
    ///    - width: The width of the resulting image.
    ///    - height: The height of the resulting image.
    ///    - strategy: The strategy to use when generating the waveform. Defaults to `.joinedLines`.
    ///    - mono: A boolean indicating whether to mix down to a mono signal before generating the waveform. Defaults to `true`.
    @available(macOS 13.0, iOS 16.0, *)
    static func waveform(width: Int, height: Int, strategy: WaveformStrategy = .joinedLines, mono: Bool = true) -> Snapshotting {
        SimplySnapshotting<PlatformImage>.image()
            .pullback { buffer1, buffer2 in
                let verticalPadding: CGFloat = 4
                let waveformHeight = CGFloat(height) - (verticalPadding * 2)
                let waveform1 = MultiChannelWaveformView(
                    data: buffer1.reduce(bucketCount: width, mono: mono),
                    height: waveformHeight,
                    color: .red,
                    strategy: strategy
                )
                let waveform2 = MultiChannelWaveformView(
                    data: buffer2.reduce(bucketCount: width, mono: mono),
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

                return renderViewToImage(waveform, width: width, height: height)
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
    ///    - mono: A boolean indicating whether to mix down to a mono signal before generating the waveform. Defaults to `true`.
    @available(macOS 13.0, iOS 16.0, *)
    static func waveform(
        width: Int,
        height: Int,
        strategy: WaveformStrategy = .joinedLines,
        mono: Bool = true
    ) -> Snapshotting {
        SimplySnapshotting<PlatformImage>.image()
            .pullback { buffer in
                let verticalPadding: CGFloat = 4
                let waveformHeight = CGFloat(height) - (verticalPadding * 2)
                let waveform = MultiChannelWaveformView(
                    data: buffer.reduce(bucketCount: width, mono: mono),
                    height: waveformHeight,
                    color: .red,
                    strategy: strategy
                )
                .padding(.vertical, verticalPadding)
                .background(Color.black)

                return renderViewToImage(waveform, width: width, height: height)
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
        SimplySnapshotting<PlatformImage>.image()
            .pullback { buffer in
                let effectiveWindow = window ?? createHannWindow(size: Int(buffer.frameLength))
                let data = buffer
                    .spectrum(window: effectiveWindow)
                    .filter { $0.amplitude > threshold }
                let spectrum = SpectrumView(data: data, height: CGFloat(height))
                return renderViewToImage(spectrum, width: width, height: height)
            }
    }

    /// Generates a spectrogram of the given `AVAudioPCMBuffer`.
    /// - Parameters:
    ///    - hopSize: The number of audio frames between successive spectral frames.
    ///    - frequencyCount: The number of frequency bins to include in each spectral frame.
    ///    - window: An optional array of floats representing the window function to apply before computing the FFT. If not provided, a Hann window will be used by default.
    ///    - amplitudeScale: The amplitude scaling method. Defaults to `.logarithmic(range: 120)` for standard 120 dB dynamic range. Use `.linear` for raw FFT magnitudes.
    ///    - imageWidth: The width of the resulting snapshot image in pixels. Defaults to 1000.
    @available(iOS 16, macOS 13, *)
    static func spectrogram(
        hopSize: Int,
        frequencyCount: Int,
        window: [Float]? = nil,
        amplitudeScale: AmplitudeScale = .logarithmic(range: 120),
        imageWidth: Int = 1000
    ) -> Snapshotting {
        let height = frequencyCount
        return SimplySnapshotting<PlatformImage>.image()
            .pullback { buffer in
                let fftSize = frequencyCount * 2
                let lastBucketStart = Int(buffer.frameLength) - fftSize

                // Calculate number of FFT windows that fit in the buffer
                // We need at least fftSize samples for each window, starting at position 0
                // The last window starts at (frameLength - fftSize), and we hop by hopSize
                // +1 accounts for the initial window at position 0
                let width = 1 + (lastBucketStart / hopSize)

                let effectiveWindow = window ?? createHannWindow(size: fftSize)
                let data = buffer.spectrogram(fftSize: fftSize, hopSize: hopSize, width: width, window: effectiveWindow, amplitudeScale: amplitudeScale)

                // Calculate bin size and max frequency based on sample rate and frequency count
                let binSize = buffer.format.sampleRate / Double(fftSize)
                let maxFrequency = Int(binSize * Double(frequencyCount))

                // Calculate duration from buffer length and sample rate
                let duration = Double(buffer.frameLength) / buffer.format.sampleRate

                let spectrogram = SpectrogramView(data: data, width: width, height: height, maxFrequency: maxFrequency, duration: duration)
                return renderViewToImage(spectrogram, width: imageWidth, height: height)
            }
    }
}

/// Renders a SwiftUI view to a platform image using ImageRenderer
/// - Parameters:
///   - view: The SwiftUI view to render
///   - width: The width of the resulting image
///   - height: The height of the resulting image
/// - Returns: A platform-specific image (NSImage on macOS, UIImage on iOS)
@available(iOS 16.0, macOS 13.0, *)
@MainActor
private func renderViewToImage<Content: View>(_ view: Content, width: Int, height: Int) -> PlatformImage {
    let renderer = ImageRenderer(
        content: view.environment(\.colorScheme, .light)
    )
    renderer.proposedSize = .init(width: CGFloat(width), height: CGFloat(height))
    renderer.scale = 2
    #if os(iOS)
    return renderer.uiImage!
    #else
    return renderer.nsImage!
    #endif
}

/// Creates a normalized Hann window of the specified size
/// - Parameter size: The number of samples in the window
/// - Returns: An array of Float values representing the Hann window function
private func createHannWindow(size: Int) -> [Float] {
    vDSP.window(
        ofType: Float.self,
        usingSequence: .hanningNormalized,
        count: size,
        isHalfWindow: false
    )
}
