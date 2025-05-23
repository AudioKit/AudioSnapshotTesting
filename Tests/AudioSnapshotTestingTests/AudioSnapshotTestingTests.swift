import Testing
import AVFAudio
@testable import AudioSnapshotTesting

@Test(
    .snapshots(record: false, diffTool: .ksdiff),
    arguments: ["sine", "triangle", "square", "sawtooth", "brown", "pink", "white"]
)
@MainActor
func fileWaveform(wave: String) async throws {
    // TODO: account for retina

    assertSnapshot(
        of: try AVAudioPCMBuffer.read(wave: wave),
        as: .waveform(width: 3000, height: 800),
        named: wave
    )
}

@Test(.snapshots(record: false, diffTool: .ksdiff))
@MainActor
func fileWaveformMetronome() async throws {
    assertSnapshot(
        of: try AVAudioPCMBuffer.read(wave: "metronome"),
        as: .waveform(width: 800, height: 400, strategy: .individualLines),
        named: "metronome"
    )
}

@Test(.snapshots(record: false, diffTool: .ksdiff))
@MainActor
func stereoFileWaveform() async throws {
    assertSnapshot(
        of: try AVAudioPCMBuffer.read(wave: "left-right-metronome"),
        as: .waveform(width: 4000, height: 1000, strategy: .individualLines, mono: false)
    )
}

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
