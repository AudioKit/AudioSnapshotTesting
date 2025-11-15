import SwiftUI
import Charts

@available(iOS 16, macOS 13, *)
private enum SpectrogramLayout {
    static let frequencyAxisWidth: CGFloat = 40
    static let timeAxisHeight: CGFloat = 20
    static let verticalPadding: CGFloat = 10
    static let horizontalPadding: CGFloat = 10
    static let labelSpacing: CGFloat = 2
    static let frequencyLabelHeight: CGFloat = 20
    static let timeLabelWidth: CGFloat = 40
}

@available(iOS 16, macOS 13, *)
struct SpectrogramView: View {
    let image: Image
    let maxFrequency: Int
    let duration: Double
    let imageWidth: Int

    init(
        data: [Float],
        width: Int,
        height: Int,
        maxFrequency: Int,
        duration: Double
    ) {
        self.maxFrequency = maxFrequency
        self.duration = duration
        self.imageWidth = width
        let cgImage = CGImage.spectrogramImage(data: data, width: width, height: height)
        let platformImage = PlatformImage.withRotated(cgImage: cgImage)
        #if os(macOS)
        image = Image(nsImage: platformImage)
        #else
        image = Image(uiImage: platformImage)
        #endif
    }

    var body: some View {
        image
            .resizable()
            .padding(.vertical, SpectrogramLayout.verticalPadding)
        /*
        VStack(spacing: 0) {
            HStack(spacing: SpectrogramLayout.labelSpacing) {
                FrequencyAxisView(maxFrequency: maxFrequency)
                image
                    .resizable()
                    .padding(.vertical, SpectrogramLayout.verticalPadding)
            }
            HStack(spacing: SpectrogramLayout.labelSpacing) {
                Spacer()
                    .frame(width: SpectrogramLayout.frequencyAxisWidth)
                TimeAxisView(duration: duration)
                    .padding(.horizontal, SpectrogramLayout.horizontalPadding)
            }
        }
         */
    }
}

@available(iOS 16, macOS 13, *)
private struct FrequencyAxisView: View {
    let maxFrequency: Int

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .topTrailing) {
                ForEach(Array(frequencyLabels(for: geometry.size.height).enumerated()), id: \.element) { index, frequency in
                    FrequencyLabel(frequency: frequency)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                        .padding(.trailing, 4)
                        .position(
                            x: SpectrogramLayout.frequencyAxisWidth / 2,
                            y: yPosition(for: frequency, height: geometry.size.height)
                        )
                }
            }
        }
        .frame(width: SpectrogramLayout.frequencyAxisWidth)
    }

    private func yPosition(for frequency: Int, height: CGFloat) -> CGFloat {
        // Calculate the Y position for a given frequency with padding
        // maxFrequency is at the top, 0 Hz is at the bottom
        let availableHeight = height - (2 * SpectrogramLayout.verticalPadding)
        let normalizedFrequency = CGFloat(frequency) / CGFloat(maxFrequency)
        return SpectrogramLayout.verticalPadding + (availableHeight * (1.0 - normalizedFrequency))
    }

    private func frequencyLabels(for height: CGFloat) -> [Int] {
        // Calculate how many labels we can reasonably fit
        let maxLabels = Int(height / SpectrogramLayout.frequencyLabelHeight)

        // If we don't have enough space for at least 3 labels, just show min and max
        guard maxLabels >= 3 else {
            return [maxFrequency, 0]
        }

        // Calculate step size using floating point to avoid accumulation errors
        let step = Double(maxFrequency) / Double(maxLabels - 1)

        // Create labels ensuring we always have maxFrequency and 0
        var labels = [Int]()
        var current = Double(maxFrequency)
        while current > 0 {
            labels.append(Int(current.rounded()))
            current -= step
        }
        labels.append(0)

        // Remove duplicates and sort in descending order
        return Array(Set(labels)).sorted(by: >)
    }
}

@available(iOS 16, macOS 13, *)
private struct FrequencyLabel: View {
    let frequency: Int

    private static let frequencyFormatter: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        return formatter
    }()

    var body: some View {
        Text(Self.frequencyFormatter.string(from: NSNumber(value: frequency)) ?? "\(frequency)")
            .font(.system(size: 10, weight: .regular, design: .monospaced))
            .foregroundColor(.secondary)
            .frame(height: SpectrogramLayout.frequencyLabelHeight)
    }
}

@available(iOS 16, macOS 13, *)
private struct TimeAxisView: View {
    let duration: Double

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .topLeading) {
                ForEach(Array(timeLabels(for: geometry.size.width).enumerated()), id: \.offset) { index, time in
                    TimeLabel(time: time, duration: duration)
                        .frame(maxHeight: .infinity, alignment: .top)
                        .position(
                            x: xPosition(for: time, width: geometry.size.width),
                            y: 10
                        )
                }
            }
        }
        .frame(height: SpectrogramLayout.timeAxisHeight)
    }

    private func xPosition(for time: Double, width: CGFloat) -> CGFloat {
        let normalizedTime = time / duration
        return width * normalizedTime
    }

    private func timeLabels(for width: CGFloat) -> [Double] {
        // Calculate how many labels we can fit
        let maxLabels = Int(width / SpectrogramLayout.timeLabelWidth)

        guard maxLabels >= 2 else {
            return [0, duration]
        }

        // Calculate appropriate time step
        let step = duration / Double(maxLabels - 1)

        var labels = [Double]()
        var current: Double = 0
        while current <= duration {
            labels.append(current)
            current += step
        }

        return labels
    }
}

@available(iOS 16, macOS 13, *)
private struct TimeLabel: View {
    let time: Double
    let duration: Double

    var body: some View {
        Text(formatTime(time, totalDuration: duration))
            .font(.system(size: 10, weight: .regular, design: .monospaced))
            .foregroundColor(.secondary)
    }

    private func formatTime(_ time: Double, totalDuration: Double) -> String {
        if totalDuration < 1.0 {
            // Show milliseconds for very short durations
            return String(format: "%.0f", time * 1000)
        } else if totalDuration < 60 {
            // Show seconds with decimal
            return String(format: "%.1f", time)
        } else {
            // Show minutes:seconds for longer durations
            let minutes = Int(time) / 60
            let seconds = Int(time) % 60
            return String(format: "%d:%02d", minutes, seconds)
        }
    }
}

#if os(macOS)
private extension NSImage {
    static func withRotated(cgImage: CGImage) -> NSImage {
        let ciImage = CIImage(cgImage: cgImage).oriented(.left)
        let representation = NSCIImageRep(ciImage: ciImage)
        let image = PlatformImage(size: representation.size)
        image.addRepresentation(representation)
        return image
    }
}
#elseif os(iOS)
private extension UIImage {
    static func withRotated(cgImage: CGImage) -> UIImage {
        return PlatformImage(
            cgImage: cgImage,
            scale: 1,
            orientation: .left
        )
    }
}
#endif
