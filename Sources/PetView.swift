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
    private let labels = ["Toilet", "Walk", "Water"]
    private let glyphs = ["🚽", "🚶", "💧"]
    private var chips: [EmojiButton] = []
    var onUndo: ((Int) -> Void)?
    var onToggle: (() -> Void)?
    /// When true, only the round avatar is shown and it fills the whole view.
    var collapsed = false { didSet { if collapsed != oldValue { updateMode() } } }
    var onRecord: ((Int) -> Void)?
    var counts = [0, 0, 0] { didSet { if counts != oldValue { updateChips() } } }
    private func count(_ row: Int) -> Int { counts.indices.contains(row) ? min(5, max(0, counts[row])) : 0 }
    var avatar: NSImage? { didSet { needsDisplay = true } }
    var earnings = "$0.00" { didSet { if earnings != oldValue { refresh() } } }
    var countdown = "Shift ends in --:--:--" { didSet { if countdown != oldValue { refresh() } } }
    /// Share of today's shift completed, shown as a ring around the avatar.
    var progress = 0.0 { didSet { if abs(progress - oldValue) > 0.0005 { needsDisplay = true } } }
    var status = "On shift" { didSet { if status != oldValue { refresh() } } }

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
        updateMode()
        updateChips()
        refresh()
    }

    private func updateMode() {
        for chip in chips { chip.isHidden = collapsed }
        setAccessibilityChildren(collapsed ? [] : chips)
        setAccessibilityRole(collapsed ? .button : .group)
        toolTip = collapsed ? "Click to expand. Drag to move. Right-click for options."
            : "Click the avatar to minimize. Drag to move. Drag the lower-right grip to resize. Right-click for options."
        needsLayout = true
        needsDisplay = true
    }

    private func updateChips() {
        for (row, chip) in chips.enumerated() {
            let n = count(row)
            chip.toolTip = (n < 5 ? "\(labels[row]): \(n) of 5 today. Click to add one." : "\(labels[row]): 5 of 5 today.") + " Option-click to undo."
            chip.setAccessibilityLabel("\(labels[row]), \(n) of 5 recorded")
            chip.setAccessibilityHelp(n < 5 ? "Record one more for today." : "Daily goal complete.")
        }
        needsLayout = true
        needsDisplay = true
    }

    @objc private func record(_ sender: NSButton) {
        if count(sender.tag) < 5 { onRecord?(sender.tag) }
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

    private static let avatarBox = NSRect(x: 12, y: 18, width: 86, height: 86)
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
    override func setFrameSize(_ newSize: NSSize) {
        super.setFrameSize(newSize)
        needsLayout = true
        needsDisplay = true
    }
    override func layout() {
        super.layout()
        guard !collapsed else { return }
        let style = NSMutableParagraphStyle(); style.alignment = .center
        for (i, chip) in chips.enumerated() {
            let r = chipRect(i)
            chip.frame = NSRect(x: origin.x + r.minX * scale, y: origin.y + r.minY * scale,
                                width: r.width * scale, height: r.height * scale)
            chip.attributedTitle = NSAttributedString(string: "\(glyphs[i]) \(count(i))/5", attributes: [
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

    private func pet() {
        // Apricot tabby wearing a folded green kerchief, drawn as original vector artwork.
        oval(12, 18, 86, 86, 0xF4E5CC)
        NSGraphicsContext.saveGraphicsState()
        NSBezierPath(ovalIn: NSRect(x: 12, y: 18, width: 86, height: 86)).addClip()
        oval(20, 80, 75, 33, 0xE1CFAE)
        oval(33, 70, 48, 53, 0xDA995F)
        let face = NSBezierPath()
        face.move(to: .init(x: 26, y: 62))
        face.curve(to: .init(x: 26, y: 36), controlPoint1: .init(x: 24, y: 52), controlPoint2: .init(x: 24, y: 41))
        face.curve(to: .init(x: 43, y: 42), controlPoint1: .init(x: 29, y: 32), controlPoint2: .init(x: 40, y: 40))
        face.curve(to: .init(x: 61, y: 41), controlPoint1: .init(x: 49, y: 39), controlPoint2: .init(x: 55, y: 40))
        face.curve(to: .init(x: 77, y: 31), controlPoint1: .init(x: 66, y: 37), controlPoint2: .init(x: 73, y: 30))
        face.curve(to: .init(x: 81, y: 55), controlPoint1: .init(x: 81, y: 30), controlPoint2: .init(x: 81, y: 48))
        face.curve(to: .init(x: 57, y: 84), controlPoint1: .init(x: 94, y: 72), controlPoint2: .init(x: 78, y: 84))
        face.curve(to: .init(x: 26, y: 62), controlPoint1: .init(x: 35, y: 87), controlPoint2: .init(x: 18, y: 78))
        face.close(); color(0xF6BA7D).setFill(); face.fill()
        func triangle(_ a: NSPoint, _ b: NSPoint, _ c: NSPoint, _ fill: Int) {
            let path = NSBezierPath(); path.move(to: a); path.line(to: b); path.line(to: c); path.close()
            color(fill).setFill(); path.fill()
        }
        triangle(.init(x: 28, y: 40), .init(x: 38, y: 45), .init(x: 29, y: 51), 0xE69378)
        triangle(.init(x: 74, y: 36), .init(x: 76, y: 49), .init(x: 66, y: 44), 0xE69378)
        triangle(.init(x: 44, y: 42), .init(x: 51, y: 41), .init(x: 49, y: 51), 0xCA8555)
        triangle(.init(x: 54, y: 41), .init(x: 60, y: 42), .init(x: 56, y: 49), 0xCA8555)
        oval(32, 66, 11, 5, 0xE9987E); oval(68, 63, 10, 5, 0xE9987E)
        oval(40, 57, 4.5, 6, 0x4E3D35); oval(65, 55, 4.5, 6, 0x4E3D35)
        oval(44, 63, 22, 13, 0xFFDCAD)
        triangle(.init(x: 51, y: 63), .init(x: 58, y: 62), .init(x: 55, y: 67), 0x695042)
        let smile = NSBezierPath(); smile.move(to: .init(x: 50, y: 68))
        smile.curve(to: .init(x: 55, y: 67), controlPoint1: .init(x: 52, y: 71), controlPoint2: .init(x: 54, y: 69))
        smile.curve(to: .init(x: 60, y: 67), controlPoint1: .init(x: 57, y: 69), controlPoint2: .init(x: 59, y: 69))
        smile.lineWidth = 1.2; smile.lineCapStyle = .round; color(0x695042).setStroke(); smile.stroke()
        triangle(.init(x: 35, y: 81), .init(x: 76, y: 79), .init(x: 54, y: 98), 0x548978)
        triangle(.init(x: 59, y: 82), .init(x: 75, y: 79), .init(x: 71, y: 89), 0x336C60)
        NSGraphicsContext.restoreGraphicsState()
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
        } else { pet() }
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
        let radius = min(23 * scale, 30)
        let card = NSBezierPath(roundedRect: bounds.insetBy(dx: 1.5, dy: 1.5), xRadius: radius, yRadius: radius)
        color(0xFFFBF3).setFill(); card.fill(); color(0xDCCFB9).setStroke(); card.lineWidth = 1; card.stroke()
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
        color(0xE6EEE3).setFill(); tag.fill(); oval(badgeX + 8, 25.5, 4, 4, 0x5D826D)
        text(status, NSRect(x: badgeX+16, y: 20.5, width: badgeWidth-20, height: 15), 10, .medium, 0x466250)
        text(earnings, NSRect(x: 108, y: 39, width: artWidth-124, height: 37), 27, .semibold, 0x343E35, digits: true)
        color(0xE6DECF).setFill(); NSBezierPath(rect: NSRect(x: 109, y: 79, width: artWidth-126, height: 1)).fill()
        let clock = NSBezierPath(ovalIn: NSRect(x: 110, y: 91.5, width: 10, height: 10)); clock.lineWidth = 1.2
        color(0x817160).setStroke(); clock.stroke()
        let hands = NSBezierPath(); hands.move(to: .init(x: 115, y: 94)); hands.line(to: .init(x: 115, y: 97)); hands.line(to: .init(x: 117.5, y: 98)); hands.lineWidth = 1.1; hands.stroke()
        text(countdown, NSRect(x: 126, y: 88, width: artWidth-140, height: 19), 12, .medium, 0x635949, digits: true)
        for row in 0..<3 {
            let r = chipRect(row), n = count(row)
            NSGraphicsContext.saveGraphicsState()
            NSBezierPath(roundedRect: r, xRadius: 10, yRadius: 10).addClip()
            color(0xF2EFE3).setFill(); NSBezierPath(rect: r).fill()
            color(n == 5 ? 0xB5D2AC : 0xD5E3CF).setFill()
            NSBezierPath(rect: NSRect(x: r.minX, y: r.minY, width: r.width * CGFloat(n) / 5, height: r.height)).fill()
            NSGraphicsContext.restoreGraphicsState()
        }
    }
}
