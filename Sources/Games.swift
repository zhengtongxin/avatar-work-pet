import AppKit

private final class ActionButton: NSButton {
    private var handler: (() -> Void)?
    convenience init(_ title: String, _ handler: @escaping () -> Void) {
        self.init(title: title, target: nil, action: nil)
        self.handler = handler
        target = self; action = #selector(fire); bezelStyle = .rounded
    }
    @objc private func fire() { handler?() }
}

private final class PlayingCardFace: NSView {
    var value: Int? { didSet { needsDisplay = true } }
    override var isFlipped: Bool { true }

    override func draw(_ dirtyRect: NSRect) {
        let card = bounds.insetBy(dx: 2, dy: 2)
        let shape = NSBezierPath(roundedRect: card, xRadius: 10, yRadius: 10)
        NSColor.white.setFill(); shape.fill()
        NSColor(white: 0.78, alpha: 1).setStroke(); shape.lineWidth = 1; shape.stroke()
        guard let value = value else {
            ("?" as NSString).draw(in: NSRect(x: card.minX, y: card.minY, width: card.width, height: card.height),
                withAttributes: [.font: NSFont.systemFont(ofSize: 42, weight: .medium),
                                 .foregroundColor: NSColor.tertiaryLabelColor,
                                 .paragraphStyle: centered])
            return
        }
        let ranks = ["", "A", "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K"]
        let suits = ["♠", "♥", "♣", "♦"]
        let suit = suits[(value - 1) % suits.count]
        let color: NSColor = suit == "♥" || suit == "♦" ? .systemRed : .labelColor
        (ranks[value] as NSString).draw(at: NSPoint(x: card.minX + 9, y: card.minY + 7),
            withAttributes: [.font: NSFont.systemFont(ofSize: 18, weight: .bold), .foregroundColor: color])
        (suit as NSString).draw(in: NSRect(x: card.minX, y: card.midY - 25, width: card.width, height: 50),
            withAttributes: [.font: NSFont.systemFont(ofSize: 40), .foregroundColor: color, .paragraphStyle: centered])
    }

    private var centered: NSParagraphStyle {
        let style = NSMutableParagraphStyle(); style.alignment = .center; return style
    }
}

/// Compact true-suit cards, with a face-down back for hidden hands.
private final class CasinoCardStrip: NSView {
    var cards: [CasinoCard?] = [] { didSet { needsDisplay = true } }
    override var isFlipped: Bool { true }
    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)
        let count = max(1, cards.count)
        let width = min(58, (bounds.width - CGFloat(count - 1) * 5) / CGFloat(count))
        let height = min(78, bounds.height - 4)
        let start = (bounds.width - CGFloat(count) * width - CGFloat(count - 1) * 5) / 2
        let style = NSMutableParagraphStyle(); style.alignment = .center
        for (index, card) in cards.enumerated() {
            let rect = NSRect(x: start + CGFloat(index) * (width + 5), y: (bounds.height - height) / 2, width: width, height: height)
            let path = NSBezierPath(roundedRect: rect, xRadius: 7, yRadius: 7)
            let fill: NSColor = card == nil ? NSColor(srgbRed: 0.12, green: 0.31, blue: 0.27, alpha: 1) : .white
            fill.setFill(); path.fill()
            NSColor(white: 0.7, alpha: 1).setStroke(); path.lineWidth = 0.7; path.stroke()
            let color: NSColor = card == nil ? .white : (card?.red == true ? .systemRed : NSColor(white: 0.1, alpha: 1))
            let value = card.map { $0.rankName + "\n" + $0.suitName } ?? "✦"
            let fontSize = min(19, width * 0.36)
            let attrs: [NSAttributedString.Key: Any] = [.font: NSFont.systemFont(ofSize: fontSize, weight: .semibold), .foregroundColor: color, .paragraphStyle: style]
            let size = (value as NSString).size(withAttributes: attrs)
            (value as NSString).draw(in: NSRect(x: rect.minX, y: rect.midY - size.height / 2, width: width, height: height), withAttributes: attrs)
        }
    }
}

private func text(_ string: String, _ size: CGFloat = 13, _ weight: NSFont.Weight = .regular, wrap: CGFloat? = nil) -> NSTextField {
    let view = wrap == nil ? NSTextField(labelWithString: string) : NSTextField(wrappingLabelWithString: string)
    view.font = .systemFont(ofSize: size, weight: weight)
    view.alignment = .center
    // No label may be wider than the page: a long one is cut with "…" rather than shifting the layout.
    if wrap == nil {
        view.lineBreakMode = .byTruncatingTail
        view.widthAnchor.constraint(lessThanOrEqualToConstant: 440).isActive = true
        view.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
    }
    if let width = wrap {
        view.preferredMaxLayoutWidth = width
        // Without this limit a long line stretches the whole column and pushes everything else off centre.
        view.widthAnchor.constraint(lessThanOrEqualToConstant: width).isActive = true
        view.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
    }
    return view
}

private final class FlippedScrollContent: NSView {
    override var isFlipped: Bool { true }
}

private func verticalViewport(_ content: NSView) -> NSScrollView {
    let scroll = NSScrollView()
    scroll.drawsBackground = false
    scroll.hasVerticalScroller = true; scroll.hasHorizontalScroller = false
    scroll.scrollerStyle = .overlay; scroll.autohidesScrollers = true
    scroll.verticalScrollElasticity = .none; scroll.horizontalScrollElasticity = .none
    let document = FlippedScrollContent(); document.translatesAutoresizingMaskIntoConstraints = false
    scroll.documentView = document
    document.addSubview(content); content.translatesAutoresizingMaskIntoConstraints = false
    NSLayoutConstraint.activate([
        document.topAnchor.constraint(equalTo: scroll.contentView.topAnchor),
        document.leadingAnchor.constraint(equalTo: scroll.contentView.leadingAnchor),
        document.widthAnchor.constraint(equalTo: scroll.contentView.widthAnchor),
        content.topAnchor.constraint(equalTo: document.topAnchor, constant: 8),
        content.leadingAnchor.constraint(greaterThanOrEqualTo: document.leadingAnchor, constant: 8),
        content.trailingAnchor.constraint(lessThanOrEqualTo: document.trailingAnchor, constant: -8),
        content.centerXAnchor.constraint(equalTo: document.centerXAnchor),
        content.bottomAnchor.constraint(equalTo: document.bottomAnchor, constant: -10)
    ])
    return scroll
}

private func column(_ views: [NSView], gap: CGFloat = 10) -> NSStackView {
    let stack = NSStackView(views: views); stack.orientation = .vertical; stack.alignment = .centerX; stack.spacing = gap
    stack.detachesHiddenViews = true
    return stack
}

private func row(_ views: [NSView], gap: CGFloat = 8) -> NSStackView {
    let stack = NSStackView(views: views); stack.orientation = .horizontal; stack.alignment = .centerY; stack.spacing = gap
    stack.detachesHiddenViews = true
    return stack
}

/// Play content is sized to fit its panel; the viewport is a fallback for unusually short displays or long translations.
private func page(_ content: NSView, header: NSView? = nil) -> NSView {
    let view = NSView()
    let card = NSBox(); card.boxType = .custom; card.titlePosition = .noTitle; card.cornerRadius = 18
    card.fillColor = NSColor.white.withAlphaComponent(0.55)
    card.borderColor = NSColor.white.withAlphaComponent(0.8); card.borderWidth = 1
    let inner = NSView(); card.contentView = inner
    card.contentViewMargins = NSSize(width: 4, height: 4)
    let scroll = verticalViewport(content)
    inner.addSubview(scroll); scroll.translatesAutoresizingMaskIntoConstraints = false
    view.addSubview(card); card.translatesAutoresizingMaskIntoConstraints = false
    NSLayoutConstraint.activate([
        card.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
        card.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
        card.topAnchor.constraint(equalTo: view.topAnchor, constant: 2),
        card.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -14),
        scroll.leadingAnchor.constraint(equalTo: inner.leadingAnchor),
        scroll.trailingAnchor.constraint(equalTo: inner.trailingAnchor),
        scroll.bottomAnchor.constraint(equalTo: inner.bottomAnchor)
    ])
    if let header = header {
        inner.addSubview(header); header.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            header.topAnchor.constraint(equalTo: inner.topAnchor, constant: 8),
            header.centerXAnchor.constraint(equalTo: inner.centerXAnchor),
            scroll.topAnchor.constraint(equalTo: header.bottomAnchor, constant: 4)
        ])
    } else {
        scroll.topAnchor.constraint(equalTo: inner.topAnchor).isActive = true
    }
    return view
}

/// Six small pictures that go with each avatar. Sudoku, the memory cards and the snake's food use them.
enum PetTheme {
    static let sets: [String: [String]] = [
        "cat": ["🐟", "🧶", "🥛", "🐭", "🐾", "🎀"], "shiba": ["🦴", "🎾", "🥩", "🏠", "🐾", "🧦"],
        "panda": ["🎋", "🍃", "🥟", "🍎", "🐾", "⛰️"], "rabbit": ["🥕", "🥬", "🌼", "🍓", "🐾", "🌙"],
        "bear": ["🍯", "🐝", "🍇", "🐟", "🐾", "🌲"], "frog": ["🪰", "🌸", "🌧️", "🍃", "🐾", "💧"],
        "penguin": ["🐟", "🧊", "❄️", "🦐", "🐾", "🧣"], "capybara": ["🍊", "🌿", "♨️", "🍉", "🐾", "🌾"]]
    /// Each avatar has its own name for sudoku.
    static let sudokus = ["cat": "Mewdoku", "shiba": "Dogdoku", "panda": "Pandoku", "rabbit": "Bundoku",
                          "bear": "Beardoku", "frog": "Frogdoku", "penguin": "Pengdoku", "capybara": "Capydoku"]
    /// Avatars from the art repository bring their own name and pictures.
    static func sudoku(_ avatar: String) -> String {
        let info = AvatarStore.shared.info(avatar)
        return sudokus[avatar] ?? (Lang.zh ? info?.sudokuZh : nil) ?? info?.sudoku ?? "Petdoku"
    }
    static func symbols(_ avatar: String) -> [String] {
        if let own = sets[avatar] { return own }
        if let listed = AvatarStore.shared.info(avatar)?.symbols, listed.count >= 6 { return Array(listed.prefix(6)) }
        return ["⭐️", "🍀", "🎈", "🍎", "🐾", "🌙"]
    }
}

private func stamp(_ string: String, _ size: CGFloat, in rect: NSRect) {
    let centred = NSMutableParagraphStyle(); centred.alignment = .center
    let glyph = NSAttributedString(string: string, attributes: [.font: NSFont.systemFont(ofSize: size), .paragraphStyle: centred])
    let height = glyph.size().height
    glyph.draw(in: NSRect(x: rect.minX, y: rect.midY - height / 2, width: rect.width, height: height))
}

/// The board for the patch puzzle: coloured patches, the pet's face on chosen squares.
private final class SudokuView: NSView {
    var puzzle: PatchPuzzle? { didSet { needsDisplay = true } }
    var face: NSImage? { didSet { needsDisplay = true } }
    /// The square and whether the player is ruling it out instead of placing a pet.
    var onTap: ((Int, Bool) -> Void)?
    override var isFlipped: Bool { true }
    private func square(at event: NSEvent) -> Int? {
        guard let size = puzzle?.size else { return nil }
        let point = convert(event.locationInWindow, from: nil), side = bounds.width / CGFloat(size)
        let x = Int(point.x / side), y = Int(point.y / side)
        return x >= 0 && x < size && y >= 0 && y < size ? y * size + x : nil
    }
    override func mouseDown(with event: NSEvent) {
        if let index = square(at: event) { onTap?(index, event.clickCount < 2 || event.modifierFlags.contains(.control)) }
    }
    override func rightMouseDown(with event: NSEvent) { if let index = square(at: event) { onTap?(index, true) } }

    /// A soft colour for each patch, spread around the colour wheel and alternating light and deep so neighbours differ.
    private func tint(_ patch: Int, of count: Int) -> NSColor {
        let step = (patch * 7) % count
        return NSColor(hue: CGFloat(step) / CGFloat(count), saturation: patch % 2 == 0 ? 0.30 : 0.48, brightness: patch % 3 == 0 ? 0.98 : 0.88, alpha: 1)
    }

    override func draw(_ dirtyRect: NSRect) {
        NSBezierPath(roundedRect: bounds, xRadius: 10, yRadius: 10).addClip()
        NSColor(white: 0.93, alpha: 1).setFill(); bounds.fill()
        guard let puzzle = puzzle else {
            stamp("🧩", 48, in: bounds); return
        }
        let size = puzzle.size, side = bounds.width / CGFloat(size), bad = puzzle.clashes()
        for index in 0..<(size * size) {
            let cell = NSRect(x: CGFloat(index % size) * side, y: CGFloat(index / size) * side, width: side, height: side)
            tint(puzzle.patch[index], of: size).setFill(); cell.fill()
            if puzzle.pets.contains(index) {
                if bad.contains(index) { NSColor(srgbRed: 0.90, green: 0.25, blue: 0.20, alpha: 0.55).setFill(); cell.fill() }
                if let face = face {
                    face.draw(in: cell.insetBy(dx: 1, dy: 1), from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
                } else { stamp("🐾", side * 0.6, in: cell) }
                if bad.contains(index) {
                    // A red ring on top, so a clash shows even over the pet's face.
                    let ring = NSBezierPath(rect: cell.insetBy(dx: 1.5, dy: 1.5)); ring.lineWidth = 3
                    NSColor(srgbRed: 0.90, green: 0.15, blue: 0.12, alpha: 1).setStroke(); ring.stroke()
                }
            } else if puzzle.wrong.contains(index) {
                NSColor(srgbRed: 0.9, green: 0.24, blue: 0.2, alpha: 0.24).setFill(); cell.fill()
                stamp("✕", side * 0.55, in: cell)
            } else if puzzle.crosses.contains(index) {
                stamp("✕", side * 0.45, in: cell)
            } else if !puzzle.solved, puzzle.covered(index) {
                NSColor(white: 0.25, alpha: 0.10).setFill(); cell.fill()
                stamp("·", side * 0.55, in: cell)
            }
        }
        // Thin lines between squares, thick ones between patches.
        for index in 0..<(size * size) {
            let x = CGFloat(index % size) * side, y = CGFloat(index / size) * side
            if index % size < size - 1 {
                let edge = puzzle.patch[index] != puzzle.patch[index + 1]
                NSColor(white: 0.15, alpha: edge ? 0.9 : 0.12).setFill()
                NSRect(x: x + side - (edge ? 1 : 0.5), y: y, width: edge ? 2 : 1, height: side).fill()
            }
            if index / size < size - 1 {
                let edge = puzzle.patch[index] != puzzle.patch[index + size]
                NSColor(white: 0.15, alpha: edge ? 0.9 : 0.12).setFill()
                NSRect(x: x, y: y + side - (edge ? 1 : 0.5), width: side, height: edge ? 2 : 1).fill()
            }
        }
    }
}

private final class MemoryView: NSView {
    var game: MemoryGame? { didSet { needsDisplay = true } }
    var symbols: [String] = [] { didSet { needsDisplay = true } }
    var face: NSImage? { didSet { needsDisplay = true } }
    var onFlip: ((Int) -> Void)?
    override var isFlipped: Bool { true }
    private let gap: CGFloat = 8
    private var side: CGFloat { (bounds.width - gap * 3) / 4 }
    private func card(_ index: Int) -> NSRect {
        NSRect(x: CGFloat(index % 4) * (side + gap), y: CGFloat(index / 4) * (side + gap), width: side, height: side)
    }

    override func mouseDown(with event: NSEvent) {
        let point = convert(event.locationInWindow, from: nil)
        if let index = (0..<16).first(where: { card($0).contains(point) }) { onFlip?(index) }
    }

    override func draw(_ dirtyRect: NSRect) {
        for index in 0..<16 {
            let rect = card(index), shape = NSBezierPath(roundedRect: rect, xRadius: 10, yRadius: 10)
            let matched = game?.matched.contains(index) == true
            guard let game = game, matched || game.open.contains(index) else {
                NSColor(srgbRed: 0.36, green: 0.51, blue: 0.43, alpha: game == nil ? 0.45 : 1).setFill(); shape.fill()
                stamp("🐾", side * 0.34, in: rect)
                continue
            }
            NSColor.white.withAlphaComponent(matched ? 0.55 : 0.95).setFill(); shape.fill()
            let id = game.cards[index]
            if id == 7, let face = face {
                face.draw(in: rect.insetBy(dx: side * 0.14, dy: side * 0.14), from: .zero, operation: .sourceOver, fraction: matched ? 0.6 : 1, respectFlipped: true, hints: nil)
            } else {
                stamp(id < symbols.count ? symbols[id] : id == 6 ? "💰" : "⭐️", side * 0.5, in: rect)
            }
        }
    }
}

private final class GomokuView: NSView {
    var game: Gomoku? { didSet { needsDisplay = true } }
    /// The avatar, used for the player's stones.
    var face: NSImage? { didSet { needsDisplay = true } }
    var onPlace: ((Int) -> Void)?
    override var isFlipped: Bool { true }

    override func mouseDown(with event: NSEvent) {
        let point = convert(event.locationInWindow, from: nil), side = bounds.width / CGFloat(Gomoku.size)
        let x = Int(point.x / side), y = Int(point.y / side)
        if x >= 0, x < Gomoku.size, y >= 0, y < Gomoku.size { onPlace?(y * Gomoku.size + x) }
    }

    override func draw(_ dirtyRect: NSRect) {
        NSBezierPath(roundedRect: bounds, xRadius: 10, yRadius: 10).addClip()
        NSColor(srgbRed: 0.93, green: 0.84, blue: 0.66, alpha: 1).setFill(); bounds.fill()
        let side = bounds.width / CGFloat(Gomoku.size)
        NSColor(white: 0.25, alpha: 0.45).setFill()
        for k in 0..<Gomoku.size {
            let at = (CGFloat(k) + 0.5) * side
            NSRect(x: side / 2, y: at - 0.5, width: bounds.width - side, height: 1).fill()
            NSRect(x: at - 0.5, y: side / 2, width: 1, height: bounds.height - side).fill()
        }
        guard let game = game else { return }
        for index in game.cells.indices where game.cells[index] != 0 {
            let cell = NSRect(x: CGFloat(index % Gomoku.size) * side, y: CGFloat(index / Gomoku.size) * side, width: side, height: side)
            let stone = cell.insetBy(dx: 1.5, dy: 1.5)
            if game.cells[index] == 1 {
                NSColor.white.setFill(); NSBezierPath(ovalIn: stone).fill()
                if let face = face {
                    face.draw(in: stone, from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
                } else { stamp("🐾", side * 0.5, in: cell) }
                // A green rim marks your stones.
                NSColor(srgbRed: 0.36, green: 0.51, blue: 0.43, alpha: 1).setStroke()
                let rim = NSBezierPath(ovalIn: stone); rim.lineWidth = 1.5; rim.stroke()
            } else {
                NSColor(white: 0.16, alpha: 1).setFill(); NSBezierPath(ovalIn: stone).fill()
            }
            if game.line.contains(index) {
                NSColor(srgbRed: 0.98, green: 0.76, blue: 0.18, alpha: 1).setStroke()
                let glow = NSBezierPath(ovalIn: stone.insetBy(dx: -1, dy: -1)); glow.lineWidth = 3; glow.stroke()
            } else if game.last == index {
                NSColor(srgbRed: 0.90, green: 0.30, blue: 0.25, alpha: 1).setStroke()
                let ring = NSBezierPath(ovalIn: stone.insetBy(dx: -0.5, dy: -0.5)); ring.lineWidth = 2; ring.stroke()
            }
        }
    }
}

/// A big square button on the Games page.
private final class Tile: NSView {
    var icon = "" { didSet { needsDisplay = true } }
    var name = "" { didSet { needsDisplay = true } }
    var note = "" { didSet { needsDisplay = true } }
    var availability = "" { didSet { needsDisplay = true } }
    var onClick: (() -> Void)?
    weak var keyboardLeft: Tile?, keyboardRight: Tile?, keyboardUp: Tile?, keyboardDown: Tile?
    private var pressed = false { didSet { needsDisplay = true } }
    private var hovered = false { didSet { needsDisplay = true } }
    override var isFlipped: Bool { true }
    override var acceptsFirstResponder: Bool { true }
    override func becomeFirstResponder() -> Bool { needsDisplay = true; return true }
    override func resignFirstResponder() -> Bool { needsDisplay = true; return true }
    override func keyDown(with event: NSEvent) {
        let target: Tile?
        switch event.keyCode {
        case 123: target = keyboardLeft
        case 124: target = keyboardRight
        case 125: target = keyboardDown
        case 126: target = keyboardUp
        case 36, 49, 76:
            if !event.isARepeat { onClick?() }
            return
        default: super.keyDown(with: event); return
        }
        if let target = target { window?.makeFirstResponder(target) }
    }
    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        trackingAreas.forEach(removeTrackingArea)
        addTrackingArea(NSTrackingArea(rect: bounds, options: [.mouseEnteredAndExited, .activeAlways], owner: self, userInfo: nil))
    }
    override func mouseEntered(with event: NSEvent) { hovered = true }
    override func mouseExited(with event: NSEvent) { hovered = false }
    override func mouseDown(with event: NSEvent) { window?.makeFirstResponder(self); pressed = true }
    override func mouseUp(with event: NSEvent) {
        let inside = bounds.contains(convert(event.locationInWindow, from: nil))
        pressed = false
        if inside { onClick?() }
    }
    override func accessibilityRole() -> NSAccessibility.Role? { .button }
    override func accessibilityLabel() -> String? { [name, note, availability].filter { !$0.isEmpty }.joined(separator: ". ") }
    override func isAccessibilityElement() -> Bool { true }
    override func accessibilityPerformPress() -> Bool { onClick?(); return true }

    override func draw(_ dirtyRect: NSRect) {
        let card = NSBezierPath(roundedRect: bounds.insetBy(dx: 1, dy: 1), xRadius: 14, yRadius: 14)
        NSColor.white.withAlphaComponent(pressed ? 0.55 : 0.92).setFill(); card.fill()
        let focused = window?.firstResponder === self
        (focused ? NSColor.controlAccentColor : hovered ? NSColor(srgbRed: 0.36, green: 0.51, blue: 0.43, alpha: 0.9) : NSColor(white: 0, alpha: 0.08)).setStroke()
        card.lineWidth = focused || hovered ? 2 : 1; card.stroke()
        let compact = !availability.isEmpty && bounds.height < 100
        stamp(icon, compact ? 24 : 30, in: NSRect(x: 0, y: compact ? 3 : 8, width: bounds.width, height: compact ? 30 : 40))
        let centred = NSMutableParagraphStyle(); centred.alignment = .center; centred.lineBreakMode = .byTruncatingTail
        NSAttributedString(string: name, attributes: [.font: NSFont.systemFont(ofSize: 12.5, weight: .semibold), .foregroundColor: NSColor.labelColor, .paragraphStyle: centred])
            .draw(in: NSRect(x: 4, y: compact ? 34 : 52, width: bounds.width - 8, height: 17))
        NSAttributedString(string: note, attributes: [.font: NSFont.systemFont(ofSize: 10.5), .foregroundColor: NSColor.secondaryLabelColor, .paragraphStyle: centred])
            .draw(in: NSRect(x: 4, y: compact ? 51 : 70, width: bounds.width - 8, height: 15))
        if !availability.isEmpty {
            NSAttributedString(string: availability, attributes: [.font: NSFont.systemFont(ofSize: 10.5, weight: .semibold), .foregroundColor: NSColor.controlAccentColor, .paragraphStyle: centred])
                .draw(in: NSRect(x: 4, y: compact ? 67 : 86, width: bounds.width - 8, height: 15))
        }
    }
}

/// A small square for one badge: dim until earned, outlined when ready to collect, ticked once collected.
private final class BadgeView: NSView {
    enum State { case locked, ready, done }
    var icon = "" { didSet { needsDisplay = true } }
    var name = "" { didSet { needsDisplay = true } }
    var state = State.locked { didSet { needsDisplay = true } }
    var onClick: (() -> Void)?
    override var isFlipped: Bool { true }
    override func mouseUp(with event: NSEvent) { if bounds.contains(convert(event.locationInWindow, from: nil)) { onClick?() } }
    override func accessibilityRole() -> NSAccessibility.Role? { .button }
    override func accessibilityLabel() -> String? { name }
    override func isAccessibilityElement() -> Bool { true }
    override func draw(_ dirtyRect: NSRect) {
        let card = NSBezierPath(roundedRect: bounds.insetBy(dx: 1.5, dy: 1.5), xRadius: 10, yRadius: 10)
        NSColor.white.withAlphaComponent(state == .locked ? 0.45 : 0.92).setFill(); card.fill()
        if state == .ready { NSColor(srgbRed: 0.90, green: 0.62, blue: 0.15, alpha: 1).setStroke(); card.lineWidth = 2; card.stroke() }
        let centred = NSMutableParagraphStyle(); centred.alignment = .center; centred.lineBreakMode = .byTruncatingTail
        NSAttributedString(string: icon, attributes: [.font: NSFont.systemFont(ofSize: 20), .paragraphStyle: centred,
            .foregroundColor: NSColor.black.withAlphaComponent(state == .locked ? 0.3 : 1)]).draw(in: NSRect(x: 0, y: 5, width: bounds.width, height: 26))
        if state == .done {
            NSAttributedString(string: "✓", attributes: [.font: NSFont.systemFont(ofSize: 11, weight: .bold), .foregroundColor: NSColor(srgbRed: 0.24, green: 0.55, blue: 0.35, alpha: 1)])
                .draw(at: NSPoint(x: bounds.width - 16, y: 4))
        }
        NSAttributedString(string: name, attributes: [.font: NSFont.systemFont(ofSize: 9.5, weight: state == .ready ? .semibold : .regular),
            .foregroundColor: state == .locked ? NSColor.tertiaryLabelColor : NSColor.labelColor, .paragraphStyle: centred]).draw(in: NSRect(x: 2, y: 33, width: bounds.width - 4, height: 13))
    }
}

/// The grass field for Sleepy Moles.
private final class MoleView: NSView {
    var field: MoleField? { didSet { needsDisplay = true } }
    /// The square and whether the player is planting a flag.
    var onTap: ((Int, Bool) -> Void)?
    override var isFlipped: Bool { true }
    private func square(at event: NSEvent) -> Int? {
        let point = convert(event.locationInWindow, from: nil), side = bounds.width / CGFloat(MoleField.size)
        let x = Int(point.x / side), y = Int(point.y / side)
        return x >= 0 && x < MoleField.size && y >= 0 && y < MoleField.size ? y * MoleField.size + x : nil
    }
    override func mouseDown(with event: NSEvent) { if let index = square(at: event) { onTap?(index, event.modifierFlags.contains(.control)) } }
    override func rightMouseDown(with event: NSEvent) { if let index = square(at: event) { onTap?(index, true) } }

