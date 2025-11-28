import AVFAudio
import SwiftUI
import Accelerate

/// Generates visualization images for audio buffers.
enum VisualizationGenerator {
    /// Generates a visualization image for multiple audio buffers.
    /// - Parameters:
    ///   - buffers: The audio buffers to visualize.
    ///   - strategy: The visualization strategy.
    /// - Returns: PNG image data.
    static func generateImage(for buffers: [AVAudioPCMBuffer], strategy: VisualisationStrategy) async throws -> Data {
        switch strategy {
        case .waveform(let width, let height, let waveformStrategy, let mono):
            return try await renderWaveform(buffers: buffers, width: width, height: height, strategy: waveformStrategy, mono: mono)

        case .spectrum(let width, let height, let window, let threshold):
            guard let buffer = buffers.first else { throw VisualizationError.noBuffers }
            if #available(iOS 16, macOS 13, *) {
                return try await renderSpectrum(buffer: buffer, width: width, height: height, window: window, threshold: threshold)
            } else {
                fatalError("Spectrum visualization requires iOS 16+ or macOS 13+")
            }

        case .spectrogram(let hopSize, let frequencyCount, let window, let amplitudeScale, let imageWidth):
            guard let buffer = buffers.first else { throw VisualizationError.noBuffers }
            if #available(iOS 16, macOS 13, *) {
                return try await renderSpectrogram(
                    buffer: buffer,
                    hopSize: hopSize,
                    frequencyCount: frequencyCount,
                    window: window,
                    amplitudeScale: amplitudeScale,
                    imageWidth: imageWidth
                )
            } else {
                fatalError("Spectrogram visualization requires iOS 16+ or macOS 13+")
            }
        }
    }

    private static let overlayColors: [Color] = [.red, .green, .blue, .orange, .purple, .cyan]

    private static func renderWaveform(
        buffers: [AVAudioPCMBuffer],
        width: Int,
        height: Int,
        strategy: WaveformStrategy,
        mono: Bool
    ) async throws -> Data {
        guard !buffers.isEmpty else { throw VisualizationError.noBuffers }

        let verticalPadding: CGFloat = 4
        let waveformHeight = CGFloat(height) - (verticalPadding * 2)

        let waveformViews = buffers.enumerated().map { index, buffer in
            MultiChannelWaveformView(
                data: buffer.reduce(bucketCount: width, mono: mono),
                height: waveformHeight,
                color: overlayColors[index % overlayColors.count],
                strategy: strategy
            )
        }

        let waveform = ZStack {
            ForEach(Array(waveformViews.enumerated()), id: \.offset) { _, view in
                view
            }
        }
        .padding(.vertical, verticalPadding)
        .background(Color.black)

        return try await MainActor.run { try renderView(waveform, width: width, height: height) }
    }

    @available(iOS 16, macOS 13, *)
    private static func renderSpectrum(buffer: AVAudioPCMBuffer, width: Int, height: Int, window: [Float]?, threshold: Float) async throws -> Data {
        let effectiveWindow = window ?? createHannWindow(size: Int(buffer.frameLength))
        let data = buffer
            .spectrum(window: effectiveWindow)
            .filter { $0.amplitude > threshold }
        let spectrum = SpectrumView(data: data, height: CGFloat(height))

        return try await renderView(spectrum, width: width, height: height)
    }

    @available(iOS 16, macOS 13, *)
    private static func renderSpectrogram(buffer: AVAudioPCMBuffer, hopSize: Int, frequencyCount: Int, window: [Float]?, amplitudeScale: AmplitudeScale, imageWidth: Int) async throws -> Data {
        let fftSize = frequencyCount * 2
        let lastBucketStart = Int(buffer.frameLength) - fftSize
        let width = 1 + (lastBucketStart / hopSize)

        let effectiveWindow = window ?? createHannWindow(size: fftSize)
        let data = buffer.spectrogram(fftSize: fftSize, hopSize: hopSize, width: width, window: effectiveWindow, amplitudeScale: amplitudeScale)

        let binSize = buffer.format.sampleRate / Double(fftSize)
        let maxFrequency = Int(binSize * Double(frequencyCount))
        let duration = Double(buffer.frameLength) / buffer.format.sampleRate

        return try await MainActor.run {
            let spectrogram = SpectrogramView(
                data: data,
                width: width,
                height: frequencyCount,
                maxFrequency: maxFrequency,
                duration: duration
            )

            return try renderView(spectrogram, width: imageWidth, height: frequencyCount)
        }
    }

    @MainActor
    private static func renderView<V: View>(_ view: V, width: Int, height: Int) throws -> Data {
        guard width > 0 && height > 0 else {
            throw VisualizationError.invalidDimensions(width: width, height: height)
        }

        let maxDimension = 100_000
        guard width <= maxDimension && height <= maxDimension else {
            throw VisualizationError.dimensionsTooLarge(width: width, height: height, max: maxDimension)
        }

        let size = CGSize(width: width, height: height)

        if #available(iOS 16, macOS 13, *) {
            let renderer = ImageRenderer(content: view.frame(width: size.width, height: size.height))
            renderer.scale = 1.0

            guard let context = CGContext(
                data: nil,
                width: width,
                height: height,
                bitsPerComponent: 8,
                bytesPerRow: width * 4,
                space: CGColorSpaceCreateDeviceRGB(),
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
            ) else {
                throw VisualizationError.rendererFailed(reason: "Failed to create CGContext")
            }

            renderer.render { size, renderInContext in renderInContext(context) }

            guard let cgImage = context.makeImage() else {
                throw VisualizationError.rendererFailed(reason: "Failed to create CGImage from context")
            }

            let data = NSMutableData()
            guard let destination = CGImageDestinationCreateWithData(data, "public.png" as CFString, 1, nil) else {
                throw VisualizationError.rendererFailed(reason: "Failed to create image destination")
            }

            CGImageDestinationAddImage(destination, cgImage, nil)

            guard CGImageDestinationFinalize(destination) else {
                throw VisualizationError.rendererFailed(reason: "PNG encoding failed - image size: \(cgImage.width)x\(cgImage.height)")
            }
            return data as Data
        } else {
            fatalError("Visualization requires iOS 16+ or macOS 13+")
        }
    }
}

/// Creates a normalized Hann window of the specified size.
func createHannWindow(size: Int) -> [Float] {
    vDSP.window(
        ofType: Float.self,
        usingSequence: .hanningNormalized,
        count: size,
        isHalfWindow: false
    )
}
