import SwiftUI
import Charts

@available(iOS 16, macOS 13, *)
struct SpectrumView: View {
    let data: [FrequencyAmplitude]
    let height: CGFloat

    var body: some View {
        Chart(data) { frequency in
            BarMark(
                x: .value("Frequency", frequency.frequencyString),
                y: .value("Amplitude", frequency.amplitude)
            )
            .foregroundStyle(Color.red)
        }
        .chartYAxis {
            AxisMarks(position: .leading) { _ in
                AxisValueLabel()
                    .font(.system(size: 10, weight: .regular, design: .monospaced))
                    .foregroundStyle(.white)
                AxisGridLine()
                    .foregroundStyle(.white.opacity(0.3))
            }
        }
        .chartYAxisLabel(position: .leading) { 
            Text("Amplitude")
                .font(.system(size: 12, weight: .regular, design: .monospaced))
                .foregroundStyle(.white) 
        }
        .chartXAxis {
            AxisMarks(preset: .aligned, values: xAxisValues) { _ in
                AxisValueLabel()
                    .font(.system(size: 10, weight: .regular, design: .monospaced))
                    .foregroundStyle(.white)
                AxisGridLine()
                    .foregroundStyle(.white.opacity(0.3))
            }
        }
        .chartXAxisLabel(position: .bottom) { 
            Text("Frequency (Hz)")
                .font(.system(size: 12, weight: .regular, design: .monospaced))
                .foregroundStyle(.white) 
        }
        .padding(16)
        .frame(height: height)
        .background(Color.black)
    }

    private var xAxisValues: [String] {
        let count = data.count
        let numberOfLabels = min(10, data.count)
        guard numberOfLabels > 1 else { return [data[0].frequencyString] }
        let spacing = Float(count - 1) / Float(numberOfLabels - 1)
        let points = (0..<numberOfLabels).map {
            let index = Int(Float($0) * spacing)
            return data[index].frequencyString
        }
        return points
    }
}