    override func draw(_ dirtyRect: NSRect) {
        NSBezierPath(roundedRect: bounds, xRadius: 12, yRadius: 12).addClip()
        NSColor(srgbRed: 0.86, green: 0.78, blue: 0.64, alpha: 1).setFill(); bounds.fill()
        let side = bounds.width / CGFloat(MoleField.size)
        let inks = [NSColor.clear, NSColor(srgbRed: 0.16, green: 0.42, blue: 0.70, alpha: 1), NSColor(srgbRed: 0.18, green: 0.50, blue: 0.28, alpha: 1), NSColor(srgbRed: 0.75, green: 0.25, blue: 0.20, alpha: 1),
                    NSColor(srgbRed: 0.42, green: 0.25, blue: 0.62, alpha: 1), NSColor(srgbRed: 0.55, green: 0.30, blue: 0.12, alpha: 1), NSColor(srgbRed: 0.10, green: 0.50, blue: 0.52, alpha: 1), NSColor.black, NSColor.darkGray]
        let centred = NSMutableParagraphStyle(); centred.alignment = .center
        for index in 0..<(MoleField.size * MoleField.size) {
            let cell = NSRect(x: CGFloat(index % MoleField.size) * side, y: CGFloat(index / MoleField.size) * side, width: side, height: side)
            let tile = NSBezierPath(roundedRect: cell.insetBy(dx: 1.5, dy: 1.5), xRadius: 6, yRadius: 6)
            guard let field = field else {
                NSColor(srgbRed: 0.52, green: 0.74, blue: 0.44, alpha: 0.6).setFill(); tile.fill(); continue
            }
            let over = field.state != .playing
            if field.open.contains(index) {
                NSColor(srgbRed: 0.95, green: 0.90, blue: 0.80, alpha: 1).setFill(); tile.fill()
                let around = field.count(index)
                if around > 0 {
                    let digit = NSAttributedString(string: "\(around)", attributes: [.font: NSFont.systemFont(ofSize: side * 0.5, weight: .bold), .foregroundColor: inks[around], .paragraphStyle: centred])
                    digit.draw(in: NSRect(x: cell.minX, y: cell.midY - digit.size().height / 2, width: cell.width, height: digit.size().height))
                }
            } else {
                // Unopened ground is grass, in a light check so the squares are easy to tell apart.
                let even = (index % MoleField.size + index / MoleField.size) % 2 == 0
                NSColor(srgbRed: even ? 0.50 : 0.56, green: even ? 0.74 : 0.78, blue: even ? 0.42 : 0.46, alpha: 1).setFill(); tile.fill()
                if over, field.hidden.contains(index) {
                    if field.woken == index { NSColor(srgbRed: 0.93, green: 0.55, blue: 0.45, alpha: 1).setFill(); tile.fill() }
                    stamp(field.woken == index ? "😵" : "😴", side * 0.5, in: cell)
                } else if field.flags.contains(index) {
                    stamp("🚩", side * 0.48, in: cell)
                }
            }
        }
    }
}

/// A picture of the shop: the pet behind its counter, what it sells, who is waiting and whether there are takings to collect.
private final class ShopSceneView: NSView {
    var sign = "" { didSet { needsDisplay = true } }
    var displayIcons: [String] = [] { didSet { needsDisplay = true } }
    var face: NSImage? { didSet { needsDisplay = true } }
    /// The icon of each station the shop owns, with its level.
    var goods: [(icon: String, level: Int, dish: Bool)] = [] { didSet { needsDisplay = true } }
    var staff: [Bool] = [] { didSet { needsDisplay = true } }
    var decor: [Bool] = [] { didSet { needsDisplay = true } }
    var waiting = 0 { didSet { needsDisplay = true } }
    var till = 0.0 { didSet { needsDisplay = true } }
    var tillText = "" { didSet { needsDisplay = true } }
    var rush = false { didSet { needsDisplay = true } }
    var shift = false { didSet { needsDisplay = true } }
    private var beat = 0
    private var clock: Timer?
    override var isFlipped: Bool { true }

    /// The scene moves gently while it is on screen: customers shuffle, steam rises.
    override func viewDidMoveToWindow() {
        clock?.invalidate(); clock = nil
        guard window != nil, !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion else { return }
        let timer = Timer(timeInterval: 0.6, repeats: true) { [weak self] _ in
            guard let self = self, self.window?.isVisible == true else { return }
            self.beat += 1; self.needsDisplay = true
        }
        RunLoop.main.add(timer, forMode: .common); clock = timer
    }

    private func has(_ list: [Bool], _ index: Int) -> Bool { list.indices.contains(index) && list[index] }
    private func put(_ glyph: String, _ size: CGFloat, _ x: CGFloat, _ y: CGFloat, alpha: CGFloat = 1) {
        NSAttributedString(string: glyph, attributes: [.font: NSFont.systemFont(ofSize: size), .foregroundColor: NSColor.black.withAlphaComponent(alpha)]).draw(at: NSPoint(x: x, y: y))
    }

    override func draw(_ dirtyRect: NSRect) {
        let w = bounds.width, h = bounds.height
        NSBezierPath(roundedRect: bounds, xRadius: 14, yRadius: 14).addClip()
        NSColor(srgbRed: 0.99, green: 0.95, blue: 0.86, alpha: 1).setFill(); bounds.fill()
        NSColor(srgbRed: 0.87, green: 0.78, blue: 0.64, alpha: 1).setFill()
        NSRect(x: 0, y: h - 24, width: w, height: 24).fill()

        let striped = has(decor, 5), scallops = 10, each = w / CGFloat(scallops)
        for k in 0..<scallops {
            let color = striped
                ? (k % 2 == 0 ? NSColor(srgbRed: 0.90, green: 0.42, blue: 0.36, alpha: 1) : NSColor(srgbRed: 0.99, green: 0.97, blue: 0.92, alpha: 1))
                : NSColor(srgbRed: 0.55, green: 0.72, blue: 0.62, alpha: 1)
            color.setFill()
            NSRect(x: CGFloat(k) * each, y: 0, width: each + 0.5, height: 14).fill()
            NSBezierPath(ovalIn: NSRect(x: CGFloat(k) * each, y: 7, width: each, height: 14)).fill()
        }

        let paragraph = NSMutableParagraphStyle(); paragraph.alignment = .center; paragraph.lineBreakMode = .byTruncatingTail
        let name = NSAttributedString(string: sign, attributes: [
            .font: NSFont.systemFont(ofSize: 10, weight: .semibold),
            .foregroundColor: NSColor(srgbRed: 0.36, green: 0.24, blue: 0.14, alpha: 1),
            .paragraphStyle: paragraph
        ])
        let boardWidth = min(w - 104, max(160, name.size().width + 28))
        let board = NSRect(x: (w - boardWidth) / 2, y: 27, width: boardWidth, height: 24)
        NSColor(srgbRed: 0.98, green: 0.88, blue: 0.62, alpha: 1).setFill()
        let plank = NSBezierPath(roundedRect: board, xRadius: 7, yRadius: 7); plank.fill()
        NSColor(srgbRed: 0.62, green: 0.44, blue: 0.24, alpha: 1).setStroke()
        plank.lineWidth = 1; plank.stroke()
        name.draw(in: NSRect(x: board.minX + 5, y: board.minY + 5, width: board.width - 10, height: 15))
        if has(staff, 2) { stamp("🦜", 18, in: NSRect(x: w - 46, y: 26 - CGFloat(beat % 2), width: 34, height: 28)) }

        if !displayIcons.isEmpty {
            let icons = Array(displayIcons.prefix(3))
            let displayWidth = CGFloat(icons.count) * 38 + 24
            let display = NSRect(x: (w - displayWidth) / 2, y: 61, width: displayWidth, height: 30)
            NSColor(srgbRed: 1.0, green: 0.89, blue: 0.58, alpha: 0.96).setFill()
            let plaque = NSBezierPath(roundedRect: display, xRadius: 8, yRadius: 8); plaque.fill()
            NSColor(srgbRed: 0.69, green: 0.46, blue: 0.17, alpha: 1).setStroke(); plaque.lineWidth = 1; plaque.stroke()
            for (index, icon) in icons.enumerated() {
                stamp(icon, 20, in: NSRect(x: display.minX + 12 + CGFloat(index) * 38, y: display.minY, width: 38, height: display.height))
            }
        }

        // Keep only one small decoration on either side of the scene.
        if has(decor, 0) { put("🪴", 20, 10, h - 43) }
        else if has(decor, 2) { put("🖼️", 18, 12, h - 44) }
        if has(decor, 3) { put("⛲", 18, w - 29, h - 25) }
        else if has(decor, 1) { put("🏮", 18, w - 32, 42) }
        else if has(decor, 4) { put("🎐", 17, w - 33, 40 + CGFloat(beat % 2)) }

        let counter = NSRect(x: 55, y: h - 48, width: w - 125, height: 31)
        if let face = face {
            face.draw(in: NSRect(x: counter.minX + 7, y: counter.minY - 48 - (shift && beat % 2 == 0 ? 2 : 0), width: 46, height: 46),
                      from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
        }
        if shift { stamp("⚡", 13, in: NSRect(x: counter.minX + 53, y: counter.minY - 48, width: 18, height: 18)) }

        // Uniform product slots leave room for all upgrades, the avatar and the cashier.
        let featured = Array(goods.prefix(4))
        if featured.isEmpty { stamp("💤", 18, in: NSRect(x: counter.minX + 70, y: counter.minY - 27, width: 32, height: 25)) }
        for (index, item) in featured.enumerated() {
            let x = counter.minX + 70 + CGFloat(index) * 34
            stamp(item.icon, 22, in: NSRect(x: x, y: counter.minY - 29, width: 32, height: 27))
        }
        if goods.count > featured.count {
            stamp("+\(goods.count - featured.count)", 11, in: NSRect(x: counter.minX + 208, y: counter.minY - 28, width: 28, height: 25))
        }

        NSColor(srgbRed: 0.72, green: 0.52, blue: 0.34, alpha: 1).setFill()
        NSBezierPath(roundedRect: counter, xRadius: 8, yRadius: 8).fill()
        NSColor(srgbRed: 0.82, green: 0.63, blue: 0.44, alpha: 1).setFill()
        NSBezierPath(roundedRect: NSRect(x: counter.minX - 3, y: counter.minY - 3, width: counter.width + 6, height: 8), xRadius: 4, yRadius: 4).fill()

        let jar = NSRect(x: counter.maxX - 34, y: counter.minY + 6, width: 26, height: 20)
        NSColor(srgbRed: 1, green: 1, blue: 1, alpha: 0.58).setFill()
        NSBezierPath(roundedRect: jar, xRadius: 5, yRadius: 5).fill()
        let level = CGFloat(max(0, min(1, till))) * (jar.height - 4)
        NSColor(srgbRed: 0.96, green: 0.76, blue: 0.20, alpha: 1).setFill()
        NSBezierPath(roundedRect: NSRect(x: jar.minX + 2, y: jar.maxY - 2 - level, width: jar.width - 4, height: level), xRadius: 4, yRadius: 4).fill()
        let amount = NSAttributedString(string: tillText, attributes: [
            .font: NSFont.monospacedDigitSystemFont(ofSize: 9, weight: .bold),
            .foregroundColor: NSColor.white
        ])
        amount.draw(at: NSPoint(x: counter.minX + 9, y: counter.minY + 10))
        if has(staff, 0) { stamp("🐹", 18, in: NSRect(x: counter.maxX - 34, y: counter.minY - 29, width: 30, height: 27)) }

        let queue = ["🐰", "🐻", "🐼", "🦊", "🐨", "🐸"]
        let count = rush ? 4 : min(4, waiting)
        for place in 0..<count {
            let bob = CGFloat((beat + place) % 2) * 2
            stamp(queue[place % queue.count], 16,
                  in: NSRect(x: counter.maxX + 5 + CGFloat(place % 2) * 24,
                             y: h - 86 + CGFloat(place / 2) * 24 - bob, width: 23, height: 23))
        }
        if rush {
            let banner = NSAttributedString(string: "×3", attributes: [
                .font: NSFont.systemFont(ofSize: 12, weight: .heavy),
                .foregroundColor: NSColor(srgbRed: 0.85, green: 0.25, blue: 0.20, alpha: 1)
            ])
            banner.draw(at: NSPoint(x: w - 38, y: 65 - CGFloat(beat % 2)))
        }
    }
}

private final class GrabView: NSView {
    var game: GrabGame? { didSet { needsDisplay = true } }
    var symbols: [String] = []
    /// A short "+1" or "−2" over a hole that was just tapped.
    var marks: [Int: (text: String, until: Date)] = [:]
    var onHit: ((Int) -> Void)?
    override var isFlipped: Bool { true }
    private func hole(_ index: Int) -> NSRect {
        let side = bounds.width / 3
        return NSRect(x: CGFloat(index % 3) * side, y: CGFloat(index / 3) * side, width: side, height: side)
    }
    override func mouseDown(with event: NSEvent) {
        let point = convert(event.locationInWindow, from: nil)
        if let index = (0..<9).first(where: { hole($0).contains(point) }) { onHit?(index) }
    }
    override func draw(_ dirtyRect: NSRect) {
        NSBezierPath(roundedRect: bounds, xRadius: 12, yRadius: 12).addClip()
        NSColor(srgbRed: 0.80, green: 0.90, blue: 0.74, alpha: 1).setFill(); bounds.fill()
        for index in 0..<9 {
            let cell = hole(index)
            NSColor(srgbRed: 0.42, green: 0.32, blue: 0.22, alpha: 1).setFill()
            NSBezierPath(ovalIn: NSRect(x: cell.minX + 14, y: cell.maxY - 36, width: cell.width - 28, height: 22)).fill()
            if let mark = marks[index], mark.until > Date() {
                let good = mark.text.hasPrefix("+")
                let centred = NSMutableParagraphStyle(); centred.alignment = .center
                NSAttributedString(string: mark.text, attributes: [.font: NSFont.systemFont(ofSize: 20, weight: .heavy), .paragraphStyle: centred,
                    .foregroundColor: good ? NSColor(srgbRed: 0.16, green: 0.45, blue: 0.24, alpha: 1) : NSColor(srgbRed: 0.78, green: 0.20, blue: 0.16, alpha: 1)])
                    .draw(in: NSRect(x: cell.minX, y: cell.minY + 14, width: cell.width, height: 26))
            }
            guard let found = game?.slots[index] else { continue }
            let glyph = found == GrabGame.bomb ? "💣" : symbols.indices.contains(found) ? symbols[found] : "🍪"
            stamp(glyph, cell.width * 0.44, in: NSRect(x: cell.minX, y: cell.minY + 6, width: cell.width, height: cell.height - 26))
        }
    }
}

private final class SnakeView: NSView {
    var game: SnakeGame? { didSet { needsDisplay = true } }
    var face: NSImage?
    var food = "🍎"
    var onTurn: ((SnakeGame.Direction) -> Void)?
    override var isFlipped: Bool { true }
    override var acceptsFirstResponder: Bool { true }
    override func mouseDown(with event: NSEvent) { window?.makeFirstResponder(self) }

    /// Arrow keys or W A S D.
    override func keyDown(with event: NSEvent) {
        switch event.keyCode {
        case 123, 0: onTurn?(.left)
        case 124, 2: onTurn?(.right)
        case 126, 13: onTurn?(.up)
        case 125, 1: onTurn?(.down)
        default: super.keyDown(with: event)
        }
    }

    override func draw(_ dirtyRect: NSRect) {
        NSBezierPath(roundedRect: bounds, xRadius: 12, yRadius: 12).addClip()
        NSColor(srgbRed: 0.90, green: 0.94, blue: 0.86, alpha: 1).setFill(); bounds.fill()
        let side = bounds.width / CGFloat(SnakeGame.columns)
        func cell(_ index: Int) -> NSRect {
            NSRect(x: CGFloat(index % SnakeGame.columns) * side, y: CGFloat(index / SnakeGame.columns) * side, width: side, height: side)
        }
        NSColor(white: 0.3, alpha: 0.05).setFill()
        for k in 1..<SnakeGame.columns { NSRect(x: CGFloat(k) * side - 0.5, y: 0, width: 1, height: bounds.height).fill() }
        for k in 1..<SnakeGame.rows { NSRect(x: 0, y: CGFloat(k) * side - 0.5, width: bounds.width, height: 1).fill() }
        guard let game = game else { return }
        stamp(game.goldenFood ? "⭐" : food, side * 0.72, in: cell(game.food))
        for (order, index) in game.body.enumerated().reversed() {
            let rect = cell(index)
            if order == 0 {
                if let face = face {
                    face.draw(in: rect.insetBy(dx: -4, dy: -4), from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
                } else {
                    NSColor(srgbRed: 0.24, green: 0.40, blue: 0.32, alpha: 1).setFill(); NSBezierPath(ovalIn: rect).fill()
                }
            } else {
                NSColor(srgbRed: 0.36, green: 0.51, blue: 0.43, alpha: 1).setFill()
                NSBezierPath(roundedRect: rect.insetBy(dx: 2, dy: 2), xRadius: 6, yRadius: 6).fill()
            }
        }
    }
}

/// The pond: a rod on the bank, a float that lands, bobs and dips, and the catch flying out.
private final class PondView: NSView {
    enum Scene: Equatable { case idle, waiting, bite, caught(String), away(String) }
    /// Seconds since the scene began.
    var clock = 0.0 { didSet { needsDisplay = true } }
    var scene = Scene.idle { didSet { clock = 0; needsDisplay = true } }
    /// The avatar, sitting on the bank.
    var angler: NSImage? { didSet { needsDisplay = true } }
    override var isFlipped: Bool { true }

    private func emoji(_ string: String, _ size: CGFloat, at point: NSPoint, alpha: CGFloat = 1) {
        let centred = NSMutableParagraphStyle(); centred.alignment = .center
        NSAttributedString(string: string, attributes: [.font: NSFont.systemFont(ofSize: size), .paragraphStyle: centred,
                                                        .foregroundColor: NSColor.black.withAlphaComponent(alpha)])
            .draw(in: NSRect(x: point.x - size, y: point.y - size * 0.65, width: size * 2, height: size * 1.4))
    }

    private func ripple(_ centre: NSPoint, _ radius: CGFloat, _ alpha: CGFloat) {
        let ring = NSBezierPath(ovalIn: NSRect(x: centre.x - radius, y: centre.y - radius * 0.32, width: radius * 2, height: radius * 0.64))
        ring.lineWidth = 1.5; NSColor.white.withAlphaComponent(max(0, alpha)).setStroke(); ring.stroke()
    }

    override func draw(_ dirtyRect: NSRect) {
        NSBezierPath(roundedRect: bounds, xRadius: 16, yRadius: 16).addClip()
        let surface: CGFloat = 62, t = CGFloat(clock)
        NSColor(srgbRed: 0.87, green: 0.95, blue: 0.99, alpha: 1).setFill(); NSBezierPath(rect: bounds).fill()
        NSColor(srgbRed: 0.56, green: 0.80, blue: 0.92, alpha: 1).setFill()
        NSBezierPath(rect: NSRect(x: 0, y: surface, width: bounds.width, height: bounds.height - surface)).fill()
        // Slow waves, so the water is never completely still while a scene plays.
        for row in 0..<3 {
            let y = surface + 22 + CGFloat(row) * 24, wave = NSBezierPath()
            wave.move(to: NSPoint(x: 0, y: y))
            for x in stride(from: CGFloat(0), through: bounds.width, by: 8) {
                wave.line(to: NSPoint(x: x, y: y + 2.5 * sin(x / 22 + t * 1.6 + CGFloat(row))))
            }
            wave.lineWidth = 1.5; NSColor.white.withAlphaComponent(0.35).setStroke(); wave.stroke()
        }
        // The bank and the rod.
        NSColor(srgbRed: 0.52, green: 0.72, blue: 0.45, alpha: 1).setFill()
        NSBezierPath(ovalIn: NSRect(x: -50, y: surface - 14, width: 120, height: 60)).fill()
        angler?.draw(in: NSRect(x: 4, y: surface - 34, width: 38, height: 38), from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
        let handle = NSPoint(x: 34, y: surface - 6), rodTip = NSPoint(x: 96, y: 20)
        let rod = NSBezierPath(); rod.move(to: handle); rod.line(to: rodTip); rod.lineWidth = 3; rod.lineCapStyle = .round
        NSColor(srgbRed: 0.45, green: 0.31, blue: 0.20, alpha: 1).setStroke(); rod.stroke()

        let spot = NSPoint(x: 212, y: surface)
        var float: NSPoint? = nil
        switch scene {
        case .idle:
            float = nil
        case .waiting:
            // The float flies out in an arc, then bobs gently.
            let fly = min(1, t / 0.45)
            if fly < 1 {
                float = NSPoint(x: rodTip.x + (spot.x - rodTip.x) * fly, y: rodTip.y + (spot.y - rodTip.y) * fly - 46 * sin(.pi * fly))
            } else {
                float = NSPoint(x: spot.x, y: spot.y + 2 * sin((t - 0.45) * 3))
                let age = (t - 0.45).truncatingRemainder(dividingBy: 1.8) / 1.8
                ripple(spot, 8 + 22 * age, 0.8 * (1 - age))
            }
        case .bite:
            float = NSPoint(x: spot.x + 1.5 * sin(t * 40), y: spot.y + 8 + 2 * sin(t * 32))
            for k in 0..<2 { let age = (t * 2.2 + CGFloat(k) * 0.5).truncatingRemainder(dividingBy: 1); ripple(spot, 6 + 26 * age, 1 - age) }
            emoji("❗️", 22 + 3 * sin(t * 14), at: NSPoint(x: spot.x, y: spot.y - 30))
        case .caught(let icon):
            // The catch leaps out of the water toward the middle and grows.
            let rise = min(1, t / 0.55), ease = 1 - (1 - rise) * (1 - rise)
            let at = NSPoint(x: spot.x + (160 - spot.x) * ease, y: spot.y + (58 - spot.y) * ease - 34 * sin(.pi * rise))
            float = at
            if rise < 1 { ripple(spot, 8 + 30 * rise, 1 - rise) }
            emoji(icon, 22 + 26 * ease, at: NSPoint(x: at.x, y: at.y + 6 + 4 * sin(t * 5) * (rise >= 1 ? 1 : 0)))
        case .away(let icon):
            let fade = max(0, 1 - t / 1.6)
            ripple(spot, 8 + 34 * min(1, t / 0.8), 1 - min(1, t / 0.8))
            emoji(icon, 30, at: NSPoint(x: spot.x + 30 * min(1, t / 1.2), y: spot.y + 10), alpha: fade)
        }
        // The line: slack while resting, taut to the float when one is out.
        let line = NSBezierPath(); line.move(to: rodTip)
        if let end = float {
            line.curve(to: end, controlPoint1: NSPoint(x: rodTip.x + 30, y: rodTip.y + 6), controlPoint2: NSPoint(x: end.x - 20, y: end.y - 26))
        } else {
            line.line(to: NSPoint(x: rodTip.x + 2 * sin(t * 2), y: rodTip.y + 30))
        }
        line.lineWidth = 1; NSColor(white: 0.25, alpha: 0.8).setStroke(); line.stroke()
        if let at = float, scene == .waiting || scene == .bite {
            NSColor.white.setFill(); NSBezierPath(ovalIn: NSRect(x: at.x - 5, y: at.y - 6, width: 10, height: 10)).fill()
            NSColor(srgbRed: 0.90, green: 0.27, blue: 0.24, alpha: 1).setFill()
            NSBezierPath(ovalIn: NSRect(x: at.x - 5, y: at.y - 9, width: 10, height: 8)).fill()
        }
    }
}

/// The mine: sky and the pet on top, finds in the ground, a claw on a rope.
private final class MinerView: NSView {
    var round: MinerRound? { didSet { needsDisplay = true } }
    var miner: NSImage?
    var onFire: (() -> Void)?
    override var isFlipped: Bool { true }
    override var acceptsFirstResponder: Bool { true }
    override func mouseDown(with event: NSEvent) { window?.makeFirstResponder(self); onFire?() }

    /// Space or the down arrow drops the claw.
    override func keyDown(with event: NSEvent) {
        if event.keyCode == 49 || event.keyCode == 125 { onFire?() } else { super.keyDown(with: event) }
    }

    private func fill(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat) { NSColor(srgbRed: r, green: g, blue: b, alpha: 1).setFill() }

    private func draw(_ item: MinerRound.Item, at point: NSPoint) {
        let r = CGFloat(item.radius), box = NSRect(x: point.x - r, y: point.y - r, width: r * 2, height: r * 2)
        switch item.kind {
        case .gold:
            fill(0.93, 0.70, 0.16); NSBezierPath(ovalIn: box).fill()
            fill(1.0, 0.87, 0.42); NSBezierPath(ovalIn: NSRect(x: box.minX + r * 0.35, y: box.minY + r * 0.3, width: r * 0.7, height: r * 0.5)).fill()
        case .rock:
            fill(0.55, 0.52, 0.49); NSBezierPath(roundedRect: box, xRadius: r * 0.7, yRadius: r * 0.6).fill()
            fill(0.66, 0.63, 0.60); NSBezierPath(ovalIn: NSRect(x: box.minX + r * 0.4, y: box.minY + r * 0.35, width: r * 0.6, height: r * 0.4)).fill()
        case .diamond:
            let centred = NSMutableParagraphStyle(); centred.alignment = .center
            NSAttributedString(string: "💎", attributes: [.font: NSFont.systemFont(ofSize: r * 1.9), .paragraphStyle: centred])
                .draw(in: NSRect(x: point.x - r * 1.6, y: point.y - r * 1.25, width: r * 3.2, height: r * 2.6))
        }
    }

    override func draw(_ dirtyRect: NSRect) {
        NSBezierPath(roundedRect: bounds, xRadius: 14, yRadius: 14).addClip()
        let ground = CGFloat(MinerRound.pivotY) + 22
        fill(0.80, 0.91, 0.96); NSBezierPath(rect: NSRect(x: 0, y: 0, width: bounds.width, height: ground)).fill()
        fill(0.74, 0.60, 0.44); NSBezierPath(rect: NSRect(x: 0, y: ground, width: bounds.width, height: bounds.height - ground)).fill()
        fill(0.47, 0.66, 0.40); NSBezierPath(rect: NSRect(x: 0, y: ground - 4, width: bounds.width, height: 7)).fill()
        let pivot = NSPoint(x: CGFloat(MinerRound.pivotX), y: CGFloat(MinerRound.pivotY))
        miner?.draw(in: NSRect(x: pivot.x - 21, y: pivot.y - 38, width: 42, height: 42), from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
        guard let round = round else { return }
        for item in round.items { draw(item, at: NSPoint(x: item.x, y: item.y)) }
        let tip = NSPoint(x: round.tip.x, y: round.tip.y)
        let rope = NSBezierPath(); rope.move(to: pivot); rope.line(to: tip); rope.lineWidth = 2
        NSColor(srgbRed: 0.33, green: 0.27, blue: 0.22, alpha: 1).setStroke(); rope.stroke()
        if let held = round.held {
            let reach = CGFloat(held.radius)
            draw(held, at: NSPoint(x: tip.x + CGFloat(sin(round.angle)) * reach, y: tip.y + CGFloat(cos(round.angle)) * reach))
        }
        fill(0.33, 0.27, 0.22); NSBezierPath(ovalIn: NSRect(x: tip.x - 5, y: tip.y - 5, width: 10, height: 10)).fill()
    }
}

/// Seven days of toilet, walk and water counts as grouped bars.
private final class WeekView: NSView {
    var days: [(label: String, counts: [Int])] = [] { didSet { needsDisplay = true } }
    static let colors = [NSColor(srgbRed: 0.80, green: 0.66, blue: 0.47, alpha: 1), NSColor(srgbRed: 0.36, green: 0.56, blue: 0.45, alpha: 1),
                         NSColor(srgbRed: 0.33, green: 0.60, blue: 0.84, alpha: 1)]
    override var isFlipped: Bool { true }

