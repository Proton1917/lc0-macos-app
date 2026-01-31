import AppKit
import Combine

class MainWindowController: NSWindowController {
    private let viewModel: GameViewModel
    private let settings: AppSettings

    init(viewModel: GameViewModel, settings: AppSettings) {
        self.viewModel = viewModel
        self.settings = settings

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 1200, height: 800),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.minSize = NSSize(width: 760, height: 760)
        window.title = "Lc0 Chess"
        window.center()

        super.init(window: window)

        let mainViewController = MainViewController(viewModel: viewModel, settings: settings)
        window.contentViewController = mainViewController
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}
