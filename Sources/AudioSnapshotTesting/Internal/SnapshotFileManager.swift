import Foundation

/// Manages file I/O operations for audio snapshots.
enum SnapshotFileManager {
    /// Calculates the snapshot directory path based on the test file location.
    /// - Parameter filePath: The full file path to the test file.
    /// - Returns: The URL to the snapshot directory.
    static func snapshotDirectory(filePath: String) -> URL {
        let fileURL = URL(fileURLWithPath: filePath)
        let fileName = fileURL.deletingPathExtension().lastPathComponent
        let testFileDirectory = fileURL.deletingLastPathComponent()

        // Create __AudioSnapshots__/{TestFileName}/ path
        return testFileDirectory
            .appendingPathComponent("__AudioSnapshots__")
            .appendingPathComponent(fileName)
    }

    /// Returns the full path to a snapshot file.
    /// - Parameters:
    ///   - directory: The snapshot directory URL.
    ///   - fileName: The snapshot file name.
    /// - Returns: The full URL to the snapshot file.
    static func snapshotPath(directory: URL, fileName: String) -> URL {
        directory.appendingPathComponent(fileName)
    }

    /// Creates the snapshot directory if it doesn't exist.
    /// - Parameter directory: The directory URL to create.
    static func createDirectoryIfNeeded(_ directory: URL) throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    }

    /// Checks if a file exists at the given path.
    /// - Parameter path: The file URL to check.
    /// - Returns: `true` if the file exists.
    static func fileExists(at path: URL) -> Bool {
        FileManager.default.fileExists(atPath: path.path)
    }

    /// Reads data from a file.
    /// - Parameter path: The file URL to read.
    /// - Returns: The file contents as `Data`.
    static func readFile(at path: URL) throws -> Data {
        try Data(contentsOf: path)
    }

    /// Writes data to a file.
    /// - Parameters:
    ///   - data: The data to write.
    ///   - path: The file URL to write to.
    static func writeFile(_ data: Data, to path: URL) throws {
        try data.write(to: path)
    }

    /// Generates a temporary file path for failure visualization.
    /// - Parameter fileName: The file name including extension.
    /// - Returns: A URL in the temporary directory.
    static func temporaryFilePath(fileName: String) -> URL {
        URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent(fileName)
    }
}
