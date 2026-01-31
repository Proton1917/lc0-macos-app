import AppKit

extension NSColor {
    convenience init(hex: Int, alpha: CGFloat = 1.0) {
        let r = CGFloat((hex >> 16) & 0xFF) / 255.0
        let g = CGFloat((hex >> 8) & 0xFF) / 255.0
        let b = CGFloat(hex & 0xFF) / 255.0
        self.init(srgbRed: r, green: g, blue: b, alpha: alpha)
    }
}

struct ThemePalette {
    let appBackground: NSColor
    let appBackground2: NSColor
    let surface: NSColor
    let surfaceElevated: NSColor
    let border: NSColor
    let textPrimary: NSColor
    let textSecondary: NSColor
    let textMuted: NSColor
    let accent: NSColor
    let accentSoft: NSColor
    let warning: NSColor
    let danger: NSColor
    let boardLight: NSColor
    let boardDark: NSColor
    let boardFrame: NSColor
    let highlightGreen: NSColor
    let highlightRed: NSColor
    let highlightBlue: NSColor
}

class Theme {
    static let shared = Theme()

    private var _isDark: Bool = false

    var isDark: Bool {
        get { _isDark }
        set {
            _isDark = newValue
            NotificationCenter.default.post(name: .themeDidChange, object: nil)
        }
    }

    var palette: ThemePalette {
        isDark ? darkPalette : lightPalette
    }

    private let lightPalette = ThemePalette(
        appBackground: NSColor(hex: 0xF6F7F5),
        appBackground2: NSColor(hex: 0xE9ECE9),
        surface: NSColor.white,
        surfaceElevated: NSColor(hex: 0xF2F4F2),
        border: NSColor.black.withAlphaComponent(0.08),
        textPrimary: NSColor(hex: 0x0B0F0E),
        textSecondary: NSColor(hex: 0x303634),
        textMuted: NSColor(hex: 0x5A615E),
        accent: NSColor(hex: 0x10A37F),
        accentSoft: NSColor(hex: 0x10A37F, alpha: 0.18),
        warning: NSColor(hex: 0xF5A524, alpha: 0.25),
        danger: NSColor(hex: 0xE5484D, alpha: 0.85),
        boardLight: NSColor(hex: 0xEFE4CF),
        boardDark: NSColor(hex: 0xB8906A),
        boardFrame: NSColor(hex: 0xD7DBD7),
        highlightGreen: NSColor(hex: 0x10A37F),
        highlightRed: NSColor(hex: 0xE5484D, alpha: 0.55),
        highlightBlue: NSColor(hex: 0x10A37F)
    )

    private let darkPalette = ThemePalette(
        appBackground: NSColor(hex: 0x0B0F0E),
        appBackground2: NSColor(hex: 0x141A18),
        surface: NSColor(hex: 0x151A19),
        surfaceElevated: NSColor(hex: 0x1B2221),
        border: NSColor.white.withAlphaComponent(0.08),
        textPrimary: NSColor.white,
        textSecondary: NSColor.white.withAlphaComponent(0.7),
        textMuted: NSColor.white.withAlphaComponent(0.5),
        accent: NSColor(hex: 0x10A37F),
        accentSoft: NSColor(hex: 0x10A37F, alpha: 0.18),
        warning: NSColor(hex: 0xF5A524, alpha: 0.25),
        danger: NSColor(hex: 0xE5484D, alpha: 0.8),
        boardLight: NSColor(hex: 0xE6D9C3),
        boardDark: NSColor(hex: 0xB18762),
        boardFrame: NSColor(hex: 0x0E1413),
        highlightGreen: NSColor(hex: 0x10A37F),
        highlightRed: NSColor(hex: 0xE5484D, alpha: 0.55),
        highlightBlue: NSColor(hex: 0x10A37F)
    )

    func updateFromAppearance() {
        let appearance = NSApp.effectiveAppearance
        let isDarkMode = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
        if isDark != isDarkMode {
            isDark = isDarkMode
        }
    }
}

extension Notification.Name {
    static let themeDidChange = Notification.Name("themeDidChange")
}
