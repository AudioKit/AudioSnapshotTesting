import Testing
import AVFAudio
@testable import AudioSnapshotTesting

@available(iOS 16.0, *)
@Test(
    .snapshots(record: false, diffTool: .ksdiff),
    arguments: ["sine", "triangle", "square", "sawtooth", "brown", "pink", "white"]
)
@MainActor
func fileWaveform(wave: String) async throws {
    assertSnapshot(
        of: try AVAudioPCMBuffer.read(wave: wave),
        as: .waveform(width: 3000, height: 800),
        named: wave
    )
}

@available(iOS 16.0, *)
@Test(.snapshots(record: false, diffTool: .ksdiff))
@MainActor
func fileWaveformMetronome() async throws {
    assertSnapshot(
        of: try AVAudioPCMBuffer.read(wave: "metronome"),
        as: .waveform(width: 800, height: 400, strategy: .individualLines),
        named: "metronome"
    )
}

@available(iOS 16.0, *)
@Test(.snapshots(record: false, diffTool: .ksdiff))
@MainActor
func stereoFileWaveform() async throws {
    assertSnapshot(
        of: try AVAudioPCMBuffer.read(wave: "left-right-metronome"),
        as: .waveform(width: 4000, height: 1000, strategy: .individualLines, mono: false)
    )
}

@available(iOS 16, *)
@Test(.snapshots(record: false, diffTool: .ksdiff))
@MainActor
func fileWaveformOverlay() async throws {
    let buffer1 = try AVAudioPCMBuffer.read(wave: "sine")
    let buffer2 = try AVAudioPCMBuffer.read(wave: "square")

    assertSnapshot(
        of: (buffer1, buffer2),
        as: .waveform(width: 4000, height: 1000),
        named: "square-over-sine"
    )
}

@available(iOS 16, *)
@Test(
    .snapshots(record: false, diffTool: .ksdiff),
    arguments: ["1hz@32768", "1hz2hz@32768", "2hz@32768"]
)
@MainActor
func perfectSpectrum(wave: String) async throws {
    let buffer = try AVAudioPCMBuffer.read(wave: wave)
    assertSnapshot(
        of: buffer,
        as: .spectrum(
            width: 500,
            height: 200,
            window: .init(repeating: 1, count: Int(buffer.frameLength))
        ),
        named: wave
    )
}

@available(iOS 16, *)
@Test(
    .snapshots(record: false, diffTool: .ksdiff),
    arguments: ["1hz@44100", "white", "brown", "pink", "square", "triangle", "sawtooth"]
)
@MainActor
func windowedSpectrum(wave: String) async throws {
    let buffer = try AVAudioPCMBuffer.read(wave: wave)
    assertSnapshot(
        of: buffer,
        as: .spectrum(width: 1500, height: 400),
        named: wave
    )
}

@available(iOS 16, *)
@Test(
    .snapshots(record: false, diffTool: .ksdiff)
)
@MainActor
func spectrumSynthesised() async throws {
    // (0..<1024).map { (Float($0), Float($0) / Float(1024)) }
    let signal = synthesizeSignal(frequencyAmplitudePairs: (0..<1024).map { (Float($0), Float($0) / Float(1024)) }, count: 32768)
    let buffer = createBuffer(from: signal)

    assertSnapshot(
        of: buffer,
        as: .spectrum(width: 1500, height: 400, window: .init(repeating: 1, count: 32768)),
        named: "synthesized"
    )
}

@available(iOS 16, *)
@Test(
    .snapshots(record: true, diffTool: .ksdiff)
)
@MainActor
func spectrogramColors() async throws {
    let frequencyCount = 32
    let signal = synthesizeSignal(
        frequencyAmplitudePairs: (0..<frequencyCount).map { (Float($0), Float($0) / Float(frequencyCount)) },
        count: frequencyCount * 2
    )
    let buffer = createBuffer(from: signal)

    #if os(macOS)
    assertSnapshot(
        of: buffer,
        as: .spectrogram(
            hopSize: 128,
            frequencyCount: frequencyCount,
            window: [Float](repeating: 1, count: 2048),
            amplitudeScale: .linear,
            imageWidth: 1
        ),
        named: "macOS"
    )
    #else
    assertSnapshot(
        of: buffer,
        as: .spectrogram(
            hopSize: 128,
            frequencyCount: frequencyCount,
            window: [Float](repeating: 1, count: 2048),
            amplitudeScale: .linear,
            imageWidth: 1
        ),
        named: "iOS"
    )
    #endif
}

@available(iOS 16, *)
@Test(
    .snapshots(record: false, diffTool: .ksdiff),
    arguments: [
        "500hz",
        "2000hz",
        "5000hz",
        "15000hz",
        "20000hz",
        "chirp",
        "440-880-1320hz",
        "beating",
        "fade-in-out",
        "ultra-high-tones",
        "high-sweep",
        "spring"
    ]
)
@MainActor
func spectrogramHop256(wave: String) async throws {
    let buffer = try AVAudioPCMBuffer.read(wave: wave)
    let frequencyCount = 2048

    assertSnapshot(
        of: buffer,
        as: .spectrogram(hopSize: 4096, frequencyCount: frequencyCount),
        named: wave
    )
}

private extension AVAudioPCMBuffer {
    static func read(wave: String) throws -> AVAudioPCMBuffer {
        let file = try AVAudioFile(
            forReading: Bundle.module.url(forResource: wave, withExtension: "wav")!
        )
        let buffer = try #require(AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: AVAudioFrameCount(file.length)))
        try file.read(into: buffer)
        return buffer
    }
}

/// Synthesize a signal composed of multiple sine waves given frequency-amplitude pairs.
/// Useful for generating test signals with known spectral content.
private func synthesizeSignal(
    frequencyAmplitudePairs: [(f: Float, a: Float)],
    count: Int
) -> [Float] {
    let tau: Float = .pi * 2
    let signal: [Float] = (0 ..< count).map { index in
        frequencyAmplitudePairs.reduce(0) { accumulator, frequenciesAmplitudePair in
            let normalizedIndex = Float(index) / Float(count)
            return accumulator + sin(normalizedIndex * frequenciesAmplitudePair.f * tau) * frequenciesAmplitudePair.a
        }
    }

    return signal
}

@Test("Audio snapshot of synthesized signal", .snapshots(record: false))
func audioSnapshotSynthesized() async throws {
    let signal = synthesizeSignal(
        frequencyAmplitudePairs: [(440, 0.5), (880, 0.3)],
        count: 4410
    )
    let buffer = createBuffer(from: signal)

    assertSnapshot(
        of: buffer,
        as: .audio(),
        named: "440-880hz"
    )
}

private func createBuffer(from samples: [Float]) -> AVAudioPCMBuffer {
    let format = AVAudioFormat(standardFormatWithSampleRate: 32768, channels: 1)!
    let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(samples.count))!
    let channelData = buffer.floatChannelData![0]
    samples.enumerated().forEach { index, sample in
        channelData[index] = sample
    }
    buffer.frameLength = AVAudioFrameCount(samples.count)
    return buffer
}
