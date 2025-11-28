/// Defines the visualization strategy for audio snapshot failures.
public enum VisualisationStrategy: Sendable {
    /// Waveform visualization. Supports both single and multiple buffers (overlaid with different colors).
    /// - Parameters:
    ///   - width: The width of the resulting image.
    ///   - height: The height of the resulting image.
    ///   - strategy: The strategy to use when generating the waveform. Defaults to `.joinedLines`.
    ///   - mono: Whether to mix down to a mono signal. Defaults to `true`.
    case waveform(width: Int, height: Int, strategy: WaveformStrategy = .joinedLines, mono: Bool = true)

    /// Frequency spectrum visualization.
    /// - Parameters:
    ///   - width: The width of the resulting image.
    ///   - height: The height of the resulting image.
    ///   - window: Optional window function for FFT. Uses Hann window if not provided.
    ///   - threshold: Minimum amplitude threshold for frequency bins. Defaults to `0.005`.
    /// - Note: Requires iOS 16+ or macOS 13+.
    case spectrum(width: Int, height: Int, window: [Float]? = nil, threshold: Float = 0.005)

    /// Spectrogram visualization.
    /// - Parameters:
    ///   - hopSize: The number of audio frames between successive spectral frames.
    ///   - frequencyCount: The number of frequency bins to include in each spectral frame.
    ///   - window: Optional window function for FFT. Uses Hann window if not provided.
    ///   - amplitudeScale: The amplitude scaling method. Defaults to `.logarithmic(range: 120)`.
    ///   - imageWidth: The width of the resulting image. Defaults to `1000`.
    /// - Note: Requires iOS 16+ or macOS 13+.
    case spectrogram(hopSize: Int, frequencyCount: Int, window: [Float]? = nil, amplitudeScale: AmplitudeScale = .logarithmic(range: 120), imageWidth: Int = 1000)
}
