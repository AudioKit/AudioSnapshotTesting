struct DownsampledChannelData: Identifiable {
    let channel: Int
    let samples: [Float]
    let max: Float

    var id: Int { channel }
}
