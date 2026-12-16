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

/// A translucent card that fills the page, like the cards in the Salary Dashboard.
private func page(_ content: NSView) -> NSView {
    let view = NSView()
    let card = NSBox(); card.boxType = .custom; card.titlePosition = .noTitle; card.cornerRadius = 18
    card.fillColor = NSColor.white.withAlphaComponent(0.55)
    card.borderColor = NSColor.white.withAlphaComponent(0.8); card.borderWidth = 1
    let inner = NSView(); card.contentView = inner
    inner.addSubview(content); content.translatesAutoresizingMaskIntoConstraints = false
    view.addSubview(card); card.translatesAutoresizingMaskIntoConstraints = false
    NSLayoutConstraint.activate([
        card.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16), card.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
        card.topAnchor.constraint(equalTo: view.topAnchor, constant: 2), card.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -16),
        content.centerXAnchor.constraint(equalTo: inner.centerXAnchor), content.topAnchor.constraint(equalTo: inner.topAnchor, constant: 16)])
    return view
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
final class GameWindow: NSObject, NSTabViewDelegate {
    private let store: GameStore
    /// Supplies the avatar currently shown on the card.
    var avatarImage: (() -> NSImage?)?
    /// Supplies the last `n` days of counts, oldest first.
    var history: ((Int) -> [(label: String, counts: [Int])])?
    private var popover: NSPopover?
    private var content: NSView?
    private var tabs = NSTabView()
    private var picker: NSSegmentedControl?
    private static let names = ["Pet", "Mine", "Fishing", "Fortune", "2048", "Week"]
    private let week = WeekView(), weekTotals = text("", 14, .medium), weekStreak = text("", 13), puzzleNote = text(" ", 12)

    private let hat = text(" ", 30), face = NSImageView(), levelLabel = text("", 16, .semibold), coinLabel = text("", 13)
    private let xpBar = ProgressBar(), petNote = text(" ", 12)
    private var snackButtons: [NSButton] = [], accessoryButtons: [NSButton] = []

    private enum Cast { case idle, waiting, bite }
    private var cast = Cast.idle
    private var fishTimer: Timer?
    private let pond = text("🎣", 56), fishNote = text("", 13), collection = text("", 17, wrap: 360)
    private var fishButton: NSButton?
    private var sellButton: NSButton?

    private let mine = MinerView(), mineNote = text("", 13), mineHud = text("", 13, .medium)
    private var mineButton: NSButton?
    private var mineTimer: Timer?

    private let fortuneIcon = text("🥠", 56), fortuneTitle = text("", 18, .bold), fortuneLine = text("", 13, wrap: 320)
    private var fortuneButton: NSButton?

    private let grid = GridView(), scoreLabel = text("", 13, .medium)
    private var board = Board2048()
    private let roll: (Int) -> Int = { Int.random(in: 0..<$0) }

    init(store: GameStore) { self.store = store }

    /// Opens the games in a popover attached to the pet, or closes it when it is already open.
    func show(from view: NSView, rect: NSRect) {
        if let open = popover, open.isShown { open.close(); return }
        if content == nil { build() }
        refresh()
        guard let content = content else { return }
        let pop = NSPopover(); pop.behavior = .transient; pop.appearance = NSAppearance(named: .aqua)
        let controller = NSViewController(); controller.view = content
        pop.contentViewController = controller; pop.contentSize = content.frame.size
        popover = pop
        NSApp.activate(ignoringOtherApps: true)
        pop.show(relativeTo: rect, of: view, preferredEdge: .maxY)
        focusGrid()
    }

    /// Forgets the built views so they are made again in the current language.
    func reset() { mineTimer?.invalidate(); mineTimer = nil; mine.round = nil; popover?.close(); popover = nil; content = nil }

