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

private func text(_ string: String, _ size: CGFloat = 13, _ weight: NSFont.Weight = .regular, wrap: CGFloat? = nil) -> NSTextField {
    let view = wrap == nil ? NSTextField(labelWithString: string) : NSTextField(wrappingLabelWithString: string)
    view.font = .systemFont(ofSize: size, weight: weight)
    view.alignment = .center
    if let width = wrap { view.preferredMaxLayoutWidth = width }
    return view
}

private func column(_ views: [NSView], gap: CGFloat = 10) -> NSStackView {
    let stack = NSStackView(views: views); stack.orientation = .vertical; stack.alignment = .centerX; stack.spacing = gap
    return stack
}

private func row(_ views: [NSView], gap: CGFloat = 8) -> NSStackView {
    let stack = NSStackView(views: views); stack.orientation = .horizontal; stack.alignment = .centerY; stack.spacing = gap
    return stack
}

private func page(_ content: NSView) -> NSView {
    let view = NSView(); view.addSubview(content); content.translatesAutoresizingMaskIntoConstraints = false
    NSLayoutConstraint.activate([content.centerXAnchor.constraint(equalTo: view.centerXAnchor),
                                 content.topAnchor.constraint(equalTo: view.topAnchor, constant: 16)])
    return view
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

/// The Play window: raise the pet, go fishing, draw a daily fortune, play 2048.
final class GameWindow: NSObject, NSTabViewDelegate {
    private let store: GameStore
    /// Supplies the avatar currently shown on the card.
    var avatarImage: (() -> NSImage?)?
    private var window: NSWindow?
    private let tabs = NSTabView()

    private let hat = text(" ", 30), face = NSImageView(), levelLabel = text("", 16, .semibold), coinLabel = text("", 13)
    private let xpBar = ProgressBar(), petNote = text(" ", 12)
    private var snackButtons: [NSButton] = [], accessoryButtons: [NSButton] = []

    private enum Cast { case idle, waiting, bite }
    private var cast = Cast.idle
    private var fishTimer: Timer?
    private let pond = text("🎣", 56), fishNote = text("Cast your line and wait for a bite.", 13), collection = text("", 17, wrap: 360)
    private var fishButton: NSButton?

    private let fortuneIcon = text("🥠", 56), fortuneTitle = text("", 18, .bold), fortuneLine = text("", 13, wrap: 320)
    private var fortuneButton: NSButton?

    private let grid = GridView(), scoreLabel = text("", 13, .medium)
    private var board = Board2048()
    private let roll: (Int) -> Int = { Int.random(in: 0..<$0) }

    init(store: GameStore) { self.store = store }

    func show() {
        if window == nil { build() }
        refresh()
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
        focusGrid()
    }

    private func build() {
        let frame = NSRect(x: 0, y: 0, width: 400, height: 450)
        let w = NSWindow(contentRect: frame, styleMask: [.titled, .closable], backing: .buffered, defer: false)
        w.title = "Play"; w.isReleasedWhenClosed = false; w.appearance = NSAppearance(named: .aqua)
        board = store.board ?? Board2048.fresh(roll)
        for (title, view) in [("Pet", petPage()), ("Fishing", fishingPage()), ("Fortune", fortunePage()), ("2048", puzzlePage())] {
            let item = NSTabViewItem(identifier: title); item.label = title; item.view = view
            tabs.addTabViewItem(item)
        }
        if let saved = store.tab, let index = ["Pet", "Fishing", "Fortune", "2048"].firstIndex(of: saved) { tabs.selectTabViewItem(at: index) }
        tabs.delegate = self; tabs.frame = frame; tabs.autoresizingMask = [.width, .height]
        let content = NSView(frame: frame); content.addSubview(tabs)
        w.contentView = content
        w.center(); _ = w.setFrameAutosaveName("PlayWindowPositionV1")
        window = w
    }

    func tabView(_ tabView: NSTabView, didSelect tabViewItem: NSTabViewItem?) {
        store.tab = tabViewItem?.identifier as? String
        refresh(); focusGrid()
    }

    private func focusGrid() {
        if tabs.selectedTabViewItem?.identifier as? String == "2048" { window?.makeFirstResponder(grid) }
    }

    func refresh() {
        guard window != nil else { return }
        refreshPet(); refreshFishing(); refreshFortune(); refreshPuzzle()
    }

    // MARK: Pet

    private func petPage() -> NSView {
        face.imageScaling = .scaleProportionallyUpOrDown
        face.widthAnchor.constraint(equalToConstant: 96).isActive = true
        face.heightAnchor.constraint(equalToConstant: 96).isActive = true
        xpBar.widthAnchor.constraint(equalToConstant: 220).isActive = true
        xpBar.heightAnchor.constraint(equalToConstant: 8).isActive = true
        snackButtons = PetCare.snacks.indices.map { index in ActionButton("") { [weak self] in self?.feed(index) } }
        accessoryButtons = PetCare.accessories.indices.map { index in ActionButton("") { [weak self] in self?.dress(index) } }
        let help = text("Earn coins by logging water, walks and toilet breaks (up to 15 a day), by fishing and from your daily fortune.", 11, wrap: 340)
        help.textColor = .secondaryLabelColor
        return page(column([hat, face, levelLabel, xpBar, coinLabel, text("SNACKS", 11, .semibold), row(snackButtons),
                            text("ACCESSORIES", 11, .semibold), row(accessoryButtons), petNote, help], gap: 8))
    }

    private func feed(_ index: Int) {
        let snack = PetCare.snacks[index], before = PetCare.level(xp: store.xp)
        if store.feed(index) {
            let level = PetCare.level(xp: store.xp)
            petNote.stringValue = level > before ? "Level up! Your pet is now level \(level)." : "Yum! +\(snack.xp) XP"
        } else { petNote.stringValue = "Not enough coins yet." }
        refreshPet()
    }

    private func dress(_ index: Int) {
        petNote.stringValue = store.chooseAccessory(index) ? " " : "Not enough coins yet."
        refreshPet()
    }

    private func refreshPet() {
        hat.stringValue = store.wearing ?? " "
        face.image = avatarImage?()
        let xp = store.xp, level = PetCare.level(xp: xp)
        let floor = PetCare.xp(forLevel: level), next = PetCare.xp(forLevel: level + 1)
        levelLabel.stringValue = "Level \(level)"
        xpBar.value = Double(xp - floor) / Double(max(1, next - floor))
        coinLabel.stringValue = "🪙 \(store.coins) coins  ·  \(next - xp) XP to level \(level + 1)"
        for (index, button) in snackButtons.enumerated() {
            let snack = PetCare.snacks[index]
            button.title = "\(snack.icon) \(snack.name) · \(snack.cost)"
            button.isEnabled = store.coins >= snack.cost
        }
        for (index, button) in accessoryButtons.enumerated() {
            let item = PetCare.accessories[index], owned = store.owned.contains(item.icon)
            button.title = owned ? (store.wearing == item.icon ? "Take off \(item.icon)" : "Wear \(item.icon)") : "\(item.icon) \(item.name) · \(item.cost)"
            button.isEnabled = owned || store.coins >= item.cost
        }
    }

    // MARK: Fishing

    private func fishingPage() -> NSView {
        let water = NSBox(); water.boxType = .custom; water.titlePosition = .noTitle; water.cornerRadius = 16; water.borderWidth = 0
        water.fillColor = NSColor(srgbRed: 0.80, green: 0.91, blue: 0.96, alpha: 1)
        water.widthAnchor.constraint(equalToConstant: 300).isActive = true
        water.heightAnchor.constraint(equalToConstant: 130).isActive = true
        let inner = NSView(); water.contentView = inner
        inner.addSubview(pond); pond.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([pond.centerXAnchor.constraint(equalTo: inner.centerXAnchor), pond.centerYAnchor.constraint(equalTo: inner.centerYAnchor)])
        let button = ActionButton("Cast") { [weak self] in self?.fishTapped() }
        button.controlSize = .large; fishButton = button
        let help = text("10 bait a day. Every logged water, walk or toilet break adds 1 bait.", 11, wrap: 340)
        help.textColor = .secondaryLabelColor
        return page(column([water, fishNote, button, text("COLLECTION", 11, .semibold), collection, help]))
    }

    private func after(_ seconds: TimeInterval, _ block: @escaping () -> Void) {
        fishTimer?.invalidate()
        let timer = Timer(timeInterval: seconds, repeats: false) { _ in block() }
        RunLoop.main.add(timer, forMode: .common); fishTimer = timer
    }

    private func fishTapped() {
        switch cast {
        case .idle:
            guard store.bait > 0 else { fishNote.stringValue = "No bait left today. Log water or a walk to get more."; return }
            store.bait -= 1; cast = .waiting
            pond.stringValue = "🎣"; fishNote.stringValue = "Waiting for a bite…"
            after(Double.random(in: 1.5...4)) { [weak self] in self?.bite() }
        case .waiting:
            fishTimer?.invalidate(); cast = .idle
            pond.stringValue = "💨"; fishNote.stringValue = "Too early! It swam away."
        case .bite:
            fishTimer?.invalidate(); cast = .idle
            let caught = Fishing.pick(Int.random(in: 0..<Fishing.total))
            store.catchFish(caught)
            pond.stringValue = caught.icon
            fishNote.stringValue = caught.coins > 0 ? "You caught a \(caught.name)! +\(caught.coins) coins" : "You pulled up an old boot. No coins."
        }
        refreshFishing()
    }

    private func bite() {
        cast = .bite; pond.stringValue = "❗️"; fishNote.stringValue = "A bite! Reel it in!"
        refreshFishing()
        after(1.4) { [weak self] in
            guard let self = self, self.cast == .bite else { return }
            self.cast = .idle; self.pond.stringValue = "🌊"; self.fishNote.stringValue = "Too slow. It got away."
            self.refreshFishing()
        }
    }

    private func refreshFishing() {
        fishButton?.title = cast == .idle ? "Cast  ·  \(store.bait) bait" : cast == .waiting ? "Reel in" : "Reel in!"
        let caught = store.fish
        collection.stringValue = Fishing.all.map { fish in
            let count = caught[fish.icon] ?? 0
            return count > 0 ? "\(fish.icon)×\(count)" : "❔"
        }.joined(separator: "  ")
    }

    // MARK: Fortune

    private func fortunePage() -> NSView {
        let button = ActionButton("Draw today's fortune") { [weak self] in
            guard let self = self else { return }
            _ = self.store.drawFortune(Int.random(in: 0..<Fortune.lines.count))
            self.refreshFortune()
        }
        button.controlSize = .large; fortuneButton = button
        return page(column([fortuneIcon, fortuneTitle, fortuneLine, button], gap: 14))
    }

    private func refreshFortune() {
        if let drawn = store.fortune, Fortune.lines.indices.contains(drawn) {
            let line = Fortune.lines[drawn], item = Fortune.items[drawn % Fortune.items.count]
            fortuneIcon.stringValue = item
            fortuneTitle.stringValue = Fortune.levels[line.level]
            fortuneLine.stringValue = "\(line.text)\nLucky item: \(item)"
            fortuneButton?.title = "Come back tomorrow"; fortuneButton?.isEnabled = false
        } else {
            fortuneIcon.stringValue = "🥠"
            fortuneTitle.stringValue = "What does today hold?"
            fortuneLine.stringValue = "One draw a day. The first draw gives 2 coins."
            fortuneButton?.title = "Draw today's fortune"; fortuneButton?.isEnabled = true
        }
    }

    // MARK: 2048

    private func puzzlePage() -> NSView {
        grid.widthAnchor.constraint(equalToConstant: 280).isActive = true
        grid.heightAnchor.constraint(equalToConstant: 280).isActive = true
        grid.onMove = { [weak self] move in self?.play(move) }
        let arrows: [(String, Board2048.Move)] = [("←", .left), ("↑", .up), ("↓", .down), ("→", .right)]
        let buttons: [NSView] = arrows.map { arrow in ActionButton(arrow.0) { [weak self] in self?.play(arrow.1) } }
        let restart = ActionButton("New Game") { [weak self] in
            guard let self = self else { return }
            self.board = Board2048.fresh(self.roll); self.store.board = self.board; self.refreshPuzzle(); self.focusGrid()
        }
        let help = text("Arrow keys or W A S D. Join equal tiles to reach 2048.", 11, wrap: 340)
        help.textColor = .secondaryLabelColor
        return page(column([scoreLabel, grid, row(buttons + [restart]), help]))
    }

    private func play(_ move: Board2048.Move) {
        var next = board
        guard next.slide(move) else { return }
        next.spawn(roll)
        board = next; store.board = next
        if next.score > store.best { store.best = next.score }
        refreshPuzzle()
    }

    private func refreshPuzzle() {
        grid.board = board
        scoreLabel.stringValue = "Score \(board.score)  ·  Best \(max(store.best, board.score))" + (board.isOver ? "  ·  Game over" : "")
    }
}
