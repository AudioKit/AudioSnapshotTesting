import AVFAudio
import Foundation

/// Handles audio buffer comparison.
enum AudioDataComparator {
    /// Compares an audio buffer against a reference file.
    /// - Parameters:
    ///   - expectedURL: The reference audio file URL.
    ///   - actual: The actual audio buffer to compare.
    ///   - bitDepth: The bit depth used for ALAC encoding.
    /// - Returns: `nil` if they match, or an error message if they differ.
    static func compare(expectedURL: URL, actual: AVAudioPCMBuffer, bitDepth: AudioBitDepth) throws -> String? {
        let expected = try readBuffer(from: expectedURL)
        
        // Quantize the actual buffer to match ALAC's integer conversion
        let quantizedActual = try quantize(actual, bitDepth: bitDepth)
        
        if expected.format.sampleRate != quantizedActual.format.sampleRate {
            return "Sample rate mismatch: expected \(expected.format.sampleRate), got \(quantizedActual.format.sampleRate)"
        }
        
        if expected.format.channelCount != quantizedActual.format.channelCount {
            return "Channel count mismatch: expected \(expected.format.channelCount), got \(quantizedActual.format.channelCount)"
        }
        
        if expected.frameLength != quantizedActual.frameLength {
            return "Frame length mismatch: expected \(expected.frameLength), got \(quantizedActual.frameLength)"
        }
        
        guard let expectedData = expected.floatChannelData,
              let actualData = quantizedActual.floatChannelData else {
            return "Unable to access audio data"
        }
        
        let channelCount = Int(expected.format.channelCount)
        let frameLength = Int(expected.frameLength)
        let byteCount = frameLength * MemoryLayout<Float>.size
        
        for channel in 0..<channelCount {
            let expectedChannel = expectedData[channel]
            let actualChannel = actualData[channel]
            
            if memcmp(expectedChannel, actualChannel, byteCount) != 0 {
                // Find the first differing sample for the error message
                for frame in 0..<frameLength {
                    let exp = expectedChannel[frame]
                    let act = actualChannel[frame]
                    if exp != act {
                        return "Audio differs at channel \(channel), frame \(frame): expected \(exp), got \(act)"
                    }
                }
            }
        }
        
        return nil
    }
    
    /// Quantizes a float buffer by converting to integer and back.
    /// This matches the quantization that ALAC applies during encoding.
    private static func quantize(_ buffer: AVAudioPCMBuffer, bitDepth: AudioBitDepth) throws -> AVAudioPCMBuffer {
        let intFormat: AVAudioFormat?
        let commonFormat: AVAudioCommonFormat = bitDepth == .bits16 ? .pcmFormatInt16 : .pcmFormatInt32

        // For multi-channel audio (>2 channels), we need to preserve the channel layout
        if let channelLayout = buffer.format.channelLayout {
            intFormat = AVAudioFormat(
                commonFormat: commonFormat,
                sampleRate: buffer.format.sampleRate,
                interleaved: false,
                channelLayout: channelLayout
            )
        } else {
            intFormat = AVAudioFormat(
                commonFormat: commonFormat,
                sampleRate: buffer.format.sampleRate,
                channels: buffer.format.channelCount,
                interleaved: false
            )
        }

        guard let intFormat else {
            throw AudioComparisonError.formatCreationFailed
        }
        
        guard let floatToInt = AVAudioConverter(from: buffer.format, to: intFormat),
              let intBuffer = AVAudioPCMBuffer(pcmFormat: intFormat, frameCapacity: buffer.frameLength) else {
            throw AudioComparisonError.converterCreationFailed
        }
        
        try floatToInt.convert(to: intBuffer, from: buffer)
        
        guard let intToFloat = AVAudioConverter(from: intFormat, to: buffer.format),
              let quantizedBuffer = AVAudioPCMBuffer(pcmFormat: buffer.format, frameCapacity: buffer.frameLength) else {
            throw AudioComparisonError.converterCreationFailed
        }
        
        try intToFloat.convert(to: quantizedBuffer, from: intBuffer)
        
        return quantizedBuffer
    }
    
    /// Reads an audio file into a buffer.
    /// Works around Apple bug FB12754494 by reading in chunks.
    private static func readBuffer(from url: URL) throws -> AVAudioPCMBuffer {
        let file = try AVAudioFile(forReading: url)
        let totalFrames = AVAudioFrameCount(file.length)
        
        guard let outputBuffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: totalFrames) else {
            throw AudioComparisonError.bufferCreationFailed
        }
        
        // Temporary buffer for chunked reading
        let chunkSize: AVAudioFrameCount = 8192
        guard let chunkBuffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: chunkSize) else {
            throw AudioComparisonError.bufferCreationFailed
        }
        
        guard let outputData = outputBuffer.floatChannelData else {
            throw AudioComparisonError.bufferCreationFailed
        }
        
        let channelCount = Int(file.processingFormat.channelCount)
        var framesRead: AVAudioFrameCount = 0
        
        while file.framePosition < file.length {
            try file.read(into: chunkBuffer)
            
            // Copy chunk data to output buffer
            if let chunkData = chunkBuffer.floatChannelData {
                for channel in 0..<channelCount {
                    let src = chunkData[channel]
                    let dst = outputData[channel].advanced(by: Int(framesRead))
                    dst.update(from: src, count: Int(chunkBuffer.frameLength))
                }
            }
            
            framesRead += chunkBuffer.frameLength
        }
        
        outputBuffer.frameLength = framesRead
        return outputBuffer
    }
}
