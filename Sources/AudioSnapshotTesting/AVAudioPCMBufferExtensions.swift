import AVFAudio
import Accelerate

extension AVAudioPCMBuffer {
    /// Reduce `AVAudioPCMBuffer` data in `bucketCount` pieces
    /// Buffer usually contains more data then required for display,
    /// this function reduces this by choosing absolute max sample value
    /// in a bucket of samples.
    /// Returns a pair of buckets and max bucket value
    func reduce(bucketCount: Int) -> ([Float], Float) {
        let frameCount = Int(self.frameLength)
        guard frameCount > 0 else { return ([], 0) }
        let mono = mixToMono()
        guard let mono = mono.floatChannelData else {
            fatalError("Not a float audio format")
        }
        let samples = Array(UnsafeBufferPointer(start: mono[0], count: frameCount))
        let samplesPerBucket = max(1, Double(frameCount) / Double(bucketCount))

        var buckets = [Float](repeating: 0, count: bucketCount)
        var maxBucket: Float = 0
        for i in 0..<bucketCount {
            let bucketStart = Int(Double(i) * samplesPerBucket)
            let bucketEnd = min(bucketStart + Int(samplesPerBucket), frameCount)
            guard bucketStart < bucketEnd else { break }
            let bucketSamples = samples[bucketStart..<bucketEnd]
            let avgSample = bucketSamples.reduce(into: Float(0)) { currentMax, value in
                if abs(value) > abs(currentMax) {
                    currentMax = value
                }
            }
            buckets[i] = avgSample
            if abs(avgSample) > maxBucket {
                maxBucket = abs(avgSample)
            }
        }
        return (buckets, maxBucket)
    }
}

private extension AVAudioPCMBuffer {
    /// Mix `AVAudioPCMBuffer` to mono.
    /// For display, we typically only work
    /// with a single audio channel
    func mixToMono() -> AVAudioPCMBuffer {
        guard let newFormat = AVAudioFormat(standardFormatWithSampleRate: format.sampleRate, channels: 1) else {
            fatalError("Unsupported audio format \(format)")
        }
        guard let buffer = AVAudioPCMBuffer(pcmFormat: newFormat, frameCapacity: frameLength) else {
            fatalError("Unsupported audio format \(newFormat)")
        }
        buffer.frameLength = frameLength
        let stride = vDSP_Stride(1)
        guard let result = buffer.floatChannelData?[0] else {
            fatalError("Not a float audio format")
        }
        for channel in 0 ..< format.channelCount {
            guard let channelData = self.floatChannelData?[Int(channel)] else {
                fatalError("Not a float audio format")
            }
            vDSP_vadd(channelData, stride, result, stride, result, stride, vDSP_Length(frameLength))
        }
        return buffer
    }
}
