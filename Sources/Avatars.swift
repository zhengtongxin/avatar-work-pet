import AppKit

/// Built-in avatars, all original vector artwork on the same 86-point circle.
/// Coordinates are top-left based: the circle spans (12, 18) to (98, 104).
enum Avatar: String, CaseIterable {
    case cat, shiba, panda, rabbit, bear, frog, penguin, capybara

    static let box = NSRect(x: 12, y: 18, width: 86, height: 86)
    var title: String { rawValue.capitalized }

    private var background: Int {
        switch self {
        case .cat: return 0xF4E5CC
        case .shiba: return 0xD6E6EE
        case .panda: return 0xCFE3CF
        case .rabbit: return 0xF6D9DE
        case .bear: return 0xF3E2C4
        case .frog: return 0xFBEBBE
        case .penguin: return 0xCFE4F2
        case .capybara: return 0xDDE9D2
        }
    }

    /// Draws into the current flipped context.
    func draw() {
        NSGraphicsContext.saveGraphicsState()
        let circle = NSBezierPath(ovalIn: Self.box)
        color(background).setFill(); circle.fill(); circle.addClip()
        var shrink = AffineTransform(translationByX: 55, byY: 68)
        shrink.scale(0.88); shrink.translate(x: -55, y: -68)
        (shrink as NSAffineTransform).concat()
        switch self {
        case .cat: cat()
        case .shiba: shiba()
        case .panda: panda()
        case .rabbit: rabbit()
        case .bear: bear()
        case .frog: frog()
        case .penguin: penguin()
        case .capybara: capybara()
        }
        NSGraphicsContext.restoreGraphicsState()
    }

    /// Small picture for the menu.
    var thumbnail: NSImage {
        NSImage(size: NSSize(width: 28, height: 28), flipped: true) { rect in
            guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
            ctx.scaleBy(x: rect.width / Self.box.width, y: rect.height / Self.box.height)
            ctx.translateBy(x: -Self.box.minX, y: -Self.box.minY)
            self.draw()
            return true
        }
    }

    // MARK: Shapes

    private func color(_ rgb: Int) -> NSColor {
        NSColor(srgbRed: CGFloat((rgb >> 16) & 255) / 255, green: CGFloat((rgb >> 8) & 255) / 255,
                blue: CGFloat(rgb & 255) / 255, alpha: 1)
    }

    private func oval(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ rgb: Int, _ degrees: CGFloat = 0) {
        let path = NSBezierPath(ovalIn: NSRect(x: -w / 2, y: -h / 2, width: w, height: h))
        var move = AffineTransform(translationByX: x + w / 2, byY: y + h / 2)
        move.rotate(byDegrees: degrees)
        path.transform(using: move)
        color(rgb).setFill(); path.fill()
    }

    private func poly(_ points: [(CGFloat, CGFloat)], _ rgb: Int) {
        let path = NSBezierPath()
        for (i, p) in points.enumerated() {
            let point = NSPoint(x: p.0, y: p.1)
            if i == 0 { path.move(to: point) } else { path.line(to: point) }
        }
        path.close(); path.lineJoinStyle = .round; path.lineWidth = 3
        color(rgb).set(); path.fill(); path.stroke()
    }

    private func smile(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ rgb: Int) {
        let path = NSBezierPath(); path.move(to: NSPoint(x: x - w / 2, y: y))
        path.curve(to: NSPoint(x: x + w / 2, y: y), controlPoint1: NSPoint(x: x - w / 4, y: y + w * 0.4),
                   controlPoint2: NSPoint(x: x + w / 4, y: y + w * 0.4))
        path.lineWidth = 1.5; path.lineCapStyle = .round; color(rgb).setStroke(); path.stroke()
    }

    /// Big chibi eye with two highlights.
    private func eye(_ x: CGFloat, _ y: CGFloat) {
        oval(x - 4.6, y - 5.6, 9.2, 11.2, 0x3B302B)
        oval(x - 3.2, y - 4.4, 4.2, 4.2, 0xFFFFFF)
        oval(x + 0.8, y + 1.6, 2.1, 2.1, 0xFFFFFF)
    }

    /// Small body under the big head.
    private func torso(_ rgb: Int, _ belly: Int, _ paws: Int) {
        oval(37, 80, 36, 36, rgb)
        oval(45.5, 86, 19, 24, belly)
        oval(35, 89, 11, 9, paws)
        oval(64, 89, 11, 9, paws)
    }

