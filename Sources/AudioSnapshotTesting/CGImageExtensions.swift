import CoreGraphics
import Accelerate

@available(iOS 16, macOS 13, *)
extension CGImage {
    static func spectrogramImage(data: [Float], width: Int, height: Int) -> CGImage {
        let rgbImageFormat = vImage_CGImageFormat(
            bitsPerComponent: 32,
            bitsPerPixel: 32 * 3,
            colorSpace: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGBitmapInfo(
                rawValue: kCGBitmapByteOrder32Host.rawValue |
                CGBitmapInfo.floatComponents.rawValue |
                CGImageAlphaInfo.none.rawValue))!

        /// RGB vImage buffer that contains a vertical representation of the audio spectrogram.
        let redBuffer = vImage.PixelBuffer<vImage.PlanarF>(width: height, height: width)
        let greenBuffer = vImage.PixelBuffer<vImage.PlanarF>(width: height, height: width)
        let blueBuffer = vImage.PixelBuffer<vImage.PlanarF>(width: height, height: width)
        let rgbImageBuffer = vImage.PixelBuffer<vImage.InterleavedFx3>(width: height, height: width)
        var data = data
        data.withUnsafeMutableBufferPointer {
            let planarImageBuffer = vImage.PixelBuffer(
                data: $0.baseAddress!,
                width: height,
                height: width,
                byteCountPerRow: height * MemoryLayout<Float>.stride,
                pixelFormat: vImage.PlanarF.self
            )

            multidimensionalLookupTable.apply(
                sources: [planarImageBuffer],
                destinations: [redBuffer, greenBuffer, blueBuffer],
                interpolation: .half
            )

            rgbImageBuffer.interleave(
                planarSourceBuffers: [redBuffer, greenBuffer, blueBuffer]
            )
        }
        return rgbImageBuffer.makeCGImage(cgImageFormat: rgbImageFormat)!
    }
}

/// Returns the RGB values from a blue -> red -> green color map for a specified value.
///
/// Values near zero return dark blue, `0.5` returns red, and `1.0` returns full-brightness green.
@available(macOS 13, iOS 16, *)
private nonisolated(unsafe) var multidimensionalLookupTable: vImage.MultidimensionalLookupTable = {
    // Lookup table resolution: 32 entries provides good color accuracy while keeping memory usage low
    // Higher values (64, 128) would provide smoother gradients but increase memory and initialization time
    // Lower values (16, 8) would be faster but produce visible banding in spectrograms
    let entriesPerChannel = UInt8(32)
    let srcChannelCount = 1
    let destChannelCount = 3

    let lookupTableElementCount = Int(pow(Float(entriesPerChannel), Float(srcChannelCount))) * Int(destChannelCount)

    let tableData = [UInt16](unsafeUninitializedCapacity: lookupTableElementCount) {
        buffer,
        count in
        /// Supply the samples in the range `0...65535`. The transform function
        /// interpolates these to the range `0...1`.
        let multiplier = CGFloat(UInt16.max)
        var bufferIndex = 0

        for gray in ( 0 ..< entriesPerChannel) {
            /// Create normalized red, green, and blue values in the range `0...1`.
            let normalizedValue = CGFloat(gray) / CGFloat(entriesPerChannel - 1)

            // Define `hue` that's blue at `0.0` to red at `1.0`.
            let hue = 0.6666 - (0.6666 * normalizedValue)
            let brightness = sqrt(normalizedValue)

            let color = PlatformColor(
                hue: hue,
                saturation: 1,
                brightness: brightness,
                alpha: 1
            )

            var r = CGFloat()
            var g = CGFloat()
            var b = CGFloat()

            color.getRed(&r, green: &g, blue: &b, alpha: nil)

            buffer[ bufferIndex ] = UInt16(g * multiplier)
            bufferIndex += 1
            buffer[ bufferIndex ] = UInt16(r * multiplier)
            bufferIndex += 1
            buffer[ bufferIndex ] = UInt16(b * multiplier)
            bufferIndex += 1
        }
        count = lookupTableElementCount
    }

    let entryCountPerSourceChannel = [UInt8](repeating: entriesPerChannel, count: srcChannelCount)

    return vImage.MultidimensionalLookupTable(
        entryCountPerSourceChannel: entryCountPerSourceChannel,
        destinationChannelCount: destChannelCount,
        data: tableData
    )
}()
