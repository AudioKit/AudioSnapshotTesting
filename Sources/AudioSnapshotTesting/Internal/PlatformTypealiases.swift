import SwiftUI

#if os(macOS)
public typealias PlatformImage = NSImage
typealias PlatformView = NSView
typealias PlatformColor = NSColor
typealias PlatformHostingView = NSHostingView
#elseif os(iOS)
public typealias PlatformImage = UIImage
typealias PlatformView = UIView
typealias PlatformColor = UIColor
typealias PlatformHostingView = _UIHostingView
#endif
