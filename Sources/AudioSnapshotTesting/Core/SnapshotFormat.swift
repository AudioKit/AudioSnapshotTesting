/// The format used for storing audio snapshot artifacts.
public enum SnapshotFormat: Sendable {
    /// Full ALAC-encoded .caf audio file (current behavior).
    case audio
    /// Lightweight MD5 checksum stored in a .md5 text file.
    case checksum
}
