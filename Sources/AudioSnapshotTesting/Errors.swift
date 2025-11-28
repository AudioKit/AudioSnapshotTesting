import Foundation

/// Error type for audio data comparison operations.
enum AudioComparisonError: Error {
    case bufferCreationFailed
    case formatCreationFailed
    case converterCreationFailed
}

extension AudioComparisonError: LocalizedError {
    var errorDescription: String? {
        switch self {
        case .bufferCreationFailed:
            return "Failed to create audio buffer"
        case .formatCreationFailed:
            return "Failed to create audio format"
        case .converterCreationFailed:
            return "Failed to create audio converter"
        }
    }
}

/// Error type for visualization generation operations.
enum VisualizationError: Error {
    case renderingFailed
    case noBuffers
    case invalidDimensions(width: Int, height: Int)
    case dimensionsTooLarge(width: Int, height: Int, max: Int)
    case rendererFailed(reason: String)
}

extension VisualizationError: LocalizedError {
    var errorDescription: String? {
        switch self {
        case .renderingFailed:
            return "Failed to render visualization"
        case .noBuffers:
            return "No audio buffers provided for visualization"
        case .invalidDimensions(let width, let height):
            return "Invalid visualization dimensions: \(width)×\(height) (must be greater than 0)"
        case .dimensionsTooLarge(let width, let height, let max):
            return "Visualization dimensions too large: \(width)×\(height) (maximum: \(max)×\(max))"
        case .rendererFailed(let reason):
            return "Visualization rendering failed: \(reason)"
        }
    }
}
