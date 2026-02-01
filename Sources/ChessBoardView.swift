import AppKit
import Combine

class ChessBoardView: NSView {
    private weak var viewModel: GameViewModel?
    private var cancellables = Set<AnyCancellable>()

    // Drawing metrics
    private var squareSize: CGFloat = 0
    private var boardOrigin: CGPoint = .zero
    private let labelWidth: CGFloat = 20
    private let labelSpacing: CGFloat = 6

    // Drag state
    private var dragPiece: Piece?
    private var dragFromSquare: Square?
    private var dragLocation: CGPoint?
    private var isDragging = false

    // Animation
    private var animatingMove: MoveRecord?
    private var animationProgress: CGFloat = 0
    private var animationTimer: Timer?

    init(viewModel: GameViewModel) {
        self.viewModel = viewModel
        super.init(frame: .zero)
        wantsLayer = true
        layer?.cornerRadius = 4
        layer?.masksToBounds = true

        setupShadow()
        setupBindings()
        setupTrackingArea()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override var isFlipped: Bool { true }

    override var intrinsicContentSize: NSSize {
        NSSize(width: NSView.noIntrinsicMetric, height: NSView.noIntrinsicMetric)
    }

    // MARK: - Setup

    private func setupShadow() {
        layer?.shadowColor = NSColor.black.cgColor
        layer?.shadowOpacity = 0.5
        layer?.shadowOffset = CGSize(width: 0, height: -8)
        layer?.shadowRadius = 20
        layer?.masksToBounds = false
    }

    private func setupTrackingArea() {
        let trackingArea = NSTrackingArea(
            rect: bounds,
            options: [.activeInKeyWindow, .mouseEnteredAndExited, .mouseMoved, .inVisibleRect],
            owner: self,
            userInfo: nil
        )
        addTrackingArea(trackingArea)
    }

    private func setupBindings() {
        guard let vm = viewModel else { return }

        vm.$game
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in self?.needsDisplay = true }
            .store(in: &cancellables)

        vm.$selectedSquare
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in self?.needsDisplay = true }
            .store(in: &cancellables)