    private func build() {
        let frame = NSRect(x: 0, y: 0, width: 420, height: 492)
        board = store.board ?? Board2048.fresh(roll)
        tabs = NSTabView()
        let pages = [petPage(), minePage(), fishingPage(), fortunePage(), puzzlePage(), weekPage()]
        for (title, view) in zip(Self.names, pages) {
            let item = NSTabViewItem(identifier: title); item.label = title; item.view = view
            tabs.addTabViewItem(item)
        }
        tabs.tabViewType = .noTabsNoBorder
        let control = NSSegmentedControl(labels: Self.names.map { L($0) }, trackingMode: .selectOne, target: self, action: #selector(pick(_:)))
        let start = Self.names.firstIndex(of: store.tab ?? "") ?? 0
        control.selectedSegment = start; tabs.selectTabViewItem(at: start)
        picker = control; tabs.delegate = self
        let root = NSView(frame: frame)
        for view in [control, tabs] as [NSView] { root.addSubview(view); view.translatesAutoresizingMaskIntoConstraints = false }
        NSLayoutConstraint.activate([
            control.topAnchor.constraint(equalTo: root.topAnchor, constant: 14), control.centerXAnchor.constraint(equalTo: root.centerXAnchor),
            tabs.topAnchor.constraint(equalTo: control.bottomAnchor, constant: 10), tabs.leadingAnchor.constraint(equalTo: root.leadingAnchor),
            tabs.trailingAnchor.constraint(equalTo: root.trailingAnchor), tabs.bottomAnchor.constraint(equalTo: root.bottomAnchor)])
        content = root
    }

    @objc private func pick(_ sender: NSSegmentedControl) { tabs.selectTabViewItem(at: sender.selectedSegment) }

    func tabView(_ tabView: NSTabView, didSelect tabViewItem: NSTabViewItem?) {
        store.tab = tabViewItem?.identifier as? String
        refresh(); focusGrid()
    }

    private func focusGrid() {
        if tabs.selectedTabViewItem?.identifier as? String == "2048" { grid.window?.makeFirstResponder(grid) }
    }

    func refresh() {
        guard content != nil else { return }
        refreshPet(); refreshMine(); refreshFishing(); refreshFortune(); refreshPuzzle(); refreshWeek()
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
        let help = text(L("Earn coins by digging in the mine and selling fish. Both use energy, which you get by logging water, walks and toilet breaks."), 11, wrap: 340)
        help.textColor = .secondaryLabelColor
        return page(column([hat, face, levelLabel, xpBar, coinLabel, text(L("SNACKS"), 11, .semibold), row(snackButtons),
                            text(L("ACCESSORIES"), 11, .semibold), row(accessoryButtons), petNote, help], gap: 8))
    }

    private func feed(_ index: Int) {
        let snack = PetCare.snacks[index], before = PetCare.level(xp: store.xp)
        if store.feed(index) {
            let level = PetCare.level(xp: store.xp)
            petNote.stringValue = level > before ? String(format: L("Level up! Your pet is now level %d."), level) : String(format: L("Yum! +%d XP"), snack.xp)
        } else { petNote.stringValue = L("Not enough coins yet.") }
        refreshPet()
    }

    private func dress(_ index: Int) {
        petNote.stringValue = store.chooseAccessory(index) ? " " : L("Not enough coins yet.")
        refreshPet()
    }

    private func refreshPet() {
        hat.stringValue = store.wearing ?? " "
        face.image = avatarImage?()
        let xp = store.xp, level = PetCare.level(xp: xp)
        let floor = PetCare.xp(forLevel: level), next = PetCare.xp(forLevel: level + 1)
        levelLabel.stringValue = String(format: L("Level %d"), level)
        xpBar.value = Double(xp - floor) / Double(max(1, next - floor))
        coinLabel.stringValue = String(format: L("🪙 %d coins  ·  %d XP to level %d"), store.coins, next - xp, level + 1)
        for (index, button) in snackButtons.enumerated() {
            let snack = PetCare.snacks[index]
            button.title = "\(snack.icon) \(L(snack.name)) · \(snack.cost)"
            button.isEnabled = store.coins >= snack.cost
        }
        for (index, button) in accessoryButtons.enumerated() {
            let item = PetCare.accessories[index], owned = store.owned.contains(item.icon)
            button.title = owned ? String(format: store.wearing == item.icon ? L("Take off %@") : L("Wear %@"), item.icon) : "\(item.icon) \(L(item.name)) · \(item.cost)"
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
        let help = text(L("A dig lasts 30 seconds and uses 1 energy. Big gold is worth more but comes up slowly. Rocks are worth nothing."), 11, wrap: 340)
        help.textColor = .secondaryLabelColor
        return page(column([mineHud, mine, button, mineNote, help], gap: 8))
    }

    private func startDig() {
        guard mineTimer == nil else { return }
        guard store.energy > 0 else { mineNote.stringValue = L("No energy left. Log water or a walk to get more."); return }
        store.energy -= 1
        mine.miner = avatarImage?()
        mine.round = MinerRound.make(roll)
        mineNote.stringValue = L("Click the mine or press Space to drop the claw.")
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
            mineNote.stringValue = round.lastValue > 0 ? String(format: L("+%d coins"), round.lastValue) : L("Just a rock.")
            // Coins are paid as each find comes up, so closing the games mid-dig loses nothing.
            if round.earned > earned { store.coins += round.earned - earned }
        }
        if round.finished {
            mineTimer?.invalidate(); mineTimer = nil
            mineNote.stringValue = String(format: L("Time is up. You dug up %d coins."), round.earned)
        }
        refreshMine()
    }

    private func refreshMine() {
        let round = mine.round
        let left = round.map { max(0, Int(($0.time >= MinerRound.duration ? 0 : MinerRound.duration - $0.time).rounded(.up))) } ?? Int(MinerRound.duration)
        mineHud.stringValue = String(format: L("⏱ %d s   ·   🪙 +%d   ·   ⚡ %d"), left, round?.earned ?? 0, store.energy)
        mineButton?.title = mineTimer == nil ? L("Start digging  ·  ⚡ 1") : L("Digging…")
        mineButton?.isEnabled = mineTimer == nil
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
        let help = text(L("Each cast uses 1 energy. A catch pays only when you sell it."), 11, wrap: 340)
        help.textColor = .secondaryLabelColor
        return page(column([water, fishNote, row([button, sell]), text(L("COLLECTION"), 11, .semibold), collection, help]))
    }

    private func after(_ seconds: TimeInterval, _ block: @escaping () -> Void) {
        fishTimer?.invalidate()
        let timer = Timer(timeInterval: seconds, repeats: false) { _ in block() }
        RunLoop.main.add(timer, forMode: .common); fishTimer = timer
    }

    private func fishTapped() {
        switch cast {
        case .idle:
            guard store.energy > 0 else { fishNote.stringValue = L("No energy left. Log water or a walk to get more."); return }
            store.energy -= 1; cast = .waiting
            pond.stringValue = "🎣"; fishNote.stringValue = L("Waiting for a bite…")
            after(Double.random(in: 1.5...4)) { [weak self] in self?.bite() }
        case .waiting:
            fishTimer?.invalidate(); cast = .idle
            pond.stringValue = "💨"; fishNote.stringValue = L("Too early! It swam away.")
        case .bite:
            fishTimer?.invalidate(); cast = .idle
            let caught = Fishing.pick(Int.random(in: 0..<Fishing.total))
            store.catchFish(caught)
            pond.stringValue = caught.icon
            fishNote.stringValue = caught.coins > 0 ? String(format: L("You caught a %@! It sells for %d coins."), L(caught.name), caught.coins) : L("You pulled up an old boot. It is worth nothing.")
        }
        refreshFishing()
    }

    private func bite() {
        cast = .bite; pond.stringValue = "❗️"; fishNote.stringValue = L("A bite! Reel it in!")
        refreshFishing()
        after(1.4) { [weak self] in
            guard let self = self, self.cast == .bite else { return }
            self.cast = .idle; self.pond.stringValue = "🌊"; self.fishNote.stringValue = L("Too slow. It got away.")
            self.refreshFishing()
        }
    }

    private func refreshFishing() {
        fishButton?.title = cast == .idle ? String(format: L("Cast  ·  ⚡ 1  (you have %d)"), store.energy) : cast == .waiting ? L("Reel in") : L("Reel in!")
        let value = store.basketValue
        sellButton?.title = String(format: L("Sell catch  ·  %d coins"), value)
        sellButton?.isEnabled = value > 0 || !store.basket.isEmpty
        let caught = store.fish
        collection.stringValue = Fishing.all.map { fish in
            let count = caught[fish.icon] ?? 0
            return count > 0 ? "\(fish.icon)×\(count)" : "❔"
        }.joined(separator: "  ")
    }

    // MARK: Fortune

    private func fortunePage() -> NSView {
        let button = ActionButton(L("Draw today's fortune")) { [weak self] in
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
            fortuneTitle.stringValue = L(Fortune.levels[line.level])
            fortuneLine.stringValue = String(format: L("%@\nLucky item: %@"), L(line.text), item)
            fortuneButton?.title = L("Come back tomorrow"); fortuneButton?.isEnabled = false
        } else {
            fortuneIcon.stringValue = "🥠"
            fortuneTitle.stringValue = L("What does today hold?")
            fortuneLine.stringValue = L("One draw a day. The first draw gives 1 energy.")
            fortuneButton?.title = L("Draw today's fortune"); fortuneButton?.isEnabled = true
        }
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
            self.board = Board2048.fresh(self.roll); self.store.board = self.board; self.puzzleNote.stringValue = " "; self.refreshPuzzle(); self.focusGrid()
        }
        let help = text(L("Arrow keys or W A S D. Join equal tiles to reach 2048."), 11, wrap: 340)
        help.textColor = .secondaryLabelColor
        return page(column([scoreLabel, grid, row(buttons + [restart]), puzzleNote, help], gap: 8))
    }

