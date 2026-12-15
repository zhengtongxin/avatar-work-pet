import AppKit

/// A single, draggable desktop companion. All coordinates are in a 300 × 122 artboard.
final class PetView: NSView {
    var avatar: NSImage? { didSet { needsDisplay = true } }
    var earnings = "$0.00" { didSet { refresh() } }
    var countdown = "Shift ends in --:--:--" { didSet { refresh() } }
    var status = "On shift" { didSet { refresh() } }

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
        toolTip = "Drag to move. Right-click for options."
        setAccessibilityElement(true)
        setAccessibilityRole(.group)
        refresh()
    }

    private func refresh() {
        setAccessibilityLabel("\(status). Earned today: \(earnings). \(countdown)")
        needsDisplay = true
    }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func mouseDown(with event: NSEvent) {
        if event.modifierFlags.contains(.control), let menu = menu {
            NSMenu.popUpContextMenu(menu, with: event, for: self)
        } else {
            window?.performDrag(with: event)
        }
    }

    override func rightMouseDown(with event: NSEvent) {
        if let menu = menu { NSMenu.popUpContextMenu(menu, with: event, for: self) }
    }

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

    override func draw(_ dirtyRect: NSRect) {
        guard let ctx = NSGraphicsContext.current?.cgContext else { return }
        ctx.saveGState(); defer { ctx.restoreGState() }
        ctx.scaleBy(x: bounds.width / 300, y: bounds.height / 122)
        let card = NSBezierPath(roundedRect: NSRect(x: 2.5, y: 2.5, width: 295, height: 117), xRadius: 23, yRadius: 23)
        color(0xFFFBF3).setFill(); card.fill(); color(0xDCCFB9).setStroke(); card.lineWidth = 1; card.stroke()
        if let image = avatar, image.size.width > 0, image.size.height > 0 {
            NSGraphicsContext.saveGraphicsState()
            let box = NSRect(x: 12, y: 18, width: 86, height: 86)
            let clip = NSBezierPath(ovalIn: box); clip.addClip(); color(0xF4E5CC).setFill(); clip.fill()
            let side = min(image.size.width, image.size.height)
            let crop = NSRect(x: (image.size.width-side)/2, y: (image.size.height-side)/2, width: side, height: side)
            image.draw(in: box, from: crop, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
            NSGraphicsContext.restoreGraphicsState()
        } else { pet() }
        text("Earned today", NSRect(x: 109, y: 22, width: 72, height: 17), 11, .semibold, 0x726958)
        let badgeWidth = min(102, max(44, (status as NSString).size(withAttributes: [.font: NSFont.systemFont(ofSize: 10, weight: .medium)]).width + 25))
        let badgeX = 284 - badgeWidth
        let tag = NSBezierPath(roundedRect: NSRect(x: badgeX, y: 18, width: badgeWidth, height: 19), xRadius: 9.5, yRadius: 9.5)
        color(0xE6EEE3).setFill(); tag.fill(); oval(badgeX + 8, 25.5, 4, 4, 0x5D826D)
        text(status, NSRect(x: badgeX+16, y: 20.5, width: badgeWidth-20, height: 15), 10, .medium, 0x466250)
        text(earnings, NSRect(x: 108, y: 39, width: 175, height: 37), 27, .semibold, 0x343E35, digits: true)
        color(0xE6DECF).setFill(); NSBezierPath(rect: NSRect(x: 109, y: 79, width: 174, height: 1)).fill()
        let clock = NSBezierPath(ovalIn: NSRect(x: 110, y: 91.5, width: 10, height: 10)); clock.lineWidth = 1.2
        color(0x817160).setStroke(); clock.stroke()
        let hands = NSBezierPath(); hands.move(to: .init(x: 115, y: 94)); hands.line(to: .init(x: 115, y: 97)); hands.line(to: .init(x: 117.5, y: 98)); hands.lineWidth = 1.1; hands.stroke()
        text(countdown, NSRect(x: 126, y: 88, width: 159, height: 19), 12, .medium, 0x635949, digits: true)
    }
}