        vm.$legalMoves
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in self?.needsDisplay = true }
            .store(in: &cancellables)

        vm.$isFlipped
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in self?.needsDisplay = true }
            .store(in: &cancellables)

        vm.$recommendedMove
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in self?.needsDisplay = true }
            .store(in: &cancellables)

        vm.$animatingMove
            .receive(on: DispatchQueue.main)
            .sink { [weak self] move in
                self?.handleAnimatingMove(move)
            }
            .store(in: &cancellables)

        NotificationCenter.default.publisher(for: .themeDidChange)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in self?.needsDisplay = true }
            .store(in: &cancellables)
    }

    // MARK: - Drawing

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)

        guard let context = NSGraphicsContext.current?.cgContext else { return }

        calculateBoardMetrics()
        drawBoardFrame(context: context)
        drawBoard(context: context)
        drawHighlights(context: context)
        drawPieces(context: context)
        drawLabels(context: context)
        drawDraggedPiece(context: context)
        drawAnimatingPiece(context: context)
    }

    private func calculateBoardMetrics() {
        let availableSize = min(bounds.width - labelWidth - labelSpacing, bounds.height - labelWidth - labelSpacing)
        squareSize = floor(availableSize / 8.0)
        boardOrigin = CGPoint(
            x: labelWidth + labelSpacing,
            y: 0
        )
    }

    private func drawBoardFrame(context: CGContext) {
        let palette = Theme.shared.palette
        let boardSize = squareSize * 8
        let frameRect = CGRect(
            x: boardOrigin.x - 2,
            y: boardOrigin.y - 2,
            width: boardSize + 4,
            height: boardSize + 4
        )
        context.setFillColor(palette.boardFrame.cgColor)
        context.fill(frameRect)
    }

    private func drawBoard(context: CGContext) {
        let palette = Theme.shared.palette

        for row in 0..<8 {
            for col in 0..<8 {
                let isLight = (row + col) % 2 == 0
                let color = isLight ? palette.boardLight : palette.boardDark

                let rect = CGRect(
                    x: boardOrigin.x + CGFloat(col) * squareSize,
                    y: boardOrigin.y + CGFloat(row) * squareSize,
                    width: squareSize,
                    height: squareSize
                )

                context.setFillColor(color.cgColor)
                context.fill(rect)
            }
        }
    }

    private func drawHighlights(context: CGContext) {
        guard let vm = viewModel else { return }
        let palette = Theme.shared.palette

        // Last move highlight
        for square in vm.lastMoveSquares {
            let displaySquare = vm.isFlipped ?
                Square(row: 7 - square.row, col: 7 - square.col) : square
            let rect = rectForDisplaySquare(displaySquare)
            context.setFillColor(NSColor.yellow.withAlphaComponent(0.4).cgColor)
            context.fill(rect)
        }

        // Check highlight
        if let checkSquare = vm.checkSquare {
            let displaySquare = vm.isFlipped ?
                Square(row: 7 - checkSquare.row, col: 7 - checkSquare.col) : checkSquare
            let rect = rectForDisplaySquare(displaySquare)
            context.setFillColor(NSColor.red.withAlphaComponent(0.5).cgColor)
            context.fill(rect)
        }

        // Recommended move highlight
        if let recommended = vm.recommendedMove {
            let toDisplay = vm.isFlipped ?
                Square(row: 7 - recommended.to.row, col: 7 - recommended.to.col) : recommended.to
            let rect = rectForDisplaySquare(toDisplay)
            context.setFillColor(palette.highlightBlue.withAlphaComponent(0.35).cgColor)
            context.fill(rect)

            let fromDisplay = vm.isFlipped ?
                Square(row: 7 - recommended.from.row, col: 7 - recommended.from.col) : recommended.from
            let fromRect = rectForDisplaySquare(fromDisplay)
            context.setStrokeColor(palette.highlightBlue.withAlphaComponent(0.8).cgColor)
            context.setLineWidth(3)
            context.stroke(fromRect.insetBy(dx: 1.5, dy: 1.5))
        }

        // Selected square
        if let selected = vm.selectedSquare {
            let displaySquare = vm.isFlipped ?
                Square(row: 7 - selected.row, col: 7 - selected.col) : selected
            let rect = rectForDisplaySquare(displaySquare)
            context.setStrokeColor(palette.highlightGreen.cgColor)
            context.setLineWidth(3)
            context.stroke(rect.insetBy(dx: 1.5, dy: 1.5))
        }

        // Legal move indicators
        for target in vm.legalTargets {
            let displaySquare = vm.isFlipped ?
                Square(row: 7 - target.row, col: 7 - target.col) : target
            let rect = rectForDisplaySquare(displaySquare)

            let piece = vm.game.pieceAt(row: target.row, col: target.col)
            if piece != nil {
                // Capture indicator - red border
                context.setStrokeColor(NSColor.red.withAlphaComponent(0.5).cgColor)
                context.setLineWidth(4)
                context.stroke(rect.insetBy(dx: 2, dy: 2))
            } else {
                // Move indicator - small circle
                let center = CGPoint(x: rect.midX, y: rect.midY)
                context.setFillColor(NSColor.black.withAlphaComponent(0.2).cgColor)
                let dotRadius: CGFloat = 10
                context.fillEllipse(in: CGRect(
                    x: center.x - dotRadius,
                    y: center.y - dotRadius,
                    width: dotRadius * 2,
                    height: dotRadius * 2
                ))
            }
        }
    }

    private func drawPieces(context: CGContext) {
        guard let vm = viewModel else { return }

        for row in 0..<8 {
            for col in 0..<8 {
                let boardRow = vm.isFlipped ? 7 - row : row
                let boardCol = vm.isFlipped ? 7 - col : col
                let boardSquare = Square(row: boardRow, col: boardCol)

                // Skip dragged piece
                if let dragFrom = dragFromSquare, dragFrom == boardSquare {
                    continue
                }

                // Skip animating piece at destination
                if let move = animatingMove, boardSquare == move.to {
                    continue
                }

                // Skip rook destination during castling animation
                if let move = animatingMove {
                    if move.special == .castleKing || move.special == .castleQueen {
                        let rookRow = move.piece.color == .white ? 7 : 0
                        let rookTargetCol = move.special == .castleKing ? 5 : 3
                        if boardSquare == Square(row: rookRow, col: rookTargetCol) {
                            continue
                        }
                    }
                }

                if let piece = vm.game.pieceAt(row: boardRow, col: boardCol) {
                    let displaySquare = Square(row: row, col: col)
                    drawPiece(piece, at: displaySquare, context: context)
                }
            }
        }
    }

    private func drawPiece(_ piece: Piece, at displaySquare: Square, context: CGContext, alpha: CGFloat = 1.0) {
        let rect = rectForDisplaySquare(displaySquare)
        let symbol = piece.symbol

        let fontSize = max(20, squareSize * 0.7)
        let font = NSFont.systemFont(ofSize: fontSize)
        let attributes: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: NSColor.black.withAlphaComponent(alpha)
        ]

        let attrString = NSAttributedString(string: symbol, attributes: attributes)
        let stringSize = attrString.size()

        let point = CGPoint(
            x: rect.midX - stringSize.width / 2,
            y: rect.midY - stringSize.height / 2
        )

        attrString.draw(at: point)
    }

    private func drawLabels(context: CGContext) {
        guard let vm = viewModel else { return }
        let palette = Theme.shared.palette

        let labelFont = NSFont.systemFont(ofSize: max(10, squareSize * 0.2))
        let attributes: [NSAttributedString.Key: Any] = [
            .font: labelFont,
            .foregroundColor: palette.textMuted
        ]

        // Rank labels (1-8)
        for row in 0..<8 {
            let rankValue = vm.isFlipped ? row + 1 : 8 - row
            let label = String(rankValue)
            let attrString = NSAttributedString(string: label, attributes: attributes)
            let size = attrString.size()

            let y = boardOrigin.y + CGFloat(row) * squareSize + (squareSize - size.height) / 2
            let x = (labelWidth - size.width) / 2

            attrString.draw(at: CGPoint(x: x, y: y))
        }

        // File labels (a-h)
        let base = Int(Character("a").unicodeScalars.first!.value)
        for col in 0..<8 {
            let fileIndex = vm.isFlipped ? 7 - col : col
            let scalar = UnicodeScalar(base + fileIndex)!
            let label = String(scalar)
            let attrString = NSAttributedString(string: label, attributes: attributes)
            let size = attrString.size()

            let x = boardOrigin.x + CGFloat(col) * squareSize + (squareSize - size.width) / 2
            let y = squareSize * 8 + labelSpacing

            attrString.draw(at: CGPoint(x: x, y: y))
        }
    }

    private func drawDraggedPiece(context: CGContext) {
        guard let piece = dragPiece, let location = dragLocation else { return }

        let fontSize = max(20, squareSize * 0.7)
        let font = NSFont.systemFont(ofSize: fontSize)

        // Shadow
        let shadow = NSShadow()
        shadow.shadowOffset = NSSize(width: 0, height: -2)
        shadow.shadowBlurRadius = 4
        shadow.shadowColor = NSColor.black.withAlphaComponent(0.3)

        let attributes: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: NSColor.black,
            .shadow: shadow
        ]

        let attrString = NSAttributedString(string: piece.symbol, attributes: attributes)
        let stringSize = attrString.size()

        let point = CGPoint(
            x: location.x - stringSize.width / 2,
            y: location.y - stringSize.height / 2
        )

        attrString.draw(at: point)
    }

    private func drawAnimatingPiece(context: CGContext) {
        guard let move = animatingMove, let vm = viewModel else { return }

        let fromDisplay = vm.isFlipped ?
            Square(row: 7 - move.from.row, col: 7 - move.from.col) : move.from
        let toDisplay = vm.isFlipped ?
            Square(row: 7 - move.to.row, col: 7 - move.to.col) : move.to

        let fromRect = rectForDisplaySquare(fromDisplay)
        let toRect = rectForDisplaySquare(toDisplay)

        let currentX = fromRect.midX + (toRect.midX - fromRect.midX) * animationProgress
        let currentY = fromRect.midY + (toRect.midY - fromRect.midY) * animationProgress

        let fontSize = max(20, squareSize * 0.7)
        let font = NSFont.systemFont(ofSize: fontSize)

        let shadow = NSShadow()
        shadow.shadowOffset = NSSize(width: 0, height: -2)
        shadow.shadowBlurRadius = 4
        shadow.shadowColor = NSColor.black.withAlphaComponent(0.3)

        let attributes: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: NSColor.black,
            .shadow: shadow
        ]

        let attrString = NSAttributedString(string: move.piece.symbol, attributes: attributes)
        let stringSize = attrString.size()

        let point = CGPoint(
            x: currentX - stringSize.width / 2,
            y: currentY - stringSize.height / 2
        )

        attrString.draw(at: point)

        // Animate rook during castling
        if move.special == .castleKing || move.special == .castleQueen {
            let rookRow = move.piece.color == .white ? 7 : 0
            let rookStartCol = move.special == .castleKing ? 7 : 0
            let rookEndCol = move.special == .castleKing ? 5 : 3

            let rookStartDisplay = vm.isFlipped ?
                Square(row: 7 - rookRow, col: 7 - rookStartCol) : Square(row: rookRow, col: rookStartCol)
            let rookEndDisplay = vm.isFlipped ?
                Square(row: 7 - rookRow, col: 7 - rookEndCol) : Square(row: rookRow, col: rookEndCol)

            let rookFromRect = rectForDisplaySquare(rookStartDisplay)
            let rookToRect = rectForDisplaySquare(rookEndDisplay)

            let rookX = rookFromRect.midX + (rookToRect.midX - rookFromRect.midX) * animationProgress
            let rookY = rookFromRect.midY + (rookToRect.midY - rookFromRect.midY) * animationProgress

            let rook = Piece(type: .rook, color: move.piece.color)
            let rookAttrString = NSAttributedString(string: rook.symbol, attributes: attributes)
            let rookStringSize = rookAttrString.size()

            let rookPoint = CGPoint(
                x: rookX - rookStringSize.width / 2,
                y: rookY - rookStringSize.height / 2
            )

            rookAttrString.draw(at: rookPoint)
        }
    }

    private func rectForDisplaySquare(_ square: Square) -> CGRect {
        CGRect(
            x: boardOrigin.x + CGFloat(square.col) * squareSize,
            y: boardOrigin.y + CGFloat(square.row) * squareSize,
            width: squareSize,
            height: squareSize
        )
    }

    private func squareFromPoint(_ point: CGPoint) -> Square? {
        let x = point.x - boardOrigin.x
        let y = point.y - boardOrigin.y

        guard x >= 0 && x < squareSize * 8 && y >= 0 && y < squareSize * 8 else {
            return nil
        }

        let col = Int(x / squareSize)
        let row = Int(y / squareSize)

        guard let vm = viewModel else { return Square(row: row, col: col) }

        if vm.isFlipped {
            return Square(row: 7 - row, col: 7 - col)
        }
        return Square(row: row, col: col)
    }

    // MARK: - Animation

    private func handleAnimatingMove(_ move: MoveRecord?) {
        animationTimer?.invalidate()
        animationTimer = nil

        if let move = move {
            animatingMove = move
            animationProgress = 0

            let duration: TimeInterval = 0.18
            let frameRate: TimeInterval = 1.0 / 60.0
            let steps = Int(duration / frameRate)
            var currentStep = 0

            animationTimer = Timer.scheduledTimer(withTimeInterval: frameRate, repeats: true) { [weak self] timer in
                currentStep += 1
                self?.animationProgress = CGFloat(currentStep) / CGFloat(steps)

                if currentStep >= steps {
                    timer.invalidate()
                    self?.animationTimer = nil
                    self?.animatingMove = nil
                    self?.animationProgress = 0
                }

                self?.needsDisplay = true
            }
        } else {
            animatingMove = nil
            animationProgress = 0
            needsDisplay = true
        }
    }

    // MARK: - Mouse Events

    override var acceptsFirstResponder: Bool {
        true
    }

    override func mouseDown(with event: NSEvent) {
        window?.makeFirstResponder(self)
        let point = convert(event.locationInWindow, from: nil)
        guard let square = squareFromPoint(point) else { return }
        guard let vm = viewModel else { return }

        // Start drag if there's a piece
        if let piece = vm.game.pieceAt(row: square.row, col: square.col) {
            if vm.setupEnabled || (canHumanMove() && piece.color == vm.game.turn) {
                dragPiece = piece
                dragFromSquare = square
                dragLocation = point
                isDragging = false
            }
        }

        let isCommandDown = event.modifierFlags.contains(.command)
        vm.handleSquareClick(row: square.row, col: square.col, isCommandDown: isCommandDown)
        needsDisplay = true
    }

    override func mouseDragged(with event: NSEvent) {
        guard dragPiece != nil else { return }

        let point = convert(event.locationInWindow, from: nil)
        dragLocation = point
        isDragging = true

        if let square = dragFromSquare, let piece = dragPiece, let vm = viewModel {
            let boardSize = squareSize * 8
            vm.dragChanged(from: square, piece: piece, location: point, boardSize: boardSize)
        }

        needsDisplay = true
    }

    override func mouseUp(with event: NSEvent) {
        guard let vm = viewModel else { return }

        if isDragging && dragPiece != nil {
            let point = convert(event.locationInWindow, from: nil)
            let boardSize = squareSize * 8
            vm.dragEnded(location: point, boardSize: boardSize)
        }

        dragPiece = nil
        dragFromSquare = nil
        dragLocation = nil
        isDragging = false
        needsDisplay = true
    }

    override func mouseMoved(with event: NSEvent) {
        let point = convert(event.locationInWindow, from: nil)
        guard let square = squareFromPoint(point) else {
            NSCursor.arrow.set()
            return
        }
        guard let vm = viewModel else { return }

        vm.handleSquareHover(row: square.row, col: square.col, isHovering: true)

        let piece = vm.game.pieceAt(row: square.row, col: square.col)
        let isSelectable = piece != nil && (vm.setupEnabled || (canHumanMove() && piece?.color == vm.game.turn))
        let isLegalTarget = vm.selectedSquare != nil && vm.legalTargets.contains(square)

        if isSelectable || isLegalTarget || vm.setupEnabled {
            NSCursor.pointingHand.set()
        } else {
            NSCursor.arrow.set()
        }
    }

    override func mouseExited(with event: NSEvent) {
        NSCursor.arrow.set()
    }

    override func keyDown(with event: NSEvent) {
        guard let vm = viewModel else {
            super.keyDown(with: event)
            return
        }
        let isCommandDown = event.modifierFlags.contains(.command)
        let isDelete = event.keyCode == 51 || event.keyCode == 117
        if isCommandDown, isDelete, vm.setupEnabled, let selected = vm.selectedSquare {
            vm.clearSetupSquare(row: selected.row, col: selected.col)
            vm.clearSetupSelection()
            needsDisplay = true
            return
        }
        super.keyDown(with: event)
    }

    private func canHumanMove() -> Bool {
        guard let vm = viewModel else { return false }
        if vm.setupEnabled { return false }
        if vm.game.gameOver { return false }
        if vm.aiThinking { return false }
        if vm.aiEnabled && (vm.aiSelfplay || vm.game.turn == vm.aiSide) { return false }
        return true
    }

    // MARK: - Context Menu

    override func menu(for event: NSEvent) -> NSMenu? {
        guard let vm = viewModel, vm.setupEnabled else { return nil }

        let point = convert(event.locationInWindow, from: nil)
        guard let square = squareFromPoint(point) else { return nil }

        let menu = NSMenu()
        let clearItem = NSMenuItem(title: "清除", action: #selector(clearSquare(_:)), keyEquivalent: "")
        clearItem.representedObject = square
        clearItem.target = self
        menu.addItem(clearItem)
        return menu
    }

    @objc private func clearSquare(_ sender: NSMenuItem) {
        guard let square = sender.representedObject as? Square else { return }
        viewModel?.clearSetupSquare(row: square.row, col: square.col)
        needsDisplay = true
    }
}
