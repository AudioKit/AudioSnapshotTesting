import AVFAudio
import Foundation
import SwiftUI
import Testing

#if os(macOS)
import AppKit
#endif

/// Asserts that an audio buffer matches a recorded snapshot.
///
/// - Parameters:
///   - buffer: The audio buffer to snapshot.
///   - name: The name for the snapshot file (without extension).
///   - sourceLocation: The source location (automatically captured).
public func assertAudioSnapshot(
    of buffer: AVAudioPCMBuffer,
    named name: String,
    sourceLocation: SourceLocation = #_sourceLocation
) async {
    await assertAudioSnapshot(
        of: [buffer],
        named: name,
        sourceLocation: sourceLocation
    )
}

/// Asserts that multiple audio buffers match recorded snapshots.
///
/// - Parameters:
///   - buffers: The audio buffers to snapshot.
///   - name: The name for the snapshot file (without extension).
///   - sourceLocation: The source location (automatically captured).
public func assertAudioSnapshot(
    of buffers: [AVAudioPCMBuffer],
    named name: String,
    sourceLocation: SourceLocation = #_sourceLocation
) async {
    let trait = AudioSnapshotConfiguration.current ?? AudioSnapshotTrait()

    do {
        try await performSnapshot(
            buffers: buffers,
            trait: trait,
            name: name,
            sourceLocation: sourceLocation
        )
    } catch {
        Issue.record("Snapshot error: \(error.localizedDescription)", sourceLocation: sourceLocation)
    }
}

private struct SnapshotContext {
    let directory: URL
    let sourceLocation: SourceLocation
    let name: String
    let trait: AudioSnapshotTrait

    init(
        name: String,
        trait: AudioSnapshotTrait,
        sourceLocation: SourceLocation
    ) {
        self.directory = SnapshotFileManager.snapshotDirectory(filePath: sourceLocation._filePath)
        self.sourceLocation = sourceLocation
        self.name = name
        self.trait = trait
    }

    func snapshotPath(index: Int, count: Int) -> URL {
        let suffix = count > 1 ? ".\(index + 1)" : ""
        let ext: String
        switch trait.format {
        case .audio:
            ext = "caf"
        case .checksum:
            ext = "md5"
        }
        let fileName = "\(name)\(suffix).\(ext)"
        return SnapshotFileManager.snapshotPath(directory: directory, fileName: fileName)
    }

    func temporaryAudioPath(index: Int, count: Int, label: String? = nil) -> URL {
        let suffix = count > 1 ? ".\(index + 1)" : ""
        let labelSuffix = label.map { ".\($0)" } ?? ""
        let fileName = "\(name)\(suffix)\(labelSuffix).caf"
        return SnapshotFileManager.temporaryFilePath(fileName: fileName)
    }

    func visualizationPath() -> URL {
        SnapshotFileManager.temporaryFilePath(fileName: "\(name).png")
    }
}

private func performSnapshot(
    buffers: [AVAudioPCMBuffer],
    trait: AudioSnapshotTrait,
    name: String,
    sourceLocation: SourceLocation
) async throws {
    guard !buffers.isEmpty else { return }

    let context = SnapshotContext(
        name: name,
        trait: trait,
        sourceLocation: sourceLocation
    )

    let missingSnapshots = findMissingSnapshots(buffers: buffers, context: context)
    let shouldRecord = trait.record || !missingSnapshots.isEmpty

    if shouldRecord {
        try await recordSnapshots(
            buffers: buffers,
            context: context,
            explicit: trait.record,
            missingIndices: missingSnapshots
        )
    } else {
        try await verifySnapshots(buffers: buffers, context: context)
    }
}

private func findMissingSnapshots(buffers: [AVAudioPCMBuffer], context: SnapshotContext) -> [Int] {
    var missing: [Int] = []
    for (index, _) in buffers.enumerated() {
        let path = context.snapshotPath(index: index, count: buffers.count)
        if !SnapshotFileManager.fileExists(at: path) {
            missing.append(index)
        }
    }
    return missing
}

