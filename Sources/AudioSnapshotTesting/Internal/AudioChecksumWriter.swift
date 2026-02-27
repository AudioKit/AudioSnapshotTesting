import CryptoKit
import Foundation

/// Handles MD5 checksum computation and file I/O for checksum-based snapshots.
enum AudioChecksumWriter {
    /// Computes the MD5 checksum of a file at the given URL.
    /// - Parameter url: The file URL to hash.
    /// - Returns: A 32-character lowercase hex string.
    static func computeChecksum(of url: URL) throws -> String {
        let data = try Data(contentsOf: url)
        let digest = Insecure.MD5.hash(data: data)
        return digest.map { String(format: "%02x", $0) }.joined()
    }

    /// Writes a checksum string to a `.md5` file.
    /// - Parameters:
    ///   - checksum: The 32-character hex checksum string.
    ///   - url: The destination file URL.
    static func writeChecksum(_ checksum: String, to url: URL) throws {
        try checksum.write(to: url, atomically: true, encoding: .utf8)
    }

    /// Reads a checksum string from a `.md5` file.
    /// - Parameter url: The file URL to read from.
    /// - Returns: The checksum string (trimmed of whitespace).
    static func readChecksum(from url: URL) throws -> String {
        try String(contentsOf: url, encoding: .utf8).trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
