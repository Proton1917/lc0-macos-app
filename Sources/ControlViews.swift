import AppKit
import Combine

// MARK: - PlayerInfoView

class PlayerInfoView: NSView {
    private let color: ChessColor
    private weak var viewModel: GameViewModel?
    private var cancellables = Set<AnyCancellable>()

    private let iconLabel = NSTextField(labelWithString: "")
    private let nameLabel = NSTextField(labelWithString: "")
    private let capturedLabel = NSTextField(labelWithString: "")

    init(color: ChessColor, viewModel: GameViewModel) {
        self.color = color
        self.viewModel = viewModel
        super.init(frame: .zero)
        setupUI()
        setupBindings()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func setupUI() {
        wantsLayer = true
        layer?.cornerRadius = LayoutConstants.cornerRadius

        let palette = Theme.shared.palette

        iconLabel.stringValue = color == .white ? "♔" : "♚"
        iconLabel.font = NSFont.systemFont(ofSize: 24)
        iconLabel.alignment = .center
        iconLabel.isBezeled = false
        iconLabel.drawsBackground = false
        iconLabel.isEditable = false
        iconLabel.isSelectable = false

        nameLabel.stringValue = color == .white ? "白方" : "黑方"
        nameLabel.font = NSFont.systemFont(ofSize: 15, weight: .semibold)
        nameLabel.textColor = palette.textPrimary
        nameLabel.isBezeled = false
        nameLabel.drawsBackground = false
        nameLabel.isEditable = false
        nameLabel.isSelectable = false

        capturedLabel.font = NSFont.systemFont(ofSize: 18)
        capturedLabel.textColor = palette.textSecondary
        capturedLabel.isBezeled = false
        capturedLabel.drawsBackground = false
        capturedLabel.isEditable = false
        capturedLabel.isSelectable = false
        capturedLabel.alignment = .right

        // Icon container
        let iconContainer = NSView()
        iconContainer.wantsLayer = true
        iconContainer.layer?.cornerRadius = 20
        iconContainer.layer?.backgroundColor = palette.surfaceElevated.cgColor

        iconContainer.translatesAutoresizingMaskIntoConstraints = false
        iconLabel.translatesAutoresizingMaskIntoConstraints = false
        nameLabel.translatesAutoresizingMaskIntoConstraints = false
        capturedLabel.translatesAutoresizingMaskIntoConstraints = false

        addSubview(iconContainer)
        iconContainer.addSubview(iconLabel)
        addSubview(nameLabel)
        addSubview(capturedLabel)

        NSLayoutConstraint.activate([
            iconContainer.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 16),
            iconContainer.centerYAnchor.constraint(equalTo: centerYAnchor),
            iconContainer.widthAnchor.constraint(equalToConstant: 40),
            iconContainer.heightAnchor.constraint(equalToConstant: 40),

            iconLabel.centerXAnchor.constraint(equalTo: iconContainer.centerXAnchor),
            iconLabel.centerYAnchor.constraint(equalTo: iconContainer.centerYAnchor),

            nameLabel.leadingAnchor.constraint(equalTo: iconContainer.trailingAnchor, constant: 12),
            nameLabel.centerYAnchor.constraint(equalTo: centerYAnchor),

            capturedLabel.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -16),
            capturedLabel.centerYAnchor.constraint(equalTo: centerYAnchor),
            capturedLabel.leadingAnchor.constraint(greaterThanOrEqualTo: nameLabel.trailingAnchor, constant: 12)
        ])

        updateAppearance()
    }

    private func setupBindings() {
        guard let vm = viewModel else { return }

        vm.$game
            .receive(on: DispatchQueue.main)
            .sink { [weak self] game in
                self?.updateCapturedPieces(game: game)
                self?.updateAppearance()
            }
            .store(in: &cancellables)

        NotificationCenter.default.publisher(for: .themeDidChange)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.updateTheme()
            }
            .store(in: &cancellables)
    }

    private func updateCapturedPieces(game: ChessGame) {
        let captured = game.capturedPieces[color] ?? []
        capturedLabel.stringValue = captured.map { $0.symbol }.joined()
    }

    private func updateAppearance() {
        guard let vm = viewModel else { return }
        let palette = Theme.shared.palette
        let isActive = vm.game.turn == color && !vm.game.gameOver
        layer?.backgroundColor = (isActive ? palette.accentSoft : palette.surfaceElevated).cgColor
        layer?.borderColor = palette.border.cgColor
        layer?.borderWidth = LayoutConstants.borderWidth
    }

    private func updateTheme() {
        let palette = Theme.shared.palette
        nameLabel.textColor = palette.textPrimary
        capturedLabel.textColor = palette.textSecondary
        updateAppearance()
    }
}

