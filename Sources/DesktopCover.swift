import AppKit

/// Covers each screen's desktop icons with the current wallpaper.
/// The windows sit just above the desktop-icon layer, so normal windows stay on top.
final class DesktopCover {
    private var windows: [NSWindow] = []
    private(set) var isCovering = false

    func show() {
        hide()
        windows = NSScreen.screens.map(makeWindow(for:))
        windows.forEach { $0.orderFrontRegardless() }
        isCovering = true
    }

    func hide() {
        windows.forEach { $0.orderOut(nil) }
        windows.removeAll()
        isCovering = false
    }

    /// Rebuild after display or wallpaper changes while active.
    func refresh() {
        if isCovering { show() }
    }

    private func makeWindow(for screen: NSScreen) -> NSWindow {
        let window = NSWindow(contentRect: screen.frame, styleMask: .borderless,
                              backing: .buffered, defer: false, screen: screen)
        window.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopIconWindow)) + 1)
        window.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle, .fullScreenAuxiliary]
        window.isOpaque = true
        window.hasShadow = false
        window.isReleasedWhenClosed = false
        window.backgroundColor = Self.fillColor(for: screen)
        window.setFrame(screen.frame, display: true)
        window.contentView = WallpaperView(frame: CGRect(origin: .zero, size: screen.frame.size),
                                           image: Self.wallpaperImage(for: screen),
                                           scaling: Self.scaling(for: screen))
        return window
    }

    private static func wallpaperImage(for screen: NSScreen) -> NSImage? {
        guard let url = NSWorkspace.shared.desktopImageURL(for: screen) else { return nil }
        var isDirectory: ObjCBool = false
        FileManager.default.fileExists(atPath: url.path, isDirectory: &isDirectory)
        guard isDirectory.boolValue else { return NSImage(contentsOf: url) }
        let files = (try? FileManager.default.contentsOfDirectory(at: url, includingPropertiesForKeys: nil)) ?? []
        let first = files.sorted { $0.path < $1.path }.first { NSImage(contentsOf: $0) != nil }
        return first.flatMap { NSImage(contentsOf: $0) }
    }

    private static func fillColor(for screen: NSScreen) -> NSColor {
        let options = NSWorkspace.shared.desktopImageOptions(for: screen)
        return (options?[.fillColor] as? NSColor) ?? .black
    }

    private static func scaling(for screen: NSScreen) -> NSImageScaling {
        let options = NSWorkspace.shared.desktopImageOptions(for: screen)
        guard let raw = options?[.imageScaling] as? UInt, let value = NSImageScaling(rawValue: raw) else {
            return .scaleProportionallyUpOrDown
        }
        return value
    }
}

/// Draws the wallpaper aspect-filled (or per the user's scaling setting).
private final class WallpaperView: NSView {
    private let image: NSImage?
    private let scaling: NSImageScaling

    init(frame: CGRect, image: NSImage?, scaling: NSImageScaling) {
        self.image = image
        self.scaling = scaling
        super.init(frame: frame)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    override func draw(_ dirtyRect: NSRect) {
        guard let image, image.size.width > 0, image.size.height > 0 else { return }
        let target = Self.targetRect(imageSize: image.size, bounds: bounds, scaling: scaling)
        image.draw(in: target, from: .zero, operation: .sourceOver, fraction: 1)
    }

    private static func targetRect(imageSize: CGSize, bounds: CGRect, scaling: NSImageScaling) -> CGRect {
        switch scaling {
        case .scaleAxesIndependently:
            return bounds
        case .scaleNone:
            return CGRect(x: bounds.midX - imageSize.width / 2, y: bounds.midY - imageSize.height / 2,
                          width: imageSize.width, height: imageSize.height)
        default:
            let ratio = max(bounds.width / imageSize.width, bounds.height / imageSize.height)
            let size = CGSize(width: imageSize.width * ratio, height: imageSize.height * ratio)
            return CGRect(x: bounds.midX - size.width / 2, y: bounds.midY - size.height / 2,
                          width: size.width, height: size.height)
        }
    }
}