    override func draw(_ dirtyRect: NSRect) {
        guard !days.isEmpty else { return }
        let top = CGFloat(max(4, days.flatMap { $0.counts }.max() ?? 0))
        let slot = bounds.width / CGFloat(days.count), base = bounds.height - 22, bar: CGFloat = 9
        let centred = NSMutableParagraphStyle(); centred.alignment = .center
        NSColor.black.withAlphaComponent(0.1).setFill(); NSBezierPath(rect: NSRect(x: 0, y: base, width: bounds.width, height: 1)).fill()
        for (i, day) in days.enumerated() {
            let left = CGFloat(i) * slot + (slot - bar * 3 - 4) / 2
            for (k, value) in day.counts.prefix(3).enumerated() {
                let height = max(2, (base - 6) * CGFloat(value) / top)
                Self.colors[k].withAlphaComponent(value > 0 ? 1 : 0.25).setFill()
                NSBezierPath(roundedRect: NSRect(x: left + CGFloat(k) * (bar + 2), y: base - height, width: bar, height: height), xRadius: 3, yRadius: 3).fill()
            }
            let today = i == days.count - 1
            NSAttributedString(string: today ? L("Today") : day.label, attributes: [
                .font: NSFont.systemFont(ofSize: 10, weight: today ? .bold : .regular),
                .foregroundColor: NSColor.secondaryLabelColor, .paragraphStyle: centred])
                .draw(in: NSRect(x: CGFloat(i) * slot, y: base + 5, width: slot, height: 14))
        }
    }
}

private final class GridView: NSView {
    var board = Board2048() { didSet { needsDisplay = true } }
    var onMove: ((Board2048.Move) -> Void)?
    override var isFlipped: Bool { true }
    override var acceptsFirstResponder: Bool { true }
    override func mouseDown(with event: NSEvent) { window?.makeFirstResponder(self) }

    /// Arrow keys or W A S D.
    override func keyDown(with event: NSEvent) {
        switch event.keyCode {
        case 123, 0: onMove?(.left)
        case 124, 2: onMove?(.right)
        case 126, 13: onMove?(.up)
        case 125, 1: onMove?(.down)
        default: super.keyDown(with: event)
        }
    }

    private static func tint(_ value: Int) -> NSColor {
        guard value > 0 else { return NSColor(white: 1, alpha: 0.45) }
        if value <= 4 { return NSColor(srgbRed: 0.97, green: value == 2 ? 0.94 : 0.89, blue: value == 2 ? 0.87 : 0.77, alpha: 1) }
        let step = CGFloat(min(11, Int(log2(Double(value)))) - 3) / 8
        return NSColor(calibratedHue: 0.40 - 0.37 * step, saturation: 0.48, brightness: 0.74, alpha: 1)
    }

    override func draw(_ dirtyRect: NSRect) {
        NSColor(srgbRed: 0.87, green: 0.83, blue: 0.76, alpha: 1).setFill()
        NSBezierPath(roundedRect: bounds, xRadius: 12, yRadius: 12).fill()
        let gap: CGFloat = 8, side = (bounds.width - gap * 5) / 4
        let centred = NSMutableParagraphStyle(); centred.alignment = .center
        for index in 0..<16 {
            let value = board.cells[index]
            let cell = NSRect(x: gap + CGFloat(index % 4) * (side + gap), y: gap + CGFloat(index / 4) * (side + gap), width: side, height: side)
            Self.tint(value).setFill(); NSBezierPath(roundedRect: cell, xRadius: 8, yRadius: 8).fill()
            guard value > 0 else { continue }
            let size: CGFloat = value < 100 ? 26 : value < 1000 ? 21 : 16
            let label = NSAttributedString(string: "\(value)", attributes: [
                .font: NSFont.systemFont(ofSize: size, weight: .bold),
                .foregroundColor: value <= 4 ? NSColor(white: 0.32, alpha: 1) : NSColor.white, .paragraphStyle: centred])
            let height = label.size().height
            label.draw(in: NSRect(x: cell.minX, y: cell.midY - height / 2, width: cell.width, height: height))
        }
    }
}

/// Play, shown in a popover attached to the pet: raise the pet, go fishing, draw a daily fortune, play 2048.
final class GameWindow: NSObject, NSTabViewDelegate, NSTextFieldDelegate {
    private let store: GameStore
    /// Supplies the avatar currently shown on the card.
    var avatarImage: (() -> NSImage?)?
    /// Supplies the last `n` days of counts, oldest first.
    var history: ((Int) -> [(label: String, counts: [Int])])?
    private var popover: NSPopover?
    var isShowing: Bool { popover?.isShown == true }
    var hasPendingCasinoRound: Bool { casinoRound?.finished == false }
    private var content: NSView?
    private var tabs = NSTabView()
    private var picker: NSSegmentedControl?
    /// Games opens two categories; each category has its own compact landing page.
    private static let sections = ["Shop", "Pet", "Games", "Tasks", "Week"]
    /// Stable page identifiers shared with the menu-bar and right-click shortcuts.
    static let quickDestinations: [(label: String, page: String)] = [("Games", "Games"), ("Mini Games", "Mini Games"), ("Casino", "Casino"), ("Shop", "Shop"), ("Pet", "Pet"), ("Events", "Tasks"), ("Week", "Week")]
    /// Contextual return path (e.g. a game launched from an event mission). It is UI-only.
    private var returnRoute: (page: String, parent: String)?
    private static let miniGames = ["Mine", "Fishing", "Snake", "Match", "Sudoku", "Gomoku", "Grab", "Moles", "2048", "Lantern Flip", "Courier Trail"]
    private static let casinoGames = ["Blackjack", "Texas Hold’em", "Player / Banker", "Deal or No Deal", "Higher or Lower", "Lucky Dice"]
    private static let casinoPages = ["Casino Table", "Deal or No Deal", "Higher or Lower", "Lucky Dice"]
    private static let names = sections + ["Mini Games", "Casino"] + miniGames + casinoPages + ["Guide"]
    private var back: NSButton?
    private var backRow: NSView?
    private var hubTiles: [Tile] = []
    private var tiles: [Tile] = []
    private var casinoTiles: [Tile] = []
    private var casinoRound: CasinoRound?
    private var casinoMode: CasinoRound.Mode = .blackjack
    private let casinoTitle = text("", 20, .bold, wrap: 420)
    private var casinoPageBuilt = false
    private let casinoStakeField = NSTextField(string: "100")
    private var casinoWagerWasEdited = false
    private var casinoMaxButton: NSButton?
    private let casinoWagerHint = text("", 11, wrap: 420)
    private var casinoStart: NSButton?, casinoAction1: NSButton?, casinoAction2: NSButton?, casinoAction3: NSButton?, casinoAction4: NSButton?
    private var pokerBetButtons: [NSButton] = []
    private var pokerBetRow: NSView?
    private let casinoMoney = text("", 12, .semibold, wrap: 420)
    private var casinoRulesDetail = ""
    private let casinoRivalLabel = text("", 12, .semibold, wrap: 202), casinoPlayerLabel = text("", 12, .semibold, wrap: 202)
    private let casinoBoardLabel = text("", 11, .semibold)
    private var casinoBoardPane: NSView?
    private var casinoHands: NSStackView?
    private var casinoDealRow: NSView?
    private var nextPokerButtonIsPlayer = true
    private let casinoRivalCards = CasinoCardStrip(), casinoPlayerCards = CasinoCardStrip(), casinoBoardCards = CasinoCardStrip()
    private let casinoStatus = text("", 14, .semibold, wrap: 420)
    private let casinoPayout = text("", 12, .medium, wrap: 420)
    private let hubHud = text("", 13, .medium, wrap: 420)
    private var hubTasks: NSButton?, hintButton: NSButton?
    private let hubToday = text("", 12, wrap: 400), checkLabel = text("", 13)
    private var checkButton: NSButton?, badgeViews: [BadgeView] = []
    private var eventMissionsPane: NSView?, eventCollectionPane: NSView?, eventBadgesPane: NSView?
    private var guideEntries: [(String, String)] = []
    private let guideHeading = text("", 18, .bold, wrap: 410), guideBody = text("", 13, wrap: 410)
    private var taskLabels: [NSTextField] = [], taskButtons: [NSButton] = [], eventPlayButtons: [NSButton] = []
    private let eventTitle = text("", 22, .bold, wrap: 410)
    private let eventDescription = text("", 12, wrap: 410)
    private let eventInstructions = text("", 11, wrap: 410)
    private let eventStatus = text("", 14, .semibold, wrap: 410)
    private let eventClaimStatus = text("", 12, .medium, wrap: 410)
    private var claimReadyButton: NSButton?
    private let eventCollectionLabel = text("", 13, .semibold, wrap: 410)
    private var eventCollectionRows: [NSTextField] = []
    private let eventProgressBar = NSProgressIndicator()
    private var drawEventButton: NSButton?
    private let taskNote = text(" ", 12, wrap: 410)
    private let grabView = GrabView(), grabHud = text("", 13, .medium), grabNote = text("", 13)
    private var grabButton: NSButton?, grabTimer: Timer?, grabTired = false, grabPaused = false
    private let week = WeekView(), weekTotals = text("", 14, .medium), weekStreak = text("", 13), puzzleNote = text(" ", 12)

    private let face = NSImageView(), wardrobeStatus = text("", 11, .medium, wrap: 110)
    private let levelLabel = text("", 16, .semibold), coinLabel = text("", 13)
    private let xpBar = ProgressBar(), petNote = text(" ", 12, wrap: 410)
    private var snackButtons: [NSButton] = [], accessoryButtons: [NSButton] = []
    private var snackDetails: [NSTextField] = []
    private let feedingHud = text("", 12, .semibold, wrap: 410)
    private let luxuryHud = text("", 12, .semibold, wrap: 410)
    private let luxuryReward = text("", 12, .semibold, wrap: 410)
    private let luxuryShowcase = text("", 24, .medium, wrap: 410)
    private let luxuryDisplayed = text("", 11, wrap: 410)
    private let luxuryNote = text("", 11, wrap: 410)
    private var luxuryButtons: [NSButton] = []
    private var weeklyButton: NSButton?
    private var petCarePane: NSView?, petCollectionPane: NSView?, petJournalPane: NSView?
    private let careTitle = text("", 20, .semibold, wrap: 410), careStats = text("", 13, .medium, wrap: 410)
    private let careProgress = ProgressBar(), careTarget = text("", 12, wrap: 410), careNote = text("", 12, wrap: 410)
    private let careMilestones = text("", 13, .medium, wrap: 410)
    private var brushButton: NSButton?

    private enum Cast { case idle, waiting, bite }
    private var cast = Cast.idle
    private var fishTimer: Timer?
    private let pond = PondView(), fishNote = text("", 13), collection = text("", 17, wrap: 360), basketLabel = text("", 15, wrap: 360)
    private var pondTimer: Timer?
    /// The current cast was made without energy.
    private var tiredCast = false
    /// When the fish bit, to reward a fast reel.
    private var biteTime = Date()
    private var fishButton: NSButton?
    private var sellButton: NSButton?

    private let mine = MinerView(), mineNote = text("", 13), mineHud = text("", 13, .medium)
    private var mineButton: NSButton?
    private var mineTimer: Timer?
    private let fullLabel = text("", 12, .medium, wrap: 400), perkLabel = text("", 11, wrap: 400)

    /// The chosen avatar's name, which sets the pictures the games use.
    var avatarName: (() -> String)?
    private var symbols: [String] { PetTheme.symbols(avatarName?() ?? "") }
    private let snakeView = SnakeView(), snakeHud = text("", 13, .medium), snakeNote = text("", 13)
    private var snakeButton: NSButton?, snakeTimer: Timer?, snakeTired = false, snakePaused = false, snakeWaiting = false
    private let weekRecords = text("", 12, wrap: 400)
    private let sudokuHud = text("", 12, .medium), puzzleNext = text("", 12)
    private let memoryView = MemoryView(), memoryHud = text("", 13, .medium), memoryNote = text("", 13)
    private var memoryButton: NSButton?, memoryTired = false
    private var lantern = LanternFlip.fresh { Int.random(in: 0..<$0) }
    private var lanternButtons: [NSButton] = []
    private var lanternUndo: NSButton?, lanternRetry: NSButton?, lanternHint: NSButton?
    private var lanternHintIndex: Int?
    private let lanternProgress = text("", 11, wrap: 400)
    private let lanternStatus = text("", 13, .medium, wrap: 400)
    private var courier = CourierTrail.fresh { Int.random(in: 0..<$0) }
    private var courierButtons: [NSButton] = []
    private var courierUndo: NSButton?, courierRetry: NSButton?
    private let courierStatus = text("", 13, .medium, wrap: 400), courierBest = text("", 12, wrap: 400)
    private let gomokuView = GomokuView(), gomokuHud = text("", 13, .medium), gomokuNote = text("", 13)
    private var gomokuButton: NSButton?, gomokuTired = false, gomokuEasy = false, rivalPicker: NSSegmentedControl?
    private let hubEnergy = text("", 12, wrap: 400), taskReset = text("", 11, wrap: 400)
    private let miniGamesEnergy = text("", 12, .semibold, wrap: 420)
    private let shopTitle = text("", 15, .semibold), shopRate = text("", 12, wrap: 420), tillLabel = text("", 13, .medium)
    private let orderLabel = text("", 12, wrap: 420), shopNote = text(" ", 12, wrap: 420)
    private var collectButton: NSButton?, serveButton: NSButton?, stationLabels: [NSTextField] = [], stationButtons: [NSButton] = [], shopTimer: Timer?
    private var stationStats: [NSTextField] = []
    private var shopServicePane: NSView?, shopCafePane: NSView?, shopManagementPane: NSView?, shopStaffPane: NSView?
    private weak var shopModePicker: NSSegmentedControl?
    private let cafeHud = text("", 13, .semibold, wrap: 420), cafeOrder = text("", 24, .semibold, wrap: 420)
    private let cafeNote = text("", 12, wrap: 420), cafeProgress = ProgressBar()
    private let cafeStats = text("", 12, .medium, wrap: 420)
    private weak var cafeModePicker: NSSegmentedControl?
    private var cafeMode: CafeShiftMode = .classic
    private var cafeButtons: [NSButton] = [], cafeStart: NSButton?
    private var cafeRound: CafeRush?, cafeTimer: Timer?, cafeClock = 0.0, cafeTired = false
    private var dishButtons: [NSButton] = [], staffButtons: [NSButton] = [], decorButtons: [NSButton] = []
    private let shopGoal = text("", 11, wrap: 420)
    private var rushButton: NSButton?
    private let shopScene = ShopSceneView()
    private let moleView = MoleView(), moleHud = text("", 13, .medium), moleNote = text("", 13, wrap: 400)
    private var moleButton: NSButton?, moleTired = false, moleStart = Date()
    private let sudokuView = SudokuView(), sudokuTitle = text("", 14, .semibold), sudokuNote = text("", 12.5, wrap: 430)
    private var sudokuUndo: NSButton?, sudokuButton: NSButton?, sudokuTired = false, sudokuStart = Date(), boardPicker: NSSegmentedControl?


    private let dealHud = text("", 13, .medium, wrap: 420), dealNote = text("", 12, wrap: 420), dealOffer = text("", 20, .semibold)
    private var dealRound: DealRound?
    private let dealReveal = text("", 13, .semibold, wrap: 420)
    private let dealPayout = text("", 19, .bold, wrap: 420)
    private var dealCases: [NSButton] = [], dealPrizes: [NSTextField] = [], dealStart: NSButton?, dealAccept: NSButton?, dealReject: NSButton?, dealKeep: NSButton?, dealSwap: NSButton?
    private var dealOfferActions: NSView?, dealFinalActions: NSView?
    private let higherHud = text("", 14, .medium, wrap: 420), higherNote = text("", 13, wrap: 420), higherCard = PlayingCardFace(), higherNextCard = PlayingCardFace()
    private var higherPayoutLabels: [NSTextField] = []
    private var higherNumber: Int?, higherScore = 0, higherActive = false, higherTired = false, higherHigher: NSButton?, higherLower: NSButton?, higherStart: NSButton?
    private let diceHud = text("", 14, .medium, wrap: 420), diceNote = text("", 13, wrap: 420), diceFace = text("🎲", 62, .bold)
    private var diceStart: NSButton?, diceRolling = false, diceHasRolled = false, dicePayoutLabels: [NSTextField] = []
    private let diceEnergy = text("", 12, .medium)

    private let grid = GridView(), scoreLabel = text("", 13, .medium)
    private var board = Board2048()
    private let roll: (Int) -> Int = { Int.random(in: 0..<$0) }

    init(store: GameStore) {
        self.store = store
        let refunded = store.refundInterruptedCasinoWager()
        if refunded > 0 {
            // Run the app-level refresh only after this lazy window has finished initializing.
            DispatchQueue.main.async { store.onChange?() }
        }
    }

    /// Opens the games in a popover attached to the pet, or closes it when it is already open.
    func show(from view: NSView, rect: NSRect, section: String? = nil) {
        if let open = popover, open.isShown {
            if let section = section { self.open(section); refresh(); return }
            pauseSnake(); pauseGrab(); open.close(); return
        }
        if content == nil { build() }
        if let section = section { open(section) }
        refresh()
        guard let content = content else { return }
        let pop = NSPopover(); pop.behavior = .transient; pop.appearance = NSAppearance(named: .aqua)
        let controller = NSViewController(); controller.view = content
        pop.contentViewController = controller; pop.contentSize = content.frame.size
        popover = pop
        NSApp.activate(ignoringOtherApps: true)
        pop.delegate = self
        pop.show(relativeTo: rect, of: view, preferredEdge: .maxY)
        focusGrid()
    }

    /// Native screenshot fixture for the desktop smoke suite.
    func previewForTests(section: String, management: Bool = false) -> NSView {
        if content == nil { build() }
        open(section)
        if section == "Sudoku" && sudokuView.puzzle == nil { startSudoku() }
        if section == "Shop", let mode = shopModePicker {
            mode.selectedSegment = management ? 2 : 0; pickShopMode(mode)
        }
        if section == "Casino Table" {
            casinoMode = management ? .poker : .blackjack
            casinoRound = nil
        }
        refresh()
        let view = content!
        view.layoutSubtreeIfNeeded()
        return view
    }

    /// Forgets the built views so they are made again in the current language.
    func reset() { grabTimer?.invalidate(); grabTimer = nil; grabPaused = false; snakeTimer?.invalidate(); snakeTimer = nil; snakeWaiting = false; snakePaused = false; pondTimer?.invalidate(); pondTimer = nil; mineTimer?.invalidate(); mineTimer = nil; mine.round = nil; popover?.close(); popover = nil; content = nil }

