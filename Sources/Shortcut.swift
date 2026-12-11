import AppKit
import Carbon.HIToolbox

/// A global keyboard shortcut (key code + Carbon modifier mask + display label).
struct Shortcut: Codable, Equatable {
    let keyCode: UInt32
    let carbonModifiers: UInt32
    let keyLabel: String

    static let defaultShortcut = Shortcut(
        keyCode: UInt32(kVK_ANSI_H),
        carbonModifiers: UInt32(cmdKey | optionKey | controlKey),
        keyLabel: "H"
    )

    var displayString: String {
        var text = ""
        if carbonModifiers & UInt32(controlKey) != 0 { text += "⌃" }
        if carbonModifiers & UInt32(optionKey) != 0 { text += "⌥" }
        if carbonModifiers & UInt32(shiftKey) != 0 { text += "⇧" }
        if carbonModifiers & UInt32(cmdKey) != 0 { text += "⌘" }
        return text + keyLabel
    }

    static func carbonModifiers(from flags: NSEvent.ModifierFlags) -> UInt32 {
        var mask: UInt32 = 0
        if flags.contains(.command) { mask |= UInt32(cmdKey) }
        if flags.contains(.option) { mask |= UInt32(optionKey) }
        if flags.contains(.control) { mask |= UInt32(controlKey) }
        if flags.contains(.shift) { mask |= UInt32(shiftKey) }
        return mask
    }

    private static let specialKeyLabels: [Int: String] = [
        kVK_Space: "Space", kVK_Return: "↩", kVK_Tab: "⇥", kVK_Delete: "⌫",
        kVK_LeftArrow: "←", kVK_RightArrow: "→", kVK_UpArrow: "↑", kVK_DownArrow: "↓",
        kVK_F1: "F1", kVK_F2: "F2", kVK_F3: "F3", kVK_F4: "F4", kVK_F5: "F5", kVK_F6: "F6",
        kVK_F7: "F7", kVK_F8: "F8", kVK_F9: "F9", kVK_F10: "F10", kVK_F11: "F11", kVK_F12: "F12",
    ]

    /// Builds a shortcut from a key-down event; returns nil when no modifier is held.
    static func from(event: NSEvent) -> Shortcut? {
        let modifiers = carbonModifiers(from: event.modifierFlags.intersection(.deviceIndependentFlagsMask))
        guard modifiers != 0 else { return nil }
        let code = Int(event.keyCode)
        let label = specialKeyLabels[code]
            ?? (event.charactersIgnoringModifiers?.uppercased() ?? "?")
        return Shortcut(keyCode: UInt32(code), carbonModifiers: modifiers, keyLabel: label)
    }
}

enum ShortcutStore {
    private static let key = "toggleShortcut"

    static func load() -> Shortcut {
        guard let data = UserDefaults.standard.data(forKey: key),
              let shortcut = try? JSONDecoder().decode(Shortcut.self, from: data) else {
            return .defaultShortcut
        }
        return shortcut
    }

    static func save(_ shortcut: Shortcut) throws {
        let data = try JSONEncoder().encode(shortcut)
        UserDefaults.standard.set(data, forKey: key)
    }
}
