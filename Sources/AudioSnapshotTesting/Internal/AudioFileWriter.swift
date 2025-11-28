import AVFAudio
import Foundation

/// Handles writing audio buffers directly to disk.
enum AudioFileWriter {
    /// Writes an AVAudioPCMBuffer to an ALAC file.
    /// - Parameters:
    ///   - buffer: The audio buffer to write.
    ///   - url: The destination URL (should use .caf extension).
    ///   - bitDepth: The bit depth for ALAC encoding.
    static func write(buffer: AVAudioPCMBuffer, to url: URL, bitDepth: AudioBitDepth) throws {
        let settings: [String: Any] = [
            AVFormatIDKey: kAudioFormatAppleLossless,
            AVSampleRateKey: buffer.format.sampleRate,
            AVNumberOfChannelsKey: buffer.format.channelCount,
            AVEncoderBitDepthHintKey: bitDepth.rawValue
        ]
        let file = try AVAudioFile(forWriting: url, settings: settings)
        try file.write(from: buffer)
        if #available(macOS 15.0, iOS 18.0, *) {
            file.close()
        }
    }
}
