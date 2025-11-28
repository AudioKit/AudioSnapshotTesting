struct Bucket: Identifiable {
    let index: Int
    let max: Float

    var id: Int { index }
}
