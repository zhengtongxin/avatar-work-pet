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

    private func eye(_ x: CGFloat, _ y: CGFloat) {
        oval(x - 2.8, y - 3.5, 5.6, 7, 0x3B302B)
        oval(x - 1.4, y - 2.4, 2, 2, 0xFFFFFF)
    }

    // MARK: Characters

    private func cat() {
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
    }

    private func shiba() {
        oval(29, 84, 52, 42, 0xDB9A55)
        oval(41, 88, 28, 32, 0xFFF3E0)
        oval(34, 81, 42, 12, 0xC9524A)
        oval(52, 88, 6, 6, 0xF2C14E)
        poly([(29, 52), (31, 28), (47, 40)], 0xDB9A55)
        poly([(81, 52), (79, 28), (63, 40)], 0xDB9A55)
        poly([(33, 46), (34, 35), (42, 41)], 0xF6D3AF)
        poly([(77, 46), (76, 35), (68, 41)], 0xF6D3AF)
        oval(23, 34, 64, 54, 0xE8A862)
        oval(26, 60, 28, 26, 0xFFF3E0)
        oval(56, 60, 28, 26, 0xFFF3E0)
        oval(39, 59, 32, 28, 0xFFF3E0)
        oval(38, 45, 8, 4.5, 0xFFF3E0, -15)
        oval(64, 45, 8, 4.5, 0xFFF3E0, 15)
        eye(42, 57)
        eye(68, 57)
        oval(29, 64, 9, 5, 0xF3B49B)
        oval(72, 64, 9, 5, 0xF3B49B)
        oval(51.5, 71, 7, 8, 0xE9877E)
        oval(50.5, 63, 9, 6.5, 0x3B302B)
        smile(51, 71, 8, 0x3B302B)
        smile(59, 71, 8, 0x3B302B)
    }

    private func panda() {
        oval(26, 82, 58, 44, 0x3A3A40)
        oval(40, 90, 30, 30, 0xFFFDF8)
        oval(23, 27, 22, 22, 0x3A3A40)
        oval(65, 27, 22, 22, 0x3A3A40)
        oval(22, 33, 66, 56, 0xFFFDF8)
        oval(32, 50, 16, 20, 0x3A3A40, 25)
        oval(62, 50, 16, 20, 0x3A3A40, -25)
        oval(38, 55, 7, 8, 0xFFFFFF)
        oval(65, 55, 7, 8, 0xFFFFFF)
        oval(39.6, 56.5, 4.6, 5.6, 0x1F1F24)
        oval(65.8, 56.5, 4.6, 5.6, 0x1F1F24)
        oval(27, 70, 9, 5, 0xF6C3BE)
        oval(74, 70, 9, 5, 0xF6C3BE)
        oval(50.5, 67, 9, 5.5, 0x3A3A40)
        smile(51.5, 74, 7, 0x3A3A40)
        smile(58.5, 74, 7, 0x3A3A40)
        oval(66, 88, 18, 6, 0x6FA05A, -35)
        oval(72, 92, 16, 5, 0x8ABB70, -5)
    }

    private func rabbit() {
        oval(33, 86, 44, 36, 0xF1E6E2)
        oval(34, 19, 15, 42, 0xFFFDFB, -8)
        oval(61, 19, 15, 42, 0xFFFDFB, 8)
        oval(38, 25, 7, 30, 0xF2B5BC, -8)
        oval(65, 25, 7, 30, 0xF2B5BC, 8)
        oval(26, 46, 58, 46, 0xFFFDFB)
        eye(43, 66)
        eye(67, 66)
        oval(30, 72, 10, 5.5, 0xF7C2C6)
        oval(70, 72, 10, 5.5, 0xF7C2C6)
        oval(52, 70, 6, 4.2, 0xE9877E)
        smile(51.8, 75, 6.4, 0x6B5650)
        smile(58.2, 75, 6.4, 0x6B5650)
        poly([(44, 90), (44, 99), (54, 95)], 0x7C9CCB)
        poly([(66, 90), (66, 99), (56, 95)], 0x7C9CCB)
        oval(52, 91.5, 6, 6, 0x5F80B3)
    }

    private func bear() {
        oval(27, 84, 56, 42, 0xA9744A)
        oval(23, 29, 22, 22, 0xA9744A)
        oval(65, 29, 22, 22, 0xA9744A)
        oval(28, 34, 12, 12, 0xE0B184)
        oval(70, 34, 12, 12, 0xE0B184)
        oval(32, 82, 46, 12, 0x4F86A6)
        oval(62, 86, 10, 20, 0x417492, -12)
        oval(22, 34, 66, 55, 0xBD875A)
        oval(40, 60, 30, 23, 0xF3D8B5)
        eye(40, 58)
        eye(70, 58)
        oval(28, 65, 9, 5, 0xE39A7C)
        oval(73, 65, 9, 5, 0xE39A7C)
        oval(50, 62, 10, 7, 0x4A332A)
        smile(51.5, 72, 7, 0x4A332A)
        smile(58.5, 72, 7, 0x4A332A)
    }

    private func frog() {
        oval(28, 82, 54, 44, 0x77B25C)
        oval(39, 88, 32, 30, 0xE4F2C4)
        oval(26, 29, 25, 25, 0x8CC870)
        oval(59, 29, 25, 25, 0x8CC870)
        oval(20, 41, 70, 48, 0x8CC870)
        oval(30, 33, 17, 17, 0xFFFFFF)
        oval(63, 33, 17, 17, 0xFFFFFF)
        oval(35, 37, 8, 9.5, 0x33403A)
        oval(67, 37, 8, 9.5, 0x33403A)
        oval(36.5, 38.5, 2.6, 2.6, 0xFFFFFF)
        oval(68.5, 38.5, 2.6, 2.6, 0xFFFFFF)
        oval(50, 58, 2.2, 2.2, 0x5B8F45)
        oval(57.8, 58, 2.2, 2.2, 0x5B8F45)
        smile(55, 66, 28, 0x4A6B3B)
        oval(27, 64, 10, 6, 0xF2AFA0)
        oval(73, 64, 10, 6, 0xF2AFA0)
    }

    private func penguin() {
        oval(25, 76, 60, 52, 0x43536E)
        oval(37, 84, 36, 40, 0xFFFDF8)
        oval(24, 28, 62, 60, 0x43536E)
        oval(29, 45, 29, 36, 0xFFFDF8)
        oval(52, 45, 29, 36, 0xFFFDF8)
        oval(36, 60, 38, 25, 0xFFFDF8)
        eye(43, 60)
        eye(67, 60)
        oval(32, 66, 9, 5.5, 0xF6B9B0)
        oval(69, 66, 9, 5.5, 0xF6B9B0)
        poly([(51, 66), (59, 66), (55, 70.5)], 0xF2A23C)
        oval(31, 83, 48, 11, 0xD9574F)
        oval(36, 87, 10, 19, 0xC24840, 10)
    }

    private func capybara() {
        oval(24, 80, 62, 48, 0xA67A50)
        oval(29, 35, 13, 13, 0x8A623F)
        oval(68, 35, 13, 13, 0x8A623F)
        oval(32.5, 38, 6, 6, 0xC79B70)
        oval(71.5, 38, 6, 6, 0xC79B70)
        oval(28, 37, 54, 46, 0xBB8E61)
        oval(26, 50, 58, 41, 0xBB8E61)
        oval(36, 62, 38, 27, 0xA2774D)
        smile(40, 55, 8, 0x4A332A)
        smile(70, 55, 8, 0x4A332A)
        oval(46, 67, 4.5, 5.5, 0x5A3F2A, 15)
        oval(59.5, 67, 4.5, 5.5, 0x5A3F2A, -15)
        smile(51.5, 78, 7, 0x5A3F2A)
        smile(58.5, 78, 7, 0x5A3F2A)
        oval(28, 63, 9, 5, 0xE0A081)
        oval(73, 63, 9, 5, 0xE0A081)
        oval(47, 24, 16, 14.5, 0xF2A23C)
        oval(51, 27, 4, 2.5, 0xF9C477, -20)
        oval(55, 20.5, 10, 4.5, 0x6FA05A, -20)
    }
}
