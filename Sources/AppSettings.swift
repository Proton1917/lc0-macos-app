import AppKit
import Combine

enum AppearanceMode: String, CaseIterable {
    case system
    case light
    case dark

    var label: String {
        switch self {
        case .system: return "跟随系统"
        case .light: return "浅色"
        case .dark: return "深色"
        }
    }
}

final class AppSettings: ObservableObject {
    @Published var appearance: AppearanceMode

    init() {
        let raw = UserDefaults.standard.string(forKey: "appearance_mode") ?? AppearanceMode.system.rawValue
        self.appearance = AppearanceMode(rawValue: raw) ?? .system
    }

    func setAppearance(_ mode: AppearanceMode) {
        appearance = mode
        UserDefaults.standard.set(mode.rawValue, forKey: "appearance_mode")
        applyAppearance()
    }

    func applyAppearance() {
        switch appearance {
        case .system:
            NSApp.appearance = nil
        case .light:
            NSApp.appearance = NSAppearance(named: .aqua)
        case .dark:
            NSApp.appearance = NSAppearance(named: .darkAqua)
        }

        // Update theme
        let isDark: Bool
        if appearance == .system {
            let effectiveAppearance = NSApp.effectiveAppearance
            isDark = effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
        } else {
            isDark = appearance == .dark
        }
        Theme.shared.isDark = isDark
    }
}
