# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Build

```bash
bash macos-app/build_app.sh
```

Output: `macos-app/build/Lc0Chess.app`

Prerequisites (from parent lc0 repo):
- `build/release/lc0` - compiled lc0 binary
- `weights/BT4-332.pb` - neural network weights

## Architecture

Native AppKit macOS chess app (13.0+) wrapping the lc0 UCI chess engine.

**Pattern**: MVVM with Combine for reactive bindings

**Core Components**:
- `AppDelegate.swift` - Application entry point, menu setup
- `MainWindowController.swift` - Main window management
- `MainViewController.swift` - Main layout with Auto Layout, responsive design (compact <980px, split >=980px)
- `ChessBoardView.swift` - Custom NSView with Core Graphics board rendering, mouse event handling
- `ControlViews.swift` - PlayerInfoView, AIControlsView, SetupControlsView, MoveEvalView
- `DialogViews.swift` - PromotionOverlayView, GameOverOverlayView
- `Theme.swift` - NSColor-based theme with light/dark mode support
- `GameViewModel.swift` - Central state management with @Published properties
- `ChessGame.swift` - Complete chess rules, move validation, special moves
- `EngineClient.swift` - Manages lc0 subprocess via UCI protocol

**Data Flow**:
1. User/AI triggers move -> GameViewModel validates via ChessGame
2. GameViewModel sends FEN to Lc0Engine via UCI commands
3. Engine returns best move with evaluation
4. State updates propagate to views via Combine @Published

## Key Implementation Details

- Pure AppKit (no SwiftUI) for fine-grained UI control
- Core Graphics for crisp chess board rendering
- Auto Layout constraints for responsive design
- Engine runs as subprocess; stdio communication with UCI protocol
- Resources copied at runtime to `~/Library/Application Support/Lc0Chess/`
- Move evaluation results cached in `moveEvalCache` to avoid redundant engine calls
- Task cancellation used for stopping in-progress searches
- UI strings are in Chinese

## File Structure

- `Sources/AppDelegate.swift` - App entry, menu bar setup
- `Sources/MainWindowController.swift` - NSWindowController
- `Sources/MainViewController.swift` - Main NSViewController with Auto Layout
- `Sources/ChessBoardView.swift` - Core Graphics board with mouse events
- `Sources/ControlViews.swift` - Control panel views (PlayerInfo, AI, Setup, MoveEval)
- `Sources/DialogViews.swift` - Modal dialogs (Promotion, GameOver)
- `Sources/Theme.swift` - NSColor theme with .themeDidChange notification
- `Sources/GameViewModel.swift` - @MainActor state management
- `Sources/ChessGame.swift` - Chess rules (unchanged from original)
- `Sources/ChessTypes.swift` - Data types (unchanged from original)
- `Sources/EngineClient.swift` - UCI engine communication (unchanged from original)
- `Sources/AppSettings.swift` - User preferences with NSAppearance support
