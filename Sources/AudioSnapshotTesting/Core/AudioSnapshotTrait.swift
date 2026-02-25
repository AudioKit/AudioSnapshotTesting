import Testing

/// Bit depth for ALAC audio encoding.
public enum AudioBitDepth: Int, Sendable {
    case bits16 = 16
    case bits32 = 32
}

/// A test trait that configures audio snapshot testing behavior.
public struct AudioSnapshotTrait: TestTrait, SuiteTrait, TestScoping {
    /// Whether to record new snapshots instead of comparing.
    public let record: Bool

    /// The snapshot strategy to use for failure visualization.
    public let strategy: VisualisationStrategy?

    /// Whether to automatically open generated visualizations (macOS only).
    public let autoOpen: Bool
    
    /// The bit depth for ALAC encoding. Defaults to 16-bit.
    public let bitDepth: AudioBitDepth

    /// The format used for storing snapshot artifacts.
    public let format: SnapshotFormat

    /// Creates a new audio snapshot trait.
    /// - Parameters:
    ///   - record: Whether to record new snapshots. Defaults to `false`.
    ///   - strategy: The snapshot strategy for failure visualization. Defaults to `nil`.
    ///   - autoOpen: Whether to automatically open visualizations. Defaults to `false`.
    ///   - bitDepth: The bit depth for ALAC encoding. Defaults to `.bits16`.
    ///   - format: The format for storing snapshot artifacts. Defaults to `.audio`.
    public init(record: Bool = false, strategy: VisualisationStrategy? = nil, autoOpen: Bool = false, bitDepth: AudioBitDepth = .bits16, format: SnapshotFormat = .audio) {
        self.record = record
        self.strategy = strategy
        self.autoOpen = autoOpen
        self.bitDepth = bitDepth
        self.format = format
    }

    /// Called by Swift Testing to set up the test scope.
    public func provideScope(for test: Test, testCase: Test.Case?, performing function: @Sendable () async throws -> Void) async throws {
        try await AudioSnapshotConfiguration.$current.withValue(self) {
            try await function()
        }
    }
}

extension Trait where Self == AudioSnapshotTrait {
    /// Configures audio snapshot testing for a test.
    /// - Parameters:
    ///   - record: Whether to record new snapshots. Defaults to `false`.
    ///   - strategy: The snapshot strategy for failure visualization. Defaults to `nil`.
    ///   - autoOpen: Whether to automatically open visualizations. Defaults to `false`.
    ///   - bitDepth: The bit depth for ALAC encoding. Defaults to `.bits16`.
    ///   - format: The format for storing snapshot artifacts. Defaults to `.audio`.
    /// - Returns: An `AudioSnapshotTrait` configured with the specified options.
    public static func audioSnapshot(
        record: Bool = false,
        strategy: VisualisationStrategy? = nil,
        autoOpen: Bool = false,
        bitDepth: AudioBitDepth = .bits16,
        format: SnapshotFormat = .audio
    ) -> AudioSnapshotTrait {
        AudioSnapshotTrait(record: record, strategy: strategy, autoOpen: autoOpen, bitDepth: bitDepth, format: format)
    }
}

/// Task-local storage for audio snapshot configuration.
public enum AudioSnapshotConfiguration {
    @TaskLocal public static var current: AudioSnapshotTrait?
}