    private func build() {
        let screenHeight = NSScreen.main?.visibleFrame.height ?? 720
        let frame = NSRect(x: 0, y: 0, width: 500, height: min(680, max(460, screenHeight - 40)))
        board = store.board ?? Board2048.fresh(roll)
        tabs = NSTabView()
        let pages = [shopPage(), petPage(), hubPage(), tasksPage(), weekPage(),
                     miniGamesPage(), casinoHubPage(),
                     minePage(), fishingPage(), snakePage(), memoryPage(), sudokuPage(), gomokuPage(), grabPage(), molesPage(), puzzlePage(), lanternPage(), courierPage(),
                     casinoPage(), dealPage(), higherPage(), dicePage(), guidePage()]
        for (title, view) in zip(Self.names, pages) {
            let item = NSTabViewItem(identifier: title); item.label = title; item.view = view
            tabs.addTabViewItem(item)
        }
        tabs.tabViewType = .noTabsNoBorder
        let control = NSSegmentedControl(labels: Self.sections.map { L($0 == "Tasks" ? "Events" : $0) }, trackingMode: .selectOne, target: self, action: #selector(pick(_:)))
        let start = Self.names.firstIndex(of: store.tab ?? "") ?? 0
        tabs.selectTabViewItem(at: start)
        picker = control; tabs.delegate = self
        control.widthAnchor.constraint(equalToConstant: 360).isActive = true
        let leave = ActionButton("‹") { [weak self] in self?.backToParent() }
        leave.controlSize = .regular; leave.font = .systemFont(ofSize: 12, weight: .medium); back = leave
        leave.widthAnchor.constraint(equalToConstant: 105).isActive = true
        backRow = leave
        let header = row([leave, control], gap: 8)
        header.detachesHiddenViews = true
        let root = NSView(frame: frame)
        for view in [header, tabs] as [NSView] { root.addSubview(view); view.translatesAutoresizingMaskIntoConstraints = false }
        syncSections()
        NSLayoutConstraint.activate([
            header.topAnchor.constraint(equalTo: root.topAnchor, constant: 12),
            header.centerXAnchor.constraint(equalTo: root.centerXAnchor),
            tabs.topAnchor.constraint(equalTo: header.bottomAnchor, constant: 8),
            tabs.leadingAnchor.constraint(equalTo: root.leadingAnchor),
            tabs.trailingAnchor.constraint(equalTo: root.trailingAnchor), tabs.bottomAnchor.constraint(equalTo: root.bottomAnchor)])
        content = root
    }

    @objc private func pick(_ sender: NSSegmentedControl) {
        guard Self.sections.indices.contains(sender.selectedSegment) else { syncSections(); return }
        open(Self.sections[sender.selectedSegment])
    }
    private func open(_ name: String, returningTo parent: String? = nil) {
        guard Self.names.contains(name) else { return }
        returnRoute = parent.map { (page: name, parent: $0) }
        tabs.selectTabViewItem(withIdentifier: name)
        // Selection may be unchanged when switching the entry path to the same page.
        syncSections()
    }

    private func parentPage(of current: String) -> String {
        if let route = returnRoute, route.page == current { return route.parent }
        if Self.miniGames.contains(current) { return "Mini Games" }
        if Self.casinoPages.contains(current) { return "Casino" }
        return "Games"
    }

    private func backToParent() {
        let current = tabs.selectedTabViewItem?.identifier as? String ?? "Games"
        open(parentPage(of: current))
    }

    private func openCasinoMode(_ mode: CasinoRound.Mode, returningTo parent: String? = nil) {
        if let activeRound = casinoRound, !activeRound.finished {
            casinoMode = activeRound.mode
        } else {
            casinoMode = mode
            casinoRound = nil
        }
        open("Casino Table", returningTo: parent)
        refreshCasino()
    }

    /// Keeps the return button tied to the parent game category.
    private func syncSections() {
        let current = tabs.selectedTabViewItem?.identifier as? String ?? "Pet"
        let parent = parentPage(of: current)
        picker?.selectedSegment = Self.sections.firstIndex(of: current) ?? Self.sections.firstIndex(of: parent) ?? 2
        backRow?.isHidden = Self.sections.contains(current)
        let parentLabel = L(parent == "Tasks" ? "Events" : parent)
        let destination = String(format: L("Back to %@"), parentLabel)
        back?.title = "‹ " + parentLabel
        back?.toolTip = destination; back?.setAccessibilityLabel(destination)
    }

    func tabView(_ tabView: NSTabView, didSelect tabViewItem: NSTabViewItem?) {
        store.tab = tabViewItem?.identifier as? String
        syncSections(); refresh(); focusGrid()
    }

    private func wireKeyboardTiles(_ views: [Tile], columns: Int) {
        guard columns > 0 else { return }
        for (i, tile) in views.enumerated() {
            tile.keyboardLeft = i % columns > 0 ? views[i - 1] : nil
            tile.keyboardRight = i % columns < columns - 1 && i + 1 < views.count ? views[i + 1] : nil
            tile.keyboardUp = i >= columns ? views[i - columns] : nil
            tile.keyboardDown = i + columns < views.count ? views[i + columns] : nil
        }
    }

    private func focusGrid() {
        if tabs.selectedTabViewItem?.identifier as? String != "Snake" { pauseSnake() }
        if tabs.selectedTabViewItem?.identifier as? String != "Grab" { pauseGrab() }
        switch tabs.selectedTabViewItem?.identifier as? String {
        case "Games": if let first = hubTiles.first { first.window?.makeFirstResponder(first) }
        case "Mini Games": if let first = tiles.first { first.window?.makeFirstResponder(first) }
        case "Casino": if let first = casinoTiles.first { first.window?.makeFirstResponder(first) }
        case "2048": grid.window?.makeFirstResponder(grid)
        case "Snake": snakeView.window?.makeFirstResponder(snakeView)
        case "Mine": mine.window?.makeFirstResponder(mine)
        default: break
        }
    }

    func refresh() {
        guard content != nil else { return }
        refreshPet(); refreshMine(); refreshFishing(); refreshSnake(); refreshMemory(); refreshSudoku(); refreshGomoku(); refreshPuzzle(); refreshWeek(); refreshHub(); refreshMiniGames(); refreshCasinoHub(); refreshTasks(); refreshGrab(); refreshShop(); refreshMoles(); refreshDeal(); refreshHigher(); refreshDice(); refreshCasino()
    }

    // MARK: Pet

    @objc private func pickPetMode(_ sender: NSSegmentedControl) {
        petCarePane?.isHidden = sender.selectedSegment != 0
        petCollectionPane?.isHidden = sender.selectedSegment != 1
        petJournalPane?.isHidden = sender.selectedSegment != 2
        let panes = [petCarePane, petCollectionPane, petJournalPane]
        let pane = panes.indices.contains(sender.selectedSegment) ? panes[sender.selectedSegment] : nil
        if let scroll = pane?.enclosingScrollView {
            scroll.contentView.scroll(to: .zero); scroll.reflectScrolledClipView(scroll.contentView)
        }
    }

    private func petPage() -> NSView {
        face.imageScaling = .scaleProportionallyUpOrDown
        face.widthAnchor.constraint(equalToConstant: 108).isActive = true
        face.heightAnchor.constraint(equalToConstant: 108).isActive = true
        face.setAccessibilityElement(true)
        wardrobeStatus.textColor = .secondaryLabelColor
        fullLabel.widthAnchor.constraint(lessThanOrEqualToConstant: 310).isActive = true
        perkLabel.widthAnchor.constraint(lessThanOrEqualToConstant: 310).isActive = true
        xpBar.widthAnchor.constraint(equalToConstant: 220).isActive = true
        xpBar.heightAnchor.constraint(equalToConstant: 8).isActive = true
        snackButtons = PetCare.snacks.indices.map { index in ActionButton("") { [weak self] in self?.feed(index) } }
        accessoryButtons = PetCare.accessories.indices.map { index in
            let button = ActionButton("") { [weak self] in self?.dress(index) }
            button.widthAnchor.constraint(equalToConstant: 132).isActive = true
            return button
        }
        let help = text(L("Feeding permanently raises XP. Full pets: passive shop income +20%"), 11, wrap: 400)
        help.textColor = .secondaryLabelColor
        fullLabel.alignment = .center; perkLabel.alignment = .center; perkLabel.textColor = .secondaryLabelColor
        snackDetails = []
        let snacks = PetCare.snacks.enumerated().map { index, snack -> NSView in
            let details = text(String(format: L("⚡ +%d · +%d XP · %d h full"), snack.energy, snack.xp, snack.hours), 12, wrap: 264)
            details.alignment = .left; details.widthAnchor.constraint(equalToConstant: 252).isActive = true
            snackDetails.append(details)
            snackButtons[index].widthAnchor.constraint(equalToConstant: 156).isActive = true
            return row([details, snackButtons[index]], gap: 8)
        }
        luxuryButtons = GameStore.luxuryItems.map { item in
            let button = ActionButton("") { [weak self] in
                guard let self = self else { return }
                let bought = self.store.buyLuxury(item)
                self.luxuryNote.stringValue = bought ? L("Added to your collection.") : L("Not enough coins yet.")
                if bought { self.onCheer?(nil) }
                self.refresh()
            }
            button.widthAnchor.constraint(equalToConstant: 100).isActive = true
            button.heightAnchor.constraint(equalToConstant: 28).isActive = true
            button.font = .systemFont(ofSize: 11)
            return button
        }
        let weekly = ActionButton("") { [weak self] in
            guard let self = self else { return }
            self.luxuryNote.stringValue = self.store.buyLuxury(self.store.weeklyItem) ? L("Weekly collectible purchased!") : L("Not enough coins yet.")
            self.refresh()
        }
        weekly.widthAnchor.constraint(equalToConstant: 410).isActive = true
        weeklyButton = weekly
        let luxuryCards = GameStore.luxuryItems.enumerated().map { index, item in
            column([text(L(item.name), 11, .medium, wrap: 100), luxuryButtons[index]], gap: 3)
        }
        let groups = [("Pet homes", "home"), ("Rare wardrobe", "style"), ("Restaurant themes", "branch")]
        var luxury: [NSView] = [luxuryHud, luxuryReward, luxuryShowcase, luxuryDisplayed]
        for (title, prefix) in groups {
            let indexes = GameStore.luxuryItems.indices.filter { GameStore.luxuryItems[$0].id.hasPrefix(prefix + ".") }
            luxury.append(text(L(title), 12, .semibold))
            for start in stride(from: 0, to: indexes.count, by: 4) {
                let views = indexes[start..<min(start + 4, indexes.count)].map { luxuryCards[$0] }
                luxury.append(row(views, gap: 7))
            }
        }
        luxury += [text(L("Weekly limited collectible"), 12, .semibold), weekly, luxuryNote,
            text(L("Collect and display luxury items in your shop. They do not increase income."), 11, wrap: 410)]
        let profile = row([column([face, wardrobeStatus], gap: 2), column([levelLabel, xpBar, coinLabel, fullLabel, perkLabel], gap: 4)], gap: 20)
        let care = column([profile, text(L("SNACKS"), 11, .semibold), feedingHud] + snacks +
                           [text(L("ACCESSORIES"), 11, .semibold), row(Array(accessoryButtons[0..<3])), row(Array(accessoryButtons[3...])), petNote, help], gap: 8)
        let collection = column(luxury, gap: 7)
        careProgress.widthAnchor.constraint(equalToConstant: 410).isActive = true
        careProgress.heightAnchor.constraint(equalToConstant: 8).isActive = true
        careTarget.textColor = .secondaryLabelColor
        let brush = ActionButton("") { [weak self] in
            guard let self = self, self.store.brushPet() else { return }
            self.careNote.stringValue = L("Your pet looks refreshed!")
            self.onCheer?(nil)
            self.refreshPet()
        }
        brush.controlSize = .large; brush.widthAnchor.constraint(equalToConstant: 410).isActive = true
        brushButton = brush
        let journal = column([careTitle, careStats, careProgress, careTarget, brush, careNote,
                              text(L("Companionship milestones"), 13, .semibold), careMilestones,
                              text(L("Brush once a day to build your care journal. This is cosmetic: no coins, energy or XP are awarded."), 11, wrap: 410)], gap: 12)
        petCarePane = care; petCollectionPane = collection; petJournalPane = journal
        collection.isHidden = true; journal.isHidden = true
        let mode = NSSegmentedControl(labels: [L("Pet care"), L("Luxury collection"), L("Care journal")], trackingMode: .selectOne, target: self, action: #selector(pickPetMode(_:)))
        mode.selectedSegment = 0; mode.widthAnchor.constraint(equalToConstant: 420).isActive = true
        return page(column([care, collection, journal], gap: 12), header: mode)
    }

    private func feed(_ index: Int) {
        let snack = PetCare.snacks[index], before = PetCare.level(xp: store.xp)
        let previousEnergy = store.feedingEnergyToday
        if store.feed(index) {
            let gained = max(0, store.feedingEnergyToday - previousEnergy)
            let level = PetCare.level(xp: store.xp)
            if level > before { onCheer?(String(format: L("🎉 Level %d!"), level)) } else { onFed?() }
            petNote.stringValue = level > before ? String(format: L("Level %d! +%d energy · +%d XP"), level, gained, snack.xp) : String(format: L("Yum! +%d energy · +%d XP"), gained, snack.xp)
        } else {
            petNote.stringValue = store.feedingsToday >= GameStore.dailyFeedingLimit ? L("Feeding limit reached. Come back tomorrow!") : L("Not enough coins yet.")
        }
        refreshPet()
    }

    private func dress(_ index: Int) {
        let item = PetCare.accessories[index]
        let ownedBefore = store.owned.contains(item.icon)
        if store.chooseAccessory(index) {
            let message = store.wearing == item.icon ? (ownedBefore ? "Now wearing %@." : "Purchased and equipped %@.") : "Removed %@."
            petNote.stringValue = String(format: L(message), L(item.name))
        } else {
            petNote.stringValue = L("Not enough coins yet.")
        }
        refreshPet()
    }

    private func refreshPet() {
        let avatarID = avatarName?() ?? "cat"
        let character = Avatar(rawValue: avatarID) ?? .cat
        let photo = avatarID == "photo" ? avatarImage?() : nil
        face.image = character.portrait(photo: photo, accessory: store.wearing)
        let worn = PetCare.accessories.first { $0.icon == store.wearing }
        let outfit = worn.map { String(format: L("Wearing %@"), L($0.name)) } ?? L("No accessory equipped")
        wardrobeStatus.stringValue = outfit + "\n" + String(format: L("%d/%d accessories"), PetCare.accessories.filter { store.owned.contains($0.icon) }.count, PetCare.accessories.count)
        face.setAccessibilityLabel(String(format: L("Pet preview: %@"), outfit))
        let xp = store.xp, level = PetCare.level(xp: xp)
        let floor = PetCare.xp(forLevel: level), next = PetCare.xp(forLevel: level + 1)
        levelLabel.stringValue = String(format: L("Level %d"), level)
        xpBar.value = Double(xp - floor) / Double(max(1, next - floor))
        let hours = (store.fullSeconds() + 3599) / 3600
        fullLabel.stringValue = hours > 0 ? String(format: L("😋 Full for %d h · Games +20%% · Recharge ×2"), hours) : L("🍽️ Hungry · Feed for faster recharge and game rewards +20%")
        let perk = PetCare.perk(level: level)
        perkLabel.stringValue = perk == 0 ? L("From level 2: 1 more energy each day and luckier fishing, per level.")
            : String(format: L("Level bonus: +%d daily energy, higher recharge cap, luckier fishing"), perk)
        coinLabel.stringValue = String(format: L("💰 %@ coins  ·  %d XP to level %d"), Num.short(store.coins), next - xp, level + 1)
        coinLabel.toolTip = String(format: L("Exact balance: %@ coins"), String(store.coins))
        let feedingLimitReached = store.feedingsToday >= GameStore.dailyFeedingLimit
        feedingHud.stringValue = String(format: L("Today: %d/%d feedings · %d/%d energy earned"), store.feedingsToday, GameStore.dailyFeedingLimit, store.feedingEnergyToday, GameStore.dailyFeedingEnergyLimit)
        feedingHud.toolTip = L("You can feed up to 5 times daily. Feeding energy can exceed 30.")
        feedingHud.textColor = feedingLimitReached ? .secondaryLabelColor : .labelColor
        for (index, button) in snackButtons.enumerated() {
            let snack = PetCare.snacks[index]
            button.title = "\(snack.icon) \(L(snack.name)) · \(snack.cost)"
            let details = String(format: L("⚡ +%d · +%d XP · %d h full"), store.feedingEnergyReward(index), snack.xp, snack.hours)
            button.toolTip = feedingLimitReached ? L("Feeding limit reached. Come back tomorrow!") : details
            if snackDetails.indices.contains(index) { snackDetails[index].stringValue = details }
            button.isEnabled = !feedingLimitReached && store.coins >= snack.cost
        }
        let journal = store.careJournal
        careTitle.stringValue = "🐾 " + L(journal.title)
        careStats.stringValue = String(format: L("%d care days · %d day streak · Best %d"), journal.total, store.careStreak, journal.best)
        if let next = journal.next {
            let previous = CareJournal.milestones.last(where: { $0.days <= journal.total })?.days ?? 0
            careProgress.value = Double(journal.total - previous) / Double(max(1, next.days - previous))
            careTarget.stringValue = String(format: L("Next: %@ · %d care days to go"), L(next.title), next.days - journal.total)
        } else {
            careProgress.value = 1
            careTarget.stringValue = L("All companionship milestones unlocked!")
        }
        careMilestones.stringValue = CareJournal.milestones.dropFirst().map { goal in
            (journal.total >= goal.days ? "✓ " : "🔒 ") + L(goal.title) + "  ·  " + String(format: L("%d care days"), goal.days)
        }.joined(separator: "\n")
        brushButton?.title = store.canBrushPet ? L("Brush your pet") : L("Brushed today")
        brushButton?.isEnabled = store.canBrushPet
        if store.canBrushPet { careNote.stringValue = "" }
        let selections = store.luxurySelected
        let selected = GameStore.luxuryItems.filter { selections.values.contains($0.id) }
        let collected = GameStore.luxuryItems.filter { store.luxuryOwned.contains($0.id) }.count
        luxuryHud.stringValue = L(store.spendingRank) + " · " + String(format: L("Spent %@ · %d/%d collected · %d weekly"), Num.short(store.lifetimeSpent), collected, GameStore.luxuryItems.count, store.weeklyCollectionCount)
        if let next = ArcadeEconomy.nextSpendingMilestone(spent: store.lifetimeSpent) {
            luxuryReward.stringValue = String(format: L("Active game rewards ×%d"), store.arcadeMultiplier) + " · " + String(format: L("Spend %@ more coins for the next multiplier"), Num.short(next - store.lifetimeSpent))
        } else if store.shopStars < GameStore.stationMax * GameStore.stations.count {
            luxuryReward.stringValue = String(format: L("Active game rewards ×%d"), store.arcadeMultiplier) + " · " + String(format: L("Upgrade %d more shop levels for +1×"), 3 - store.shopStars % 3)
        } else {
            luxuryReward.stringValue = String(format: L("Active game rewards ×%d"), store.arcadeMultiplier) + " · " + L("Maximum game reward multiplier reached")
        }
        luxuryReward.stringValue += " · " + String(format: L("Shop bonus +%d×"), store.shopStars / 3)
        luxuryShowcase.stringValue = selected.isEmpty ? "🏡  🐾  ✨" : selected.map { $0.icon }.joined(separator: "   ")
        luxuryDisplayed.stringValue = selected.isEmpty ? L("Choose a collection item to display it in your shop.") : String(format: L("On display in your shop: %@"), selected.map { L($0.name) }.joined(separator: " · "))
        for (index, button) in luxuryButtons.enumerated() {
            let item = GameStore.luxuryItems[index]
            let owned = store.luxuryOwned.contains(item.id), chosen = selections.values.contains(item.id)
            button.title = item.icon + " " + (chosen ? L("Selected") : owned ? L("Display") : Num.short(item.cost))
            button.toolTip = L(item.name) + " · " + String(item.cost) + " " + L("coins")
            button.isEnabled = !chosen && (owned || store.coins >= item.cost)
        }
        let weekly = store.weeklyItem
        let claimed = store.luxuryOwned.contains(weekly.id)
        weeklyButton?.title = weekly.icon + " " + L(weekly.name) + " · " + (claimed ? L("Collected") : Num.short(weekly.cost))
        weeklyButton?.isEnabled = !claimed && store.coins >= weekly.cost
        for (index, button) in accessoryButtons.enumerated() {
            let item = PetCare.accessories[index], owned = store.owned.contains(item.icon)
            let action = store.wearing == item.icon ? "Take off %@" : "Wear %@"
            button.title = owned ? String(format: L(action), item.icon) : "\(item.icon) \(L(item.name)) · \(item.cost)"
            let description = owned ? String(format: L(action), L(item.name)) : String(format: L("Buy %@ for %@ coins"), L(item.name), String(item.cost))
            button.toolTip = description; button.setAccessibilityLabel(description)
            button.isEnabled = owned || store.coins >= item.cost
        }
    }

    // MARK: Mine

    private func minePage() -> NSView {
        mine.widthAnchor.constraint(equalToConstant: CGFloat(MinerRound.width)).isActive = true
        mine.heightAnchor.constraint(equalToConstant: CGFloat(MinerRound.height)).isActive = true
        mine.onFire = { [weak self] in self?.mine.round?.fire() }
        let button = ActionButton("") { [weak self] in self?.startDig() }
        button.controlSize = .large; mineButton = button
        if mineTimer == nil { mineNote.stringValue = L("The claw swings by itself. Drop it at the right moment.") }
        let help = text(L("30-second dig. Consecutive valuable finds build a combo. Rocks and misses reset it. No energy means practice without coins."), 11, wrap: 340)
        help.textColor = .secondaryLabelColor
        return page(column([mineHud, mine, button, mineNote, help], gap: 8))
    }

    private func startDig() {
        guard mineTimer == nil else { return }
        // No energy: the dig runs as a practice round without rewards.
        let tired = !store.consumeEnergy()
        if !tired { store.notePlay() }
        mine.miner = avatarImage?()
        var round = MinerRound.make(roll); round.half = tired
        mine.round = round
        mineNote.stringValue = tired ? L("No energy: practice only, no coins. Click or press Space to drop the claw.") : L("Click the mine or press Space to drop the claw.")
        mine.window?.makeFirstResponder(mine)
        let timer = Timer(timeInterval: 1.0 / 30, repeats: true) { [weak self] _ in self?.digTick() }
        RunLoop.main.add(timer, forMode: .common); mineTimer = timer
        refreshMine()
    }

    private func digTick() {
        guard var round = mine.round else { return }
        let before = round.collected, earned = round.earned
        round.step(1.0 / 30)
        mine.round = round
        if round.collected > before {
            mineNote.stringValue = round.lastValue > 0 ? String(format: L("+%d 💰"), (round.half ? 0 : store.arcadePay(round.lastValue))) + (round.combo > 1 ? " · " + String(format: L("Combo ×%d"), round.combo) : "") : L("Just a rock.")
            // Coins are paid as each find comes up, so closing the games mid-dig loses nothing.
            // A full pet adds its bonus to the round total.
            let gain = round.half ? 0 : store.arcadePay(round.earned) - store.arcadePay(earned)
            if gain > 0 { store.creditCoins(gain) }
        }
        if round.finished {
            mineTimer?.invalidate(); mineTimer = nil
            if !round.half { store.recordGameFinish(baseCoins: round.earned); store.recordEventGame(.mine, score: round.earned) }
            mineNote.stringValue = String(format: L("Time is up. You dug up %d coins."), (round.half ? 0 : store.arcadePay(round.earned)))
            if !round.half && round.earned > store.record("mine") { store.setRecord("mine", round.earned); mineNote.stringValue += "  " + L("New record!") }
        }
        refreshMine()
    }

    private func refreshMine() {
        mine.miner = avatarImage?(); pond.angler = mine.miner
        let round = mine.round
        let left = round.map { max(0, Int(($0.time >= MinerRound.duration ? 0 : MinerRound.duration - $0.time).rounded(.up))) } ?? Int(MinerRound.duration)
        mineHud.stringValue = String(format: L("⏱ %d s   ·   💰 +%d   ·   ⚡ %d"), left, (round?.half == true ? 0 : store.arcadePay(round?.earned ?? 0)), store.energy)
        mineButton?.title = mineTimer != nil ? L("Digging…") : store.energy > 0 ? L("Start digging  ·  ⚡ 1") : L("Start digging  ·  practice, no coins")
        mineButton?.isEnabled = mineTimer == nil
    }

    // MARK: Shared rules for the small games

    /// Takes 1 energy for a rewarded game. True means practice only.
    private func startTired() -> Bool {
        let tired = !store.consumeEnergy()
        if !tired { store.notePlay() }
        return tired
    }

    private func pay(_ coins: Int, tired: Bool, eventGame: EventGame? = nil) -> Int {
        guard !tired else { return 0 }
        if let eventGame = eventGame { store.recordEventGame(eventGame, score: coins) }
        let paid = store.creditCoins(store.arcadePay(coins))
        store.recordGameFinish(baseCoins: coins)
        return paid
    }

    /// The pet on the card celebrates; an optional line shows on the card.
    var onCheer: ((String?) -> Void)?
    var onFed: (() -> Void)?

    private func startTitle(_ name: String) -> String {
        String(format: store.energy > 0 ? L("%@  ·  ⚡ 1") : L("%@  ·  practice, no coins"), name)
    }

    // MARK: Snake

    private func snakePage() -> NSView {
        snakeView.widthAnchor.constraint(equalToConstant: 330).isActive = true
        snakeView.heightAnchor.constraint(equalToConstant: 286).isActive = true
        let steer: (SnakeGame.Direction) -> Void = { [weak self] direction in
            guard let self = self, self.snakeView.game != nil, self.snakeTimer != nil || self.snakeWaiting else { return }
            self.snakeView.game?.turn(direction)
            if self.snakeWaiting { self.snakeWaiting = false; self.snakeNote.stringValue = L("Go!"); self.scheduleSnake(); self.refreshSnake() }
        }
        snakeView.onTurn = steer
        // The same arrows on screen, for anyone who would rather click.
        let arrows: [(String, SnakeGame.Direction)] = [("←", .left), ("↑", .up), ("↓", .down), ("→", .right)]
        let pad: [NSView] = arrows.map { arrow in ActionButton(arrow.0) { steer(arrow.1) } }
        let button = ActionButton("") { [weak self] in self?.startSnake() }
        snakeButton = button
        if snakeView.game == nil { snakeNote.stringValue = L("Eat as much as you can. Do not hit the wall or yourself.") }
        let help = text(L("Arrow keys or W A S D. Every fifth treat is golden and earns bonus coins."), 11, wrap: 340)
        help.textColor = .secondaryLabelColor
        return page(column([snakeHud, snakeView, row(pad + [button]), snakeNote, help], gap: 8))
    }

    private func scheduleSnake() {
        let timer = Timer(timeInterval: SnakeGame.interval(eaten: snakeView.game?.eaten ?? 0), repeats: false) { [weak self] _ in self?.snakeTick() }
        RunLoop.main.add(timer, forMode: .common); snakeTimer = timer
    }

    /// Closing Play or looking at another game stops the snake where it is.
    private func pauseSnake() {
        guard snakeTimer != nil else { return }
        snakeTimer?.invalidate(); snakeTimer = nil; snakePaused = true
        snakeNote.stringValue = L("Paused.")
        refreshSnake()
    }

    private func startSnake() {
        guard snakeTimer == nil else { return }
        if snakePaused, snakeView.game?.over == false {
            snakePaused = false; snakeNote.stringValue = L("Go!")
            snakeView.window?.makeFirstResponder(snakeView)
            scheduleSnake(); refreshSnake()
            return
        }
        snakePaused = false
        snakeTired = startTired()
        snakeView.game = SnakeGame.make(roll)
        // The snake waits for the first key, so nobody loses a game before they are ready.
        snakeWaiting = true
        snakeNote.stringValue = snakeTired ? L("No energy: practice only, no coins. Press an arrow key to start.") : L("Press an arrow key to start.")
        snakeView.window?.makeFirstResponder(snakeView)
        refreshSnake()
    }

    private func snakeTick() {
        guard var game = snakeView.game else { return }
        snakeTimer = nil
        game.step(roll)
        snakeView.game = game
        if game.over {
            let paid = pay(SnakeGame.reward(eaten: game.eaten) + 3 * game.goldenBites, tired: snakeTired, eventGame: .snake)
            snakeNote.stringValue = String(format: L("Game over. %d bites, +%d 💰"), game.eaten, paid)
            if game.eaten > store.record("snake") {
                store.setRecord("snake", game.eaten)
                snakeNote.stringValue += "  " + L("New record!")
                onCheer?(nil)
            }
        } else { scheduleSnake() }
        refreshSnake()
    }

    private func refreshSnake() {
        snakeView.face = avatarImage?(); snakeView.food = symbols.first ?? "🍎"
        snakeHud.stringValue = String(format: L("Bites %d   ·   Best %d   ·   ⚡ %d"), snakeView.game?.eaten ?? 0, store.record("snake"), store.energy)
        snakeButton?.title = snakeTimer != nil || snakeWaiting ? L("Playing…") : snakePaused && snakeView.game?.over == false ? L("Resume") : startTitle(L("Start"))
        snakeButton?.isEnabled = snakeTimer == nil && !snakeWaiting
    }

    // MARK: Match

    private func memoryPage() -> NSView {
        memoryView.widthAnchor.constraint(equalToConstant: 284).isActive = true
        memoryView.heightAnchor.constraint(equalToConstant: 284).isActive = true
        memoryView.onFlip = { [weak self] index in self?.flipCard(index) }
        let button = ActionButton("") { [weak self] in self?.startMemory() }
        button.controlSize = .large; memoryButton = button
        if memoryView.game == nil { memoryNote.stringValue = L("Find the eight pairs in as few tries as you can.") }
        let help = text(L("Match pairs consecutively for a streak bonus. Fewer tries earn more coins."), 11, wrap: 340)
        help.textColor = .secondaryLabelColor
        return page(column([memoryHud, memoryView, button, memoryNote, help], gap: 8))
    }

    private func startMemory() {
        memoryTired = startTired()
        memoryView.game = MemoryGame.make(roll)
        memoryNote.stringValue = memoryTired ? L("No energy: practice only, no coins.") : L("Find the eight pairs in as few tries as you can.")
        refreshMemory()
    }

    private func flipCard(_ index: Int) {
        guard var game = memoryView.game, !game.finished else { return }
        let outcome = game.flip(index)
        memoryView.game = game
        if outcome == .miss {
            let timer = Timer(timeInterval: 0.7, repeats: false) { [weak self] _ in self?.memoryView.game?.closeOpen() }
            RunLoop.main.add(timer, forMode: .common)
        } else if outcome == .match, game.finished {
            let paid = pay(MemoryGame.reward(attempts: game.attempts) + max(0, game.bestStreak - 2), tired: memoryTired, eventGame: .match)
            memoryNote.stringValue = String(format: L("All pairs found in %d tries. +%d 💰"), game.attempts, paid)
            let best = store.record("match")
            if best == 0 || game.attempts < best {
                store.setRecord("match", game.attempts)
                memoryNote.stringValue += "  " + L("New record!")
            }
            onCheer?(nil)
        }
        refreshMemory()
    }

    private func refreshMemory() {
        memoryView.face = avatarImage?(); memoryView.symbols = symbols
        memoryHud.stringValue = String(format: L("Tries %d · Streak ×%d · ⚡ %d"), memoryView.game?.attempts ?? 0, memoryView.game?.streak ?? 0, store.energy)
        let playing = memoryView.game.map { !$0.finished && $0.attempts > 0 } ?? false
        memoryButton?.title = startTitle(playing ? L("Restart") : L("New game"))
    }

    // MARK: Shop

    @objc private func pickShopMode(_ sender: NSSegmentedControl) {
        let panes = [shopServicePane, shopCafePane, shopManagementPane, shopStaffPane]
        for (index, pane) in panes.enumerated() { pane?.isHidden = sender.selectedSegment != index }
        let pane = panes.indices.contains(sender.selectedSegment) ? panes[sender.selectedSegment] : nil
        if let scroll = pane?.enclosingScrollView {
            scroll.contentView.scroll(to: .zero); scroll.reflectScrolledClipView(scroll.contentView)
        }
    }

    private func shopPage() -> NSView {
        let collect = ActionButton("") { [weak self] in
            guard let self = self else { return }
            let paid = self.store.collectShop()
            if paid > 0 { self.shopNote.stringValue = String(format: L("Till emptied. +%@ 💰"), Num.short(paid)); self.refresh() }
        }
        collect.controlSize = .large; collect.widthAnchor.constraint(equalToConstant: 150).isActive = true; collectButton = collect
        let serve = ActionButton("") { [weak self] in
            guard let self = self else { return }
            let paid = self.store.serveOrder()
            if paid > 0 { self.shopNote.stringValue = String(format: L("A happy customer. +%d 💰"), paid); self.refresh() }
        }
        serve.widthAnchor.constraint(equalToConstant: 150).isActive = true; serveButton = serve
        let rush = ActionButton("") { [weak self] in
            guard let self = self, self.store.startRush() else { return }
            self.shopNote.stringValue = L("Rush hour! Triple income for 15 minutes."); self.refresh()
        }
        rush.widthAnchor.constraint(equalToConstant: 420).isActive = true; rushButton = rush
        cafeProgress.widthAnchor.constraint(equalToConstant: 420).isActive = true
        cafeProgress.heightAnchor.constraint(equalToConstant: 7).isActive = true
        let start = ActionButton("") { [weak self] in self?.startCafe() }
        start.controlSize = .large; start.widthAnchor.constraint(equalToConstant: 420).isActive = true; cafeStart = start
        cafeButtons = GameStore.stations.indices.map { index in
            let button = ActionButton(GameStore.stations[index].icon) { [weak self] in self?.serveCafe(index) }
            button.font = .systemFont(ofSize: 20); button.widthAnchor.constraint(equalToConstant: 65).isActive = true
            button.heightAnchor.constraint(equalToConstant: 34).isActive = true
            button.toolTip = L(GameStore.stations[index].name)
            return button
        }
        shopScene.widthAnchor.constraint(equalToConstant: 420).isActive = true
        shopScene.heightAnchor.constraint(equalToConstant: 194).isActive = true
        let service = column([shopScene, shopRate, row([tillLabel, collect], gap: 10),
                              row([orderLabel, serve], gap: 10), rush], gap: 10)
        orderLabel.widthAnchor.constraint(lessThanOrEqualToConstant: 250).isActive = true
        let challenges = NSSegmentedControl(labels: CafeShiftMode.allCases.map { L($0.title) }, trackingMode: .selectOne, target: self, action: #selector(pickCafeMode(_:)))
        challenges.selectedSegment = CafeShiftMode.allCases.firstIndex(of: cafeMode) ?? 1
        challenges.widthAnchor.constraint(equalToConstant: 420).isActive = true
        challenges.setAccessibilityLabel(L("Cafe challenge"))
        cafeModePicker = challenges
        cafeStats.textColor = .secondaryLabelColor
        let cafe = column([challenges, cafeHud, cafeStats, cafeProgress, cafeOrder, row(cafeButtons, gap: 6), cafeNote, start], gap: 10)
        shopServicePane = service; shopCafePane = cafe; cafe.isHidden = true

        stationLabels = []; stationStats = []; stationButtons = []; dishButtons = []
        var rows: [NSView] = []
        for index in GameStore.stations.indices {
            let label = text("", 13, .medium, wrap: 194); label.alignment = .left
            let stats = text("", 11, wrap: 202); stats.alignment = .left; stats.textColor = .secondaryLabelColor
            let details = column([label, stats], gap: 1); details.alignment = .leading
            details.widthAnchor.constraint(equalToConstant: 202).isActive = true
            let dish = ActionButton("") { [weak self] in
                guard let self = self, self.store.learnDish(index) else { return }
                self.shopNote.stringValue = String(format: L("New on the menu: %@! This station now earns half as much again."), L(GameStore.dishes[index]))
                self.refresh()
            }
            dish.controlSize = .small; dish.widthAnchor.constraint(equalToConstant: 66).isActive = true; dishButtons.append(dish)
            let button = ActionButton("") { [weak self] in
                guard let self = self, self.store.buyStation(index) else { return }
                self.shopNote.stringValue = String(format: L("%@ is now level %d."), L(GameStore.stations[index].name), self.store.shopLevels[index])
                self.refresh()
            }
            button.widthAnchor.constraint(equalToConstant: 136).isActive = true
            stationLabels.append(label); stationStats.append(stats); stationButtons.append(button)
            rows.append(row([details, dish, button], gap: 6))
        }
        var staffRows: [NSView] = [text(L("Staff"), 14, .semibold)]
        staffButtons = GameStore.staff.indices.map { index in
            let button = ActionButton("") { [weak self] in
                guard let self = self, self.store.hire(index) else { return }
                self.shopNote.stringValue = String(format: L("%@ joined the shop."), L(GameStore.staff[index].1)); self.refresh()
            }
            button.controlSize = .small; button.widthAnchor.constraint(equalToConstant: 136).isActive = true
            let helper = GameStore.staff[index]
            let name = text(helper.0 + "  " + L(helper.1), 12, .medium, wrap: 240)
            name.alignment = .left
            let summaries = ["Auto-service · +2 coins/order", "Customer patience +2 s", "Faster arrivals · +2 orders/shift"]
            let benefit = text(L(summaries[index]), 11, wrap: 240)
            benefit.alignment = .left; benefit.textColor = .secondaryLabelColor
            let details = column([name, benefit], gap: 2); details.alignment = .leading
            details.widthAnchor.constraint(equalToConstant: 242).isActive = true
            let explanation = L(helper.2)
            for view in [name, benefit, details] as [NSView] { view.toolTip = explanation }
            let info = ActionButton("ⓘ") {
                let alert = NSAlert(); alert.messageText = L(helper.1); alert.informativeText = explanation
                alert.addButton(withTitle: L("OK")); alert.runModal()
            }
            info.toolTip = explanation; info.setAccessibilityLabel(L(helper.1)); info.widthAnchor.constraint(equalToConstant: 28).isActive = true
            staffRows.append(row([details, button, info], gap: 6))
            return button
        }
        staffRows.append(text(L("Decorations"), 14, .semibold))
        decorButtons = GameStore.decor.indices.map { index in
            let button = ActionButton("") { [weak self] in
                guard let self = self, self.store.decorate(index) else { return }
                self.shopNote.stringValue = String(format: L("%@ put up. Income +5%%."), L(GameStore.decor[index].1)); self.refresh()
            }
            button.controlSize = .small; button.font = .systemFont(ofSize: 11); button.widthAnchor.constraint(equalToConstant: 67).isActive = true
            return button
        }
        staffRows.append(row(decorButtons, gap: 3))
        shopGoal.textColor = .secondaryLabelColor
        let management = column([shopTitle] + rows + [shopGoal], gap: 8)
        let staffing = column(staffRows, gap: 12)
        shopManagementPane = management; management.isHidden = true
        shopStaffPane = staffing; staffing.isHidden = true
        let mode = NSSegmentedControl(labels: [L("Overview"), L("Cafe shift"), L("Upgrades"), L("Staff & decor")], trackingMode: .selectOne, target: self, action: #selector(pickShopMode(_:)))
        shopModePicker = mode; mode.selectedSegment = 0; mode.widthAnchor.constraint(equalToConstant: 420).isActive = true
        return page(column([service, cafe, management, staffing, shopNote], gap: 8), header: mode)
    }

    @objc private func pickCafeMode(_ sender: NSSegmentedControl) {
        guard cafeTimer == nil, CafeShiftMode.allCases.indices.contains(sender.selectedSegment) else {
            sender.selectedSegment = CafeShiftMode.allCases.firstIndex(of: cafeMode) ?? 1
            return
        }
        cafeMode = CafeShiftMode.allCases[sender.selectedSegment]
        cafeRound = nil
        cafeNote.stringValue = L("Tap the dishes in order. Serve quickly for tips!")
        refreshCafe()
    }

    private func startCafe() {
        guard cafeTimer == nil else { return }
        let menu = store.shopLevels.indices.filter { store.shopLevels[$0] > 0 }
        guard !menu.isEmpty else { return }
        cafeTired = startTired()
        let staff = store.shopStaff
        cafeRound = CafeRush(menu: menu, cashier: staff[0], cleaner: staff[1], greeter: staff[2], mode: cafeMode, roll)
        cafeClock = ProcessInfo.processInfo.systemUptime
        cafeNote.stringValue = cafeTired ? L("No energy: practice only, no coins.") : L("Tap the dishes in order. Serve quickly for tips!")
        let timer = Timer(timeInterval: 1.0 / 30, repeats: true) { [weak self] _ in self?.tickCafe() }
        RunLoop.main.add(timer, forMode: .common); cafeTimer = timer
        refreshCafe()
    }

    private func tickCafe() {
        guard var game = cafeRound, cafeTimer != nil else { return }
        let now = ProcessInfo.processInfo.systemUptime
        game.step(now - cafeClock, roll); cafeClock = now; cafeRound = game
        if game.over { finishCafe(game) } else { refreshCafe() }
    }

    private func serveCafe(_ index: Int) {
        tickCafe()
        guard cafeTimer != nil, var game = cafeRound else { return }
        let result = game.serve(index, roll); cafeRound = game
        if result == -1 { cafeNote.stringValue = L("Wrong dish! Combo lost. Try the order again.") }
        if result == 2 { cafeNote.stringValue = String(format: L("Order served! Combo ×%d"), game.combo) }
        if game.over { finishCafe(game) } else { refreshCafe() }
    }

    private func finishCafe(_ game: CafeRush) {
        guard cafeTimer != nil else { return }
        cafeTimer?.invalidate(); cafeTimer = nil
        let paid = pay(game.earned, tired: cafeTired)
        let improved = store.recordCafeShift(game)
        cafeNote.stringValue = String(format: L("Shift complete: %d orders · +%@ 💰"), game.served, Num.short(paid))
        if improved { cafeNote.stringValue += "  ·  " + L("New personal best!") }
        if game.served > 0 { onCheer?(nil) }
        refresh()
    }

    private func refreshCafe() {
        let active = cafeTimer != nil
        let game = cafeRound
        let target = cafeMode.baseOrders + (store.shopStaff[2] ? 2 : 0)
        cafeModePicker?.isEnabled = !active
        cafeHud.stringValue = active ? String(format: L("%d s · Orders %d/%d · Combo ×%d"), Int((game?.left ?? 0).rounded(.up)), game?.served ?? 0, game?.orderLimit ?? target, game?.combo ?? 0)
            : String(format: L("%d s · %d orders · Rewards ×%d"), Int(cafeMode.duration), target, store.arcadeMultiplier)
        cafeStats.stringValue = active
            ? String(format: L("Base tips %d · Best combo ×%d"), game?.earned ?? 0, game?.bestCombo ?? 0)
            : String(format: L("Personal best: %d orders · Combo ×%d"), store.record(cafeMode.ordersRecord), store.record(cafeMode.comboRecord))
        cafeProgress.value = active ? min(1, max(0, (game?.patience ?? 0) / (game?.patienceLimit ?? 9))) : 0
        if let game = game, active {
            cafeOrder.stringValue = game.order.enumerated().map { i, station in i < game.progress ? "✓" : GameStore.stations[station].icon }.joined(separator: "   ")
        } else { cafeOrder.stringValue = "🧾   🍽️   💰" }
        if cafeNote.stringValue.isEmpty { cafeNote.stringValue = L("Tap the dishes in order. Serve quickly for tips!") }
        cafeStart?.title = active ? L("Serving…") : startTitle(L("Start cafe shift"))
        cafeStart?.isEnabled = !active && store.shopRate > 0
        for (i, button) in cafeButtons.enumerated() { button.isEnabled = active && (game?.menu.contains(i) ?? false) }
    }

    private func refreshShop() {
        guard stationLabels.count == GameStore.stations.count else { return }
        let levels = store.shopLevels, rate = store.passiveShopRate
        let stars = store.shopStars, rank = GameStore.ranks[store.shopRank].1
        let decor = store.shopDecor, staff = store.shopStaff, dishes = store.shopDishes
        let trimmings = zip(GameStore.decor, decor).filter { $0.1 }.map { $0.0.0 }.joined() + zip(GameStore.staff, staff).filter { $0.1 }.map { $0.0.0 }.joined()
        _ = trimmings
        shopTitle.stringValue = L(rank) + "  ·  💰 " + Num.short(store.coins)
        let theme = GameStore.luxuryItems.first { $0.id == store.luxurySelected["branch"] }
        shopScene.sign = (theme.map { $0.icon + " " + L($0.name) } ?? L(rank)) + "  ⭐ \(stars)" + (store.nextRankStars.map { "/\($0)" } ?? "")
        shopScene.displayIcons = ["home", "style", "branch"].compactMap { category in
            guard let id = store.luxurySelected[category] else { return nil }
            return GameStore.luxuryItems.first(where: { $0.id == id })?.icon
        }
        shopScene.face = avatarImage?()
        shopScene.goods = GameStore.stations.indices.filter { levels[$0] > 0 }.map { (icon: GameStore.stations[$0].icon, level: levels[$0], dish: dishes[$0]) }
        shopScene.staff = staff; shopScene.decor = decor
        shopScene.rush = rate > 0 && store.rushSecondsLeft() > 0; shopScene.shift = store.shiftSeconds() > 0
        let shift = store.shiftSeconds()
        shopRate.textColor = .secondaryLabelColor
        shopRate.stringValue = rate == 0 ? L("Buy a lemonade stand to open your shop. It earns coins every hour, even while you work.")
            : String(format: L("Passive income: %@ 💰/h"), Num.short(rate)) + (store.isFull() ? "  ·  " + L("😋 +20%") : "")
              + (shift > 0 ? "  ·  " + String(format: L("⚡ on shift: double for %d min"), (shift + 59) / 60) : "  ·  " + L("play a game to double it"))
        if rate > 0 {
            shopRate.stringValue += "\n" + String(format: L("Shop invested %@ · Capital return +%@/h · Game rewards ×%d"), Num.short(store.shopCapital), Num.short(store.investmentYield), store.arcadeMultiplier)
        }
        let pending = store.shopPending()
        shopScene.till = pending > 0 ? 0.65 : 0; shopScene.tillText = rate == 0 ? "" : "💰 " + Num.short(pending)
        tillLabel.stringValue = rate == 0 ? L("Till: closed") : String(format: L("Till: %@ 💰 · No time limit"), Num.short(pending))
        collectButton?.title = String(format: L("Collect %@ 💰"), Num.short(pending)); collectButton?.isEnabled = pending > 0
        let rushLeft = store.rushSecondsLeft(), rushWait = store.rushWait()
        rushButton?.title = rushLeft > 0 ? String(format: L("📣 Rush hour: triple income for %d more min"), (rushLeft + 59) / 60)
            : rushWait > 0 ? String(format: L("📣 Next rush in %d h %d min"), rushWait / 3600, rushWait % 3600 / 60)
            : L("📣 Call a rush: triple income for 15 minutes")
        rushButton?.isEnabled = rate > 0 && rushLeft == 0 && rushWait == 0
        let waiting = store.ordersWaiting()
        let served = store.servedByCashier()
        orderLabel.stringValue = staff[0] ? "🐹  " + String(format: L("Cashier served %d customers"), served) : rate == 0 ? "🧾  " + L("No customers yet") : waiting == 0 ? "🧾  " + L("Next customer within 20 min") : "🧾  " + String(format: L("%d customers waiting"), waiting)
        serveButton?.title = String(format: L("Serve  ·  +%@ 💰"), Num.short(store.orderPay)); serveButton?.isEnabled = waiting > 0
        serveButton?.isHidden = staff[0]
        shopScene.waiting = waiting
        for (index, station) in GameStore.stations.enumerated() {
            let level = levels[index]
            stationLabels[index].stringValue = "\(station.icon) " + L(dishes[index] ? GameStore.dishes[index] : station.name)
            stationStats[index].stringValue = level > 0 ? String(format: L("Level %d/%d · Capital +%@/h"), level, GameStore.stationMax, Num.short(store.stationCapital(index) / GameStore.shopPaybackHours)) : String(format: L("Base rate %d/h"), station.base)
            let dish = dishButtons[index]
            // Kept in place but invisible until the station is bought, so every row lines up.
            dish.alphaValue = level == 0 ? 0 : 1
            dish.title = dishes[index] ? "📖 ✓" : level < GameStore.dishLevel ? "📖 Lv \(GameStore.dishLevel)" : "📖 " + Num.short(store.dishCost(index))
            dish.isEnabled = store.dishReady(index) && store.coins >= store.dishCost(index)
            dish.toolTip = dishes[index] ? String(format: L("On the menu: %@"), L(GameStore.dishes[index]))
                : String(format: L("Research %@ for %d coins once this station is level %d. It then earns half as much again."), L(GameStore.dishes[index]), store.dishCost(index), GameStore.dishLevel)
            if let cost = store.stationCost(index) {
                stationButtons[index].title = String(format: level == 0 ? L("Buy  ·  %@ 💰") : L("Upgrade  ·  %@ 💰"), Num.short(cost))
                stationButtons[index].isEnabled = store.coins >= cost
                stationStats[index].stringValue += "\n" + String(format: L("Next: +%@/h capital"), Num.short(store.upgradeYield(index)))
                stationButtons[index].toolTip = String(format: L("Adds %@ coins per hour from capital, plus base income. Every 3 shop levels increase game rewards by 1×."), Num.short(store.upgradeYield(index)))
            } else {
                stationButtons[index].title = L("Top level"); stationButtons[index].isEnabled = false
            }
        }
        for (index, helper) in GameStore.staff.enumerated() {
            staffButtons[index].title = staff[index] ? L("Hired ✓") : String(format: L("Hire  ·  %@"), Num.short(helper.3))
            staffButtons[index].isEnabled = !staff[index] && rate > 0 && store.coins >= helper.3
            staffButtons[index].toolTip = L(helper.1) + ": " + L(helper.2)
        }
        for (index, item) in GameStore.decor.enumerated() {
            let needed = GameStore.decorRank[index], open = store.shopRank >= needed
            decorButtons[index].title = decor[index] ? "\(item.0) ✓" : open ? "\(item.0) " + Num.short(item.2) : "\(item.0) 🔒"
            decorButtons[index].isEnabled = !decor[index] && open && rate > 0 && store.coins >= item.2
            decorButtons[index].toolTip = String(format: L("%@: income +5%%"), L(item.1)) + (open ? "" : "  ·  " + String(format: L("needs a %@"), L(GameStore.ranks[needed].1)))
        }
        var goals = [String(format: L("Shop levels %d/%d · Maxed stations %d/%d"), stars, store.shopMaximumStars, store.shopMaxedStations, GameStore.stations.count)]
        if let next = store.nextRankStars {
            let nextRank = GameStore.ranks[store.shopRank + 1].1
            goals.append(String(format: L("Next rank: %@ · %d levels to go"), L(nextRank), next - stars))
        } else {
            goals.append(L("Highest shop rank achieved!"))
        }
        if let goal = store.cheapestShopUpgrade {
            let station = L(GameStore.stations[goal.index].name)
            goals.append(goal.cost > store.coins
                ? String(format: L("Next upgrade: %@ · %@ 💰 to go"), station, Num.short(goal.cost - store.coins))
                : String(format: L("Ready to upgrade: %@ · %@ 💰"), station, Num.short(goal.cost)))
        } else {
            goals.append(L("All six stations are fully upgraded!"))
        }
        shopGoal.stringValue = goals.joined(separator: "\n")
        if let index = Self.sections.firstIndex(of: "Shop") { picker?.setLabel(L("Shop") + (waiting == 3 ? " 🎁" : ""), forSegment: index) }
        refreshCafe()
        // While Play is open the till keeps counting up.
        if shopTimer == nil {
            let timer = Timer(timeInterval: 20, repeats: true) { [weak self] _ in
                if self?.popover?.isShown == true { self?.refreshShop(); self?.refreshHub(); self?.refreshPet() }
            }
            RunLoop.main.add(timer, forMode: .common); shopTimer = timer
        }
    }

    // MARK: Sleepy Moles

    private func molesPage() -> NSView {
        moleView.widthAnchor.constraint(equalToConstant: 306).isActive = true
        moleView.heightAnchor.constraint(equalToConstant: 306).isActive = true
        moleView.onTap = { [weak self] index, marking in
            guard let self = self, var field = self.moleView.field, field.state == .playing else { return }
            if marking { field.mark(index) } else { field.tap(index, self.roll) }
            self.moleView.field = field
            if field.state == .won {
                let seconds = Int(Date().timeIntervalSince(self.moleStart))
                let paid = self.pay(MoleField.reward, tired: self.moleTired, eventGame: .moles)
                self.moleNote.stringValue = String(format: L("Every mole still asleep, in %d s. +%d 💰"), seconds, paid)
                self.store.setRecord("moles", self.store.record("moles") + 1)
                let fastest = self.store.record("molesTime")
                if fastest == 0 || seconds < fastest { self.store.setRecord("molesTime", seconds) }
                self.onCheer?(nil)
            } else if field.state == .lost {
                self.moleNote.stringValue = L("You woke a mole! No coins this time.")
            }
            self.refreshMoles()
        }
        let button = ActionButton("") { [weak self] in
            guard let self = self else { return }
            self.moleTired = self.startTired()
            self.moleView.field = MoleField(); self.moleStart = Date()
            self.moleNote.stringValue = self.moleTired ? L("No energy: practice only, no coins.") : L("Tap a square to start. The first one is always safe.")
            self.refreshMoles()
        }
        moleButton = button
        if moleView.field == nil { moleNote.stringValue = L("Ten moles are asleep under the grass. Uncover everything else without waking one.") }
        let help = text(L("A number says how many of the 8 squares around it hide a mole. Right-click, or hold Control and click, to plant a flag where you think one is. A cleared field earns coins."), 11, wrap: 380)
        help.textColor = .secondaryLabelColor
        return page(column([moleHud, moleView, button, moleNote, help], gap: 7))
    }

    private func refreshMoles() {
        let field = moleView.field
        let fastest = store.record("molesTime")
        moleHud.stringValue = String(format: L("Flags %d/%d   ·   Cleared %d   ·   Fastest %@   ·   ⚡ %d"), field?.flags.count ?? 0, MoleField.moles, store.record("moles"), fastest > 0 ? "\(fastest) s" : "—", store.energy)
        let playing = field.map { $0.state == .playing && !$0.open.isEmpty } ?? false
        moleButton?.title = startTitle(playing ? L("Restart") : L("New field"))
    }

    // MARK: Games page

    private func hubPage() -> NSView {
        let categories = [
            ("♠", "Casino", "Six games", "Casino"),
            ("🎮", "Mini Games", "Eleven quick games", "Mini Games")
        ]
        hubTiles = categories.map { category in
            let (icon, name, note, destination) = category
            let tile = Tile()
            tile.icon = icon; tile.name = L(name); tile.note = L(note)
            tile.widthAnchor.constraint(equalToConstant: 205).isActive = true
            tile.heightAnchor.constraint(equalToConstant: 88).isActive = true
            tile.onClick = { [weak self] in self?.open(destination) }
            return tile
        }
        wireKeyboardTiles(hubTiles, columns: 2)
        hubToday.textColor = .secondaryLabelColor
        let intro = text(L("Choose a game to earn virtual coins. Spend coins in Shop to unlock permanent reward multipliers. Open Events for today's campaign."), 12, wrap: 420)
        let events = ActionButton(L("Today's World Event")) { [weak self] in self?.open("Tasks") }; hubTasks = events
        let guide = ActionButton(L("How to play")) { [weak self] in self?.open("Guide", returningTo: "Games") }
        return page(column([intro, hubHud, row(hubTiles, gap: 12), events, guide, hubToday, hubEnergy], gap: 10))
    }

    /// The countdown remains current even when no coins or energy have changed.
    func refreshEnergyClock() {
        guard content != nil else { return }
        hubEnergy.textColor = .secondaryLabelColor
        let recharge = store.nextEnergySeconds().map { String(format: L("Next ⚡ in %d min · Natural cap %d"), max(1, ($0 + 59) / 60), store.energyRegenLimit) } ?? String(format: L("Natural recharge full · Cap %d"), store.energyRegenLimit)
        hubEnergy.stringValue = recharge + "\n" + String(format: L("Success bonus %d/6 ⚡ today · Feed, daily events and check-in earn more"), store.earnedGameEnergy) + "\n" + String(format: L("Base energy pool: %d (feeding can exceed it)"), GameStore.energyCap) + (store.updateBonusEnergy > 0 ? "\n" + String(format: L("Bonus energy remaining: %d ⚡"), store.updateBonusEnergy) : "")
        hubEnergy.isHidden = false
        refreshTasks()
    }

    private func refreshHub() {
        hubHud.stringValue = String(format: L("⚡ %d energy   ·   💰 %@ coins"), store.energy, Num.short(store.coins)) + (store.isFull() ? "   ·   " + L("😋 Games +20%") : "")
        hubToday.stringValue = String(format: L("Today: %d games played, %lld coins earned"), store.taskProgress(2, logs: []), Int64(store.taskProgress(6, logs: []))) + " · " + String(format: L("Game rewards ×%d"), store.arcadeMultiplier)
        refreshEnergyClock()
    }

    private func lanternPage() -> NSView {
        lanternButtons = (0..<9).map { index in
            let button = ActionButton("") { [weak self] in
                guard let self = self else { return }
                self.lantern.press(index)
                self.lanternHintIndex = nil
                if self.lantern.solved {
                    let best = self.store.record(self.lantern.recordKey)
                    if best == 0 || self.lantern.moves < best {
                        self.store.setRecord(self.lantern.recordKey, self.lantern.moves)
                    }
                    self.onCheer?(nil)
                    self.refreshMiniGames()
                }
                self.refreshLantern()
            }
            button.font = .systemFont(ofSize: 15, weight: .semibold)
            button.widthAnchor.constraint(equalToConstant: 100).isActive = true
            button.heightAnchor.constraint(equalToConstant: 38).isActive = true
            return button
        }
        let restart = ActionButton(L("New game")) { [weak self] in
            guard let self = self else { return }
            self.lantern = LanternFlip.fresh(self.roll)
            self.lanternHintIndex = nil
            self.refreshLantern()
        }
        let undo = ActionButton(L("Undo")) { [weak self] in
            self?.lantern.undo(); self?.lanternHintIndex = nil; self?.refreshLantern()
        }
        let retry = ActionButton(L("Retry puzzle")) { [weak self] in
            self?.lantern.retry(); self?.lanternHintIndex = nil; self?.refreshLantern()
        }
        let hint = ActionButton(L("Show hint")) { [weak self] in
            guard let self = self else { return }
            self.lanternHintIndex = self.lantern.hint
            self.refreshLantern()
        }
        lanternUndo = undo; lanternRetry = retry; lanternHint = hint
        lanternProgress.textColor = .secondaryLabelColor
        let boardRows = (0..<3).map { i in row(Array(lanternButtons[(i * 3)..<(i * 3 + 3)]), gap: 8) }
        refreshLantern()
        return page(column([text(L("Lantern Flip"), 20, .bold),
                            text(L("Turn every lantern off. Each tap also flips its neighbors above, below, left and right."), 12, wrap: 360),
                            text(L("No coins or energy used."), 11, wrap: 360)] + boardRows + [lanternStatus, lanternProgress, row([undo, retry, restart, hint], gap: 8)], gap: 9))
    }

    private func refreshLantern() {
        for (index, button) in lanternButtons.enumerated() {
            let lit = lantern.lit(index)
            let state = L(lit ? "Lantern on" : "Lantern off")
            button.title = state
            button.contentTintColor = lanternHintIndex == index ? .systemBlue : lit ? .systemOrange : .secondaryLabelColor
            button.bezelStyle = .rounded
            button.setAccessibilityLabel(String(format: L("Row %d, column %d: %@"), index / 3 + 1, index % 3 + 1, state))
            button.isEnabled = !lantern.solved
        }
        lanternStatus.stringValue = lantern.solved ? String(format: L("All dark! Moves: %d"), lantern.moves) : String(format: L("%d of 9 lit · %d moves"), lantern.litCount, lantern.moves)
        let best = store.record(lantern.recordKey)
        let recordText = best == 0 ? L("No personal record yet") : String(format: L("Best %d moves"), best)
        if let index = lanternHintIndex, !lantern.solved {
            lanternProgress.stringValue = String(format: L("Hint: row %d, column %d"), index / 3 + 1, index % 3 + 1) + " · " + recordText
        } else {
            lanternProgress.stringValue = String(format: L("Minimum remaining: %d"), lantern.optimalRemainingMoves) + " · " + recordText
        }
        lanternHint?.isEnabled = !lantern.solved
        lanternUndo?.isEnabled = lantern.canUndo
        lanternRetry?.isEnabled = lantern.canUndo
    }

    private func courierPage() -> NSView {
        courierButtons = (0..<16).map { index in
            let button = ActionButton("") { [weak self] in
                guard let self = self, self.courier.move(index) else { return }
                if self.courier.solved {
                    let best = self.store.record(self.courier.recordKey)
                    if best == 0 || self.courier.moves < best { self.store.setRecord(self.courier.recordKey, self.courier.moves) }
                    self.onCheer?(nil)
                    self.refreshMiniGames()
                }
                self.refreshCourier()
            }
            button.font = .systemFont(ofSize: 20, weight: .medium)
            button.widthAnchor.constraint(equalToConstant: 70).isActive = true
            button.heightAnchor.constraint(equalToConstant: 40).isActive = true
            return button
        }
        let undo = ActionButton(L("Undo")) { [weak self] in self?.courier.undo(); self?.refreshCourier() }
        let retry = ActionButton(L("Retry puzzle")) { [weak self] in self?.courier.retry(); self?.refreshCourier() }
        let restart = ActionButton(L("New game")) { [weak self] in
            guard let self = self else { return }
            self.courier = CourierTrail.fresh(excluding: self.courier.layoutID, self.roll)
            self.refreshCourier()
        }
        courierUndo = undo; courierRetry = retry
        let boardRows = (0..<4).map { i in row(Array(courierButtons[(i * 4)..<(i * 4 + 4)]), gap: 8) }
        courierBest.textColor = .secondaryLabelColor
        refreshCourier()
        return page(column([text(L("Courier Trail"), 20, .bold),
                            text(L("Collect three parcels, then reach home. Move to an adjacent square; never revisit a square or cross a wall."), 12, wrap: 365),
                            text(L("No coins or energy used."), 11, wrap: 360)] + boardRows + [courierStatus, courierBest, row([undo, retry, restart], gap: 8)], gap: 8))
    }

    private func refreshCourier() {
        for (index, button) in courierButtons.enumerated() {
            let icon: String, label: String
            if index == courier.position { icon = "🐾"; label = "Courier" }
            else if courier.walls.contains(index) { icon = "■"; label = "Wall" }
            else if courier.path.contains(index) { icon = "·"; label = "Visited square" }
            else if courier.parcels.contains(index) { icon = "📦"; label = "Parcel" }
            else if index == courier.home { icon = "🏠"; label = "Delivery home" }
            else { icon = "○"; label = "Empty square" }
            button.title = icon
            button.setAccessibilityLabel(String(format: L("Row %d, column %d: %@"), index / 4 + 1, index % 4 + 1, L(label)))
            button.isEnabled = courier.canMove(index)
            button.contentTintColor = courier.path.contains(index) ? .systemBlue : .labelColor
        }
        courierStatus.stringValue = courier.solved ? String(format: L("Delivered! %d moves"), courier.moves) :
            courier.stuck ? L("No path left. Undo a move or retry.") :
            String(format: L("Parcels %d/3 · Moves %d"), courier.collected, courier.moves)
        let best = store.record(courier.recordKey)
        courierBest.stringValue = String(format: L("Route %d/%d"), courier.layoutID + 1, CourierTrail.layoutCount) +
            (best == 0 ? "" : " · " + String(format: L("Best %d moves"), best))
        courierUndo?.isEnabled = courier.canUndo
        courierRetry?.isEnabled = courier.canUndo
    }

    private func miniGamesPage() -> NSView {
        tiles = Self.miniGames.map { name in
            let tile = Tile()
            tile.widthAnchor.constraint(equalToConstant: 132).isActive = true
            tile.heightAnchor.constraint(equalToConstant: 90).isActive = true
            tile.onClick = { [weak self] in self?.open(name) }
            return tile
        }
        wireKeyboardTiles(tiles, columns: 3)
        let help = text(L("Rewarded games cost 1 energy. Practice is free but pays no coins; fishing requires energy. 2048, Lantern Flip and Courier Trail never consume energy."), 11, wrap: 420)
        help.textColor = .secondaryLabelColor
        return page(column([text(L("Mini Games"), 20, .bold), miniGamesEnergy, help,
                            row(Array(tiles[0..<3]), gap: 10),
                            row(Array(tiles[3..<6]), gap: 10),
                            row(Array(tiles[6..<9]), gap: 10),
                            row(Array(tiles[9...]), gap: 10)], gap: 7))
    }

    private func casinoHubPage() -> NSView {
        let entries: [(String, String, String, String, CasinoRound.Mode?)] = [
            ("♠", "Blackjack", "Beat the dealer", "Casino Table", .blackjack),
            ("♣", "Texas Hold’em", "Bet, call, raise or fold", "Casino Table", .poker),
            ("♦", "Player / Banker", "Choose a side", "Casino Table", .baccarat),
            ("💼", "Deal or No Deal", "Beat the expert offer", "Deal or No Deal", nil),
            ("🔼", "Higher or Lower", "Guess the next card", "Higher or Lower", nil),
            ("🎲", "Lucky Dice", "1 energy per roll", "Lucky Dice", nil)
        ]
        casinoTiles = entries.map { entry in
            let (icon, name, note, destination, mode) = entry
            let tile = Tile()
            tile.icon = icon; tile.name = L(name); tile.note = L(note)
            tile.widthAnchor.constraint(equalToConstant: 205).isActive = true
            tile.heightAnchor.constraint(equalToConstant: 88).isActive = true
            tile.onClick = { [weak self] in
                guard let self = self else { return }
                if let mode = mode { self.openCasinoMode(mode) }
                else { self.open(destination) }
            }
            return tile
        }
        wireKeyboardTiles(casinoTiles, columns: 2)
        return page(column([text("♠  " + L("Casino"), 20, .bold),
                            row(Array(casinoTiles[0..<2]), gap: 12),
                            row(Array(casinoTiles[2..<4]), gap: 12),
                            row(Array(casinoTiles[4..<6]), gap: 12)], gap: 12))
    }

    private func refreshMiniGames() {
        guard tiles.count == Self.miniGames.count else { return }
        let energy = store.energy
        miniGamesEnergy.stringValue = String(format: L("Available energy: %d"), energy)
        let icons = ["⛏️", "🎣", "🐍", "🃏", "🧩", "⚫", symbols.first ?? "🍪", "🌱", "🔢", "🏮", "📦"]
        var notes = [L("dig for gold"), L("sell your catch"), L("Golden treats"), L("Match streaks"), L("Territory puzzle"), L("Five in a row"), L("Combo challenge"), L("Clear the field"), L("free to play"), L("Turn them all off"), L("Deliver every parcel")]
        let solvedLanterns = LanternFlip.startingMasks.filter { store.record(LanternFlip.recordKey(for: $0)) > 0 }.count
        if solvedLanterns > 0 { notes[9] = String(format: L("%d/%d puzzles solved"), solvedLanterns, LanternFlip.startingMasks.count) }
        let solvedRoutes = (0..<CourierTrail.layoutCount).filter { store.record(CourierTrail(layoutID: $0).recordKey) > 0 }.count
        if solvedRoutes > 0 { notes[10] = String(format: L("%d/%d routes solved"), solvedRoutes, CourierTrail.layoutCount) }
        let bests: [(Int, String, String)] = [(0, "mine", "best dig %d"), (2, "snake", "best %d bites"), (3, "match", "best %d tries"), (4, "sudoku", "%d solved"), (5, "gomokuWon", "%d wins"), (6, "grab", "best %d treats"), (7, "moles", "%d fields cleared")]
        for (index, key, format) in bests where store.record(key) > 0 { notes[index] = String(format: L(format), store.record(key)) }
        if store.bestTile >= 128 { notes[8] = String(format: L("best tile %d"), store.bestTile) }
        for (index, tile) in tiles.enumerated() {
            let name = Self.miniGames[index]
            tile.icon = icons[index]; tile.note = notes[index]
            tile.name = L(name == "Sudoku" ? PetTheme.sudoku(avatarName?() ?? "") : name == "Grab" ? "Snack Grab" : name == "Moles" ? "Sleepy Moles" : name)
            if name == "Lantern Flip" || name == "Courier Trail" { tile.availability = L("Free · no coins") }
            else if name == "2048" { tile.availability = L("No energy cost") }
            else if energy > 0 { tile.availability = L("1 energy · Rewarded") }
            else { tile.availability = L(name == "Fishing" ? "Need 1 energy" : "Practice · no coins") }
            tile.toolTip = (tile.accessibilityLabel() ?? "") + "\n" + L("Arrow keys: move · Return or Space: open")
        }
    }

    private func refreshCasinoHub() {
        guard casinoTiles.count == Self.casinoGames.count else { return }
        let icons = ["♠", "♣", "♦", "💼", "🔼", "🎲"]
        let notes = ["Beat the dealer", "Bet, call, raise or fold", "Choose a side", "Beat the expert offer", "Guess the next card", "1 energy per roll"]
        for (index, tile) in casinoTiles.enumerated() {
            tile.icon = icons[index]
            tile.name = L(Self.casinoGames[index])
            tile.note = L(notes[index])
            tile.toolTip = (tile.accessibilityLabel() ?? "") + "\n" + L("Arrow keys: move · Return or Space: open")
        }
    }

    // MARK: Deal or No Deal

    private func dealPage() -> NSView {
        dealCases = (0..<12).map { index in
            let button = ActionButton(String(format: "💼 %02d", index + 1)) { [weak self] in self?.pressDealCase(index) }
            button.widthAnchor.constraint(equalToConstant: 96).isActive = true
            button.heightAnchor.constraint(equalToConstant: 28).isActive = true
            return button
        }
        let start = ActionButton("") { [weak self] in self?.startDeal() }; dealStart = start
        let accept = ActionButton(L("Take the offer")) { [weak self] in self?.acceptDeal() }; dealAccept = accept
        let reject = ActionButton(L("No deal")) { [weak self] in self?.rejectDeal() }; dealReject = reject
        let keep = ActionButton(L("Keep my case")) { [weak self] in self?.finishDeal(swap: false) }; dealKeep = keep
        let swap = ActionButton(L("Swap cases")) { [weak self] in self?.finishDeal(swap: true) }; dealSwap = swap
        dealPrizes = DealRound.prizes.sorted().map { _ in
            let label = text("", 12, .medium)
            label.widthAnchor.constraint(equalToConstant: 96).isActive = true
            return label
        }
        let prizeRows: [NSView] = (0..<3).map { i in row(Array(dealPrizes[(i * 4)..<(i * 4 + 4)]), gap: 8) }
        let prizeTable = column([text(L("Prize board · crossed out = opened"), 12, .semibold)] + prizeRows, gap: 3)
        let offerActions = row([accept, reject], gap: 8), finalActions = row([keep, swap], gap: 8)
        dealOfferActions = offerActions; dealFinalActions = finalActions
        dealPayout.textColor = .systemGreen
        return page(column([dealHud, row(Array(dealCases[0..<4]), gap: 8),
                            row(Array(dealCases[4..<8]), gap: 8), row(Array(dealCases[8..<12]), gap: 8),
                            prizeTable, dealOffer, offerActions, finalActions,
                            dealReveal, dealPayout, dealNote, start], gap: 7))
    }

    private func startDeal() {
        guard dealRound == nil || dealRound?.finished == true else { return }
        guard store.beginDealRound() else { dealNote.stringValue = L("You need 10 energy for another round today."); refreshDeal(); return }
        dealRound = DealRound.make(roll)
        dealReveal.stringValue = ""; dealPayout.stringValue = ""
        dealNote.stringValue = L("Choose one case to keep, then open three cases for the expert's first offer.")
        refreshDeal()
    }

    private func pressDealCase(_ index: Int) {
        guard var game = dealRound, !game.finished else { return }
        if game.own == nil {
            guard game.chooseOwn(index) else { return }
            dealNote.stringValue = String(format: L("Case %02d is yours. Open three other cases."), index + 1)
        } else if let prize = game.open(index) {
            dealNote.stringValue = String(format: L("Case %02d contains %d coins."), index + 1, prize)
            if let offer = game.offer {
                dealNote.stringValue += "\n" + String(format: L("Win %d coins if your case beats the offer; otherwise 0."), offer)
            } else if let next = DealRound.offerAt.first(where: { $0 > game.opened.count }) {
                dealNote.stringValue += " " + String(format: L("Open %d more for the next offer."), next - game.opened.count)
            }
        } else { return }
        dealRound = game; refreshDeal()
    }

    private func showDealResult(_ game: DealRound, base: Int, headline: String) {
        dealRound = game
        let paid = store.creditCoins(store.arcadePay(max(0, base)))
        store.recordGameFinish(baseCoins: base)
        store.recordEventGame(.deal, score: base)
        dealPayout.stringValue = String(format: L("+%d coins"), paid)
        dealNote.stringValue = headline + "\n" + L("Briefcase prizes include shop and full-pet bonuses.")
        refresh()
    }

    private func acceptDeal() {
        guard var game = dealRound, !game.finished, let offer = game.offer, let own = game.own else { return }
        let base = game.accept()
        let headline = own > offer
            ? String(format: L("Your case beat the %d offer!"), offer)
            : String(format: L("Your case did not beat the %d offer."), offer)
        showDealResult(game, base: base, headline: headline)
    }

    private func rejectDeal() {
        guard var game = dealRound, !game.finished, game.offer != nil else { return }
        game.reject(); dealRound = game
        dealNote.stringValue = game.canChooseFinal
            ? L("Two cases remain. Keep yours or swap it for the other case.")
            : L("No deal! Open more cases for your next offer.")
        refreshDeal()
    }

    private func finishDeal(swap: Bool) {
        guard var game = dealRound, game.canChooseFinal else { return }
        let base = swap ? game.swapCase() : game.keepCase()
        showDealResult(game, base: base, headline: swap ? L("You swapped cases.") : L("You kept your case."))
    }

    private func refreshDeal() {
        guard dealPrizes.count == DealRound.prizes.count else { return }
        let game = dealRound
        let active = game.map { !$0.finished } ?? false
        let finalChoice = game?.canChooseFinal == true
        dealHud.stringValue = store.dealPlayedToday
            ? String(format: L("⚡ %d · Next round costs 10 energy"), store.energy)
            : String(format: L("⚡ %d · Your first round today is free"), store.energy)
        for index in dealCases.indices {
            let button = dealCases[index]
            if let game = game, game.ownIndex == index {
                button.title = game.finished ? String(format: L("%02d · %@"), index + 1, Num.short(game.cases[index])) : String(format: L("🔒 %02d Yours"), index + 1)
            } else if let game = game, game.finished || game.opened.contains(index) {
                button.title = String(format: L("%02d · %@"), index + 1, Num.short(game.cases[index]))
            } else { button.title = String(format: L("💼 %02d"), index + 1) }
            button.isEnabled = active && !finalChoice && game?.offer == nil && game?.ownIndex != index && !(game?.opened.contains(index) ?? false)
        }
        let removed = Set(game.map { state in state.opened.map { state.cases[$0] } } ?? [])
        for (index, prize) in DealRound.prizes.sorted().enumerated() {
            let label = dealPrizes[index]
            let gone = removed.contains(prize)
            let color: NSColor = gone ? .tertiaryLabelColor : prize >= 250 ? .systemGreen : .labelColor
            label.attributedStringValue = NSAttributedString(string: (gone ? "✕  " : "   ") + Num.short(prize),
                attributes: [.strikethroughStyle: gone ? NSUnderlineStyle.single.rawValue : 0,
                             .foregroundColor: color, .font: NSFont.monospacedDigitSystemFont(ofSize: 13, weight: .medium)])
        }
        dealOffer.stringValue = active ? (game?.offer.map { String(format: L("Expert offer: %d coins"), $0) }
            ?? (finalChoice ? L("Final choice") : "")) : ""
        dealOffer.isHidden = dealOffer.stringValue.isEmpty
        dealAccept?.isHidden = !active || game?.offer == nil
        dealReject?.isHidden = !active || game?.offer == nil
        dealKeep?.isHidden = !finalChoice
        dealSwap?.isHidden = !finalChoice
        dealOfferActions?.isHidden = !active || game?.offer == nil
        dealFinalActions?.isHidden = !finalChoice
        dealReveal.stringValue = ""
        if let game = game, let ownIndex = game.ownIndex, let own = game.own {
            if game.finished {
                dealReveal.stringValue = String(format: L("Your original case %02d: %d coins"), ownIndex + 1, own)
                if let other = game.lastOtherIndex {
                    dealReveal.stringValue += "\n" + String(format: L("Other case %02d: %d coins"), other + 1, game.cases[other])
                }
            } else if finalChoice, let other = game.lastOtherIndex {
                dealReveal.stringValue = String(format: L("🔒 Your case %02d   ↔   💼 Case %02d"), ownIndex + 1, other + 1)
            } else {
                dealReveal.stringValue = String(format: L("Your case %02d · %d/10 opened"), ownIndex + 1, game.opened.count)
            }
        }
        dealReveal.isHidden = dealReveal.stringValue.isEmpty
        dealPayout.isHidden = game?.finished != true
        dealStart?.title = store.dealPlayedToday ? L("Play another round · ⚡ 10") : L("Start today's free round")
        dealStart?.isHidden = active
        dealStart?.isEnabled = !active
        if game == nil { dealNote.stringValue = L("Pick a case, reveal prizes and decide whether to accept the expert's offers.") }
    }

    // MARK: Higher or Lower

    private func higherPage() -> NSView {
        higherCard.widthAnchor.constraint(equalToConstant: 82).isActive = true
        higherCard.heightAnchor.constraint(equalToConstant: 116).isActive = true
        higherNextCard.widthAnchor.constraint(equalToConstant: 82).isActive = true
        higherNextCard.heightAnchor.constraint(equalToConstant: 116).isActive = true
        higherHigher = ActionButton(L("Higher")) { [weak self] in self?.guessHigher(true) }
        higherLower = ActionButton(L("Lower")) { [weak self] in self?.guessHigher(false) }
        higherStart = ActionButton(L("Start")) { [weak self] in self?.startHigher() }
        higherPayoutLabels = (1...5).map { _ in text("", 11, .medium) }
        let cards = row([column([text(L("CURRENT"), 10, .semibold), higherCard], gap: 4),
                         column([text(L("NEXT"), 10, .semibold), higherNextCard], gap: 4)], gap: 20)
        let rewards = column([text(L("Correct guesses · possible payout"), 11, .semibold),
                              row(higherPayoutLabels, gap: 5),
                              text(L("Coins include shop and full-pet bonuses. Equal cards end the round."), 10, wrap: 390)], gap: 3)
        return page(column([text(L("Guess the next card"), 19, .semibold), higherHud, cards,
                            row([higherHigher!, higherLower!], gap: 12), higherNote, rewards, higherStart!], gap: 8))
    }

    private func startHigher() {
        higherTired = startTired(); higherNumber = roll(13) + 1; higherScore = 0; higherActive = true
        higherNote.stringValue = L("Will the next card be higher or lower?")
        refreshHigher()
    }

    private func guessHigher(_ higher: Bool) {
        guard higherActive, let current = higherNumber else { return }
        let next = roll(13) + 1
        if (higher && next > current) || (!higher && next < current) { higherScore += 1 }
        higherNumber = next
        if higherScore >= 5 || next == current {
            let paid = pay(higherScore * 3, tired: higherTired, eventGame: .higher)
            higherNote.stringValue = String(format: L("Round over: %d correct · +%d 💰"), higherScore, paid)
            higherActive = false
        } else { higherNote.stringValue = String(format: L("The next card was %d. Keep going."), next) }
        refreshHigher()
    }

    private func refreshHigher() {
        higherCard.value = higherNumber
        higherNextCard.value = nil
        higherHud.stringValue = higherNumber.map { String(format: L("Current card: %d · Correct: %d/5 · ⚡ %d"), $0, higherScore, store.energy) } ?? L("Start a round to draw a card.")
        let tired = higherNumber == nil ? store.energy == 0 : higherTired
        for count in 1...5 {
            let base = count * 3
            let preview = (tired ? 0 : store.arcadePay(base))
            higherPayoutLabels[count - 1].stringValue = String(format: L("%d→%@"), count, Num.short(preview))
        }
        higherHigher?.isEnabled = higherActive; higherLower?.isEnabled = higherActive
        higherStart?.title = higherActive ? L("Playing…") : startTitle(L("New round"))
        higherStart?.isEnabled = !higherActive
    }

    // MARK: Lucky Dice

    private func dicePage() -> NSView {
        diceFace.widthAnchor.constraint(equalToConstant: 112).isActive = true
        diceFace.heightAnchor.constraint(equalToConstant: 96).isActive = true
        let faces = ["⚀", "⚁", "⚂", "⚃", "⚄", "⚅"]
        let cards = faces.map { face in
            let payout = text("", 13, .semibold); dicePayoutLabels.append(payout)
            let card = column([text(face, 29, .bold), payout], gap: 4)
            card.widthAnchor.constraint(equalToConstant: 60).isActive = true
            return card
        }
        diceStart = ActionButton("") { [weak self] in self?.rollDice() }
        return page(column([text(L("Lucky Dice"), 19, .semibold), text(L("Roll once for 1 energy. The result determines your coin reward; every completed rewarded roll counts for dice missions."), 11, wrap: 400), diceEnergy, diceFace, diceHud,
                            text(L("Possible payout (including bonuses)"), 12, .semibold),
                            row(Array(cards[0..<3]), gap: 22), row(Array(cards[3..<6]), gap: 22),
                            diceNote, diceStart!], gap: 12))
    }

    private func rollDice() {
        guard !diceRolling else { return }
        diceRolling = true
        guard store.consumeEnergy() else {
            diceRolling = false; refreshDice(); return
        }
        store.notePlay()
        let face = roll(6) + 1
        let prize = [0, 1, 2, 4, 8, 16, 40][face]
        let paid = pay(prize, tired: false, eventGame: .dice)
        diceHud.stringValue = L("Rolling…")
        refresh()
        let faces = ["⚀", "⚁", "⚂", "⚃", "⚄", "⚅"]
        for step in 0..<7 {
            DispatchQueue.main.asyncAfter(deadline: .now() + Double(step) * 0.08) { [weak self] in
                guard let self = self else { return }
                if step == 6 {
                    self.diceFace.stringValue = faces[face - 1]
                    self.diceHud.stringValue = String(format: L("You rolled %d · +%d coins"), face, paid)
                    self.diceHasRolled = true; self.diceRolling = false
                    self.refreshDice()
                } else {
                    self.diceFace.stringValue = faces[self.roll(6)]
                }
            }
        }
    }

    private func refreshDice() {
        guard dicePayoutLabels.count == 6 else { return }
        if diceHud.stringValue.isEmpty { diceHud.stringValue = L("Roll once for a coin prize.") }
        diceEnergy.stringValue = String(format: L("⚡ %d energy · 1 per roll"), store.energy)
        let basePayouts = [1, 2, 4, 8, 16, 40]
        for (index, base) in basePayouts.enumerated() {
            dicePayoutLabels[index].stringValue = "+\(Num.short(store.arcadePay(base)))"
        }
        diceNote.stringValue = store.energy == 0 ? L("No energy left. Recharge to roll again.") : L("Each roll uses 1 energy.")
        diceStart?.title = diceRolling ? L("Rolling…") : (diceHasRolled ? L("Roll again · ⚡ 1") : L("Roll the dice · ⚡ 1"))
        diceStart?.isEnabled = !diceRolling && store.energy > 0
    }

    // MARK: Casino

    private func casinoPage() -> NSView {
        casinoPageBuilt = true
        casinoTitle.stringValue = "♠  " + L("Blackjack")
        casinoStakeField.placeholderString = L("Enter a wager")
        casinoStakeField.alignment = .center
        casinoStakeField.font = .monospacedDigitSystemFont(ofSize: 13, weight: .medium)
        casinoStakeField.widthAnchor.constraint(equalToConstant: 190).isActive = true
        casinoStakeField.formatter = nil
        casinoStakeField.delegate = self
        casinoStakeField.setAccessibilityLabel(L("Virtual coin wager"))
        casinoWagerHint.textColor = .systemRed
        for strip in [casinoRivalCards, casinoPlayerCards] {
            strip.widthAnchor.constraint(equalToConstant: 204).isActive = true
            strip.heightAnchor.constraint(equalToConstant: 58).isActive = true
        }
        casinoBoardCards.widthAnchor.constraint(equalToConstant: 410).isActive = true
        casinoBoardCards.heightAnchor.constraint(equalToConstant: 58).isActive = true
        for label in [casinoRivalLabel, casinoPlayerLabel] {
            label.widthAnchor.constraint(equalToConstant: 202).isActive = true
            label.heightAnchor.constraint(greaterThanOrEqualToConstant: 26).isActive = true
        }
        let start = ActionButton("") { [weak self] in self?.startCasino() }; casinoStart = start
        let one = ActionButton("") { [weak self] in self?.casinoAct(0) }; casinoAction1 = one
        let two = ActionButton("") { [weak self] in self?.casinoAct(1) }; casinoAction2 = two
        let three = ActionButton("") { [weak self] in self?.casinoAct(2) }; casinoAction3 = three
        let four = ActionButton("") { [weak self] in self?.casinoAct(3) }; casinoAction4 = four
        one.bezelColor = .systemGreen
        two.bezelColor = .systemBlue
        three.bezelColor = .systemRed
        four.bezelColor = .systemOrange
        start.bezelColor = .systemPurple
        for button in [one, two, three, four] {
            button.widthAnchor.constraint(equalToConstant: 128).isActive = true
            button.controlSize = .large
        }
        pokerBetButtons = (1...3).map { multiplier in
            let button = ActionButton("") { [weak self] in self?.pokerBet(multiplier: multiplier) }
            button.widthAnchor.constraint(equalToConstant: 132).isActive = true
            button.controlSize = .large; button.bezelColor = .systemBlue
            return button
        }
        let betRow = row(pokerBetButtons, gap: 8)
        pokerBetRow = betRow
        three.isHidden = true; four.isHidden = true
        betRow.isHidden = true
        start.widthAnchor.constraint(equalToConstant: 148).isActive = true
        start.controlSize = .large
        let boardArea = column([casinoBoardLabel, casinoBoardCards], gap: 3)
        casinoBoardPane = boardArea; boardArea.isHidden = true
        let hands = row([column([casinoRivalLabel, casinoRivalCards], gap: 3),
                         boardArea,
                         column([casinoPlayerLabel, casinoPlayerCards], gap: 3)], gap: 12)
        hands.alignment = .top
        casinoHands = hands
        let rules = ActionButton(L("Rules")) { [weak self] in
            guard let self = self else { return }
            let alert = NSAlert()
            alert.messageText = L(["Blackjack","Texas Hold’em","Player / Banker"][self.casinoMode.rawValue])
            alert.informativeText = self.casinoRulesDetail
            alert.addButton(withTitle: L("OK")); alert.runModal()
        }
        rules.widthAnchor.constraint(equalToConstant: 84).isActive = true
        let maximum = ActionButton(L("Max bet")) { [weak self] in
            guard let self = self, self.casinoRound?.finished != false, self.store.coins > 0 else { return }
            self.casinoStakeField.window?.makeFirstResponder(nil)
            self.casinoWagerWasEdited = true
            self.casinoStakeField.stringValue = String(self.store.coins)
            self.refreshCasino()
        }
        maximum.widthAnchor.constraint(equalToConstant: 78).isActive = true
        maximum.controlSize = .large
        maximum.toolTip = L("Use your entire available virtual coin balance")
        casinoMaxButton = maximum
        let dealRow = row([casinoStakeField, maximum, start], gap: 8)
        casinoDealRow = dealRow
        return page(column([casinoMoney, hands, casinoStatus, casinoPayout,
                    dealRow, casinoWagerHint, row([one, two, three, four], gap: 6),
                    betRow], gap: 7), header: row([casinoTitle, rules], gap: 12))
    }

    private var casinoSelectedBet: Int {
        CasinoWager.parse(casinoStakeField.currentEditor()?.string ?? casinoStakeField.stringValue) ?? 0
    }

    func controlTextDidChange(_ notification: Notification) {
        guard let field = notification.object as? NSTextField, field === casinoStakeField else { return }
        casinoWagerWasEdited = true
        refreshCasino()
    }

    private func settleCasinoRound(_ round: CasinoRound) {
        var settled = round
        if settled.finished { settled.returned = store.settleCasino(id: settled.id, returned: settled.returned, eventGame: [EventGame.blackjack, .poker, .banker][settled.mode.rawValue]) }
        casinoRound = settled
        refreshCasino()
    }

    private func startCasino(playerBet: Bool = true) {
        guard casinoRound?.finished != false else { return }
        let bet = casinoSelectedBet
        guard let id = store.beginCasino(bet: bet) else { refreshCasino(); return }
        var round = CasinoRound(id: id, mode: casinoMode, bet: bet, playerBet: playerBet, playerOnButton: nextPokerButtonIsPlayer)
        if casinoMode == .poker {
            nextPokerButtonIsPlayer.toggle()
            round.beginPoker(balance: store.coins)
        }
        settleCasinoRound(round)
    }

    private func pokerBet(multiplier: Int) {
        guard var round = casinoRound, round.mode == .poker, !round.finished else { return }
        let cost = round.pokerRaiseCost(multiplier: multiplier) ?? 0
        guard cost > 0, cost <= store.coins, store.raiseCasino(id: round.id, bet: cost) else { refreshCasino(); return }
        round.advancePoker(raiseBy: multiplier, walletExhausted: store.coins == 0)
        settleCasinoRound(round)
    }

    private func casinoAct(_ action: Int) {
        guard var round = casinoRound, !round.finished else {
            if casinoMode == .baccarat && action < 2 { startCasino(playerBet: action == 0) }
            return
        }
        switch round.mode {
        case .blackjack:
            if action == 0 { round.hit() }
            else if action == 1 { round.stand() }
        case .poker:
            if action == 2 { round.fold() }
            else if action == 3 {
                let allIn = round.pokerAllInAmount(balance: store.coins)
                guard allIn > 0, store.raiseCasino(id: round.id, bet: allIn) else { refreshCasino(); return }
                round.goAllIn(additional: allIn)
            } else if action == 0 {
                if round.pendingCall {
                    let payment = min(round.pokerCallAmount, store.coins, round.maxAllInAdditional)
                    guard payment > 0, store.raiseCasino(id: round.id, bet: payment) else { refreshCasino(); return }
                    round.advancePoker(callAmount: payment, walletExhausted: store.coins == 0)
                } else {
                    round.advancePoker(walletExhausted: store.coins == 0)
                }
            } else { return }
        case .baccarat: return
        }
        settleCasinoRound(round)
    }

    private func refreshCasino() {
        guard casinoPageBuilt else { return }
        casinoTitle.stringValue = ["♠  ", "♣  ", "♦  "][casinoMode.rawValue] + L(Self.casinoGames[casinoMode.rawValue])
        let round = casinoRound
        let active = round?.finished == false
        let finished = round?.finished == true
        if !active && !casinoWagerWasEdited && store.coins > 0 && (casinoSelectedBet <= 0 || casinoSelectedBet > store.coins) {
            casinoStakeField.stringValue = String(min(100, store.coins))
        }
        let bet = casinoSelectedBet
        let available = bet > 0 && store.coins >= bet
        casinoMoney.stringValue = String(format: L("💰 %@ coins · %d rounds played · Net %@"), Num.short(store.coins), store.casinoRoundsToday, Num.short(store.casinoNetToday))
        let exactBalance = String(format: L("Exact balance: %@ coins · Exact casino net: %@"), String(store.coins), String(store.casinoNetToday))
        casinoMoney.toolTip = exactBalance
        casinoMoney.setAccessibilityLabel(exactBalance)
        casinoStakeField.isEnabled = !active
        casinoStakeField.toolTip = bet > 0 ? String(format: L("Exact wager: %@ coins"), String(bet)) : L("Enter a positive whole number of coins")
        casinoMaxButton?.isEnabled = !active && store.coins > 0
        casinoWagerHint.stringValue = bet <= 0 ? L("Enter a positive whole number of coins") : L("Not enough coins for that wager.")
        casinoWagerHint.isHidden = active || available
        let pokerLayout = casinoMode == .poker
        if !pokerLayout { casinoBoardPane?.isHidden = true }
        if let hands = casinoHands, hands.orientation != (pokerLayout ? .vertical : .horizontal) {
            hands.orientation = pokerLayout ? .vertical : .horizontal
            hands.alignment = pokerLayout ? .centerX : .top
            hands.spacing = pokerLayout ? 4 : 12
        }
        casinoBoardPane?.isHidden = !pokerLayout
        casinoDealRow?.isHidden = pokerLayout && active
        casinoBoardLabel.stringValue = casinoMode == .poker ? L("Community cards") : " "
        let community: [CasinoCard?] = round?.board.map { Optional($0) } ?? []
        let hiddenCommunity: [CasinoCard?] = Array(repeating: nil, count: max(0, 5 - community.count))
        casinoBoardCards.cards = casinoMode == .poker ? community + hiddenCommunity : []
        casinoPlayerCards.cards = round?.player.map { Optional($0) } ?? [nil, nil]
        if let round = round {
            casinoRivalCards.cards = round.rival.enumerated().map { index, card in
                if round.mode == .baccarat || round.finished || (round.mode == .blackjack && index == 0) { return Optional(card) }
                return nil
            }
        } else { casinoRivalCards.cards = [nil, nil] }
        casinoStart?.isHidden = casinoMode == .baccarat
        casinoStart?.title = active ? L("Round in progress") : (casinoMode == .baccarat ? L("Select Player or Banker") : (bet > 0 ? String(format: L("Deal · %@ coins"), Num.short(bet)) : L("Enter a wager")))
        casinoStart?.isEnabled = !active && casinoMode != .baccarat && available
        casinoAction1?.isHidden = false
        casinoAction2?.isHidden = casinoMode == .poker
        casinoAction3?.isHidden = casinoMode != .poker
        casinoAction4?.isHidden = casinoMode != .poker
        pokerBetRow?.isHidden = casinoMode != .poker
        casinoAction1?.isEnabled = casinoMode == .baccarat ? !active && available : active
        casinoAction2?.isEnabled = casinoMode == .baccarat ? !active && available : active
        casinoAction3?.isEnabled = active && casinoMode == .poker
        casinoAction4?.isEnabled = active && casinoMode == .poker
        switch casinoMode {
        case .blackjack:
            casinoRivalLabel.stringValue = finished ? String(format: L("Dealer · %d"), CasinoRules.blackjack(round?.rival ?? [])) : L("Dealer")
            casinoPlayerLabel.stringValue = round.map { String(format: L("Your hand · %d"), CasinoRules.blackjack($0.player)) } ?? L("Your hand")
            casinoAction1?.title = L("Hit"); casinoAction2?.title = L("Stand")
            casinoRulesDetail = L("Both sides use the same bonuses and a five-card limit. Dealer stands on 17. Opening blackjack beats a pair; matching opening bonuses push. Five-card 21 beats five cards below 21, then four-card 21, then ordinary hands. Player wins return 2.5x for blackjack, 2x for pairs or four-card 21, 3x for five cards below 21, and 5x for five-card 21. Three-card Ace is 1 or 10.")
        case .poker:
            let streets = ["Pre-flop", "Flop", "Turn", "River"]
            let streetName = L(streets[min(3, round?.street ?? 0)])
            casinoBoardLabel.stringValue = round.map { streetName + " · " + String(format: L("Pot %@ coins"), Num.short($0.pokerPot)) } ?? streetName + " · " + L("Community cards")
            casinoRivalLabel.stringValue = L("Opponent")
            casinoPlayerLabel.stringValue = L("Your hand")
            if let round = round, active {
                if round.playerOnButton { casinoPlayerLabel.stringValue += " · " + L("Button") }
                else { casinoRivalLabel.stringValue += " · " + L("Button") }
            }
            if let round = round, round.board.count >= 3 {
                casinoPlayerLabel.stringValue += " · " + L(CasinoRules.handNames[CasinoRules.pokerRank(round.player + round.board)[0]])
                if finished { casinoRivalLabel.stringValue += " · " + L(CasinoRules.handNames[CasinoRules.pokerRank(round.rival + round.board)[0]]) }
            }
            if let round = round, finished { casinoRivalLabel.stringValue += " · " + L(round.pokerPersona.rawValue) }
            let pendingCall = active && round?.pendingCall == true
            let due = pendingCall ? (round?.pokerCallAmount ?? 0) : 0
            let allInAvailable = active ? (round?.pokerAllInAmount(balance: store.coins) ?? 0) : 0
            let callAvailable = min(due, allInAvailable)
            casinoAction1?.title = pendingCall
                ? String(format: L("Call +%@"), Num.short(callAvailable))
                : L("Check")
            casinoAction3?.title = L("Fold")
            casinoAction4?.title = active ? String(format: L("All-in · %@"), Num.short(allInAvailable)) : L("All-in")
            casinoAction1?.isEnabled = active && (!pendingCall || callAvailable > 0)
            casinoAction3?.isEnabled = active
            casinoAction4?.isEnabled = active && allInAvailable > 0
            casinoAction4?.toolTip = String(format: L("Commit %@ coins and run the board if called"), Num.short(allInAvailable))
            for index in 0..<pokerBetButtons.count {
                let multiplier = index + 1
                let cost = active ? (round?.pokerRaiseCost(multiplier: multiplier) ?? 0) : 0
                let label = String(format: L(pendingCall ? "Raise %d×" : "Bet %d×"), multiplier)
                pokerBetButtons[index].title = cost > 0 ? label + " · " + Num.short(cost) : label
                pokerBetButtons[index].isEnabled = active && cost > 0 && cost <= store.coins
                pokerBetButtons[index].toolTip = String(format: L("Total additional wager: %@ coins"), Num.short(cost))
                pokerBetButtons[index].font = .systemFont(ofSize: 12, weight: .semibold)
            }
            casinoRulesDetail = L("Heads-up Hold’em with equal opening antes and an alternating button. The button acts first pre-flop and last on later streets. Best five of seven cards wins. Bet 1×–3× the opening wager; raise 1×–3× the last full raise, plus any call due. All-in uses the remaining allowed chips; unmatched chips are excluded. Showdown is automatic. Five opponent styles; round limit 10× opening wager, 5% commission on winnings.")
        case .baccarat:
            casinoRivalLabel.stringValue = round.map { String(format: L("Banker · %d"), CasinoRules.baccarat($0.rival)) } ?? L("Banker")
            casinoPlayerLabel.stringValue = round.map { String(format: L("Player · %d"), CasinoRules.baccarat($0.player)) } ?? L("Player")
            casinoAction1?.title = L("Bet Player"); casinoAction2?.title = L("Bet Banker")
            casinoRulesDetail = L("Choose Player or Banker. Closest to 9 wins; Player pays 1:1, Banker 0.95:1. A tie returns your wager.")
        }
        casinoPayout.stringValue = ""
        casinoPayout.toolTip = nil; casinoPayout.setAccessibilityLabel(nil)
        if let round = round {
            if round.finished {
                casinoStatus.stringValue = L(round.result)
                let net = round.returned - round.stake
                casinoPayout.stringValue = String(format: L("Wager %@ · Return %@ · Net %@ coins"), Num.short(round.stake), Num.short(round.returned), Num.short(net))
                let exact = String(format: L("Exact wager: %@ · Exact return: %@ · Exact net: %@ coins"), String(round.stake), String(round.returned), String(net))
                casinoPayout.toolTip = exact; casinoPayout.setAccessibilityLabel(exact)
                casinoPayout.textColor = net > 0 ? .systemGreen : net < 0 ? .systemRed : .secondaryLabelColor
            } else {
                if round.mode == .poker {
                    casinoStatus.stringValue = L("Your move")
                    casinoPayout.stringValue = String(format: L("You %@ · Opponent %@ · To call %@"), Num.short(round.stake), Num.short(round.rivalStake), Num.short(round.pokerCallAmount))
                    let exact = String(format: L("Exact pot: %@ · Your wager: %@ · To call: %@"), String(round.pokerPot), String(round.stake), String(round.pokerCallAmount))
                    casinoPayout.toolTip = exact; casinoPayout.setAccessibilityLabel(exact)
                } else {
                    casinoStatus.stringValue = String(format: L("Wager %@ coins"), Num.short(round.stake))
                    casinoPayout.stringValue = L("Your move")
                }
                casinoPayout.textColor = .labelColor
            }
        } else {
            casinoStatus.stringValue = bet <= 0 ? L("Enter a wager") : !available ? L("Not enough coins for that wager.") : (casinoMode == .baccarat ? L("Choose Player or Banker to place your wager.") : L("Ready to deal"))
            if casinoMode == .blackjack {
                casinoAction1?.title = L("Hit"); casinoAction2?.title = L("Stand")
            } else if casinoMode == .poker {
                casinoAction1?.title = L("Check"); casinoAction3?.title = L("Fold")
            } else {
                casinoAction1?.title = L("Bet Player"); casinoAction2?.title = L("Bet Banker")
            }
        }
        casinoRulesDetail += "\n" + L("Virtual coins only. No daily profit cap, energy cost or reward multiplier. Unfinished wagers are refunded if the app closes before settlement.")
        casinoPayout.isHidden = casinoPayout.stringValue.isEmpty
        if active, let round = round, !round.prompt.isEmpty {
            let action = L(round.prompt)
            casinoStatus.stringValue = action
        }
    }

    @objc private func pickGuideTopic(_ sender: NSPopUpButton) {
        guard guideEntries.indices.contains(sender.indexOfSelectedItem) else { return }
        let entry = guideEntries[sender.indexOfSelectedItem]
        guideHeading.stringValue = L(entry.0); guideBody.stringValue = L(entry.1)
    }

    private func guidePage() -> NSView {
        guideEntries = [
            ("Start here", "Draw today's event on the pet card or in Events. Follow the four missions, use the Play buttons, then claim each reward and the final chest. Daily progress resets at local midnight."),
            ("Energy", "Most mini-games cost 1 energy for a rewarded round. Practice rounds do not count toward missions. Energy recharges naturally, through feeding, games, check-in and event rewards. The base energy pool caps at 30. Feeding up to five times a day can exceed 30. Updates no longer award energy."),
            ("Coins & multipliers", "Earn virtual coins from games and the shop. Every three shop levels add 1× to game rewards; spending milestones add extra multipliers. Shop capital earns its purchase cost back over 240 accrued operating hours, before bonuses. Feeding your pet adds XP and a temporary bonus. Casino table winnings do not use these multipliers."),
            ("Casino", "Blackjack, Texas Hold’em and Player / Banker use virtual coin wagers, not energy. Finish a hand to earn qualifying event progress, regardless of the result. No daily casino profit cap."),
            ("Blackjack", "Both sides use the same bonuses and a five-card limit. Dealer stands on 17. Opening blackjack beats a pair; matching opening bonuses push. Five-card 21 beats five cards below 21, then four-card 21, then ordinary hands. Player wins return 2.5x for blackjack, 2x for pairs or four-card 21, 3x for five cards below 21, and 5x for five-card 21. Three-card Ace is 1 or 10."),
            ("Texas Hold’em", "Heads-up Hold’em with equal opening antes and an alternating button. The button acts first pre-flop and last on later streets. Best five of seven cards wins. Bet 1×–3× the opening wager; raise 1×–3× the last full raise, plus any call due. All-in uses the remaining allowed chips; unmatched chips are excluded. Showdown is automatic. Five opponent styles; round limit 10× opening wager, 5% commission on winnings."),
            ("Player / Banker", "Choose Player or Banker. Closest to 9 wins; Player pays 1:1, Banker 0.95:1. A tie returns your wager."),
            ("Other casino games", "Lucky Dice and Higher or Lower cost 1 energy. Deal or No Deal: choose a case, open other cases, then accept or reject the offer. The first round each day is free; additional rounds cost 10 energy."),
            ("Mini-games", "Mine: finish a digging session. Fishing: requires energy; reel when a fish bites and sell catches. Snake: collect food. Match: reveal matching pairs. Sudoku: one pet per row, column and region; pets cannot touch. Gomoku: make five in a row. Grab: collect treats before time runs out. Moles: reveal safe squares. 2048: merge equal tiles. Lantern Flip: turn all nine lights off by flipping a lantern and its neighbors; undo or retry for free."),
            ("Courier Trail", "Collect three parcels, then reach home. Move to an adjacent square; never revisit a square or cross a wall."),
            ("Shop & pet", "Collect the till, upgrade stations and serve customers for coins. Shop capital adds passive income; the till has no time limit. Buy food to restore energy and fill your pet. The Pet page shows XP, level, food and owned accessories."),
            ("Event rewards", "Finish the exact game and target shown; you can claim once per mission and once per chest. Event coins use your game multiplier, not wager amounts. Collect all ten event trophy types over time. Existing balances are never removed by events.")
        ]
        let topics = NSPopUpButton(frame: .zero, pullsDown: false)
        topics.addItems(withTitles: guideEntries.map { L($0.0) })
        topics.target = self; topics.action = #selector(pickGuideTopic(_:))
        topics.widthAnchor.constraint(equalToConstant: 420).isActive = true
        guideBody.alignment = .left; guideBody.widthAnchor.constraint(equalToConstant: 410).isActive = true
        topics.selectItem(at: 0); pickGuideTopic(topics)
        return page(column([text(L("How to play"), 20, .bold), topics, guideHeading, guideBody], gap: 12))
    }

    // MARK: Tasks

    private var todayLogs: [Int] { history?(1).last?.counts ?? [] }

    @objc private func pickEventMode(_ sender: NSSegmentedControl) {
        eventMissionsPane?.isHidden = sender.selectedSegment != 0
        eventCollectionPane?.isHidden = sender.selectedSegment != 1
        eventBadgesPane?.isHidden = sender.selectedSegment != 2
        let pane = sender.selectedSegment == 0 ? eventMissionsPane : sender.selectedSegment == 1 ? eventCollectionPane : eventBadgesPane
        if let scroll = pane?.enclosingScrollView {
            scroll.contentView.scroll(to: .zero); scroll.reflectScrolledClipView(scroll.contentView)
        }
    }

    private func tasksPage() -> NSView {
        checkLabel.alignment = .left
        checkLabel.widthAnchor.constraint(equalToConstant: 250).isActive = true
        let check = ActionButton("") { [weak self] in
            guard let self = self else { return }
            let paid = self.store.claimCheckIn()
            guard paid > 0 else { return }
            self.taskNote.stringValue = String(format: L("Day %d! +%d 💰 and +%d ⚡"), self.store.streak, paid, GameStore.checkInEnergy(day: self.store.streak))
            self.refresh()
        }
        check.widthAnchor.constraint(equalToConstant: 120).isActive = true; checkButton = check
        eventProgressBar.minValue = 0; eventProgressBar.maxValue = 1
        eventProgressBar.isIndeterminate = false; eventProgressBar.style = .bar
        eventProgressBar.widthAnchor.constraint(equalToConstant: 390).isActive = true
        let draw = ActionButton(L("Draw today's event")) { [weak self] in
            guard let self = self else { return }
            self.store.drawWorldEvent(self.roll); self.refresh()
        }
        drawEventButton = draw
        eventInstructions.textColor = .secondaryLabelColor
        var rows: [NSView] = [eventTitle, eventDescription, draw, eventStatus, eventProgressBar, eventInstructions]
        taskLabels = []; taskButtons = []; eventPlayButtons = []
        for place in 0...4 {
            let label = text("", 12, .medium, wrap: 220); label.alignment = .left
            label.widthAnchor.constraint(equalToConstant: 220).isActive = true
            let button = ActionButton("") { [weak self] in self?.claim(place) }
            button.widthAnchor.constraint(equalToConstant: 100).isActive = true
            taskLabels.append(label); taskButtons.append(button)
            if place < 4 {
                let play = ActionButton(L("Play")) { [weak self] in self?.openEventMission(place) }
                play.widthAnchor.constraint(equalToConstant: 64).isActive = true
                eventPlayButtons.append(play)
                rows.append(row([label, play, button], gap: 6))
            } else { rows.append(row([label, button], gap: 10)) }
        }
        let claimReady = ActionButton("") { [weak self] in
            guard let self = self else { return }
            let result = self.store.claimReadyEvents()
            guard result.count > 0 else { return }
            self.taskNote.stringValue = String(format: L("Collected %d event rewards · +%@ coins"), result.count, Num.short(result.coins))
            if result.chest { self.onCheer?(nil) }
            self.refresh()
        }
        claimReady.widthAnchor.constraint(equalToConstant: 172).isActive = true
        eventClaimStatus.widthAnchor.constraint(equalToConstant: 214).isActive = true
        eventClaimStatus.alignment = .left
        claimReadyButton = claimReady
        let guide = ActionButton(L("How to play")) { [weak self] in self?.open("Guide", returningTo: "Tasks") }
        rows += [row([eventClaimStatus, claimReady], gap: 6), row([checkLabel, check], gap: 10), guide, taskReset]
        badgeViews = GameStore.badges.map { badge in
            let view = BadgeView()
            view.widthAnchor.constraint(equalToConstant: 66).isActive = true
            view.heightAnchor.constraint(equalToConstant: 50).isActive = true
            view.onClick = { [weak self] in
                guard let self = self else { return }
                let paid = self.store.claimBadge(badge.id)
                if paid > 0 { self.taskNote.stringValue = String(format: L("Badge: %@! +%d 💰"), L(badge.name), paid); self.onCheer?(nil); self.refresh() }
                else if !self.store.badgeClaimed(badge.id) {
                    self.taskNote.stringValue = String(format: L("%@: %@ (+%d 💰)"), L(badge.name), L(badge.need), badge.coins) + (self.store.badgeProgress(badge.id).map { "  \($0.have)/\($0.need)" } ?? "")
                }
            }
            return view
        }
        let half = badgeViews.count / 2
        let missions = column(rows, gap: 8)
        eventCollectionRows = WorldEvent.all.map { _ in
            let label = text("", 12, .medium, wrap: 192)
            label.widthAnchor.constraint(equalToConstant: 192).isActive = true
            label.alignment = .left
            return label
        }
        let collectionRows = stride(from: 0, to: eventCollectionRows.count, by: 2).map { index in
            row(Array(eventCollectionRows[index..<min(index + 2, eventCollectionRows.count)]), gap: 10)
        }
        let collection = column([eventCollectionLabel] + collectionRows, gap: 12)
        let badges = column([text(L("BADGES"), 16, .semibold),
                             row(Array(badgeViews[0..<half]), gap: 4), row(Array(badgeViews[half...]), gap: 4)], gap: 12)
        eventMissionsPane = missions; eventCollectionPane = collection; eventBadgesPane = badges
        collection.isHidden = true; badges.isHidden = true
        let mode = NSSegmentedControl(labels: [L("Missions"), L("Event collection"), L("Badges")], trackingMode: .selectOne, target: self, action: #selector(pickEventMode(_:)))
        mode.selectedSegment = 0; mode.widthAnchor.constraint(equalToConstant: 420).isActive = true
        return page(column([missions, collection, badges, taskNote], gap: 8), header: mode)
    }

    private func openEventMission(_ index: Int) {
        let missions = store.eventMissions
        guard missions.indices.contains(index), !store.eventLocked(index) else { return }
        switch missions[index].game {
        case .blackjack: openCasinoMode(.blackjack, returningTo: "Tasks")
        case .poker: openCasinoMode(.poker, returningTo: "Tasks")
        case .banker: openCasinoMode(.baccarat, returningTo: "Tasks")
        default: open(missions[index].game.rawValue, returningTo: "Tasks")
        }
    }

    private func claim(_ place: Int) {
        let ready = place == store.eventMissions.count ? store.eventChestReady : store.eventReady(place)
        guard ready else { return }
        let paid = store.claimEvent(place)
        taskNote.stringValue = String(format: L("Collected! +%@ coins"), Num.short(paid))
        if place == store.eventMissions.count { onCheer?(nil) }
        refresh()
    }

    private func refreshTasks() {
        guard taskLabels.count == 5 else { return }
        let event = store.worldEvent
        let missions = store.eventMissions
        let logs = todayLogs
        eventTitle.stringValue = event.map { $0.icon + "  " + L($0.name) } ?? L("Today's World Event")
        let themes: [String: NSColor] = ["Economic Crisis": .systemRed, "Golden Day": .systemOrange, "The Great Heist": .systemPurple, "Boss Battle": .systemRed, "Championship Day": .systemBlue, "Casino Royale": .systemGreen, "Gold Rush": .systemOrange, "Chaos Day": .systemPurple, "Blackout": .systemBlue, "Mystery Day": .systemPink]
        eventTitle.textColor = event.flatMap { themes[$0.name] } ?? .labelColor
        eventDescription.stringValue = event.map { L($0.description) } ?? L("Draw one event per day. Play the listed games, claim four mission rewards and unlock a collectible chest. No rerolls.")
        drawEventButton?.isHidden = event != nil
        eventInstructions.isHidden = event == nil
        eventInstructions.stringValue = L("Play → finish the target → click the reward to claim. Each mission gives 1 energy; the chest gives 3.")
        let total = missions.reduce(0) { $0 + $1.goal }
        let progress = missions.indices.reduce(0) { $0 + min(missions[$1].goal, store.eventProgress($1)) }
        eventProgressBar.doubleValue = total == 0 ? 0 : Double(progress) / Double(total)
        let count = store.eventCompleteCount
        let ordinary = "\(count)/4 " + L("missions complete")
        eventStatus.stringValue = event.map { e in
            switch e.name {
            case "Boss Battle": return "🐉 " + L("Dragon HP") + " \(1000 - count * 250)/1000"
            case "Economic Crisis": return "📈 " + L("Recovery") + " \(count * 25)%"
            case "The Great Heist":
                let digits = store.eventVaultDigits.joined(separator: " ")
                return count == 4 ? "🔓 " + digits + " · " + L("Vault unlocked!") : "🔐 " + digits
            case "Gold Rush": return "💎 \(progress)/\(total) " + L(e.unit)
            case "Blackout": return (0..<4).map { store.eventProgress($0) >= missions[$0].goal ? "💡" : "🌑" }.joined(separator: "  ") + "  \(count)/4 " + L(e.unit)
            case "Championship Day": return (0..<4).map { store.eventProgress($0) >= missions[$0].goal ? "🏅" : "○" }.joined(separator: "  ") + "  \(count)/4"
            case "Mystery Day": return (0..<4).map { store.eventClaimed($0) ? "🎉" : "🎁" }.joined(separator: "  ") + "  \(count)/4"
            default: return e.icon + " " + ordinary + " · " + L(e.unit)
            }
        } ?? L("Not drawn yet")
        for i in 0..<4 {
            let available = missions.indices.contains(i)
            taskLabels[i].isHidden = !available; taskButtons[i].isHidden = !available; eventPlayButtons[i].isHidden = !available
            guard available else { continue }
            let mission = missions[i], done = min(mission.goal, store.eventProgress(i))
            let score = mission.minimum > 0 ? " · " + String(format: L("base coins ≥%d"), mission.minimum) : ""
            let cost = mission.game == .deal && !store.dealPlayedToday ? 0 : mission.game.energyCost
            taskLabels[i].stringValue = (store.eventClaimed(i) ? "✓ " : "") + L(mission.title) + "\n" + L(mission.game.rawValue) + " · \(done)/\(mission.goal) · ⚡\(cost)" + score
            eventPlayButtons[i].isEnabled = !store.eventLocked(i) && done < mission.goal
            eventPlayButtons[i].title = store.eventLocked(i) ? L("Locked") : L("Play")
            eventPlayButtons[i].toolTip = store.eventLocked(i) ? L("Finish the preceding mission first.") :
                cost > store.energy ? L("Not enough energy for a rewarded round. Practice does not advance this mission.") : nil
            taskButtons[i].title = store.eventClaimed(i) ? L("✓ Collected") : event?.name == "Mystery Day" ? L("Reveal") : "+" + Num.short(store.eventReward(i)) + " 💰"
            taskButtons[i].isEnabled = store.eventReady(i)
        }
        taskLabels[4].isHidden = event == nil; taskButtons[4].isHidden = event == nil
        taskLabels[4].stringValue = "🎁 " + (event.map { L($0.chest) } ?? "") + "\n" + L("Claim all four missions first")
        taskButtons[4].title = store.eventFinished ? L("✓ Collected") : "+" + Num.short(store.eventReward(4)) + " 💰"
        taskButtons[4].isEnabled = store.eventChestReady
        let ready = store.eventClaimableCount
        eventClaimStatus.isHidden = event == nil
        eventClaimStatus.stringValue = String(format: L("%d/4 missions claimed · %d rewards ready"), store.eventClaimedCount, ready)
        claimReadyButton?.isHidden = event == nil
        claimReadyButton?.isEnabled = ready > 0
        claimReadyButton?.title = String(format: L("Claim ready rewards (%d)"), ready)
        eventCollectionLabel.stringValue = String(format: L("%d/%d event types · %@ total chests"), store.collectedEventTypes, WorldEvent.all.count, Num.short(store.totalEventChests))
        eventCollectionLabel.toolTip = String(store.totalEventChests)
        for (label, event) in zip(eventCollectionRows, WorldEvent.all) {
            let count = store.eventCollectionCount(event)
            label.stringValue = event.icon + " " + L(event.name) + "\n" + L(event.chest) + " · " +
                (count > 0 ? "✓ " + Num.short(count) : L("Not collected"))
            label.textColor = count > 0 ? .labelColor : .secondaryLabelColor
            label.toolTip = L(event.name) + "\n" + L(event.chest) + ": " + String(count)
        }
        if let index = Self.sections.firstIndex(of: "Tasks") { picker?.setLabel(L("Events") + (store.giftWaiting(logs: logs) ? " 🎁" : ""), forSegment: index) }
        checkLabel.stringValue = "📅  " + (store.checkInReady ? String(format: L("Daily check-in  ·  day %d"), store.nextStreak) : String(format: L("Checked in  ·  day %d of your streak"), store.streak))
        checkButton?.title = store.checkInReady ? String(format: L("%d 💰 + %d ⚡"), GameStore.checkInCoins(day: store.nextStreak), GameStore.checkInEnergy(day: store.nextStreak)) : L("✓ Collected")
        checkButton?.isEnabled = store.checkInReady
        for (view, badge) in zip(badgeViews, GameStore.badges) {
            view.icon = badge.icon; view.name = L(badge.name)
            view.state = store.badgeClaimed(badge.id) ? .done : store.badgeEarned(badge.id) ? .ready : .locked
            let progress = store.badgeClaimed(badge.id) ? nil : store.badgeProgress(badge.id)
            view.toolTip = String(format: L("%@ (+%d 💰)"), L(badge.need), badge.coins) + (progress.map { "  \($0.have)/\($0.need)" } ?? "")
        }
        let now = Date(), midnight = Calendar.current.startOfDay(for: now).addingTimeInterval(86400)
        let hours = Int(midnight.timeIntervalSince(now)) / 3600 + 1
        taskReset.textColor = .secondaryLabelColor
        taskReset.stringValue = String(format: L("New event in about %d h. Claim each mission for 1 energy; the chest gives 3 extra."), hours)
        hubTasks?.title = event.map { $0.icon + " " + L($0.name) + " · \(count)/4" } ?? L("Draw today’s event")
    }

    // MARK: Snack Grab

    private func grabPage() -> NSView {
        grabView.widthAnchor.constraint(equalToConstant: 294).isActive = true
        grabView.heightAnchor.constraint(equalToConstant: 294).isActive = true
        grabView.onHit = { [weak self] hole in
            guard let self = self, self.grabTimer != nil, var game = self.grabView.game else { return }
            let result = game.hit(hole)
            if result == -2 { self.grabNote.stringValue = L("Boom! A bomb takes 2 treats away.") }
            if result != 0 { self.grabView.marks[hole] = (result > 0 ? "+1" : "−2", Date().addingTimeInterval(0.4)) }
            self.grabView.game = game; self.refreshGrab()
        }
        let button = ActionButton("") { [weak self] in self?.startGrab() }
        button.controlSize = .large; grabButton = button
        if grabView.game == nil { grabNote.stringValue = L("Tap the treats as they pop up. Leave the bombs alone.") }
        let help = text(L("25 seconds. Five consecutive treats earn bonus coins. Bombs and missed treats break the combo."), 11, wrap: 360)
        help.textColor = .secondaryLabelColor
        return page(column([grabHud, grabView, button, grabNote, help], gap: 8))
    }

    private func runGrab() {
        let timer = Timer(timeInterval: 1.0 / 30, repeats: true) { [weak self] _ in self?.grabTick() }
        RunLoop.main.add(timer, forMode: .common); grabTimer = timer
    }

    private func pauseGrab() {
        guard grabTimer != nil else { return }
        grabTimer?.invalidate(); grabTimer = nil; grabPaused = true
        grabNote.stringValue = L("Paused.")
        refreshGrab()
    }

    private func startGrab() {
        guard grabTimer == nil else { return }
        if grabPaused, grabView.game?.over == false {
            grabPaused = false; grabNote.stringValue = L("Go!"); runGrab(); refreshGrab()
            return
        }
        grabPaused = false
        grabTired = startTired()
        grabView.game = GrabGame()
        grabNote.stringValue = grabTired ? L("No energy: practice only, no coins.") : L("Go!")
        runGrab(); refreshGrab()
    }

    private func grabTick() {
        guard var game = grabView.game else { return }
        game.step(1.0 / 30, roll)
        grabView.game = game
        if game.over {
            grabTimer?.invalidate(); grabTimer = nil
            let paid = pay(GrabGame.reward(score: game.score) + game.bonusCoins, tired: grabTired, eventGame: .grab)
            grabNote.stringValue = String(format: L("Time is up. %d treats, +%d 💰"), game.score, paid)
            if game.score > store.record("grab") {
                store.setRecord("grab", game.score)
                grabNote.stringValue += "  " + L("New record!")
                onCheer?(nil)
            }
        }
        refreshGrab()
    }

    private func refreshGrab() {
        grabView.symbols = symbols
        grabHud.stringValue = String(format: L("Treats %d · Combo ×%d · %d s · ⚡ %d"), grabView.game?.score ?? 0, grabView.game?.combo ?? 0, Int((grabView.game?.left ?? 25).rounded(.up)), store.energy)
        grabButton?.title = grabTimer != nil ? L("Playing…") : grabPaused && grabView.game?.over == false ? L("Resume") : startTitle(L("Start"))
        grabButton?.isEnabled = grabTimer == nil
    }

    // MARK: Gomoku

    private func gomokuPage() -> NSView {
        gomokuView.widthAnchor.constraint(equalToConstant: 312).isActive = true
        gomokuView.heightAnchor.constraint(equalToConstant: 312).isActive = true
        gomokuView.onPlace = { [weak self] index in self?.placeStone(index) }
        let button = ActionButton("") { [weak self] in self?.startGomoku() }
        gomokuButton = button
        if gomokuView.game == nil { gomokuNote.stringValue = L("Get five in a row before your rival does.") }
        let level = NSSegmentedControl(labels: [L("Easy rival"), L("Smart rival")], trackingMode: .selectOne, target: self, action: #selector(pickRival(_:)))
        level.controlSize = .small; level.selectedSegment = UserDefaults.standard.bool(forKey: "game.gomokuEasy") ? 0 : 1
        rivalPicker = level
        let help = text(L("You move first. A draw pays less; a loss pays nothing. Change rivals between games."), 11, wrap: 360)
        help.textColor = .secondaryLabelColor
        return page(column([gomokuHud, level, gomokuView, button, gomokuNote, help], gap: 6))
    }

    @objc private func pickRival(_ sender: NSSegmentedControl) {
        UserDefaults.standard.set(sender.selectedSegment == 0, forKey: "game.gomokuEasy")
    }

    private func startGomoku() {
        gomokuEasy = UserDefaults.standard.bool(forKey: "game.gomokuEasy")
        gomokuTired = startTired()
        gomokuView.game = Gomoku()
        gomokuNote.stringValue = gomokuTired ? L("No energy: practice only, no coins.") : L("Your move. Click where your stone goes.")
        refreshGomoku()
    }

    private func placeStone(_ index: Int) {
        guard var game = gomokuView.game, game.winner == 0, game.moves % 2 == 0, game.place(index, 1) else { return }
        gomokuView.game = game
        if game.winner != 0 { endGomoku(game); return }
        gomokuNote.stringValue = L("Your rival is thinking…")
        // The rival answers after a short pause.
        let timer = Timer(timeInterval: 0.35, repeats: false) { [weak self] _ in
            guard let self = self, var game = self.gomokuView.game, game.winner == 0, game.moves % 2 == 1, let move = game.bestMove(self.roll, easy: self.gomokuEasy) else { return }
            game.place(move, 2)
            self.gomokuView.game = game
            if game.winner != 0 { self.endGomoku(game) } else { self.gomokuNote.stringValue = L("Your move.") }
        }
        RunLoop.main.add(timer, forMode: .common)
    }

    private func endGomoku(_ game: Gomoku) {
        switch game.winner {
        case 1:
            gomokuNote.stringValue = String(format: L("Five in a row! You win. +%d 💰"), pay(gomokuEasy ? Gomoku.easyReward : Gomoku.reward, tired: gomokuTired, eventGame: .gomoku))
            store.setRecord("gomokuWon", store.record("gomokuWon") + 1)
            onCheer?(nil)
        case 2:
            gomokuNote.stringValue = L("Your rival got five in a row. No coins this time.")
            store.setRecord("gomokuLost", store.record("gomokuLost") + 1)
        default: gomokuNote.stringValue = String(format: L("The board is full. +%d 💰"), pay(Gomoku.drawReward, tired: gomokuTired, eventGame: .gomoku))
        }
        refreshGomoku()
    }

    private func refreshGomoku() {
        gomokuView.face = avatarImage?()
        gomokuHud.stringValue = String(format: L("Won %d   ·   Lost %d   ·   ⚡ %d"), store.record("gomokuWon"), store.record("gomokuLost"), store.energy)
        let playing = gomokuView.game.map { $0.winner == 0 && $0.moves > 0 } ?? false
        gomokuButton?.title = startTitle(playing ? L("Restart") : L("New game"))
        // The rival is fixed once the first stone is down.
        rivalPicker?.isEnabled = !playing
    }

    // MARK: Sudoku

    private static let boardSizes = PatchPuzzle.sizes
    private var boardSize: Int {
        let saved = UserDefaults.standard.integer(forKey: "game.boardSize")
        return Self.boardSizes.contains(saved) ? saved : 6
    }

    private func sudokuPage() -> NSView {
        let side = min(CGFloat(350), max(CGFloat(280), (NSScreen.main?.visibleFrame.height ?? 720) - 320))
        sudokuView.widthAnchor.constraint(equalToConstant: side).isActive = true
        sudokuView.heightAnchor.constraint(equalToConstant: side).isActive = true
        sudokuView.onTap = { [weak self] index, ruling in
            guard let self = self, var puzzle = self.sudokuView.puzzle, puzzle.active else { return }
            let mistakes = puzzle.mistakes
            if ruling { puzzle.cross(index) } else { puzzle.toggle(index) }
            self.sudokuView.puzzle = puzzle
            if puzzle.solved { self.sudokuSolved(puzzle) }
            else if puzzle.lost { self.sudokuNote.stringValue = L("Out of hearts. Start a new puzzle to try again.") }
            else if puzzle.mistakes > mistakes { self.sudokuNote.stringValue = L("Wrong square! One heart lost.") }
            else { self.sudokuNote.stringValue = " " }
            self.refreshSudoku()
        }
        let sizes = NSSegmentedControl(labels: Self.boardSizes.map { "\($0)×\($0)" }, trackingMode: .selectOne, target: self, action: #selector(pickBoard(_:)))
        sizes.controlSize = .small; sizes.selectedSegment = Self.boardSizes.firstIndex(of: boardSize) ?? 1
        boardPicker = sizes
        let button = ActionButton("") { [weak self] in self?.startSudoku() }
        sudokuButton = button
        let hint = ActionButton("") { [weak self] in self?.sudokuHint() }
        hintButton = hint
        let undo = ActionButton(L("Undo")) { [weak self] in
            guard let self = self, var puzzle = self.sudokuView.puzzle else { return }
            puzzle.undo(); self.sudokuView.puzzle = puzzle; self.refreshSudoku()
        }
        sudokuUndo = undo
        if sudokuView.puzzle == nil { sudokuNote.stringValue = L("One pet per row, column and region. No touching, even diagonally.") }
        let help = text(L("Click once to cross out, double-click to place a pet. Dots are automatically blocked. Three hearts per puzzle."), 11, wrap: 430)
        help.textColor = .secondaryLabelColor
        return page(column([sudokuTitle, sudokuHud, sudokuView, sizes, row([button, hint, undo], gap: 8), sudokuNote, help], gap: 6))
    }

    @objc private func pickBoard(_ sender: NSSegmentedControl) {
        UserDefaults.standard.set(Self.boardSizes[sender.selectedSegment], forKey: "game.boardSize")
        refreshSudoku()
    }

    private func startSudoku() {
        sudokuTired = startTired()
        sudokuView.puzzle = PatchPuzzle.make(size: boardSize, roll); sudokuStart = Date()
        sudokuNote.stringValue = sudokuTired ? L("No energy: practice only, no coins.") : L("One pet per row, column and region. No touching, even diagonally.")
        refreshSudoku()
    }

    private func sudokuSolved(_ puzzle: PatchPuzzle) {
        let seconds = Int(Date().timeIntervalSince(sudokuStart))
        let paid = pay(PatchPuzzle.reward(size: puzzle.size), tired: sudokuTired, eventGame: .sudoku)
        sudokuNote.stringValue = String(format: L("Every row, column and colour has its pet, in %d s. +%d 💰"), seconds, paid)
        store.setRecord("sudoku", store.record("sudoku") + 1)
        onCheer?(nil)
    }

    /// Places one pet from the answer for 2 coins.
    private func sudokuHint() {
        guard var puzzle = sudokuView.puzzle, puzzle.active, store.coins >= GameStore.sudokuHintCost, puzzle.hint() else { return }
        store.coins -= GameStore.sudokuHintCost
        sudokuView.puzzle = puzzle
        if puzzle.solved { sudokuSolved(puzzle) } else { sudokuNote.stringValue = L("One pet placed for you.") }
        refreshSudoku()
    }

    private func refreshSudoku() {
        sudokuView.face = avatarImage?()
        let puzzle = sudokuView.puzzle
        let active = puzzle?.active ?? false
        sudokuTitle.stringValue = L(PetTheme.sudoku(avatarName?() ?? ""))
        sudokuHud.stringValue = String(format: L("Placed %d/%d · %@ · ⚡ %d"), puzzle?.pets.count ?? 0, puzzle?.size ?? boardSize, String(repeating: "♥", count: puzzle?.lives ?? 3) + String(repeating: "♡", count: 3 - (puzzle?.lives ?? 3)), store.energy)
        let fresh = String(format: L("New %d×%d  ·  win %d 💰"), boardSize, boardSize, (store.energy > 0 ? store.arcadePay(PatchPuzzle.reward(size: boardSize)) : 0))
        sudokuButton?.title = store.energy > 0 ? fresh + "  ·  ⚡ 1" : fresh + "  ·  " + L("practice")
        hintButton?.title = String(format: L("Hint  ·  %d 💰"), GameStore.sudokuHintCost)
        hintButton?.isEnabled = active && store.coins >= GameStore.sudokuHintCost
        sudokuUndo?.isEnabled = puzzle?.canUndo ?? false
        boardPicker?.isEnabled = true
    }

    // MARK: Fishing

    private func fishingPage() -> NSView {
        pond.widthAnchor.constraint(equalToConstant: 320).isActive = true
        pond.heightAnchor.constraint(equalToConstant: 150).isActive = true
        if cast == .idle { fishNote.stringValue = L("Cast your line and wait for a bite.") }
        let button = ActionButton("") { [weak self] in self?.fishTapped() }
        button.controlSize = .large; fishButton = button
        let sell = ActionButton("") { [weak self] in
            guard let self = self else { return }
            let paid = self.store.sellFish()
            self.fishNote.stringValue = String(format: L("Sold! +%d coins"), paid)
            self.refreshFishing()
        }
        sellButton = sell
        let help = text(L("Each cast requires 1 energy. Reel in fast after the bite for a better fish: within 0.4 s the best of 3, within 0.8 s the best of 2."), 11, wrap: 340)
        help.textColor = .secondaryLabelColor
        return page(column([pond, fishNote, button, text(L("BASKET"), 11, .semibold), basketLabel, sell,
                            text(L("EVERY KIND YOU HAVE CAUGHT"), 11, .semibold), collection, help], gap: 8))
    }

    /// Changes the pond picture and keeps it moving while there is something to watch.
    private func showPond(_ scene: PondView.Scene) {
        pond.scene = scene
        guard pondTimer == nil else { return }
        let timer = Timer(timeInterval: 1.0 / 30, repeats: true) { [weak self] timer in
            guard let self = self else { timer.invalidate(); return }
            self.pond.clock += 1.0 / 30
            // A finished catch or a miss plays out, then the pond rests.
            if self.cast == .idle, self.pond.clock > 2.5 { timer.invalidate(); self.pondTimer = nil }
        }
        RunLoop.main.add(timer, forMode: .common); pondTimer = timer
    }

    private func after(_ seconds: TimeInterval, _ block: @escaping () -> Void) {
        fishTimer?.invalidate()
        let timer = Timer(timeInterval: seconds, repeats: false) { _ in block() }
        RunLoop.main.add(timer, forMode: .common); fishTimer = timer
    }

    private func fishTapped() {
        switch cast {
        case .idle:
            guard store.consumeEnergy() else { fishNote.stringValue = L("You need 1 energy to fish."); refreshFishing(); return }
            tiredCast = false
            store.notePlay()
            cast = .waiting
            showPond(.waiting); fishNote.stringValue = L("Waiting for a bite…")
            after(Double.random(in: 1.5...4)) { [weak self] in self?.bite() }
        case .waiting:
            fishTimer?.invalidate(); cast = .idle
            showPond(.away("💨")); fishNote.stringValue = L("Too early! It swam away.")
        case .bite:
            fishTimer?.invalidate(); cast = .idle
            // A faster reel draws more fish and keeps the best.
            let draws = Fishing.draws(reaction: Date().timeIntervalSince(biteTime))
            let caught = Fishing.best((0..<draws).map { _ in Int.random(in: 0..<Fishing.total) }, level: store.level)
            store.catchFish(caught, half: tiredCast)
            store.recordGameFinish(baseCoins: caught.coins)
            if !tiredCast && caught.coins > 0 { store.recordEventGame(.fish, score: caught.coins) }
            showPond(.caught(caught.icon))
            let reaction = Date().timeIntervalSince(biteTime), millis = Int((reaction * 1000).rounded())
            let fastest = store.record("reel")
            if fastest == 0 || millis < fastest { store.setRecord("reel", millis) }
            fishNote.stringValue = String(format: L("%.2f s  ·  "), reaction) + (draws == 3 ? L("⚡ Lightning reel! ") : draws == 2 ? L("Quick reel! ") : "")
                + (caught.coins > 0 ? String(format: L("You caught a %@! It sells for %d coins."), L(caught.name), store.arcadePay(tiredCast ? caught.coins / 2 : caught.coins)) : L("You pulled up an old boot. It is worth nothing."))
        }
        refreshFishing()
    }

    private func bite() {
        biteTime = Date()
        cast = .bite; showPond(.bite); fishNote.stringValue = L("A bite! Reel it in!")
        refreshFishing()
        after(1.4) { [weak self] in
            guard let self = self, self.cast == .bite else { return }
            self.cast = .idle; self.showPond(.away("🌊")); self.fishNote.stringValue = L("Too slow. It got away.")
            self.refreshFishing()
        }
    }

    private func refreshFishing() {
        fishButton?.title = cast == .idle ? (store.energy > 0 ? String(format: L("Cast  ·  ⚡ 1  (you have %d)"), store.energy) : L("Need 1 energy")) : cast == .waiting ? L("Reel in") : L("Reel in!")
        fishButton?.isEnabled = cast != .idle || store.energy > 0
        let value = store.sellValue()
        sellButton?.title = String(format: L("Sell catch  ·  %d coins"), value) + (value > 0 && store.isFull() ? L("  (full pet: +20%)") : "")
        // Hovering over the collection shows what each kind you have met sells for.
        collection.toolTip = Fishing.all.filter { (store.fish[$0.icon] ?? 0) > 0 }.map { "\($0.icon) \(L($0.name)): \($0.coins)" }.joined(separator: "\n")
        sellButton?.isEnabled = value > 0 || !store.basket.isEmpty
        let unsold = store.basket
        let inBasket = Fishing.all.compactMap { fish -> String? in
            let count = unsold[fish.icon] ?? 0
            return count > 0 ? "\(fish.icon)×\(count)" : nil
        }
        basketLabel.stringValue = inBasket.isEmpty ? L("Nothing to sell yet.") : inBasket.joined(separator: "  ")
        let caught = store.fish
        collection.stringValue = Fishing.all.map { fish in
            let count = caught[fish.icon] ?? 0
            return count > 0 ? "\(fish.icon)×\(count)" : "❔"
        }.joined(separator: "  ")
    }

    // MARK: 2048

    private func puzzlePage() -> NSView {
        grid.widthAnchor.constraint(equalToConstant: 280).isActive = true
        grid.heightAnchor.constraint(equalToConstant: 280).isActive = true
        grid.onMove = { [weak self] move in self?.play(move) }
        let arrows: [(String, Board2048.Move)] = [("←", .left), ("↑", .up), ("↓", .down), ("→", .right)]
        let buttons: [NSView] = arrows.map { arrow in ActionButton(arrow.0) { [weak self] in self?.play(arrow.1) } }
        let restart = ActionButton(L("New Game")) { [weak self] in
            guard let self = self else { return }
            self.board = Board2048.fresh(self.roll); self.store.board = self.board; self.store.boardPaid = 0; self.puzzleNote.stringValue = " "; self.refreshPuzzle(); self.focusGrid()
        }
        let help = text(L("Arrow keys or W A S D. Reach bigger tiles to unlock the next payout."), 11, wrap: 340)
        help.textColor = .secondaryLabelColor
        puzzleNext.textColor = .secondaryLabelColor
        return page(column([scoreLabel, puzzleNext, grid, row(buttons + [restart]), puzzleNote, help], gap: 7))
    }

    private func play(_ move: Board2048.Move) {
        var next = board
        guard next.slide(move) else { return }
        next.spawn(roll)
        board = next; store.board = next
        if next.score > store.best { store.best = next.score }
        let top = next.cells.max() ?? 0, paid = store.gameTile(top)
        if top > store.bestTile { store.bestTile = top }
        if paid > 0, top >= 2048 { onCheer?(nil) }
        if paid > 0 { puzzleNote.stringValue = String(format: top >= 2048 ? L("You made 2048! +%d 💰") : L("You reached %2$d. +%1$d 💰"), paid, top) }
        refreshPuzzle()
    }

    private func refreshPuzzle() {
        grid.board = board
        puzzleNext.stringValue = store.remaining2048Coins == 0 ? L("Daily 2048 coin limit reached. Keep playing for fun.") : (store.nextTilePay(top: board.cells.max() ?? 0).map { String(format: L("Next payout: reach %d for +%d 💰"), $0.tile, min(store.remaining2048Coins, store.arcadePay($0.coins))) } ?? L("This game has paid everything it can."))
        scoreLabel.stringValue = String(format: L("Score %d  ·  Best %d"), board.score, max(store.best, board.score)) + ((board.cells.max() ?? 0) >= 2048 ? L("  ·  You made 2048!") : board.isOver ? L("  ·  Game over") : "")
    }

    // MARK: Week

    private func weekPage() -> NSView {
        week.widthAnchor.constraint(equalToConstant: 350).isActive = true
        week.heightAnchor.constraint(equalToConstant: 190).isActive = true
        let legend = NSMutableAttributedString()
        for (k, name) in ["Toilet", "Walk", "Water"].enumerated() {
            legend.append(NSAttributedString(string: "●", attributes: [.foregroundColor: WeekView.colors[k], .font: NSFont.systemFont(ofSize: 12)]))
            legend.append(NSAttributedString(string: " \(L(name))     ", attributes: [.foregroundColor: NSColor.secondaryLabelColor, .font: NSFont.systemFont(ofSize: 12)]))
        }
        let key = text("", 12); key.attributedStringValue = legend
        return page(column([text(L("LAST 7 DAYS"), 11, .semibold), week, key, weekTotals, weekStreak, text(L("YOUR RECORDS"), 11, .semibold), weekRecords], gap: 10))
    }

    private func refreshWeek() {
        let all = history?(60) ?? []
        let days = Array(all.suffix(7))
        week.days = days
        let totals = (0..<3).map { k in days.reduce(0) { $0 + ($1.counts.indices.contains(k) ? $1.counts[k] : 0) } }
        weekTotals.stringValue = "🚽 \(totals[0])   ·   🚶 \(totals[1])   ·   💧 \(totals[2])"
        let streak = WeekStats.streak(all.map { $0.counts.indices.contains(2) ? $0.counts[2] : 0 })
        weekRecords.alignment = .center; weekRecords.textColor = .secondaryLabelColor
        let fewest = store.record("match")
        weekRecords.stringValue = String(format: L("⛏️ best dig %d   ·   🐍 longest %d   ·   🃏 fewest tries %@\n🧩 solved %d   ·   ⚫ won %d, lost %d   ·   2048 best tile %d"),
                                         store.record("mine"), store.record("snake"), fewest > 0 ? "\(fewest)" : "—",
                                         store.record("sudoku"), store.record("gomokuWon"), store.record("gomokuLost"), store.bestTile)
        weekStreak.stringValue = streak == 0 ? L("Log some water today to start a streak.") : streak == 1 ? L("Water streak: 1 day") : String(format: L("Water streak: %d days in a row"), streak)
    }
}

extension GameWindow: NSPopoverDelegate {
    func popoverDidClose(_ notification: Notification) { pauseSnake(); pauseGrab() }
}
