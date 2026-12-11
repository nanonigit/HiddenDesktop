import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    private let cover = DesktopCover()
    private var statusItem: NSStatusItem!
    private var menu: NSMenu!
    private var toggleItem: NSMenuItem!
    private var hotKey: HotKeyManager!
    private var settings: SettingsWindowController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        Preferences.registerDefaults()
        hotKey = HotKeyManager { [weak self] in self?.toggle() }
        if !hotKey.register(ShortcutStore.load()) {
            NSLog("Failed to register saved shortcut; open Settings to choose another.")
        }
        setupStatusItem()
        applyVisibility()
        let center = NotificationCenter.default
        center.addObserver(forName: NSApplication.didChangeScreenParametersNotification,
                           object: nil, queue: .main) { [weak self] _ in self?.cover.refresh() }
        NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.activeSpaceDidChangeNotification,
            object: nil, queue: .main) { [weak self] _ in self?.cover.refresh() }
        if !Self.wasLaunchedAsLoginItem { openSettings() }
    }

    /// True when the system started the app at login (keeps the window closed then).
    private static var wasLaunchedAsLoginItem: Bool {
        let event = NSAppleEventManager.shared().currentAppleEvent
        return event?.paramDescriptor(forKeyword: AEKeyword(keyAEPropData))?.enumCodeValue
            == OSType(keyAELaunchedAsLogInItem)
    }

    func applicationWillTerminate(_ notification: Notification) { cover.hide() }

    /// Launching again (Launchpad, Spotlight, Dock click) opens the management window.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        openSettings()
        return true
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }

    /// Applies the Dock / menu bar visibility preferences.
    private func applyVisibility() {
        NSApp.setActivationPolicy(Preferences.showInDock ? .regular : .accessory)
        statusItem.isVisible = Preferences.showInMenuBar
        if Preferences.showInDock { NSApp.activate(ignoringOtherApps: true) }
    }

    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        statusItem.button?.image = NSImage(systemSymbolName: "eye.slash", accessibilityDescription: "HiddenDesktop")
        statusItem.button?.target = self
        statusItem.button?.action = #selector(statusItemClicked)
        statusItem.button?.sendAction(on: [.leftMouseUp, .rightMouseUp])

        menu = NSMenu()
        toggleItem = NSMenuItem(title: "", action: #selector(toggle), keyEquivalent: "")
        toggleItem.target = self
        menu.addItem(toggleItem)
        menu.addItem(.separator())
        let settingsItem = NSMenuItem(title: "管理画面を開く…", action: #selector(openSettings), keyEquivalent: ",")
        settingsItem.target = self
        menu.addItem(settingsItem)
        menu.addItem(NSMenuItem(title: "終了", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
        updateToggleTitle()
    }

    /// Left click toggles icons; right click (or ctrl-click) shows the menu.
    @objc private func statusItemClicked() {
        guard let event = NSApp.currentEvent else { return }
        let isMenuClick = event.type == .rightMouseUp || event.modifierFlags.contains(.control)
        if isMenuClick {
            updateToggleTitle()
            statusItem.menu = menu
            statusItem.button?.performClick(nil)
            statusItem.menu = nil
        } else {
            toggle()
        }
    }

    private func updateToggleTitle() {
        toggleItem.title = cover.isCovering ? "アイコンを表示" : "アイコンを隠す"
    }

    @objc private func toggle() {
        if cover.isCovering { cover.hide() } else { cover.show() }
        updateToggleTitle()
        settings?.refresh()
    }

    @objc private func openSettings() {
        let controller = settings ?? SettingsWindowController(
            current: ShortcutStore.load(),
            actions: SettingsActions(
                registerShortcut: { [weak self] in self?.hotKey.register($0) ?? false },
                toggleIcons: { [weak self] in self?.toggle() },
                isHidingIcons: { [weak self] in self?.cover.isCovering ?? false },
                applyVisibility: { [weak self] in self?.applyVisibility() }))
        settings = controller
        controller.present()
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