    private func blush(_ y: CGFloat, _ rgb: Int) {
        oval(22.5, y, 11, 6.5, rgb)
        oval(76.5, y, 11, 6.5, rgb)
    }

    private func clipTo(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) {
        NSGraphicsContext.saveGraphicsState()
        NSBezierPath(ovalIn: NSRect(x: x, y: y, width: w, height: h)).addClip()
    }

    private func unclip() { NSGraphicsContext.restoreGraphicsState() }

    // MARK: Characters (chibi: big head, small body)

    private func cat() {
        torso(0xDA995F, 0xFFDCAD, 0xF6BA7D)
        oval(39, 81, 32, 9, 0x548978)
        oval(50, 84, 10, 11, 0x548978)
        oval(19, 20, 26, 32, 0xF6BA7D, -24)
        oval(65, 20, 26, 32, 0xF6BA7D, 24)
        oval(25, 26, 14, 19, 0xE69378, -24)
        oval(71, 26, 14, 19, 0xE69378, 24)
        oval(19, 27, 72, 64, 0xF6BA7D)
        oval(48.5, 30, 3.5, 10, 0xCA8555)
        oval(53.5, 29.5, 3.5, 12, 0xCA8555)
        oval(58.5, 30, 3.5, 10, 0xCA8555)
        eye(40, 61)
        eye(70, 61)
        blush(68, 0xE9987E)
        oval(45, 65, 20, 14, 0xFFDCAD)
        oval(52.3, 67, 5.4, 3.8, 0x695042)
        smile(52, 71.5, 6.4, 0x695042)
        smile(58, 71.5, 6.4, 0x695042)
    }

    private func shiba() {
        torso(0xDB9A55, 0xFFF3E0, 0xFFF3E0)
        oval(40, 82, 30, 6.5, 0xC9524A)
        oval(52.5, 84.5, 5.5, 5.5, 0xF2C14E)
        oval(18, 21, 24, 30, 0xDB9A55, -18)
        oval(68, 21, 24, 30, 0xDB9A55, 18)
        oval(23.5, 27, 13, 17, 0xF6D3AF, -18)
        oval(73.5, 27, 13, 17, 0xF6D3AF, 18)
        oval(19, 27, 72, 64, 0xE8A862)
        clipTo(19, 27, 72, 64)
        oval(12, 60, 42, 38, 0xFFF3E0)
        oval(56, 60, 42, 38, 0xFFF3E0)
        oval(36, 58, 38, 36, 0xFFF3E0)
        unclip()
        oval(36, 46, 8.5, 5, 0xFFF3E0, -15)
        oval(65.5, 46, 8.5, 5, 0xFFF3E0, 15)
        eye(40, 60)
        eye(70, 60)
        blush(67, 0xF3B49B)
        oval(51.5, 72, 7, 8, 0xE9877E)
        oval(50.5, 65, 9, 6.2, 0x3B302B)
        smile(51, 72.5, 8, 0x3B302B)
        smile(59, 72.5, 8, 0x3B302B)
    }

    private func panda() {
        torso(0x3A3A40, 0xFFFDF8, 0x3A3A40)
        oval(64, 86, 18, 6, 0x6FA05A, -35)
        oval(17, 23, 25, 25, 0x3A3A40)
        oval(68, 23, 25, 25, 0x3A3A40)
        oval(19, 27, 72, 64, 0xFFFDF8)
        oval(28, 50, 21, 25, 0x3A3A40, 25)
        oval(61, 50, 21, 25, 0x3A3A40, -25)
        oval(35.5, 56, 10, 12, 0xFFFFFF)
        oval(64.5, 56, 10, 12, 0xFFFFFF)
        oval(37.8, 58.6, 6, 7.6, 0x1F1F24)
        oval(66.2, 58.6, 6, 7.6, 0x1F1F24)
        oval(38.6, 59.4, 2.4, 2.4, 0xFFFFFF)
        oval(67, 59.4, 2.4, 2.4, 0xFFFFFF)
        blush(71, 0xF6C3BE)
        oval(50.5, 69, 9, 5.5, 0x3A3A40)
        smile(51.5, 76, 7, 0x3A3A40)
        smile(58.5, 76, 7, 0x3A3A40)
    }