private func recordSnapshots(
    buffers: [AVAudioPCMBuffer],
    context: SnapshotContext,
    explicit: Bool,
    missingIndices: [Int]
) async throws {
    try SnapshotFileManager.createDirectoryIfNeeded(context.directory)

    let bufferCount = buffers.count
    let indicesToRecord = explicit ? Array(buffers.indices) : missingIndices

    for index in indicesToRecord {
        let path = context.snapshotPath(index: index, count: bufferCount)
        switch context.trait.format {
        case .audio:
            try AudioFileWriter.write(buffer: buffers[index], to: path, bitDepth: context.trait.bitDepth)
        case .checksum:
            let tempPath = context.temporaryAudioPath(index: index, count: bufferCount)
            try AudioFileWriter.write(buffer: buffers[index], to: tempPath, bitDepth: context.trait.bitDepth)
            let checksum = try AudioChecksumWriter.computeChecksum(of: tempPath)
            try AudioChecksumWriter.writeChecksum(checksum, to: path)
        }
    }

    var message: String
    if explicit {
        message = "Recorded snapshot(s). Re-run with record: false to verify."
    } else {
        message = bufferCount > 1
            ? "Recorded missing snapshot(s) for buffer(s): \(missingIndices.map { $0 + 1 }.map(String.init).joined(separator: ", ")). Re-run to verify."
            : "No reference snapshot found. Recorded new snapshot. Re-run to verify."
    }

    if let strategy = context.trait.strategy {
        let visualizationMessage = try await generateVisualization(
            buffers: buffers,
            strategy: strategy,
            context: context
        )
        message += visualizationMessage
    }
    Issue.record(Comment(rawValue: message), sourceLocation: context.sourceLocation)
}

private func verifySnapshots(buffers: [AVAudioPCMBuffer], context: SnapshotContext) async throws {
    let diffs = try compareSnapshots(buffers: buffers, context: context)
    guard !diffs.isEmpty else { return }

    let message = try await buildFailureMessage(
        buffers: buffers,
        diffs: diffs,
        context: context
    )
    Issue.record(Comment(rawValue: message), sourceLocation: context.sourceLocation)
}

private func compareSnapshots(buffers: [AVAudioPCMBuffer], context: SnapshotContext) throws -> [(index: Int, message: String)] {
    var diffs: [(index: Int, message: String)] = []

    for (index, buffer) in buffers.enumerated() {
        let path = context.snapshotPath(index: index, count: buffers.count)
        switch context.trait.format {
        case .audio:
            if let diffMessage = try AudioDataComparator.compare(expectedURL: path, actual: buffer, bitDepth: context.trait.bitDepth) {
                diffs.append((index, diffMessage))
            }
        case .checksum:
            let tempPath = context.temporaryAudioPath(index: index, count: buffers.count)
            try AudioFileWriter.write(buffer: buffer, to: tempPath, bitDepth: context.trait.bitDepth)
            let actualChecksum = try AudioChecksumWriter.computeChecksum(of: tempPath)
            let expectedChecksum = try AudioChecksumWriter.readChecksum(from: path)
            if actualChecksum != expectedChecksum {
                diffs.append((index, "Checksum mismatch: expected \(expectedChecksum), got \(actualChecksum)"))
            }
        }
    }

    return diffs
}

private func buildFailureMessage(
    buffers: [AVAudioPCMBuffer],
    diffs: [(index: Int, message: String)],
    context: SnapshotContext
) async throws -> String {
    let bufferCount = buffers.count
    var message = bufferCount > 1 ? "Audio snapshots differ." : diffs[0].message

    if bufferCount > 1 {
        for diff in diffs {
            message += "\nBuffer \(diff.index + 1): \(diff.message)"
        }
    }

    for diff in diffs {
        let buffer = buffers[diff.index]
        let path = context.temporaryAudioPath(index: diff.index, count: bufferCount, label: "actual")
        try AudioFileWriter.write(buffer: buffer, to: path, bitDepth: context.trait.bitDepth)
        Attachment.record(
            try Data(contentsOf: path),
            named: path.lastPathComponent,
            sourceLocation: context.sourceLocation
        )
        message += "\nActual audio: file://\(path.path)"
    }

    if let strategy = context.trait.strategy {
        let visualizationMessage = try await generateVisualization(
            buffers: buffers,
            strategy: strategy,
            context: context
        )
        message += "\nFailure visualization:" + visualizationMessage
    }

    return message
}

private func generateVisualization(
    buffers: [AVAudioPCMBuffer],
    strategy: VisualisationStrategy,
    context: SnapshotContext
) async throws -> String {
    let visualData = try await VisualizationGenerator.generateImage(for: buffers, strategy: strategy)
    let tempPath = context.visualizationPath()
    try SnapshotFileManager.writeFile(visualData, to: tempPath)
    Attachment.record(visualData, named: "\(context.name).png", sourceLocation: context.sourceLocation)

    #if os(macOS)
    // During developemnt, it is useful to auto open
    // generated file for easy inspection
    if context.trait.autoOpen {
        NSWorkspace.shared.open(tempPath)
    }
    #endif

    return " file://\(tempPath.path)"
}
