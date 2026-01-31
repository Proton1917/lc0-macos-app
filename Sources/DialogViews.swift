import AppKit
import Combine

// MARK: - PromotionOverlayView

class PromotionOverlayView: NSView {
    private weak var viewModel: GameViewModel?
    private let options: [PieceType] = [.queen, .rook, .bishop, .knight]

    init(viewModel: GameViewModel) {
        self.viewModel = viewModel
        super.init(frame: .zero)
        setupUI()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func setupUI() {
        wantsLayer = true
        layer?.backgroundColor = NSColor.black.withAlphaComponent(0.6).cgColor

        guard let vm = viewModel else { return }
        let palette = Theme.shared.palette

        // Dialog container
        let dialogView = NSView()
        dialogView.wantsLayer = true
        dialogView.layer?.backgroundColor = palette.surface.cgColor
        dialogView.layer?.cornerRadius = 12

        // Piece buttons
        let buttonStack = NSStackView()
        buttonStack.orientation = .horizontal
        buttonStack.spacing = 12

        for pieceType in options {
            let piece = Piece(type: pieceType, color: vm.game.turn)
            let button = NSButton(title: piece.symbol, target: self, action: #selector(pieceSelected(_:)))
            button.tag = options.firstIndex(of: pieceType)!
            button.font = NSFont.systemFont(ofSize: 48)
            button.bezelStyle = .rounded
            button.isBordered = false
            button.wantsLayer = true
            button.layer?.backgroundColor = palette.surfaceElevated.cgColor
            button.layer?.cornerRadius = 10

            button.translatesAutoresizingMaskIntoConstraints = false
            NSLayoutConstraint.activate([
                button.widthAnchor.constraint(equalToConstant: 60),
                button.heightAnchor.constraint(equalToConstant: 60)
            ])

            buttonStack.addArrangedSubview(button)
        }

        dialogView.translatesAutoresizingMaskIntoConstraints = false
        buttonStack.translatesAutoresizingMaskIntoConstraints = false

        addSubview(dialogView)
        dialogView.addSubview(buttonStack)

        NSLayoutConstraint.activate([
            dialogView.centerXAnchor.constraint(equalTo: centerXAnchor),
            dialogView.centerYAnchor.constraint(equalTo: centerYAnchor),

            buttonStack.topAnchor.constraint(equalTo: dialogView.topAnchor, constant: 20),
            buttonStack.leadingAnchor.constraint(equalTo: dialogView.leadingAnchor, constant: 20),
            buttonStack.trailingAnchor.constraint(equalTo: dialogView.trailingAnchor, constant: -20),
            buttonStack.bottomAnchor.constraint(equalTo: dialogView.bottomAnchor, constant: -20)
        ])
    }

    @objc private func pieceSelected(_ sender: NSButton) {
        let pieceType = options[sender.tag]
        viewModel?.selectPromotion(pieceType)
    }

    override func mouseDown(with event: NSEvent) {
        // Don't dismiss on background click
    }
}

// MARK: - GameOverOverlayView

class GameOverOverlayView: NSView {
    private weak var viewModel: GameViewModel?

    init(viewModel: GameViewModel) {
        self.viewModel = viewModel
        super.init(frame: .zero)
        setupUI()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func setupUI() {
        wantsLayer = true
        layer?.backgroundColor = NSColor.black.withAlphaComponent(0.6).cgColor

        guard let vm = viewModel else { return }
        let palette = Theme.shared.palette

        // Dialog container
        let dialogView = NSView()
        dialogView.wantsLayer = true
        dialogView.layer?.backgroundColor = palette.surface.cgColor
        dialogView.layer?.cornerRadius = 12

        // Title
        let titleLabel = NSTextField(labelWithString: "游戏结束")
        titleLabel.font = NSFont.systemFont(ofSize: 20, weight: .semibold)
        titleLabel.textColor = palette.textPrimary
        titleLabel.alignment = .center

        // Result
        let resultLabel = NSTextField(labelWithString: vm.gameStatusText)
        resultLabel.font = NSFont.systemFont(ofSize: 16)
        resultLabel.textColor = palette.textSecondary
        resultLabel.alignment = .center

        // Play again button
        let playAgainButton = NSButton(title: "再来一局", target: self, action: #selector(playAgain))
        playAgainButton.bezelStyle = .rounded
        playAgainButton.controlSize = .large

        // Layout
        let contentStack = NSStackView(views: [titleLabel, resultLabel, playAgainButton])
        contentStack.orientation = .vertical
        contentStack.spacing = 16
        contentStack.alignment = .centerX

        dialogView.translatesAutoresizingMaskIntoConstraints = false
        contentStack.translatesAutoresizingMaskIntoConstraints = false

        addSubview(dialogView)
        dialogView.addSubview(contentStack)

        NSLayoutConstraint.activate([
            dialogView.centerXAnchor.constraint(equalTo: centerXAnchor),
            dialogView.centerYAnchor.constraint(equalTo: centerYAnchor),

            contentStack.topAnchor.constraint(equalTo: dialogView.topAnchor, constant: 24),
            contentStack.leadingAnchor.constraint(equalTo: dialogView.leadingAnchor, constant: 24),
            contentStack.trailingAnchor.constraint(equalTo: dialogView.trailingAnchor, constant: -24),
            contentStack.bottomAnchor.constraint(equalTo: dialogView.bottomAnchor, constant: -24)
        ])
    }

    @objc private func playAgain() {
        viewModel?.resetGame()
        viewModel?.showGameOverDialog = false
    }

    override func mouseDown(with event: NSEvent) {
        // Don't dismiss on background click
    }
}