// MARK: - AIControlsView

class AIControlsView: NSView {
    private weak var viewModel: GameViewModel?
    private var cancellables = Set<AnyCancellable>()
    private let usesGlass: Bool

    private let enabledToggle = NSSwitch()
    private let selfplayToggle = NSSwitch()
    private let aiMoveButton = NSButton(title: "AI 走一步", target: nil, action: nil)
    private let recommendButton = NSButton(title: "推荐走子", target: nil, action: nil)
    private let statusLabel = NSTextField(wrappingLabelWithString: "")

    init(viewModel: GameViewModel, usesGlass: Bool = false) {
        self.viewModel = viewModel
        self.usesGlass = usesGlass
        super.init(frame: .zero)
        setupUI()
        setupBindings()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func setupUI() {
        wantsLayer = true
        layer?.cornerRadius = LayoutConstants.cornerRadius

        let palette = Theme.shared.palette
        layer?.backgroundColor = usesGlass ? NSColor.clear.cgColor : palette.surfaceElevated.cgColor
        layer?.borderColor = palette.border.cgColor
        layer?.borderWidth = usesGlass ? 0 : LayoutConstants.borderWidth

        // Labels for toggles
        let aiLabel = NSTextField(labelWithString: "AI 对手")
        aiLabel.font = NSFont.systemFont(ofSize: 13)
        aiLabel.textColor = palette.textPrimary

        let selfplayLabel = NSTextField(labelWithString: "自动对弈")
        selfplayLabel.font = NSFont.systemFont(ofSize: 13)
        selfplayLabel.textColor = palette.textPrimary

        // Configure toggles
        enabledToggle.target = self
        enabledToggle.action = #selector(aiEnabledChanged)

        selfplayToggle.target = self
        selfplayToggle.action = #selector(selfplayChanged)

        // Configure buttons
        aiMoveButton.bezelStyle = .rounded
        aiMoveButton.target = self
        aiMoveButton.action = #selector(requestAIMove)

        recommendButton.bezelStyle = .rounded
        recommendButton.target = self
        recommendButton.action = #selector(requestRecommend)

        statusLabel.font = NSFont.systemFont(ofSize: 12)
        statusLabel.textColor = palette.textMuted
        statusLabel.isEditable = false
        statusLabel.isSelectable = false
        statusLabel.isBezeled = false
        statusLabel.drawsBackground = false
        statusLabel.maximumNumberOfLines = 2
        statusLabel.preferredMaxLayoutWidth = 280

        // Layout
        let enabledToggleView = wrapToggleInGlassIfAvailable(enabledToggle)
        let row1 = NSStackView(views: [aiLabel, enabledToggleView])
        row1.spacing = 8

        let selfplayToggleView = wrapToggleInGlassIfAvailable(selfplayToggle)
        let row2 = NSStackView(views: [selfplayLabel, selfplayToggleView])
        row2.spacing = 8

        let buttonRow = NSStackView(views: [aiMoveButton, recommendButton])
        buttonRow.spacing = 10

        let mainStack = NSStackView(views: [row1, row2, buttonRow, statusLabel])
        mainStack.orientation = .vertical
        mainStack.spacing = 10
        mainStack.alignment = .leading

        mainStack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(mainStack)

        NSLayoutConstraint.activate([
            mainStack.topAnchor.constraint(equalTo: topAnchor, constant: 12),
            mainStack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 12),
            mainStack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -12),
            mainStack.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -12)
        ])
    }

    @objc private func aiEnabledChanged() {
        viewModel?.aiEnabled = enabledToggle.state == .on
    }

    @objc private func selfplayChanged() {
        viewModel?.aiSelfplay = selfplayToggle.state == .on
    }

    private func setupBindings() {
        guard let vm = viewModel else { return }

        vm.$aiEnabled
            .receive(on: DispatchQueue.main)
            .sink { [weak self] enabled in
                self?.enabledToggle.state = enabled ? .on : .off
            }
            .store(in: &cancellables)

        vm.$aiSelfplay
            .receive(on: DispatchQueue.main)
            .sink { [weak self] enabled in
                self?.selfplayToggle.state = enabled ? .on : .off
            }
            .store(in: &cancellables)

        vm.$aiStatus
            .receive(on: DispatchQueue.main)
            .sink { [weak self] status in
                self?.statusLabel.stringValue = status
            }
            .store(in: &cancellables)

        NotificationCenter.default.publisher(for: .themeDidChange)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.updateTheme()
            }
            .store(in: &cancellables)
    }

    @objc private func requestAIMove() {
        viewModel?.requestAIMove(force: true)
    }

    @objc private func requestRecommend() {
        viewModel?.requestRecommendMove()
    }

    private func updateTheme() {
        let palette = Theme.shared.palette
        layer?.backgroundColor = usesGlass ? NSColor.clear.cgColor : palette.surfaceElevated.cgColor
        layer?.borderColor = palette.border.cgColor
        statusLabel.textColor = palette.textMuted
    }

    private func wrapToggleInGlassIfAvailable(_ toggle: NSSwitch) -> NSView {
        guard usesGlass else { return toggle }
        if #available(macOS 26.0, *) {
            let glass = NSGlassEffectView()
            glass.cornerRadius = 999
            glass.contentView = toggle
            toggle.translatesAutoresizingMaskIntoConstraints = false
            NSLayoutConstraint.activate([
                toggle.topAnchor.constraint(equalTo: glass.topAnchor, constant: 4),
                toggle.leadingAnchor.constraint(equalTo: glass.leadingAnchor, constant: 6),
                toggle.trailingAnchor.constraint(equalTo: glass.trailingAnchor, constant: -6),
                toggle.bottomAnchor.constraint(equalTo: glass.bottomAnchor, constant: -4)
            ])
            return glass
        }
        return toggle
    }
}

