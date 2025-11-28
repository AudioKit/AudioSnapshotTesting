/// Specifies the amplitude scaling method for spectrograms.
public enum AmplitudeScale: Sendable {
    /// Linear amplitude scale (raw FFT magnitudes normalized to 0...1)
    case linear
    /// Logarithmic amplitude scale in decibels with specified dynamic range
    /// - Parameter range: The dB range from minimum to maximum (e.g., 120 means -120dB to 0dB)
    case logarithmic(range: Float)
}
