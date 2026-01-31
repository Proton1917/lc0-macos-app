import AppKit
import Combine

@main
struct AppMain {
    static let delegate = AppDelegate()

    static func main() {
        let app = NSApplication.shared
        app.delegate = delegate
        app.setActivationPolicy(.regular)
        app.activate(ignoringOtherApps: true)
        app.run()
    }
}

class AppDelegate: NSObject, NSApplicationDelegate {
    var mainWindowController: MainWindowController?
    var viewModel: GameViewModel?
    var settings: AppSettings?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSLog("applicationDidFinishLaunching called")

        // 初始化 ViewModel 和 Settings（在主线程上）
        Task { @MainActor in
            self.viewModel = GameViewModel()
            self.settings = AppSettings()

            self.settings?.applyAppearance()
            self.setupMainMenu()

            print("Creating MainWindowController...")
            self.mainWindowController = MainWindowController(viewModel: self.viewModel!, settings: self.settings!)
            print("MainWindowController created, window: \(String(describing: self.mainWindowController?.window))")

            if let window = self.mainWindowController?.window {
                print("Window frame: \(window.frame)")
                window.makeKeyAndOrderFront(nil)
                print("makeKeyAndOrderFront called")
            } else {
                print("ERROR: window is nil!")
            }

            NSApp.activate(ignoringOtherApps: true)
            print("App activated")

            self.viewModel?.startEngineIfNeeded()
        }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        return true
    }

    private func setupMainMenu() {
        let mainMenu = NSMenu()

        // Application menu
        let appMenuItem = NSMenuItem()
        mainMenu.addItem(appMenuItem)
        let appMenu = NSMenu()
        appMenu.addItem(withTitle: "关于 Lc0 Chess", action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)), keyEquivalent: "")
        appMenu.addItem(NSMenuItem.separator())
        appMenu.addItem(withTitle: "退出 Lc0 Chess", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        appMenuItem.submenu = appMenu

        // Edit menu
        let editMenuItem = NSMenuItem()
        mainMenu.addItem(editMenuItem)
        let editMenu = NSMenu(title: "编辑")
        let undoItem = NSMenuItem(title: "悔棋", action: #selector(undoMove(_:)), keyEquivalent: "z")
        undoItem.keyEquivalentModifierMask = .command
        editMenu.addItem(undoItem)
        editMenuItem.submenu = editMenu

        // Game menu
        let gameMenuItem = NSMenuItem()
        mainMenu.addItem(gameMenuItem)
        let gameMenu = NSMenu(title: "游戏")
        gameMenu.addItem(withTitle: "悔棋", action: #selector(undoMove(_:)), keyEquivalent: "")
        gameMenu.addItem(withTitle: "重新开始", action: #selector(resetGame(_:)), keyEquivalent: "n")
        gameMenu.addItem(withTitle: "翻转棋盘", action: #selector(flipBoard(_:)), keyEquivalent: "f")
        gameMenuItem.submenu = gameMenu

        // Window menu
        let windowMenuItem = NSMenuItem()
        mainMenu.addItem(windowMenuItem)
        let windowMenu = NSMenu(title: "窗口")
        windowMenu.addItem(withTitle: "最小化", action: #selector(NSWindow.miniaturize(_:)), keyEquivalent: "m")
        windowMenu.addItem(withTitle: "缩放", action: #selector(NSWindow.zoom(_:)), keyEquivalent: "")
        windowMenuItem.submenu = windowMenu

        NSApplication.shared.mainMenu = mainMenu
    }

    @objc func undoMove(_ sender: Any?) {
        Task { @MainActor in
            viewModel?.undoMove()
        }
    }

    @objc func resetGame(_ sender: Any?) {
        Task { @MainActor in
            viewModel?.resetGame()
        }
    }

    @objc func flipBoard(_ sender: Any?) {
        Task { @MainActor in
            viewModel?.flipBoard()
        }
    }
}
