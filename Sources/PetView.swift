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
    static let preferredSize = NSSize(width: 300, height: 172)
    static let minimumSize = NSSize(width: 260, height: 150)
    /// Window size when minimized to the avatar.
    static let miniSize = NSSize(width: 60, height: 60)
    private let labels = ["Toilet", "Walk", "Water"]
    private let glyphs = ["🚽", "🚶", "💧"]
    private var chips: [EmojiButton] = []
    private var minus: [EmojiButton] = []
    private let eye = EmojiButton(title: "", target: nil, action: nil)
    var onToggleEarnings: (() -> Void)?
    /// True when a glass backdrop sits behind the card, so the card itself is drawn see-through.
    var glass = false { didSet { needsDisplay = true } }
    var cardRadius: CGFloat { min(23 * scale, 30) }
    var earningsHidden = false { didSet { if earningsHidden != oldValue { updateEye() } } }
    var onUndo: ((Int) -> Void)?
    var onToggle: (() -> Void)?
    /// When true, only the round avatar is shown and it fills the whole view.
    var collapsed = false { didSet { if collapsed != oldValue { updateMode() } } }
    var onRecord: ((Int) -> Void)?
    var counts = [0, 0, 0] { didSet { if counts != oldValue { updateChips() } } }
    private func count(_ row: Int) -> Int { counts.indices.contains(row) ? max(0, counts[row]) : 0 }
    /// Built-in avatar, used when there is no photo.
    var character = Avatar.cat { didSet { needsDisplay = true } }
    var avatar: NSImage? { didSet { needsDisplay = true } }
    var earnings = "$0.00" { didSet { if earnings != oldValue { refresh() } } }
    var countdown = "Work ends in --:--:--" { didSet { if countdown != oldValue { refresh() } } }
    /// Share of today's work completed, shown as a ring around the avatar.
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
        updateEye()
        updateMode()
        updateChips()
        refresh()
    }

    private func updateEye() {
        eye.image = NSImage(systemSymbolName: earningsHidden ? "eye.slash" : "eye", accessibilityDescription: nil)
        eye.toolTip = earningsHidden ? "Show earnings" : "Hide earnings"
        eye.setAccessibilityLabel(earningsHidden ? "Show earnings" : "Hide earnings")
    }

    @objc private func eyeClicked() { onToggleEarnings?() }
    @objc private func takeOff(_ sender: NSButton) { onUndo?(sender.tag - 10) }

    private func updateMode() {
        for chip in chips { chip.isHidden = collapsed }
        for (row, button) in minus.enumerated() { button.isHidden = collapsed || count(row) == 0 }
        eye.isHidden = collapsed
        setAccessibilityChildren(collapsed ? [] : chips + minus + [eye])
        setAccessibilityRole(collapsed ? .button : .group)
        toolTip = collapsed ? "Click to expand. Drag to move. Right-click for options."
            : "Click the avatar to minimize. Drag to move. Drag the lower-right grip to resize. Right-click for more."
        needsLayout = true
        needsDisplay = true
    }

    private func updateChips() {
        for (row, chip) in chips.enumerated() {
            let n = count(row)
            chip.toolTip = "\(labels[row]): \(n) today. Click to add one."
            minus[row].isHidden = collapsed || n == 0
            minus[row].toolTip = "Take one off \(labels[row])"
            minus[row].setAccessibilityLabel("Take one off \(labels[row])")
            chip.setAccessibilityLabel("\(labels[row]), \(n) today")
            chip.setAccessibilityHelp("Record one more for today.")
        }
        needsLayout = true
        needsDisplay = true
    }

    @objc private func record(_ sender: NSButton) {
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
        return NSRect(x: 12 + CGFloat(i) * (width + gap), y: 114, width: width, height: 34)
    }
    private func minusRect(_ i: Int) -> NSRect {
        let r = chipRect(i)
        return NSRect(x: r.minX + 6, y: r.minY + 7, width: 20, height: 20)
    }
    private var eyeRect: NSRect { NSRect(x: artWidth - 37, y: 48, width: 21, height: 18) }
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
                .foregroundColor: color(0x51664E), .paragraphStyle: style])
            chip.attributedTitle = NSAttributedString(string: "\(glyphs[i]) \(count(i))", attributes: [
                .font: NSFont.monospacedDigitSystemFont(ofSize: 15 * scale, weight: .semibold),
                .foregroundColor: color(0x494E41), .paragraphStyle: style])
        }
    }

    private func refresh() {
        setAccessibilityLabel("\(status). Earned today: \(earnings). \(countdown)")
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
        } else if grip.contains(convert(event.locationInWindow, from: nil)), let win = window {
            let initial = win.frame, start = win.convertPoint(toScreen: event.locationInWindow)
            while let e = win.nextEvent(matching: [.leftMouseDragged, .leftMouseUp]), e.type != .leftMouseUp {
                let p = win.convertPoint(toScreen: e.locationInWindow)
                let w = min(win.maxSize.width, max(Self.minimumSize.width, win.minSize.width, initial.width + p.x - start.x))
                let h = min(win.maxSize.height, max(Self.minimumSize.height, win.minSize.height, initial.height - p.y + start.y))
                win.setFrame(NSRect(x: initial.minX, y: initial.maxY - h, width: w, height: h), display: true)
            }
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

    private var grip: NSRect { NSRect(x: bounds.maxX - 22, y: bounds.maxY - 22, width: 22, height: 22) }

    private func color(_ rgb: Int) -> NSColor {
        NSColor(srgbRed: CGFloat((rgb >> 16) & 255) / 255,
                green: CGFloat((rgb >> 8) & 255) / 255,
                blue: CGFloat(rgb & 255) / 255, alpha: 1)
    }

    private func oval(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ rgb: Int) {
        color(rgb).setFill(); NSBezierPath(ovalIn: NSRect(x: x, y: y, width: w, height: h)).fill()
    }

    private func text(_ string: String, _ rect: NSRect, _ size: CGFloat, _ weight: NSFont.Weight,
                      _ rgb: Int, digits: Bool = false) {
        let style = NSMutableParagraphStyle(); style.lineBreakMode = .byTruncatingTail
        var pt = size
        func font() -> NSFont { digits ? .monospacedDigitSystemFont(ofSize: pt, weight: weight) : .systemFont(ofSize: pt, weight: weight) }
        while digits && pt > 14 && (string as NSString).size(withAttributes: [.font: font()]).width > rect.width { pt -= 1 }
        (string as NSString).draw(in: rect, withAttributes: [.font: font(), .foregroundColor: color(rgb), .paragraphStyle: style])
    }

    private func drawAvatar() {
        if let image = avatar, image.size.width > 0, image.size.height > 0 {
            NSGraphicsContext.saveGraphicsState()
            let box = Self.avatarBox
            let clip = NSBezierPath(ovalIn: box); clip.addClip(); color(0xF4E5CC).setFill(); clip.fill()
            let side = min(image.size.width, image.size.height)
            let crop = NSRect(x: (image.size.width-side)/2, y: (image.size.height-side)/2, width: side, height: side)
            image.draw(in: box, from: crop, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
            NSGraphicsContext.restoreGraphicsState()
        } else { character.draw() }
        let ring = Self.avatarBox.insetBy(dx: -2.5, dy: -2.5)
        let track = NSBezierPath(ovalIn: ring); track.lineWidth = 3
        color(0xE6DECF).setStroke(); track.stroke()
        guard progress > 0.001 else { return }
        color(0x5D826D).setStroke()
        if progress > 0.999 { track.stroke(); return }
        let arc = NSBezierPath()
        arc.appendArc(withCenter: NSPoint(x: ring.midX, y: ring.midY), radius: ring.width / 2,
                      startAngle: -90, endAngle: -90 + 360 * CGFloat(progress), clockwise: false)
        arc.lineWidth = 3; arc.lineCapStyle = .round; arc.stroke()
    }

    override func draw(_ dirtyRect: NSRect) {
        guard let ctx = NSGraphicsContext.current?.cgContext else { return }
        ctx.saveGState(); defer { ctx.restoreGState() }
        if collapsed {
            let box = Self.avatarBox.insetBy(dx: -Self.avatarPad, dy: -Self.avatarPad)
            let s = min(bounds.width, bounds.height) / box.width
            ctx.scaleBy(x: s, y: s)
            ctx.translateBy(x: -box.minX, y: -box.minY)
            oval(box.minX, box.minY, box.width, box.height, 0xFFFBF3)
            drawAvatar()
            return
        }
        let radius = cardRadius
        let card = NSBezierPath(roundedRect: bounds.insetBy(dx: 1.5, dy: 1.5), xRadius: radius, yRadius: radius)
        color(0xFFFBF3).withAlphaComponent(glass ? 0.42 : 1).setFill(); card.fill()
        (glass ? NSColor.white.withAlphaComponent(0.7) : color(0xDCCFB9)).setStroke(); card.lineWidth = 1; card.stroke()
        let gripLines = NSBezierPath()
        for length: CGFloat in [5, 9] {
            gripLines.move(to: NSPoint(x: bounds.maxX - 11 - length, y: bounds.maxY - 11))
            gripLines.line(to: NSPoint(x: bounds.maxX - 11, y: bounds.maxY - 11 - length))
        }
        gripLines.lineWidth = 1.5; gripLines.lineCapStyle = .round; color(0x978B79).setStroke(); gripLines.stroke()
        ctx.translateBy(x: origin.x, y: origin.y)
        ctx.scaleBy(x: scale, y: scale)
        drawAvatar()
        text("Earned today", NSRect(x: 109, y: 22, width: 72, height: 17), 11, .semibold, 0x726958)
        let badgeWidth = min(102, max(44, (status as NSString).size(withAttributes: [.font: NSFont.systemFont(ofSize: 10, weight: .medium)]).width + 25))
        let badgeX = artWidth - 16 - badgeWidth
        let tag = NSBezierPath(roundedRect: NSRect(x: badgeX, y: 18, width: badgeWidth, height: 19), xRadius: 9.5, yRadius: 9.5)
        color(0xE6EEE3).withAlphaComponent(glass ? 0.8 : 1).setFill(); tag.fill(); oval(badgeX + 8, 25.5, 4, 4, 0x5D826D)
        text(status, NSRect(x: badgeX+16, y: 20.5, width: badgeWidth-20, height: 15), 10, .medium, 0x466250)
        text(earnings, NSRect(x: 108, y: 39, width: artWidth-150, height: 37), 27, .semibold, 0x343E35, digits: true)
        color(0xE6DECF).setFill(); NSBezierPath(rect: NSRect(x: 109, y: 79, width: artWidth-126, height: 1)).fill()
        let clock = NSBezierPath(ovalIn: NSRect(x: 110, y: 91.5, width: 10, height: 10)); clock.lineWidth = 1.2
        color(0x817160).setStroke(); clock.stroke()
        let hands = NSBezierPath(); hands.move(to: .init(x: 115, y: 94)); hands.line(to: .init(x: 115, y: 97)); hands.line(to: .init(x: 117.5, y: 98)); hands.lineWidth = 1.1; hands.stroke()
        text(countdown, NSRect(x: 126, y: 88, width: artWidth-140, height: 19), 12, .medium, 0x635949, digits: true)
        for row in 0..<3 {
            color(count(row) > 0 ? 0xD5E3CF : 0xF2EFE3).withAlphaComponent(glass ? 0.72 : 1).setFill()
            NSBezierPath(roundedRect: chipRect(row), xRadius: 10, yRadius: 10).fill()
            if count(row) > 0 { color(0xFFFBF3).setFill(); NSBezierPath(ovalIn: minusRect(row)).fill() }
        }
    }
}
