import AppKit

private final class EmojiButton: NSButton {
    var onUndo: (() -> Void)?
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func mouseDown(with event: NSEvent) {
        if event.modifierFlags.contains(.control) { superview?.rightMouseDown(with: event) }
        else if event.modifierFlags.contains(.option) { onUndo?() }
        else { super.mouseDown(with: event) }
    }
    override func rightMouseDown(with event: NSEvent) { superview?.rightMouseDown(with: event) }
}

final class PetView: NSView {
    static let preferredSize = NSSize(width: 300, height: 206)
    static let minimumSize = NSSize(width: 260, height: 150)
    /// Window size when minimized to the avatar.
    static let miniSize = NSSize(width: 144, height: 144)
    private var labels: [String] { [L("Toilet"), L("Walk"), L("Water")] }
    private let glyphs = ["🚽", "🚶", "💧"]
    private var chips: [EmojiButton] = []
    private var minus: [EmojiButton] = []
    private let eye = EmojiButton(title: "", target: nil, action: nil)
    var onToggleEarnings: (() -> Void)?
    private let coinButton = EmojiButton(title: "", target: nil, action: nil)
    /// Called when the coin count is clicked.
    var onCoins: (() -> Void)?
    private let fortuneButton = EmojiButton(title: "", target: nil, action: nil)
    /// Called when the fortune button is clicked.
    var onFortune: (() -> Void)?
    /// Today's fortune once drawn. It stays under the avatar for the rest of the day.
    var fortune: String? { didSet { if fortune != oldValue { fortuneButton.isHidden = collapsed; needsLayout = true; needsDisplay = true } } }
    var coins = 0 { didSet { if coins != oldValue { needsLayout = true; needsDisplay = true } } }
    var energy = 0 { didSet { if energy != oldValue { needsLayout = true; needsDisplay = true } } }
    /// A finished daily task is waiting to be collected.
    var gift = false { didSet { if gift != oldValue { needsLayout = true; needsDisplay = true } } }
    private var coinText: String { (gift ? "🎁 " : "") + "💰 \(Num.short(coins))  ⚡ \(energy)" }
    /// Shows 🎉 on the minimized avatar after work ends.
    var party = false { didSet { if party != oldValue { needsDisplay = true } } }
    /// A hungry pet shows a plate and mostly naps.
    var hungry = false { didSet { if hungry != oldValue { needsDisplay = true } } }
    enum Motion: CaseIterable {
        case pop, wiggle, wave, hop, flop, stretch, spin, sip, trot, potty
        /// The set of drawn frames that shows this move, if the avatar has one.
        var action: String? {
            switch self {
            case .pop: return nil
            case .wiggle: return "shake"
            case .wave: return "hello"
            case .hop: return "jump"
            case .flop: return "sleep"
            case .stretch: return "stretch"
            case .spin: return "offwork"
            case .sip: return "drink"
            case .trot: return "run"
            case .potty: return "toilet"
            }
        }
        var seconds: CGFloat {
            switch self {
            case .pop: return 0.45
            case .wiggle, .hop, .potty: return 0.9
            case .spin: return 0.8
            case .sip, .trot: return 1.2
            case .wave, .stretch: return 1.4
            case .flop: return 4
            }
        }
        /// A small picture shown beside the pet while it moves.
        var glyph: String? {
            switch self {
            case .wave: return "👋"
            case .flop: return "💤"
            case .sip: return "💧"
            case .spin: return "✨"
            default: return nil
            }
        }
    }
    /// Activity to remind about (1 walk, 2 water), or nil.
    var nudge: Int? { didSet { if nudge != oldValue { needsDisplay = true; if nudge != nil { play(.pop) } } } }
    /// Repeat whole cycles for activity taps; keep each drawn frame (or photo pose) at its original speed.
    struct Playback {
        let cycle: TimeInterval
        let cycles: Int

        init(cycle: TimeInterval, activityTap: Bool) {
            self.cycle = cycle
            cycles = activityTap ? max(1, Int((4.5 / cycle).rounded())) : 1
        }

        func phase(at elapsed: TimeInterval) -> CGFloat {
            guard elapsed < cycle * Double(cycles) else { return 1 }
            return CGFloat(elapsed.truncatingRemainder(dividingBy: cycle) / cycle)
        }
    }
    private var motion = Motion.pop
    private var clip: (action: String, times: [Int])?
    /// 0..<1 through one cycle; 1 means at rest.
    private var phase: CGFloat = 1
    var activeMotion: Motion? { phase < 1 ? motion : nil }
    private var frames: Timer?
    private var idle: Timer?
    private var toast: String?
    private var toastTimer: Timer?