// MARK: - SetupControlsView

class SetupControlsView: NSView {
    private weak var viewModel: GameViewModel?
    private var cancellables = Set<AnyCancellable>()
    private let usesGlass: Bool

    private let titleLabel = NSTextField(labelWithString: "摆子模式")
    private let enabledToggle = NSSwitch()
    private let turnSegment = NSSegmentedControl(labels: ["白方", "黑方"], trackingMode: .selectOne, target: nil, action: nil)
    private let colorSegment = NSSegmentedControl(labels: ["白子", "黑子"], trackingMode: .selectOne, target: nil, action: nil)
    private let pieceSegment = NSSegmentedControl(labels: ["兵", "马", "象", "车", "后", "王", "清"], trackingMode: .selectOne, target: nil, action: nil)
    private let clearButton = NSButton(title: "清空棋盘", target: nil, action: nil)
    private let resetButton = NSButton(title: "起始局面", target: nil, action: nil)
    private let statusLabel = NSTextField(wrappingLabelWithString: "")
    private let pieceOptions: [PieceType?] = [.pawn, .knight, .bishop, .rook, .queen, .king, nil]

    init(viewModel: GameViewModel, usesGlass: Bool = false) {
        self.viewModel = viewModel
        self.usesGlass = usesGlass
        super.init(frame: .zero)
        setupUI()
        setupBindings()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func setupUI() {
        wantsLayer = true
        layer?.cornerRadius = LayoutConstants.cornerRadius

        let palette = Theme.shared.palette
        layer?.backgroundColor = usesGlass ? NSColor.clear.cgColor : palette.surfaceElevated.cgColor
        layer?.borderColor = palette.border.cgColor
        layer?.borderWidth = usesGlass ? 0 : LayoutConstants.borderWidth

        // Configure controls
        titleLabel.font = NSFont.systemFont(ofSize: 13, weight: .semibold)
        titleLabel.textColor = palette.textSecondary

        turnSegment.selectedSegment = 0
        turnSegment.segmentStyle = .rounded
        turnSegment.target = self
        turnSegment.action = #selector(turnChanged)

        colorSegment.selectedSegment = 0
        colorSegment.segmentStyle = .rounded
        colorSegment.target = self
        colorSegment.action = #selector(colorChanged)

        pieceSegment.selectedSegment = 0
        pieceSegment.segmentStyle = .rounded
        pieceSegment.target = self
        pieceSegment.action = #selector(pieceChanged)

        clearButton.bezelStyle = .rounded
        clearButton.target = self
        clearButton.action = #selector(clearBoard)

        resetButton.bezelStyle = .rounded
        resetButton.target = self
        resetButton.action = #selector(resetGame)

        statusLabel.font = NSFont.systemFont(ofSize: 12)
        statusLabel.textColor = palette.textMuted
        statusLabel.isEditable = false
        statusLabel.isSelectable = false
        statusLabel.isBezeled = false
        statusLabel.drawsBackground = false

        // Toggle action
        enabledToggle.target = self
        enabledToggle.action = #selector(setupEnabledChanged)

        // Labels
        let enableLabel = NSTextField(labelWithString: "启用")
        enableLabel.font = NSFont.systemFont(ofSize: 13)
        enableLabel.textColor = palette.textPrimary

        let turnLabel = NSTextField(labelWithString: "走子方：")
        turnLabel.font = NSFont.systemFont(ofSize: 12)
        turnLabel.textColor = palette.textSecondary

        let colorLabel = NSTextField(labelWithString: "摆子方：")
        colorLabel.font = NSFont.systemFont(ofSize: 12)
        colorLabel.textColor = palette.textSecondary

        let pieceLabel = NSTextField(labelWithString: "棋子：")
        pieceLabel.font = NSFont.systemFont(ofSize: 12)
        pieceLabel.textColor = palette.textSecondary

        // Layout
        let enableRow = NSStackView(views: [enableLabel, enabledToggle])
        enableRow.spacing = 8

        let buttonStack = NSStackView(views: [clearButton, resetButton])
        buttonStack.spacing = 10

        let mainStack = NSStackView(views: [
            titleLabel,
            enableRow,
            turnLabel, turnSegment,
            colorLabel, colorSegment,
            pieceLabel, pieceSegment,
            buttonStack,
            statusLabel
        ])
        mainStack.orientation = .vertical
        mainStack.spacing = 8
        mainStack.alignment = .leading

        mainStack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(mainStack)

        NSLayoutConstraint.activate([
            mainStack.topAnchor.constraint(equalTo: topAnchor, constant: 12),
            mainStack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 12),
            mainStack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -12),
            mainStack.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -12)
        ])
    }

    private func setupBindings() {
        guard let vm = viewModel else { return }

        vm.$setupEnabled
            .receive(on: DispatchQueue.main)
            .sink { [weak self] enabled in
                self?.enabledToggle.state = enabled ? .on : .off
                self?.turnSegment.isEnabled = enabled
                self?.colorSegment.isEnabled = enabled
                self?.pieceSegment.isEnabled = enabled
                self?.clearButton.isEnabled = enabled
            }
            .store(in: &cancellables)

        vm.$setupTurn
            .receive(on: DispatchQueue.main)
            .sink { [weak self] turn in
                self?.turnSegment.selectedSegment = turn == .white ? 0 : 1
            }
            .store(in: &cancellables)

        vm.$setupColor
            .receive(on: DispatchQueue.main)
            .sink { [weak self] color in
                self?.colorSegment.selectedSegment = color == .white ? 0 : 1
            }
            .store(in: &cancellables)

        vm.$setupSelectedType
            .receive(on: DispatchQueue.main)
            .sink { [weak self] selected in
                guard let self else { return }
                if let index = self.pieceOptions.firstIndex(where: { $0 == selected }) {
                    self.pieceSegment.selectedSegment = index
                } else {
                    self.pieceSegment.selectedSegment = -1
                }
            }
            .store(in: &cancellables)

        vm.$setupStatus
            .receive(on: DispatchQueue.main)
            .sink { [weak self] status in
                self?.statusLabel.stringValue = status
            }
            .store(in: &cancellables)

        NotificationCenter.default.publisher(for: .themeDidChange)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.updateTheme()
            }
            .store(in: &cancellables)
    }

    @objc private func setupEnabledChanged() {
        viewModel?.setupEnabled = enabledToggle.state == .on
    }

    @objc private func turnChanged() {
        viewModel?.setupTurn = turnSegment.selectedSegment == 0 ? .white : .black
    }

    @objc private func colorChanged() {
        viewModel?.setupColor = colorSegment.selectedSegment == 0 ? .white : .black
    }

    @objc private func pieceChanged() {
        let index = pieceSegment.selectedSegment
        guard index >= 0 && index < pieceOptions.count else { return }
        viewModel?.setSetupPieceType(pieceOptions[index])
    }

    @objc private func clearBoard() {
        viewModel?.clearSetupBoard()
    }

    @objc private func resetGame() {
        viewModel?.resetGame()
    }

    private func updateTheme() {
        let palette = Theme.shared.palette
        layer?.backgroundColor = usesGlass ? NSColor.clear.cgColor : palette.surfaceElevated.cgColor
        layer?.borderColor = palette.border.cgColor
        titleLabel.textColor = palette.textSecondary
        statusLabel.textColor = palette.textMuted
    }
}

