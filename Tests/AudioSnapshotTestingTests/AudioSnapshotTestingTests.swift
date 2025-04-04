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
func fileWaveformOverlay() async throws {
    let buffer1 = try AVAudioPCMBuffer.read(wave: "sine")
    let buffer2 = try AVAudioPCMBuffer.read(wave: "square")

    assertSnapshot(
        of: (buffer1, buffer2),
        as: .waveform(width: 4000, height: 1000),
        named: "square-over-sine"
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