    /// Shows a short message in place of the countdown.
    func flash(_ message: String, seconds: TimeInterval = 2) {
        toast = message; needsDisplay = true
        toastTimer?.invalidate()
        let timer = Timer(timeInterval: seconds, repeats: false) { [weak self] _ in self?.toast = nil; self?.needsDisplay = true }
        RunLoop.main.add(timer, forMode: .common); toastTimer = timer
    }

    /// Plays a move right away, even in the middle of another.
    func react(_ kind: Motion, activityTap: Bool = false) {
        frames?.invalidate(); frames = nil; phase = 1
        needsDisplay = true
        play(kind, activityTap: activityTap)
    }

    /// Short avatar animation. Redraws only while it plays, so the pet costs nothing at rest.
    func play(_ kind: Motion, activityTap: Bool = false) {
        guard frames == nil, window?.isVisible == true, !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion else { return }
        motion = kind; phase = 0
        // Built-in avatars play their drawn frames; a photo is moved as one picture.
        clip = nil
        if avatar == nil, let action = kind.action, let times = Avatar.timing[action], character.frame(action, 0) != nil { clip = (action, times) }
        let length = clip.map { Double($0.times.reduce(0, +)) / 1000 } ?? Double(kind.seconds)
        let playback = Playback(cycle: length, activityTap: activityTap)
        let start = ProcessInfo.processInfo.systemUptime
        needsDisplay = true
        let timer = Timer(timeInterval: 1.0 / 30, repeats: true) { [weak self] timer in
            guard let self = self else { timer.invalidate(); return }
            self.phase = playback.phase(at: ProcessInfo.processInfo.systemUptime - start)
            if self.phase == 1 { timer.invalidate(); self.frames = nil }
            self.needsDisplay = true
        }
        RunLoop.main.add(timer, forMode: .common); frames = timer
    }
    /// True when a glass backdrop sits behind the card, so the card itself is drawn see-through.
    var glass = false { didSet { needsDisplay = true } }
    var cardRadius: CGFloat { min(23 * scale, 30) }
    var earningsHidden = false { didSet { if earningsHidden != oldValue { updateEye(); refresh() } } }
    var onUndo: ((Int) -> Void)?
    var onToggle: (() -> Void)?
    /// When true, the sprite stands directly on the desktop without a card.
    var collapsed = false { didSet { if collapsed != oldValue { updateMode() } } }
    var onRecord: ((Int) -> Void)?
    var counts = [0, 0, 0] { didSet { if counts != oldValue { updateChips() } } }
    private func count(_ row: Int) -> Int { counts.indices.contains(row) ? max(0, counts[row]) : 0 }
    /// Built-in avatar, used when there is no photo.
    var character = Avatar.cat { didSet { needsDisplay = true } }
    var avatar: NSImage? { didSet { needsDisplay = true } }
    /// Emoji worn on the head, bought in the Play window.
    var accessory: String? { didSet { if accessory != oldValue { needsDisplay = true } } }
    var earnings = "$0.00" { didSet { if earnings != oldValue { refresh() } } }
    private var displayedEarnings: String { earningsHidden ? "••••••" : earnings }
    var countdown = "Work ends in --:--:--" { didSet { if countdown != oldValue { refresh() } } }
    /// Share of today's work completed, shown under earnings on the expanded card.
    var progress = 0.0 { didSet { if abs(progress - oldValue) > 0.0005 { needsDisplay = true } } }
    var status = "At work" { didSet { if status != oldValue { refresh() } } }