// MARK: - MoveEvalView

class MoveEvalView: NSView {
    private weak var viewModel: GameViewModel?
    private var cancellables = Set<AnyCancellable>()
    private let usesGlass: Bool

    private let evalStatusLabel = NSTextField(wrappingLabelWithString: "")
    private let recommendStatusLabel = NSTextField(wrappingLabelWithString: "")

    init(viewModel: GameViewModel, usesGlass: Bool = false) {
        self.viewModel = viewModel
        self.usesGlass = usesGlass
        super.init(frame: .zero)
        setupUI()
        setupBindings()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func setupUI() {
        wantsLayer = true
        layer?.cornerRadius = LayoutConstants.cornerRadius

        let palette = Theme.shared.palette
        layer?.backgroundColor = usesGlass ? NSColor.clear.cgColor : palette.surface.cgColor
        layer?.borderColor = palette.border.cgColor
        layer?.borderWidth = usesGlass ? 0 : LayoutConstants.borderWidth

        evalStatusLabel.font = NSFont.systemFont(ofSize: 12)
        evalStatusLabel.textColor = palette.textMuted
        evalStatusLabel.isEditable = false
        evalStatusLabel.isSelectable = false
        evalStatusLabel.isBezeled = false
        evalStatusLabel.drawsBackground = false
        evalStatusLabel.maximumNumberOfLines = 2
        evalStatusLabel.preferredMaxLayoutWidth = 280

        recommendStatusLabel.font = NSFont.systemFont(ofSize: 12)
        recommendStatusLabel.textColor = palette.textMuted
        recommendStatusLabel.isEditable = false
        recommendStatusLabel.isSelectable = false
        recommendStatusLabel.isBezeled = false
        recommendStatusLabel.drawsBackground = false
        recommendStatusLabel.maximumNumberOfLines = 2
        recommendStatusLabel.preferredMaxLayoutWidth = 280

        let mainStack = NSStackView(views: [evalStatusLabel, recommendStatusLabel])
        mainStack.orientation = .vertical
        mainStack.spacing = 8
        mainStack.alignment = .leading

        mainStack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(mainStack)

        NSLayoutConstraint.activate([
            mainStack.topAnchor.constraint(equalTo: topAnchor, constant: 12),
            mainStack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 12),
            mainStack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -12),
            mainStack.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -12)
        ])
    }

    private func setupBindings() {
        guard let vm = viewModel else { return }

        vm.$moveEvalStatus
            .receive(on: DispatchQueue.main)
            .sink { [weak self] status in
                self?.evalStatusLabel.stringValue = status
            }
            .store(in: &cancellables)

        vm.$recommendStatus
            .receive(on: DispatchQueue.main)
            .sink { [weak self] status in
                self?.recommendStatusLabel.stringValue = status
            }
            .store(in: &cancellables)

        NotificationCenter.default.publisher(for: .themeDidChange)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.updateTheme()
            }
            .store(in: &cancellables)
    }

    private func updateTheme() {
        let palette = Theme.shared.palette
        layer?.backgroundColor = usesGlass ? NSColor.clear.cgColor : palette.surface.cgColor
        layer?.borderColor = palette.border.cgColor
        evalStatusLabel.textColor = palette.textMuted
        recommendStatusLabel.textColor = palette.textMuted
    }
}
