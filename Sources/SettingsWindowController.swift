import AppKit

/// Actions the management window delegates to the app.
struct SettingsActions {
    let registerShortcut: (Shortcut) -> Bool
    let toggleIcons: () -> Void
    let isHidingIcons: () -> Bool
    let applyVisibility: () -> Void
}

/// The management window shown on launch / relaunch.
final class SettingsWindowController: NSWindowController {
    private let recorder: ShortcutRecorderButton
    private let statusLabel = NSTextField(labelWithString: "")
    private let toggleButton = NSButton(title: "", target: nil, action: nil)
    private let dockCheck = NSButton(checkboxWithTitle: "Dockに表示", target: nil, action: nil)
    private let menuBarCheck = NSButton(checkboxWithTitle: "メニューバーに表示", target: nil, action: nil)
    private let loginCheck = NSButton(checkboxWithTitle: "ログイン時に起動", target: nil, action: nil)
    private let actions: SettingsActions

    init(current: Shortcut, actions: SettingsActions) {
        self.recorder = ShortcutRecorderButton(shortcut: current)
        self.actions = actions
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 400, height: 260),
                              styleMask: [.titled, .closable], backing: .buffered, defer: false)
        window.title = "HiddenDesktop"
        window.isReleasedWhenClosed = false
        super.init(window: window)
        buildContent(in: window)
        recorder.onChange = { [weak self] shortcut in self?.apply(shortcut) }
        refresh()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    private func buildContent(in window: NSWindow) {
        toggleButton.target = self
        toggleButton.action = #selector(toggleTapped)
        toggleButton.bezelStyle = .rounded
        dockCheck.target = self
        dockCheck.action = #selector(visibilityChanged)
        menuBarCheck.target = self
        menuBarCheck.action = #selector(visibilityChanged)
        loginCheck.target = self
        loginCheck.action = #selector(loginChanged)
        statusLabel.textColor = .secondaryLabelColor
        statusLabel.font = .systemFont(ofSize: 11)
        recorder.widthAnchor.constraint(equalToConstant: 160).isActive = true

        let shortcutRow = NSStackView(views: [NSTextField(labelWithString: "切り替えショートカット:"), recorder])
        shortcutRow.spacing = 8
        let note = NSTextField(wrappingLabelWithString: "両方オフでもショートカットは有効です。もう一度アプリを起動するとこの画面が開きます。")
        note.font = .systemFont(ofSize: 11)
        note.textColor = .secondaryLabelColor

        let stack = NSStackView(views: [toggleButton, shortcutRow, statusLabel, dockCheck, menuBarCheck, loginCheck, note])
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 10
        stack.translatesAutoresizingMaskIntoConstraints = false
        let content = window.contentView!
        content.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 20),
            stack.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -20),
            stack.topAnchor.constraint(equalTo: content.topAnchor, constant: 20),
        ])
    }

    /// Syncs controls with current state.
    func refresh() {
        toggleButton.title = actions.isHidingIcons() ? "アイコンを表示する" : "アイコンを隠す"
        dockCheck.state = Preferences.showInDock ? .on : .off
        menuBarCheck.state = Preferences.showInMenuBar ? .on : .off
        loginCheck.state = LoginItem.isEnabled ? .on : .off
    }

    @objc private func loginChanged() {
        do {
            try LoginItem.setEnabled(loginCheck.state == .on)
            statusLabel.stringValue = ""
        } catch {
            statusLabel.stringValue = "ログイン時起動の設定に失敗しました: \(error.localizedDescription)"
        }
        loginCheck.state = LoginItem.isEnabled ? .on : .off
    }

    @objc private func toggleTapped() {
        actions.toggleIcons()
        refresh()
    }

    @objc private func visibilityChanged() {
        Preferences.showInDock = dockCheck.state == .on
        Preferences.showInMenuBar = menuBarCheck.state == .on
        actions.applyVisibility()
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }

    private func apply(_ shortcut: Shortcut) {
        guard actions.registerShortcut(shortcut) else {
            statusLabel.stringValue = "このショートカットは使用できません。別のキーを試してください。"
            return
        }
        do {
            try ShortcutStore.save(shortcut)
            statusLabel.stringValue = "保存しました: \(shortcut.displayString)"
        } catch {
            statusLabel.stringValue = "保存に失敗しました: \(error.localizedDescription)"
        }
    }

    func present() {
        refresh()
        NSApp.activate(ignoringOtherApps: true)
        if window?.isVisible != true { window?.center() }
        showWindow(nil)
        window?.makeKeyAndOrderFront(nil)
    }
}
