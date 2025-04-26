import AVFAudio
import Accelerate

extension AVAudioPCMBuffer {
    /// Reduce `AVAudioPCMBuffer` data in `bucketCount` pieces
    /// Buffer usually contains more data then required for display,
    /// this function reduces this by choosing absolute max sample value
    /// in a bucket of samples.
    /// Returns a pair of buckets and max bucket value
    func reduce(bucketCount: Int, mono: Bool = true) -> [DownsampledChannelData] {
        let frameCount = Int(self.frameLength)
        guard frameCount > 0 else { return [DownsampledChannelData(channel: 0, samples: [], max: 0)] }
        let buffer = mono ? mixToMono() : self
        guard let data = buffer.floatChannelData else {
            fatalError("Not a float audio format")
        }
        return (0..<Int(buffer.format.channelCount)).map {
            process(channel: $0, data: data[$0], frameCount: frameCount, bucketCount: bucketCount)
        }
    }
}

private func process(
    channel: Int,
    data: UnsafeMutablePointer<Float>,
    frameCount: Int,
    bucketCount: Int
) -> DownsampledChannelData {
    let samples = Array(UnsafeBufferPointer(start: data, count: frameCount))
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
    return DownsampledChannelData(channel: channel, samples: buckets, max: maxBucket)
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

extension AVAudioPCMBuffer {
    func spectrum(window: [Float]) -> [FrequencyAmplitude] {
        let mono = mixToMono()
        guard let data = mono.floatChannelData?[0] else {
            fatalError("Not a float audio format")
        }
        return fft(
            n: Int(frameLength),
            signal: data,
            window: window,
            sampleRate: Float(mono.format.sampleRate)
        )
    }

    func spectrogram(fftSize: Int, hopSize: Int, width: Int, window: [Float], amplitudeScale: AmplitudeScale) -> [Float] {
        var spectrogramData = [Float]()

        let mono = mixToMono()
        let data = mono.floatChannelData![0]

        for iteration in (0..<width) {
            let frequencyAmplitudes = fft(
                n: fftSize,
                signal: data.advanced(by: iteration * hopSize),
                window: window,
                sampleRate: Float(mono.format.sampleRate)
            )
            .map(\.amplitude)
            spectrogramData.append(contentsOf: frequencyAmplitudes)
        }

        // Apply amplitude scaling
        return applyAmplitudeScale(spectrogramData, scale: amplitudeScale)
    }
}

/// Applies amplitude scaling to spectrogram data
/// - Parameters:
///   - data: Raw amplitude values from FFT
///   - scale: The scaling method to apply
/// - Returns: Scaled amplitude values
private func applyAmplitudeScale(_ data: [Float], scale: AmplitudeScale) -> [Float] {
    switch scale {
    case .linear:
        // Return raw values unchanged (backward compatible)
        return data

    case .logarithmic(let range):
        // Convert to dB scale: 20 * log10(amplitude)
        // Use a small threshold to avoid log(0)
        let minThreshold: Float = 1e-10
        let minDB = -range

        let dbValues = data.map { amplitude -> Float in
            let clampedAmplitude = max(amplitude, minThreshold)
            return 20.0 * log10(clampedAmplitude)
        }

        // Normalize to 0...1 based on dB range
        return dbValues.map { db in
            let normalized = (db - minDB) / range
            return max(0, min(1, normalized)) // Clamp to 0...1
        }
    }
}

private func fft(
    n: Int,
    signal: UnsafeMutablePointer<Float>,
    window: [Float],
    sampleRate: Float
) -> [FrequencyAmplitude] {
    let n = vDSP_Length(n)
    let log2n = vDSP_Length(log2(Float(n)))

    guard let fft = vDSP.FFT(log2n: log2n, radix: .radix2, ofType: DSPSplitComplex.self) else {
        fatalError("Can't create FFT Setup.")
    }

    vDSP_vmul(signal, 1, window, 1, signal, 1, n)

    let signal = UnsafeRawBufferPointer(
        start: signal,
        count: Int(n) * MemoryLayout<Float>.size
    )

    let halfN = Int(n / 2)

    var forwardInputReal = [Float](repeating: 0, count: halfN)
    var forwardInputImag = [Float](repeating: 0, count: halfN)
    var forwardOutputReal = [Float](repeating: 0, count: halfN)
    var forwardOutputImag = [Float](repeating: 0, count: halfN)

    forwardInputReal.withUnsafeMutableBufferPointer { forwardInputRealPtr in
        forwardInputImag.withUnsafeMutableBufferPointer { forwardInputImagPtr in
            forwardOutputReal.withUnsafeMutableBufferPointer { forwardOutputRealPtr in
                forwardOutputImag.withUnsafeMutableBufferPointer { forwardOutputImagPtr in

                    // Create a `DSPSplitComplex` to contain the signal.
                    var forwardInput = DSPSplitComplex(
                        realp: forwardInputRealPtr.baseAddress!,
                        imagp: forwardInputImagPtr.baseAddress!
                    )

                    // Convert the real values in `signal` to complex numbers.
                    vDSP.convert(
                        interleavedComplexVector: [DSPComplex](signal.bindMemory(to: DSPComplex.self)),
                        toSplitComplexVector: &forwardInput
                    )

                    // Create a `DSPSplitComplex` to receive the FFT result.
                    var forwardOutput = DSPSplitComplex(
                        realp: forwardOutputRealPtr.baseAddress!,
                        imagp: forwardOutputImagPtr.baseAddress!
                    )

                    // Perform the forward FFT.
                    fft.forward(input: forwardInput, output: &forwardOutput)
                }
            }
        }
    }

    let autospectrum = computeAutospectrum(
        halfN: halfN,
        forwardOutputReal: &forwardOutputReal,
        forwardOutputImag: &forwardOutputImag
    )

    return computeAmplitudes(
        autospectrum: autospectrum,
        sampleRate: sampleRate,
        n: Float(n)
    )
}

private func computeAutospectrum(
    halfN: Int,
    forwardOutputReal: inout [Float],
    forwardOutputImag: inout [Float]
) -> [Float] {
    [Float](unsafeUninitializedCapacity: halfN) { autospectrumBuffer, initializedCount in
        // The `vDSP_zaspec` function accumulates its output. Clear the
        // uninitialized `autospectrumBuffer` before computing the spectrum.
        vDSP.clear(&autospectrumBuffer)

        forwardOutputReal.withUnsafeMutableBufferPointer { forwardOutputRealPtr in
            forwardOutputImag.withUnsafeMutableBufferPointer { forwardOutputImagPtr in
                var frequencyDomain = DSPSplitComplex(
                    realp: forwardOutputRealPtr.baseAddress!,
                    imagp: forwardOutputImagPtr.baseAddress!
                )

                vDSP_zaspec(
                    &frequencyDomain,
                    autospectrumBuffer.baseAddress!,
                    vDSP_Length(halfN)
                )
            }
        }
        initializedCount = halfN
    }
}

private func computeAmplitudes(
    autospectrum: [Float],
    sampleRate: Float,
    n: Float
) -> [FrequencyAmplitude] {
    // Return all frequency bins without filtering
    // Filtering is applied at a higher level (e.g., via threshold parameter in spectrum())
    autospectrum
        .enumerated()
        .map { index, element in
            return FrequencyAmplitude(
                frequency: Float(index) * sampleRate / n,
                amplitude: sqrt(element) / n
            )
        }
}
