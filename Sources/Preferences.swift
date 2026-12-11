import Foundation

/// Persisted app visibility preferences.
enum Preferences {
    private static let dockKey = "showInDock"
    private static let menuBarKey = "showInMenuBar"

    static func registerDefaults() {
        UserDefaults.standard.register(defaults: [dockKey: false, menuBarKey: true])
    }

    static var showInDock: Bool {
        get { UserDefaults.standard.bool(forKey: dockKey) }
        set { UserDefaults.standard.set(newValue, forKey: dockKey) }
    }

    static var showInMenuBar: Bool {
        get { UserDefaults.standard.bool(forKey: menuBarKey) }
        set { UserDefaults.standard.set(newValue, forKey: menuBarKey) }
    }
}