    private func rabbit() {
        torso(0xF1E6E2, 0xFFFDFB, 0xFFFDFB)
        oval(31, 12, 16, 42, 0xFFFDFB, -10)
        oval(63, 12, 16, 42, 0xFFFDFB, 10)
        oval(35.5, 18, 7.5, 30, 0xF2B5BC, -10)
        oval(67, 18, 7.5, 30, 0xF2B5BC, 10)
        oval(19, 33, 72, 58, 0xFFFDFB)
        eye(41, 64)
        eye(69, 64)
        blush(70, 0xF7C2C6)
        oval(52, 69, 6, 4.2, 0xE9877E)
        smile(51.8, 74, 6.4, 0x6B5650)
        smile(58.2, 74, 6.4, 0x6B5650)
        oval(44, 86.5, 11, 9, 0x7C9CCB)
        oval(55, 86.5, 11, 9, 0x7C9CCB)
        oval(52, 88, 6, 6, 0x5F80B3)
    }

    private func bear() {
        torso(0xA9744A, 0xE0B184, 0xBD875A)
        oval(39, 82, 32, 8, 0x4F86A6)
        oval(60, 85, 8, 14, 0x417492, -12)
        oval(16, 24, 25, 25, 0xA9744A)
        oval(69, 24, 25, 25, 0xA9744A)
        oval(22, 30, 13, 13, 0xE0B184)
        oval(75, 30, 13, 13, 0xE0B184)
        oval(19, 27, 72, 64, 0xBD875A)
        oval(41, 62, 28, 22, 0xF3D8B5)
        eye(39, 59)
        eye(71, 59)
        blush(67, 0xE39A7C)
        oval(50, 64, 10, 7, 0x4A332A)
        smile(51.5, 74, 7, 0x4A332A)
        smile(58.5, 74, 7, 0x4A332A)
    }

    private func frog() {
        torso(0x77B25C, 0xE4F2C4, 0x8CC870)
        oval(20, 22, 30, 30, 0x8CC870)
        oval(60, 22, 30, 30, 0x8CC870)
        oval(19, 33, 72, 58, 0x8CC870)
        oval(24.5, 26, 21, 21, 0xFFFFFF)
        oval(64.5, 26, 21, 21, 0xFFFFFF)
        oval(30, 30, 11, 13.5, 0x33403A)
        oval(69, 30, 11, 13.5, 0x33403A)
        oval(31.5, 31.5, 4.4, 4.4, 0xFFFFFF)
        oval(70.5, 31.5, 4.4, 4.4, 0xFFFFFF)
        oval(51, 60, 2.2, 2.2, 0x5B8F45)
        oval(56.8, 60, 2.2, 2.2, 0x5B8F45)
        smile(55, 67, 26, 0x4A6B3B)
        blush(66, 0xF2AFA0)
    }

    private func penguin() {
        torso(0x43536E, 0xFFFDF8, 0xFFFDF8)
        oval(29, 84, 10, 15, 0x43536E, 25)
        oval(71, 84, 10, 15, 0x43536E, -25)
        oval(38, 82, 34, 8, 0xD9574F)
        oval(42, 85, 8, 14, 0xC24840, 10)
        oval(19, 26, 72, 65, 0x43536E)
        clipTo(19, 26, 72, 65)
        oval(21, 46, 36, 42, 0xFFFDF8)
        oval(53, 46, 36, 42, 0xFFFDF8)
        oval(32, 62, 46, 32, 0xFFFDF8)
        unclip()
        eye(41, 62)
        eye(69, 62)
        blush(69, 0xF6B9B0)
        oval(50, 67, 10, 6.5, 0xF2A23C)
    }

    private func capybara() {
        torso(0xA67A50, 0xBB8E61, 0xBB8E61)
        oval(22, 31, 14, 14, 0x8A623F)
        oval(74, 31, 14, 14, 0x8A623F)
        oval(25.5, 34.5, 7, 7, 0xC79B70)
        oval(77.5, 34.5, 7, 7, 0xC79B70)
        oval(19, 29, 72, 62, 0xBB8E61)
        oval(34, 62, 42, 27, 0xA2774D)
        smile(38, 56, 10, 0x4A332A)
        smile(72, 56, 10, 0x4A332A)
        oval(46, 67, 4.5, 5.5, 0x5A3F2A, 15)
        oval(59.5, 67, 4.5, 5.5, 0x5A3F2A, -15)
        smile(51.5, 79, 7, 0x5A3F2A)
        smile(58.5, 79, 7, 0x5A3F2A)
        blush(63, 0xE0A081)
        oval(47, 20, 16, 14.5, 0xF2A23C)
        oval(51, 23, 4, 2.5, 0xF9C477, -20)
        oval(55, 17, 10, 4.5, 0x6FA05A, -20)
    }
}
