import AppKit
import Combine

struct LayoutConstants {
    static let contentPadding: CGFloat = 20
    static let topPadding: CGFloat = 28
    static let componentSpacing: CGFloat = 12
    static let innerPadding: CGFloat = 16
    static let cornerRadius: CGFloat = 10
    static let borderWidth: CGFloat = 1
    static let controlPanelWidth: CGFloat = 320
    static let splitBreakpoint: CGFloat = 980
}

class MainViewController: NSViewController {
    private let viewModel: GameViewModel
    private let settings: AppSettings
    private var cancellables = Set<AnyCancellable>()

    // UI Components
    private var boardView: ChessBoardView!
    private var topPlayerInfoView: PlayerInfoView!
    private var bottomPlayerInfoView: PlayerInfoView!
    private var aiControlsView: AIControlsView!
    private var setupControlsView: SetupControlsView!
    private var moveEvalView: MoveEvalView!

    // Dialogs
    private var promotionOverlay: PromotionOverlayView?
    private var gameOverOverlay: GameOverOverlayView?

    init(viewModel: GameViewModel, settings: AppSettings) {
        self.viewModel = viewModel
        self.settings = settings
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func loadView() {
        view = NSView(frame: NSRect(x: 0, y: 0, width: 1200, height: 800))
        view.wantsLayer = true
        setupGradientBackground()
        setupSubviews()
        bindViewModel()
    }

    override func viewDidLayout() {
        super.viewDidLayout()
        updateGradientFrame()
    }

    // MARK: - Setup

    private func setupGradientBackground() {
        let gradientLayer = CAGradientLayer()
        let palette = Theme.shared.palette
        gradientLayer.colors = [
            palette.appBackground.cgColor,
            palette.appBackground2.cgColor
        ]
        gradientLayer.startPoint = CGPoint(x: 0, y: 1)
        gradientLayer.endPoint = CGPoint(x: 1, y: 0)
        gradientLayer.frame = view.bounds
        view.layer = gradientLayer
    }

    private func updateGradientFrame() {
        if let gradientLayer = view.layer as? CAGradientLayer {
            gradientLayer.frame = view.bounds
        }
    }

    private func setupSubviews() {
        let padding = LayoutConstants.contentPadding
        let topPadding = LayoutConstants.topPadding
        let spacing = LayoutConstants.componentSpacing
        let controlWidth = LayoutConstants.controlPanelWidth

        // Create components
        boardView = ChessBoardView(viewModel: viewModel)
        topPlayerInfoView = PlayerInfoView(color: .black, viewModel: viewModel)
        bottomPlayerInfoView = PlayerInfoView(color: .white, viewModel: viewModel)
        var useGlass = false
        if #available(macOS 26.0, *) {
            useGlass = true
        }

        aiControlsView = AIControlsView(viewModel: viewModel, usesGlass: useGlass)
        setupControlsView = SetupControlsView(viewModel: viewModel, usesGlass: useGlass)
        moveEvalView = MoveEvalView(viewModel: viewModel, usesGlass: useGlass)

        // Left column - board and player info
        let leftColumn = NSView()
        leftColumn.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(leftColumn)

        topPlayerInfoView.translatesAutoresizingMaskIntoConstraints = false
        bottomPlayerInfoView.translatesAutoresizingMaskIntoConstraints = false
        boardView.translatesAutoresizingMaskIntoConstraints = false

        leftColumn.addSubview(topPlayerInfoView)
        leftColumn.addSubview(boardView)
        leftColumn.addSubview(bottomPlayerInfoView)

        // Right column - controls
        let (rightColumn, rightContent) = makeRightColumnContainer()
        rightColumn.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(rightColumn)

        let aiControlsContainer = wrapInGlassIfAvailable(aiControlsView, cornerRadius: LayoutConstants.cornerRadius)
        let setupControlsContainer = wrapInGlassIfAvailable(setupControlsView, cornerRadius: LayoutConstants.cornerRadius)
        let moveEvalContainer = wrapInGlassIfAvailable(moveEvalView, cornerRadius: LayoutConstants.cornerRadius)

        aiControlsContainer.translatesAutoresizingMaskIntoConstraints = false
        setupControlsContainer.translatesAutoresizingMaskIntoConstraints = false
        moveEvalContainer.translatesAutoresizingMaskIntoConstraints = false

        rightContent.addSubview(aiControlsContainer)
        rightContent.addSubview(setupControlsContainer)
        rightContent.addSubview(moveEvalContainer)

        // Layout constraints
        NSLayoutConstraint.activate([
            // Left column
            leftColumn.topAnchor.constraint(equalTo: view.topAnchor, constant: topPadding),
            leftColumn.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: padding),
            leftColumn.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -padding),

            // Right column
            rightColumn.topAnchor.constraint(equalTo: view.topAnchor, constant: topPadding),
            rightColumn.leadingAnchor.constraint(equalTo: leftColumn.trailingAnchor, constant: spacing),
            rightColumn.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -padding),
            rightColumn.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -padding),
            rightColumn.widthAnchor.constraint(equalToConstant: controlWidth),

            // Top player info
            topPlayerInfoView.topAnchor.constraint(equalTo: leftColumn.topAnchor),
            topPlayerInfoView.leadingAnchor.constraint(equalTo: leftColumn.leadingAnchor),
            topPlayerInfoView.trailingAnchor.constraint(equalTo: leftColumn.trailingAnchor),
            topPlayerInfoView.heightAnchor.constraint(equalToConstant: 56),

            // Board
            boardView.topAnchor.constraint(equalTo: topPlayerInfoView.bottomAnchor, constant: spacing),
            boardView.leadingAnchor.constraint(equalTo: leftColumn.leadingAnchor),
            boardView.trailingAnchor.constraint(equalTo: leftColumn.trailingAnchor),
            boardView.bottomAnchor.constraint(equalTo: bottomPlayerInfoView.topAnchor, constant: -spacing),

            // Bottom player info
            bottomPlayerInfoView.bottomAnchor.constraint(equalTo: leftColumn.bottomAnchor),
            bottomPlayerInfoView.leadingAnchor.constraint(equalTo: leftColumn.leadingAnchor),
            bottomPlayerInfoView.trailingAnchor.constraint(equalTo: leftColumn.trailingAnchor),
            bottomPlayerInfoView.heightAnchor.constraint(equalToConstant: 56),

            // AI controls
            aiControlsContainer.topAnchor.constraint(equalTo: rightContent.topAnchor),
            aiControlsContainer.leadingAnchor.constraint(equalTo: rightContent.leadingAnchor),
            aiControlsContainer.trailingAnchor.constraint(equalTo: rightContent.trailingAnchor),

            // Setup controls
            setupControlsContainer.topAnchor.constraint(equalTo: aiControlsContainer.bottomAnchor, constant: spacing),
            setupControlsContainer.leadingAnchor.constraint(equalTo: rightContent.leadingAnchor),
            setupControlsContainer.trailingAnchor.constraint(equalTo: rightContent.trailingAnchor),

            // Move eval
            moveEvalContainer.topAnchor.constraint(equalTo: setupControlsContainer.bottomAnchor, constant: spacing),
            moveEvalContainer.leadingAnchor.constraint(equalTo: rightContent.leadingAnchor),
            moveEvalContainer.trailingAnchor.constraint(equalTo: rightContent.trailingAnchor),
        ])
    }

    private func makeRightColumnContainer() -> (container: NSView, content: NSView) {
        if #available(macOS 26.0, *) {
            let container = NSGlassEffectContainerView()
            let contentView = NSView()
            contentView.translatesAutoresizingMaskIntoConstraints = false
            container.contentView = contentView
            NSLayoutConstraint.activate([
                contentView.topAnchor.constraint(equalTo: container.topAnchor),
                contentView.leadingAnchor.constraint(equalTo: container.leadingAnchor),
                contentView.trailingAnchor.constraint(equalTo: container.trailingAnchor),
                contentView.bottomAnchor.constraint(equalTo: container.bottomAnchor)
            ])
            return (container, contentView)
        }
        let container = NSView()
        return (container, container)
    }

    private func wrapInGlassIfAvailable(_ content: NSView, cornerRadius: CGFloat) -> NSView {
        if #available(macOS 26.0, *) {
            let glass = NSGlassEffectView()
            glass.cornerRadius = cornerRadius
            glass.contentView = content
            content.translatesAutoresizingMaskIntoConstraints = false
            NSLayoutConstraint.activate([
                content.topAnchor.constraint(equalTo: glass.topAnchor),
                content.leadingAnchor.constraint(equalTo: glass.leadingAnchor),
                content.trailingAnchor.constraint(equalTo: glass.trailingAnchor),
                content.bottomAnchor.constraint(equalTo: glass.bottomAnchor)
            ])
            return glass
        }
        return content
    }

    // MARK: - Bindings

    private func bindViewModel() {
        // Theme changes
        NotificationCenter.default.publisher(for: .themeDidChange)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.updateTheme()
            }
            .store(in: &cancellables)

        // Promotion dialog
        viewModel.$pendingPromotion
            .receive(on: DispatchQueue.main)
            .sink { [weak self] pending in
                if pending != nil {
                    self?.showPromotionDialog()
                } else {
                    self?.hidePromotionDialog()
                }
            }
            .store(in: &cancellables)

        // Game over dialog
        viewModel.$showGameOverDialog
            .receive(on: DispatchQueue.main)
            .sink { [weak self] show in
                if show {
                    self?.showGameOverDialog()
                } else {
                    self?.hideGameOverDialog()
                }
            }
            .store(in: &cancellables)
    }

    private func updateTheme() {
        setupGradientBackground()
        updateGradientFrame()
        view.needsDisplay = true
    }

    // MARK: - Dialogs

    private func showPromotionDialog() {
        guard promotionOverlay == nil else { return }
        let overlay = PromotionOverlayView(viewModel: viewModel)
        overlay.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(overlay)
        NSLayoutConstraint.activate([
            overlay.topAnchor.constraint(equalTo: view.topAnchor),
            overlay.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            overlay.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            overlay.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
        promotionOverlay = overlay
    }

    private func hidePromotionDialog() {
        promotionOverlay?.removeFromSuperview()
        promotionOverlay = nil
    }

    private func showGameOverDialog() {
        guard gameOverOverlay == nil else { return }
        let overlay = GameOverOverlayView(viewModel: viewModel)
        overlay.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(overlay)
        NSLayoutConstraint.activate([
            overlay.topAnchor.constraint(equalTo: view.topAnchor),
            overlay.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            overlay.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            overlay.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
        gameOverOverlay = overlay
    }

    private func hideGameOverDialog() {
        gameOverOverlay?.removeFromSuperview()
        gameOverOverlay = nil
    }
}
