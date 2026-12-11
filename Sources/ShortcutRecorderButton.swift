import AppKit
import Carbon.HIToolbox

/// Button that records a new shortcut when clicked. Esc cancels; modifiers are required.
final class ShortcutRecorderButton: NSButton {
    var onChange: ((Shortcut) -> Void)?
    private var monitor: Any?
    private(set) var shortcut: Shortcut {
        didSet { updateTitle() }
    }

    init(shortcut: Shortcut) {
        self.shortcut = shortcut
        super.init(frame: .zero)
        bezelStyle = .rounded
        target = self
        action = #selector(beginRecording)
        updateTitle()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    deinit { stopRecording() }

    func setShortcut(_ newValue: Shortcut) { shortcut = newValue }

    @objc private func beginRecording() {
        stopRecording()
        title = "キーを入力… (Escで取消)"
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            self?.handle(event)
            return nil
        }
    }

    private func handle(_ event: NSEvent) {
        if Int(event.keyCode) == kVK_Escape {
            stopRecording()
            updateTitle()
            return
        }
        guard let captured = Shortcut.from(event: event) else {
            NSSound.beep()
            return
        }
        stopRecording()
        shortcut = captured
        onChange?(captured)
    }

    private func stopRecording() {
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
    }

    private func updateTitle() { title = shortcut.displayString }
}