    private func play(_ move: Board2048.Move) {
        var next = board
        guard next.slide(move) else { return }
        next.spawn(roll)
        board = next; store.board = next
        if next.score > store.best { store.best = next.score }
        let top = next.cells.max() ?? 0, paid = store.tileReached(top)
        if paid > 0 { puzzleNote.stringValue = String(format: L("New best tile: %d! +%d coins"), top, paid) }
        refreshPuzzle()
    }

    private func refreshPuzzle() {
        grid.board = board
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
        return page(column([text(L("LAST 7 DAYS"), 11, .semibold), week, key, weekTotals, weekStreak], gap: 12))
    }

    private func refreshWeek() {
        let all = history?(60) ?? []
        let days = Array(all.suffix(7))
        week.days = days
        let totals = (0..<3).map { k in days.reduce(0) { $0 + ($1.counts.indices.contains(k) ? $1.counts[k] : 0) } }
        weekTotals.stringValue = "🚽 \(totals[0])   ·   🚶 \(totals[1])   ·   💧 \(totals[2])"
        let streak = WeekStats.streak(all.map { $0.counts.indices.contains(2) ? $0.counts[2] : 0 })
        weekStreak.stringValue = streak == 0 ? L("Log some water today to start a streak.") : streak == 1 ? L("Water streak: 1 day") : String(format: L("Water streak: %d days in a row"), streak)
    }
}