    override var isFlipped: Bool { true }
    override var isOpaque: Bool { false }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        configure()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        configure()
    }

    private func configure() {
        setAccessibilityElement(true)
        setAccessibilityRole(.group)
        // Every few seconds the pet does something small by itself; now and then it lies down for a nap.
        let moves: [Motion] = [.wiggle, .wiggle, .wiggle, .wave, .wave, .hop, .hop, .stretch, .stretch, .flop]
        let timer = Timer(timeInterval: 8, repeats: true) { [weak self] _ in
            guard let self = self else { return }
            self.play(self.hungry && Bool.random() ? .flop : moves.randomElement() ?? .wiggle)
        }
        RunLoop.main.add(timer, forMode: .common); idle = timer
        // It says hello shortly after it appears.
        let hello = Timer(timeInterval: 1.2, repeats: false) { [weak self] _ in self?.play(.wave) }
        RunLoop.main.add(hello, forMode: .common)
        for index in 0..<3 {
            let chip = EmojiButton(title: "", target: self, action: #selector(record(_:)))
            chip.isBordered = false
            chip.tag = index
            chip.setButtonType(.momentaryPushIn)
            chip.onUndo = { [weak self] in self?.onUndo?(index) }
            addSubview(chip)
            chips.append(chip)
        }
        for index in 0..<3 {
            let button = EmojiButton(title: "", target: self, action: #selector(takeOff(_:)))
            button.isBordered = false
            button.tag = 10 + index
            button.setButtonType(.momentaryPushIn)
            addSubview(button)
            minus.append(button)
        }
        eye.target = self; eye.action = #selector(eyeClicked)
        eye.isBordered = false; eye.tag = 20
        eye.imageScaling = .scaleProportionallyUpOrDown
        eye.contentTintColor = color(0x978B79)
        addSubview(eye)
        coinButton.target = self; coinButton.action = #selector(coinsClicked)
        coinButton.isBordered = false; coinButton.tag = 30
        coinButton.setButtonType(.momentaryPushIn)
        addSubview(coinButton)
        fortuneButton.target = self; fortuneButton.action = #selector(fortuneClicked)
        fortuneButton.isBordered = false; fortuneButton.tag = 40
        fortuneButton.setButtonType(.momentaryPushIn)
        addSubview(fortuneButton)
        updateEye()
        updateMode()
        updateChips()
        refresh()
    }

    private func updateEye() {
        eye.image = NSImage(systemSymbolName: earningsHidden ? "eye.slash" : "eye", accessibilityDescription: nil)
        eye.toolTip = earningsHidden ? L("Show earnings") : L("Hide earnings")
        eye.setAccessibilityLabel(earningsHidden ? L("Show earnings") : L("Hide earnings"))
    }

    @objc private func eyeClicked() { onToggleEarnings?() }
    @objc private func coinsClicked() { onCoins?() }
    @objc private func fortuneClicked() { onFortune?() }

    /// Applies the current language to tooltips and labels.
    func reloadText() { updateEye(); updateMode(); updateChips(); refresh() }
    @objc private func takeOff(_ sender: NSButton) { onUndo?(sender.tag - 10) }

    private func updateMode() {
        for chip in chips { chip.isHidden = collapsed }
        for (row, button) in minus.enumerated() { button.isHidden = collapsed || count(row) == 0 }
        eye.isHidden = collapsed; coinButton.isHidden = collapsed; fortuneButton.isHidden = collapsed
        updateAccessibleChildren()
        setAccessibilityRole(collapsed ? .button : .group)
        toolTip = collapsed ? L("Click to expand. Drag to move. Right-click for options.")
            : L("Click the avatar to minimize. Drag to move. Right-click for more.")
        needsLayout = true
        needsDisplay = true
    }

    private func updateAccessibleChildren() {
        let controls = chips + minus + [eye, coinButton, fortuneButton]
        setAccessibilityChildren(collapsed ? [] : controls.filter { !$0.isHidden })
    }

    private func updateChips() {
        for (row, chip) in chips.enumerated() {
            let n = count(row)
            chip.toolTip = String(format: L("%@: %d today. Click to add one."), labels[row], n)
            minus[row].isHidden = collapsed || n == 0
            minus[row].toolTip = String(format: L("Take one off %@"), labels[row])
            minus[row].setAccessibilityLabel(String(format: L("Take one off %@"), labels[row]))
            chip.setAccessibilityLabel(String(format: L("%@, %d today"), labels[row], n))
            chip.setAccessibilityHelp(L("Record one more for today."))
        }
        updateAccessibleChildren()
        needsLayout = true
        needsDisplay = true
    }

    @objc private func record(_ sender: NSButton) {
        // A tap answers at once, even in the middle of a nap.
        let activities: [Motion] = [.potty, .trot, .sip]
        guard activities.indices.contains(sender.tag) else { return }
        react(activities[sender.tag], activityTap: true)
        onRecord?(sender.tag)
    }

    // Scale uniformly, then give surplus horizontal room to the text and chips.
    private static func scale(for size: NSSize) -> CGFloat {
        max(0.1, min(size.width / preferredSize.width, size.height / preferredSize.height))
    }
    private static func origin(for size: NSSize) -> NSPoint {
        let s = scale(for: size), art = min(460, size.width / s)
        return NSPoint(x: (size.width - art * s) / 2, y: (size.height - preferredSize.height * s) / 2)
    }
    private var scale: CGFloat { Self.scale(for: bounds.size) }
    private var artWidth: CGFloat { min(460, bounds.width / scale) }
    private var origin: NSPoint { Self.origin(for: bounds.size) }

    private static let avatarBox = Avatar.box
    private static let avatarPad: CGFloat = 4
    /// Top-left-based square around the avatar on an expanded card of this size.
    /// The minimized window uses exactly this square, so the avatar does not move.
    static func avatarFrame(in size: NSSize) -> NSRect {
        let s = scale(for: size), o = origin(for: size), box = avatarBox.insetBy(dx: -avatarPad, dy: -avatarPad)
        return NSRect(x: (o.x + box.minX * s).rounded(), y: (o.y + box.minY * s).rounded(),
                      width: (box.width * s).rounded(), height: (box.height * s).rounded())
    }

    private func chipRect(_ i: Int) -> NSRect {
        let gap: CGFloat = 6, width = (artWidth - 24 - 2 * gap) / 3
        return NSRect(x: 12 + CGFloat(i) * (width + gap), y: 148, width: width, height: 34)
    }
    private func minusRect(_ i: Int) -> NSRect {
        let r = chipRect(i)
        return NSRect(x: r.minX + 6, y: r.minY + 7, width: 20, height: 20)
    }
    private var eyeRect: NSRect { NSRect(x: artWidth - 37, y: 48, width: 21, height: 18) }
    /// A dedicated bottom row keeps long balances out of the avatar and countdown.
    private var coinRect: NSRect {
        let font = NSFont.monospacedDigitSystemFont(ofSize: 10, weight: .semibold)
        let width = min(artWidth - 24, max(38, (coinText as NSString).size(withAttributes: [.font: font]).width + 14))
        return NSRect(x: (artWidth - width) / 2, y: 186, width: width, height: 16)
    }
    /// The row between the avatar and the counters.
    private var fortuneRect: NSRect { NSRect(x: 12, y: 113, width: artWidth - 24, height: 30) }
    override func setFrameSize(_ newSize: NSSize) {
        super.setFrameSize(newSize)
        needsLayout = true
        needsDisplay = true
    }
    override func layout() {
        super.layout()
        guard !collapsed else { return }
        eye.frame = NSRect(x: origin.x + eyeRect.minX * scale, y: origin.y + eyeRect.minY * scale,
                           width: eyeRect.width * scale, height: eyeRect.height * scale)
        let style = NSMutableParagraphStyle(); style.alignment = .center
        let pill = coinRect
        coinButton.frame = NSRect(x: origin.x + pill.minX * scale, y: origin.y + pill.minY * scale,
                                  width: pill.width * scale, height: pill.height * scale)
        coinButton.attributedTitle = NSAttributedString(string: coinText, attributes: [
            .font: Self.fittingFont(for: coinText, width: max(1, coinButton.frame.width - 10 * scale),
                                    size: 10 * scale, minimum: 8 * scale, weight: .semibold, digits: true),
            .foregroundColor: color(0x635949), .paragraphStyle: style])
        // Interpolate as strings so trillion-scale balances stay exact (not 32-bit printf integers).
        let balanceHint = String(format: L("Exact balance: %@ coins · Energy: %@. Click to play."), String(coins), String(energy))
        coinButton.toolTip = balanceHint
        coinButton.setAccessibilityLabel(balanceHint)
        fortuneButton.frame = NSRect(x: origin.x + fortuneRect.minX * scale, y: origin.y + fortuneRect.minY * scale,
                                     width: fortuneRect.width * scale, height: fortuneRect.height * scale)
        let eventTitle = fortune ?? ("🎲 " + L("Draw today's event"))
        fortuneButton.attributedTitle = NSAttributedString(string: eventTitle, attributes: [
            .font: Self.fittingFont(for: eventTitle, width: max(1, fortuneButton.frame.width - 16 * scale),
                                    size: 12 * scale, minimum: 10 * scale, weight: .semibold),
            .foregroundColor: color(0x494E41), .paragraphStyle: style])
        let eventHelp = L("Draw or open today’s event and see your missions.")
        fortuneButton.toolTip = eventHelp
        fortuneButton.setAccessibilityLabel(fortune ?? L("Draw today's event"))
        fortuneButton.setAccessibilityHelp(eventHelp)
        for (i, chip) in chips.enumerated() {
            let r = chipRect(i), m = minusRect(i)
            // The number moves right to make room once there is something to take off.
            let left = count(i) > 0 ? m.maxX + 2 : r.minX
            chip.frame = NSRect(x: origin.x + left * scale, y: origin.y + r.minY * scale,
                                width: (r.maxX - left) * scale, height: r.height * scale)
            minus[i].frame = NSRect(x: origin.x + m.minX * scale, y: origin.y + m.minY * scale,
                                    width: m.width * scale, height: m.height * scale)
            minus[i].attributedTitle = NSAttributedString(string: "−", attributes: [
                .font: NSFont.systemFont(ofSize: 14 * scale, weight: .bold),
                .foregroundColor: color(palette.deep), .paragraphStyle: style])
            chip.attributedTitle = NSAttributedString(string: "\(glyphs[i]) \(count(i))", attributes: [
                .font: NSFont.monospacedDigitSystemFont(ofSize: 15 * scale, weight: .semibold),
                .foregroundColor: color(0x494E41), .paragraphStyle: style])
        }
    }

    private func refresh() {
        let label = earningsHidden
            ? String(format: L("%@. Earnings hidden. %@"), L(status), L(countdown))
            : String(format: L("%@. Earned today: %@. %@"), L(status), displayedEarnings, L(countdown))
        setAccessibilityLabel(label)
        needsDisplay = true
    }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func mouseDown(with event: NSEvent) {
        if event.modifierFlags.contains(.control), let menu = menu {
            NSMenu.popUpContextMenu(menu, with: event, for: self)
        } else if collapsed || avatarHit(convert(event.locationInWindow, from: nil)), let win = window {
            // A press on the avatar is a click unless the pointer travels; then it moves the window.
            let start = NSEvent.mouseLocation, corner = win.frame.origin
            var dragging = false
            while let e = win.nextEvent(matching: [.leftMouseDragged, .leftMouseUp]), e.type != .leftMouseUp {
                let p = NSEvent.mouseLocation
                if !dragging && hypot(p.x - start.x, p.y - start.y) > 4 { dragging = true }
                if dragging { win.setFrameOrigin(NSPoint(x: corner.x + p.x - start.x, y: corner.y + p.y - start.y)) }
            }
            if !dragging { onToggle?() }
        } else {
            window?.performDrag(with: event)
        }
    }

    override func accessibilityPerformPress() -> Bool {
        guard let onToggle = onToggle else { return false }
        onToggle(); return true
    }

    override func rightMouseDown(with event: NSEvent) {
        if let menu = menu { NSMenu.popUpContextMenu(menu, with: event, for: self) }
    }

    private func avatarHit(_ point: NSPoint) -> Bool {
        NSBezierPath(ovalIn: Self.avatarFrame(in: bounds.size)).contains(point)
    }

    /// The card's accent colours follow the avatar's backdrop: a pink rabbit gives pink buttons, a blue penguin blue ones.
    /// A photo keeps the original green.
    private var palette: (tag: Int, chip: Int, accent: Int, deep: Int) {
        guard avatar == nil else { return (0xE6EEE3, 0xD5E3CF, 0x5D826D, 0x466250) }
        var h: CGFloat = 0, sat: CGFloat = 0, b: CGFloat = 0, alpha: CGFloat = 0
        color(character.backdrop).getHue(&h, saturation: &sat, brightness: &b, alpha: &alpha)
        func shade(_ saturation: CGFloat, _ brightness: CGFloat) -> Int {
            let mixed = NSColor(hue: h, saturation: saturation, brightness: brightness, alpha: 1).usingColorSpace(.sRGB) ?? .gray
            return (Int((mixed.redComponent * 255).rounded()) << 16) | (Int((mixed.greenComponent * 255).rounded()) << 8) | Int((mixed.blueComponent * 255).rounded())
        }
        // Pale for the status tag, a little deeper for a counted button, strong for the ring, dark enough to read as text.
        let strong = min(0.55, max(0.30, sat * 2.6))
        return (shade(sat * 0.85, min(1, b * 1.01)), shade(min(1, sat * 1.3 + 0.03), b * 0.95), shade(strong, 0.52), shade(strong, 0.36))
    }

    private func color(_ rgb: Int) -> NSColor {
        NSColor(srgbRed: CGFloat((rgb >> 16) & 255) / 255,
                green: CGFloat((rgb >> 8) & 255) / 255,
                blue: CGFloat(rgb & 255) / 255, alpha: 1)
    }

    private func oval(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ rgb: Int) {
        color(rgb).setFill(); NSBezierPath(ovalIn: NSRect(x: x, y: y, width: w, height: h)).fill()
    }

    /// Keep ordinary text at its intended size; shrink long single-line labels only as needed.
    static func fittingFont(for string: String, width: CGFloat, size: CGFloat, minimum: CGFloat,
                            weight: NSFont.Weight, digits: Bool = false) -> NSFont {
        var pt = size
        func font() -> NSFont { digits ? .monospacedDigitSystemFont(ofSize: pt, weight: weight) : .systemFont(ofSize: pt, weight: weight) }
        let floor = min(size, minimum)
        while pt > floor && (string as NSString).size(withAttributes: [.font: font()]).width > width {
            pt = max(floor, pt - 0.5)
        }
        return font()
    }

    private func text(_ string: String, _ rect: NSRect, _ size: CGFloat, _ weight: NSFont.Weight,
                      _ rgb: Int, digits: Bool = false) {
        let style = NSMutableParagraphStyle(); style.lineBreakMode = .byTruncatingTail
        let font = Self.fittingFont(for: string, width: rect.width, size: size,
                                    minimum: size >= 20 ? 14 : 9, weight: weight, digits: digits)
        (string as NSString).draw(in: rect, withAttributes: [.font: font, .foregroundColor: color(rgb), .paragraphStyle: style])
    }

    /// Fade between rest and a static pose over a short, fixed time to avoid a sudden pop.
    static func poseOpacity(phase: CGFloat, duration: CGFloat) -> CGFloat {
        let edge = max(0.001, min(0.25, 0.12 / max(0.001, duration)))
        let progress = max(0, min(1, phase / edge, (1 - phase) / edge))
        return progress * progress * (3 - 2 * progress)
    }

    private func drawAvatar() {
        NSGraphicsContext.saveGraphicsState()
        let playing = phase < 1 ? clip : nil
        if phase < 1, playing == nil {
            let box = Self.avatarBox, p = phase, swell = sin(.pi * p)
            // Poses that press down or stretch up keep the pet's feet where they are.
            let grounded = motion == .flop || motion == .stretch
            let anchor = NSPoint(x: box.midX, y: grounded ? box.maxY : box.midY)
            var move = AffineTransform(translationByX: anchor.x, byY: anchor.y)
            switch motion {
            case .pop: move.scale(1 + 0.07 * swell)
            case .wiggle: move.rotate(byDegrees: 8 * sin(2 * .pi * p) * (1 - p))
            case .wave: move.rotate(byDegrees: 10 * sin(6 * .pi * p) * swell)
            case .hop, .potty: move.translate(x: 0, y: -8 * abs(sin(2 * .pi * p)))
            case .flop:
                // Down quickly, a slow breath while lying flat, then back up.
                let down = min(1, p / 0.1, (1 - p) / 0.1)
                move.scale(x: 1 + 0.12 * down, y: 1 - (0.36 + 0.03 * sin(8 * .pi * p)) * down)
            case .stretch: move.scale(x: 1 - 0.07 * swell, y: 1 + 0.15 * swell)
            case .spin: move.rotate(byDegrees: 360 * p * p * (3 - 2 * p))
            case .sip: move.rotate(byDegrees: -14 * swell)
            case .trot: move.translate(x: 6 * sin(4 * .pi * p), y: -3 * abs(sin(4 * .pi * p))); move.rotate(byDegrees: 5 * sin(4 * .pi * p))
            }
            move.translate(x: -anchor.x, y: -anchor.y)
            (move as NSAffineTransform).concat()
        }
        if let image = avatar, image.size.width > 0, image.size.height > 0 {
            NSGraphicsContext.saveGraphicsState()
            let box = Self.avatarBox
            let clip = NSBezierPath(ovalIn: box); clip.addClip(); color(0xF4E5CC).setFill(); clip.fill()
            let side = min(image.size.width, image.size.height)
            let crop = NSRect(x: (image.size.width-side)/2, y: (image.size.height-side)/2, width: side, height: side)
            image.draw(in: box, from: crop, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
            NSGraphicsContext.restoreGraphicsState()
        } else if let playing = playing {
            // Single-pose actions should enter and leave from the resting frame.
            let opacity = character.usesPoseAnimation
                ? Self.poseOpacity(phase: phase, duration: CGFloat(playing.times.reduce(0, +)) / 1000)
                : 1
            if opacity < 1 { character.draw() }
            if character.usesPoseAnimation {
                let t = phase, envelope = sin(.pi * t), wave = sin(2 * .pi * t)
                let anchor = NSPoint(x: Self.avatarBox.midX, y: Self.avatarBox.maxY - 4)
                var pose = AffineTransform(translationByX: anchor.x, byY: anchor.y)
                switch playing.action {
                case "hello": pose.rotate(byDegrees: 7 * sin(6 * .pi * t) * envelope)
                case "sleep": pose.scale(x: 1 + 0.025 * sin(4 * .pi * t), y: 1 - 0.035 * sin(4 * .pi * t))
                case "stretch": pose.scale(x: 1 - 0.06 * envelope, y: 1 + 0.10 * envelope)
                case "jump": pose.translate(x: 0, y: -12 * envelope); pose.scale(x: 1 - 0.05 * envelope, y: 1 + 0.05 * envelope)
                case "shake": pose.rotate(byDegrees: 8 * sin(8 * .pi * t) * envelope)
                case "toilet": pose.translate(x: 0, y: -2 * abs(sin(6 * .pi * t)))
                case "run": pose.translate(x: 5 * sin(4 * .pi * t), y: -6 * abs(sin(4 * .pi * t))); pose.rotate(byDegrees: 5 * sin(4 * .pi * t))
                case "drink": pose.rotate(byDegrees: -9 * envelope)
                case "offwork": pose.translate(x: 0, y: -6 * abs(sin(4 * .pi * t))); pose.rotate(byDegrees: 6 * wave)
                default: break
                }
                pose.translate(x: -anchor.x, y: -anchor.y)
                (pose as NSAffineTransform).concat()
            }
            // Find the frame for this moment.
            var left = Int(phase * CGFloat(playing.times.reduce(0, +))), index = 0
            while index < playing.times.count - 1, left >= playing.times[index] { left -= playing.times[index]; index += 1 }
            character.draw(action: playing.action, index: index, opacity: opacity)
        } else { character.draw() }
        // The hat comes off while the pet is moving about.
        if let worn = accessory, playing == nil {
            let centred = NSMutableParagraphStyle(); centred.alignment = .center
            // Keep hats and bows seated on the standardized head position instead of floating above the avatar.
            let head = avatar == nil ? character.headwearRect : NSRect(x: Self.avatarBox.midX - 13, y: Self.avatarBox.minY - 3, width: 26, height: 25)
            NSAttributedString(string: worn, attributes: [.font: NSFont.systemFont(ofSize: 17), .paragraphStyle: centred])
                .draw(in: head)
        }
        NSGraphicsContext.restoreGraphicsState()
        // A photo gets a small picture for each move; a well-fed pet jumps with a heart.
        let poseGlyph: String? = playing?.action == "drink" && ["cinnamoroll", "tutu"].contains(character.rawValue) ? "💧" :
            (playing?.action == "toilet" && ["penguin", "snorlax"].contains(character.rawValue) ? "🚽" : nil)
        if phase < 1, let glyph = (playing == nil ? motion.glyph : poseGlyph) ?? (motion == .hop && !hungry ? "❤️" : nil) {
            let shown = min(1, 5 * sin(.pi * phase)), lift = motion == .flop ? 6 * phase : 2 * sin(8 * .pi * phase)
            NSAttributedString(string: glyph, attributes: [.font: NSFont.systemFont(ofSize: 17), .foregroundColor: NSColor.black.withAlphaComponent(shown)])
                .draw(at: NSPoint(x: Self.avatarBox.maxX - 20, y: Self.avatarBox.minY - 2 - lift))
        }
        if hungry {
            NSAttributedString(string: "🍽️", attributes: [.font: NSFont.systemFont(ofSize: 15)])
                .draw(at: NSPoint(x: Self.avatarBox.minX - 3, y: Self.avatarBox.minY - 5))
        }
    }

    override func draw(_ dirtyRect: NSRect) {
        guard let ctx = NSGraphicsContext.current?.cgContext else { return }
        ctx.saveGState(); defer { ctx.restoreGState() }
        if collapsed {
            // Fit the entire transparent 256-pixel frame, including ears, props and jump headroom.
            ctx.clear(dirtyRect)
            let box = Avatar.frameRect
            let s = min(bounds.width, bounds.height) / box.width
            ctx.scaleBy(x: s, y: s)
            ctx.translateBy(x: -box.minX, y: -box.minY)
            drawAvatar()
            if let icon = party ? "🎉" : gift ? "🎁" : nudge.flatMap({ glyphs.indices.contains($0) ? glyphs[$0] : nil }) {
                let badge = NSRect(x: box.maxX - 24, y: box.minY + 4, width: 22, height: 22)
                let centred = NSMutableParagraphStyle(); centred.alignment = .center
                NSAttributedString(string: icon, attributes: [.font: NSFont.systemFont(ofSize: 16), .paragraphStyle: centred]).draw(in: badge)
            }
            return
        }
        let radius = cardRadius
        let card = NSBezierPath(roundedRect: bounds.insetBy(dx: 1.5, dy: 1.5), xRadius: radius, yRadius: radius)
        color(0xFFFBF3).withAlphaComponent(glass ? 0.28 : 1).setFill(); card.fill()
        (glass ? NSColor.white.withAlphaComponent(0.7) : color(0xDCCFB9)).setStroke(); card.lineWidth = 1; card.stroke()
        ctx.translateBy(x: origin.x, y: origin.y)
        ctx.scaleBy(x: scale, y: scale)
        drawAvatar()
        let coinPill = NSBezierPath(roundedRect: coinRect, xRadius: 8, yRadius: 8)
        color(0xFFFBF3).setFill(); coinPill.fill(); color(0xDCCFB9).setStroke(); coinPill.lineWidth = 1; coinPill.stroke()
        let status = L(self.status)
        text(L("Earned today"), NSRect(x: 109, y: 22, width: 72, height: 17), 11, .semibold, 0x726958)
        let badgeWidth = min(102, max(44, (status as NSString).size(withAttributes: [.font: NSFont.systemFont(ofSize: 10, weight: .medium)]).width + 25))
        let badgeX = artWidth - 16 - badgeWidth
        let tag = NSBezierPath(roundedRect: NSRect(x: badgeX, y: 18, width: badgeWidth, height: 19), xRadius: 9.5, yRadius: 9.5)
        color(palette.tag).withAlphaComponent(glass ? 0.8 : 1).setFill(); tag.fill(); oval(badgeX + 8, 25.5, 4, 4, palette.accent)
        text(status, NSRect(x: badgeX+16, y: 20.5, width: badgeWidth-20, height: 15), 10, .medium, palette.deep)
        text(displayedEarnings, NSRect(x: 108, y: 39, width: artWidth-150, height: 37), 27, .semibold, 0x343E35, digits: true)
        let track = NSRect(x: 109, y: 79, width: artWidth-126, height: 2)
        color(0xE6DECF).setFill(); NSBezierPath(rect: track).fill()
        color(palette.accent).setFill(); NSBezierPath(rect: NSRect(x: track.minX, y: track.minY, width: track.width * CGFloat(min(1, max(0, progress))), height: track.height)).fill()
        if let n = nudge {
            let ring = NSBezierPath(roundedRect: chipRect(n).insetBy(dx: 0.75, dy: 0.75), xRadius: 10, yRadius: 10)
            ring.lineWidth = 1.5; color(palette.accent).setStroke(); ring.stroke()
        }
        if let message = toast ?? nudge.map({ $0 == 2 ? L("💧 Time for some water") : L("🚶 Time for a short walk") }) {
            text(message, NSRect(x: 109, y: 88, width: artWidth-123, height: 19), 12, .semibold, palette.deep)
        } else {
        let clock = NSBezierPath(ovalIn: NSRect(x: 110, y: 91.5, width: 10, height: 10)); clock.lineWidth = 1.2
        color(0x817160).setStroke(); clock.stroke()
        let hands = NSBezierPath(); hands.move(to: .init(x: 115, y: 94)); hands.line(to: .init(x: 115, y: 97)); hands.line(to: .init(x: 117.5, y: 98)); hands.lineWidth = 1.1; hands.stroke()
        text(countdown, NSRect(x: 126, y: 88, width: artWidth-140, height: 19), 12, .medium, 0x635949, digits: true)
        }
        color(0xF2EFE3).withAlphaComponent(glass ? 0.72 : 1).setFill()
        NSBezierPath(roundedRect: fortuneRect, xRadius: 10, yRadius: 10).fill()
        for row in 0..<3 {
            color(count(row) > 0 ? palette.chip : 0xF2EFE3).withAlphaComponent(glass ? 0.72 : 1).setFill()
            NSBezierPath(roundedRect: chipRect(row), xRadius: 10, yRadius: 10).fill()
            if count(row) > 0 { color(0xFFFBF3).setFill(); NSBezierPath(ovalIn: minusRect(row)).fill() }
        }
    }
}
