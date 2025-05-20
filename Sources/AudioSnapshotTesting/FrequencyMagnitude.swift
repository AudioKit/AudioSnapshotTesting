struct FrequencyAmplitude {
    let frequency: Float
    let amplitude: Float

    var frequencyString: String { String(format: "%.1f", frequency) }
}

extension FrequencyAmplitude: Identifiable {
    var id: Float { frequency }
}
