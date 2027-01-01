import AppKit

/// Built-in avatars on the same 86-point circle.
/// Coordinates are top-left based: the circle spans (12, 18) to (98, 104).
/// An avatar is a set of action frames. A few come with the app; the rest are listed in the art repository
/// and downloaded when they are first needed.
struct Avatar: Equatable {
    let rawValue: String
    private init(id: String) { rawValue = id }
    /// Nil for a name that is neither built in nor in the downloaded list.
    init?(rawValue: String) {
        guard Self.allCases.contains(where: { $0.rawValue == rawValue }) else { return nil }
        self.rawValue = rawValue
    }
    static let cat = Avatar(id: "cat")
    static let shiba = Avatar(id: "shiba")
    static let panda = Avatar(id: "panda")
    static let rabbit = Avatar(id: "rabbit")
    static let bear = Avatar(id: "bear")
    static let frog = Avatar(id: "frog")
    static let penguin = Avatar(id: "penguin")
    static let capybara = Avatar(id: "capybara")
    /// Avatars whose frames ship inside the app.
    static let bundled: [Avatar] = [.cat]
    /// Built-in avatars first, then the ones from the art repository.
    static var allCases: [Avatar] {
        bundled + AvatarStore.shared.remote.filter { info in !bundled.contains { $0.rawValue == info.id } }.map { Avatar(id: $0.id) }
    }
    private var info: AvatarInfo? { AvatarStore.shared.info(rawValue) }

    static let box = NSRect(x: 12, y: 18, width: 86, height: 86)
    static let frameRect: NSRect = {
        let unit = box.width / 200
        return NSRect(x: box.minX - 28 * unit, y: box.minY - 36 * unit, width: 256 * unit, height: 256 * unit)
    }()
    var title: String { info?.name ?? rawValue.capitalized }
    /// The name in the chosen language.
    var displayName: String { (Lang.zh ? info?.nameZh : nil) ?? L(title) }

    /// The circle colour behind the pet. The card takes its accent colours from it.
    var backdrop: Int { background }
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
        default: return info?.colour ?? 0xEDE7DC
        }
    }

    /// How long each frame of an action shows, in milliseconds.
    static let timing: [String: [Int]] = [
        "idle": [800],
        "hello": [180, 160, 170, 170, 180],
        "sleep": [260, 400, 1100, 1100, 350],
        "stretch": [170, 250, 450, 220],
        "jump": [140, 120, 160, 130, 160],
        "shake": [100, 130, 130, 130, 100],
        "toilet": [110, 110, 150, 120, 110, 110, 110, 150, 120, 110],
        "run": [110, 110, 110, 110, 110, 110, 110, 110],
        "drink": [150, 180, 260, 300, 170],
        "offwork": [110, 110, 110, 110, 110, 110, 110, 110]]

    /// Hand-drawn action frames from the app bundle, 256 pixels square with the pet standing near the bottom.
    private static var frames: [String: NSImage] = [:]
    private static var idleBoundsCache: [String: NSRect] = [:]
    // Desktop smoke fixtures run outside the app bundle; use the actual bundled artwork in their screenshots.
    static var frameDirectoryForTests: URL? { didSet { forgetFrames() } }
    /// Forget loaded pictures, after new frames have been downloaded.
    static func forgetFrames() { frames = [:]; idleBoundsCache = [:] }
    func frame(_ action: String, _ index: Int) -> NSImage? {
        let key = "\(rawValue)/\(action)/\(index)"
        if let image = Self.frames[key] { return image }
        // Frames inside the app come first, then the ones downloaded from the art repository.
        let name = String(format: "%02d", index)
        let downloaded = AvatarStore.shared.file(rawValue, "\(action)/\(name).png")
        let fixture = Self.frameDirectoryForTests?.appendingPathComponent("\(rawValue)/\(action)/\(name).png")
        guard let url = Bundle.main.url(forResource: name, withExtension: "png", subdirectory: "Frames/\(rawValue)/\(action)")
                ?? (fixture.flatMap { FileManager.default.fileExists(atPath: $0.path) ? $0 : nil })
                ?? ((action == "idle" || AvatarStore.shared.isComplete(rawValue)) && FileManager.default.fileExists(atPath: downloaded.path) ? downloaded : nil),
              let image = NSImage(contentsOf: url) else { return nil }
        Self.frames[key] = image
        return image
    }

    /// Visible pixels of the resting frame, in the sprite's top-left coordinate space.
    private var idleBounds: NSRect? {
        if let cached = Self.idleBoundsCache[rawValue] { return cached }
        guard let image = frame("idle", 0), let data = image.tiffRepresentation,
              let bitmap = NSBitmapImageRep(data: data), bitmap.pixelsWide > 0, bitmap.pixelsHigh > 0 else { return nil }
        var x0 = bitmap.pixelsWide, y0 = bitmap.pixelsHigh, x1 = -1, y1 = -1
        for y in 0..<bitmap.pixelsHigh {
            for x in 0..<bitmap.pixelsWide {
                if let pixel = bitmap.colorAt(x: x, y: y), pixel.alphaComponent > 0.30 {
                    x0 = min(x0, x); x1 = max(x1, x); y0 = min(y0, y); y1 = max(y1, y)
                }
            }
        }
        guard x1 >= x0, y1 >= y0 else { return nil }
        let sx = 256.0 / CGFloat(bitmap.pixelsWide), sy = 256.0 / CGFloat(bitmap.pixelsHigh)
        let result = NSRect(x: CGFloat(x0)*sx, y: CGFloat(y0)*sy,
                            width: CGFloat(x1-x0+1)*sx, height: CGFloat(y1-y0+1)*sy)
        Self.idleBoundsCache[rawValue] = result
        return result
    }

    /// Keep the same resting baseline as the bundled cat, without changing scale between actions.
    private var restingFrameRect: NSRect {
        var rect = Self.frameRect
        if let bounds = idleBounds {
            let unit = rect.width / 256
            rect.origin.y += (210 - bounds.maxY) * unit
            rect.origin.x += (128 - bounds.midX) * unit
        }
        return rect
    }

    /// Visible resting artwork after the shared baseline adjustment.
    var visibleRestingBounds: NSRect {
        guard let b = idleBounds else { return Self.box }
        let r = restingFrameRect, unit = r.width / 256
        return NSRect(x: r.minX + b.minX * unit, y: r.minY + b.minY * unit,
                      width: b.width * unit, height: b.height * unit)
    }

    /// Place headwear using the actual resting silhouette, with more of the glyph above the head.
    /// The rectangle stays within the mini pet's transparent frame, even for tall or narrow artwork.
    static func headwearRect(for visible: NSRect) -> NSRect {
        let size = min(30, max(20, visible.width * 0.42))
        let frame = frameRect.insetBy(dx: 1, dy: 1)
        let x = min(frame.maxX - size, max(frame.minX, visible.midX - size / 2))
        let y = min(frame.maxY - size, max(frame.minY, visible.minY - size * 0.64))
        return NSRect(x: x, y: y, width: size, height: size)
    }

    var headwearRect: NSRect { Self.headwearRect(for: visibleRestingBounds) }

    /// Custom photos keep their circular crop; the same crop is used on the desktop and wardrobe.
    static func drawPhoto(_ image: NSImage) {
        let side = min(image.size.width, image.size.height)
        guard side > 0 else { return }
        NSGraphicsContext.saveGraphicsState()
        let clip = NSBezierPath(ovalIn: box)
        clip.addClip()
        NSColor(srgbRed: 244.0 / 255, green: 229.0 / 255, blue: 204.0 / 255, alpha: 1).setFill()
        clip.fill()
        let crop = NSRect(x: (image.size.width - side) / 2, y: (image.size.height - side) / 2, width: side, height: side)
        image.draw(in: box, from: crop, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: [.interpolation: NSImageInterpolation.high.rawValue])
        NSGraphicsContext.restoreGraphicsState()
    }

    /// Desktop and wardrobe share the exact accessory geometry and emoji sizing.
    func drawHeadwear(_ icon: String, photo: Bool = false) {
        let head = photo ? Self.headwearRect(for: Self.box) : headwearRect
        var pointSize = head.width * 0.82
        var glyph = NSAttributedString(string: icon, attributes: [.font: NSFont.systemFont(ofSize: pointSize)])
        while (glyph.size().width > head.width || glyph.size().height > head.height) && pointSize > 10 {
            pointSize -= 1
            glyph = NSAttributedString(string: icon, attributes: [.font: NSFont.systemFont(ofSize: pointSize)])
        }
        let size = glyph.size()
        glyph.draw(at: NSPoint(x: head.midX - size.width / 2, y: head.midY - size.height / 2))
    }

    /// A real-size wardrobe preview, not an enlarged 28-point menu thumbnail.
    func portrait(photo: NSImage? = nil, accessory: String? = nil) -> NSImage {
        NSImage(size: NSSize(width: 108, height: 108), flipped: true) { rect in
            guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
            let source = Self.frameRect.union(photo == nil ? self.visibleRestingBounds : Self.box)
            let inset = rect.insetBy(dx: 2, dy: 2)
            let scale = min(inset.width / source.width, inset.height / source.height)
            ctx.saveGState()
            ctx.translateBy(x: inset.midX, y: inset.midY)
            ctx.scaleBy(x: scale, y: scale)
            ctx.translateBy(x: -source.midX, y: -source.midY)
            if let image = photo, image.size.width > 0, image.size.height > 0 { Self.drawPhoto(image) }
            else { self.draw() }
            if let accessory = accessory { self.drawHeadwear(accessory, photo: photo != nil) }
            ctx.restoreGState()
            return true
        }
    }

    /// These avatars have separately illustrated poses; the view animates each pose continuously.
    var usesPoseAnimation: Bool {
        ["bear", "capybara", "cinnamoroll", "frog", "panda", "penguin", "tutu", "kirby",
         "kriswu", "littleprince", "nailong", "pleasantgoat", "snorlax", "wolffy"].contains(rawValue)
    }

    /// Draws into the current flipped context. The pet may reach a little outside the circle when it jumps or waves.
    /// Without the bundled frames it falls back to the vector drawing below.
    func draw(action: String = "idle", index: Int = 0, menuBadge: Bool = false, opacity: CGFloat = 1) {
        if let image = frame(action, index) ?? frame("idle", 0) {
            image.draw(in: restingFrameRect, from: .zero, operation: .sourceOver, fraction: opacity, respectFlipped: true, hints: [.interpolation: NSImageInterpolation.high.rawValue])
            return
        }
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current?.cgContext.setAlpha(opacity)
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
        default: cat() // Keep the pet visible and clickable while its first frame downloads.
        }
        NSGraphicsContext.restoreGraphicsState()
    }

    /// Small picture for the menu.
    var thumbnail: NSImage {
        NSImage(size: NSSize(width: 28, height: 28), flipped: true) { rect in
            guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
            let bounds = self.visibleRestingBounds
            let inset = rect.insetBy(dx: 2, dy: 2)
            let factor = min(inset.width / max(1, bounds.width), inset.height / max(1, bounds.height))
            ctx.translateBy(x: inset.midX, y: inset.midY)
            ctx.scaleBy(x: factor, y: factor)
            ctx.translateBy(x: -bounds.midX, y: -bounds.midY)
            self.draw(menuBadge: true)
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

    /// Small, soft dot eye with one highlight.
    private func eye(_ x: CGFloat, _ y: CGFloat) {
        oval(x - 3, y - 3.6, 6, 7.2, 0x4A3B36)
        oval(x - 1.9, y - 2.6, 2.2, 2.2, 0xFFFFFF)
    }

    /// Tiny body peeking out under the head.
    private func torso(_ rgb: Int, _ belly: Int, _ paws: Int) {
        oval(36, 82, 38, 32, rgb)
        oval(47, 88, 16, 18, belly)
        oval(41, 91, 9, 7, paws)
        oval(60, 91, 9, 7, paws)
    }

    private func blush(_ y: CGFloat, _ rgb: Int) {
        oval(26, y, 12, 6.5, rgb)
        oval(72, y, 12, 6.5, rgb)
    }

    private func clipTo(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) {
        NSGraphicsContext.saveGraphicsState()
        NSBezierPath(ovalIn: NSRect(x: x, y: y, width: w, height: h)).addClip()
    }

    private func unclip() { NSGraphicsContext.restoreGraphicsState() }

    // MARK: Characters (soft, round, small faces set low)

    private func cat() {
        torso(0xF7B978, 0xFFE7C6, 0xFFE7C6)
        poly([(24, 44), (26, 23), (44, 34)], 0xFFC98B)
        poly([(86, 44), (84, 23), (66, 34)], 0xFFC98B)
        poly([(29, 39), (30, 29), (38, 34)], 0xF7A6A0)
        poly([(81, 39), (80, 29), (72, 34)], 0xF7A6A0)
        oval(15, 30, 80, 62, 0xFFC98B)
        oval(49, 31, 3, 8, 0xE9A45F)
        oval(53.5, 30.5, 3, 10, 0xE9A45F)
        oval(58, 31, 3, 8, 0xE9A45F)
        eye(41, 66)
        eye(69, 66)
        blush(70, 0xF9A8A0)
        oval(53, 68.5, 4, 2.8, 0xE8857C)
        smile(52.6, 72, 5, 0x7A5A4E)
        smile(57.4, 72, 5, 0x7A5A4E)
    }

    private func shiba() {
        torso(0xE9A65C, 0xFFF6E6, 0xFFF6E6)
        poly([(24, 44), (26, 23), (44, 34)], 0xE9A65C)
        poly([(86, 44), (84, 23), (66, 34)], 0xE9A65C)
        poly([(29, 39), (30, 29), (38, 34)], 0xFFF6E6)
        poly([(81, 39), (80, 29), (72, 34)], 0xFFF6E6)
        oval(15, 30, 80, 62, 0xF2B36B)
        clipTo(15, 30, 80, 62)
        oval(8, 62, 46, 40, 0xFFF6E6)
        oval(56, 62, 46, 40, 0xFFF6E6)
        oval(35, 60, 40, 40, 0xFFF6E6)
        unclip()
        oval(37, 54, 6, 3.5, 0xFFF6E6, -12)
        oval(67, 54, 6, 3.5, 0xFFF6E6, 12)
        eye(41, 66)
        eye(69, 66)
        blush(71, 0xF7B5A5)
        oval(52.5, 75, 5, 5.5, 0xF08E88)
        oval(51.5, 69, 7, 4.6, 0x4A3B36)
        smile(52, 74.5, 6, 0x4A3B36)
        smile(58, 74.5, 6, 0x4A3B36)
    }

    private func panda() {
        torso(0x4A4A52, 0xFFFFFF, 0x4A4A52)
        oval(17, 24, 22, 22, 0x4A4A52)
        oval(71, 24, 22, 22, 0x4A4A52)
        oval(15, 30, 80, 62, 0xFFFFFF)
        oval(32, 58, 15, 17, 0x4A4A52, 20)
        oval(63, 58, 15, 17, 0x4A4A52, -20)
        oval(38, 63, 4.5, 4.5, 0xFFFFFF)
        oval(67.5, 63, 4.5, 4.5, 0xFFFFFF)
        blush(74, 0xFBC4C4)
        oval(52, 70, 6, 4, 0x4A4A52)
        smile(52.2, 75, 5.6, 0x4A4A52)
        smile(57.8, 75, 5.6, 0x4A4A52)
    }

    private func rabbit() {
        torso(0xF3E9E6, 0xFFFFFF, 0xFFFFFF)
        oval(32, 6, 15, 40, 0xFFFFFF, -8)
        oval(63, 6, 15, 40, 0xFFFFFF, 8)
        oval(36, 12, 7, 28, 0xF9C0C8, -8)
        oval(67, 12, 7, 28, 0xF9C0C8, 8)
        oval(15, 34, 80, 58, 0xFFFFFF)
        eye(41, 66)
        eye(69, 66)
        blush(70, 0xF9C0C8)
        oval(53, 69, 4, 2.8, 0xF08E88)
        smile(52.6, 72.5, 5, 0x7A5A4E)
        smile(57.4, 72.5, 5, 0x7A5A4E)
    }

    private func bear() {
        torso(0xB98556, 0xEBCBA4, 0xEBCBA4)
        oval(17, 24, 22, 22, 0xB98556)
        oval(71, 24, 22, 22, 0xB98556)
        oval(22, 29, 12, 12, 0xEBCBA4)
        oval(76, 29, 12, 12, 0xEBCBA4)
        oval(15, 30, 80, 62, 0xC99A6B)
        oval(44, 65, 22, 17, 0xF5E0C3)
        eye(40, 65)
        eye(70, 65)
        blush(70, 0xEFA58E)
        oval(51.5, 67, 7, 4.8, 0x5A4034)
        smile(52.2, 75, 5.6, 0x5A4034)
        smile(57.8, 75, 5.6, 0x5A4034)
    }

    private func frog() {
        torso(0x7FBF66, 0xEAF6CF, 0xEAF6CF)
        oval(22, 24, 26, 26, 0x97D27E)
        oval(62, 24, 26, 26, 0x97D27E)
        oval(15, 36, 80, 56, 0x97D27E)
        oval(26.5, 28, 17, 17, 0xFFFFFF)
        oval(66.5, 28, 17, 17, 0xFFFFFF)
        oval(32, 33, 6.5, 7.5, 0x3F4A44)
        oval(72, 33, 6.5, 7.5, 0x3F4A44)
        oval(33, 34, 2.2, 2.2, 0xFFFFFF)
        oval(73, 34, 2.2, 2.2, 0xFFFFFF)
        smile(55, 67, 16, 0x4F7A40)
        blush(67, 0xF7B5A5)
    }

    private func penguin() {
        torso(0x55678A, 0xFFFFFF, 0xF7B04A)
        oval(15, 28, 80, 64, 0x55678A)
        clipTo(15, 28, 80, 64)
        oval(19, 50, 38, 44, 0xFFFFFF)
        oval(53, 50, 38, 44, 0xFFFFFF)
        oval(30, 66, 50, 34, 0xFFFFFF)
        unclip()
        eye(41, 67)
        eye(69, 67)
        blush(71, 0xFBC4C4)
        oval(51, 69.5, 8, 5, 0xF7B04A)
    }

    private func capybara() {
        torso(0xB58A5E, 0xC9A075, 0xC9A075)
        oval(22, 30, 12, 12, 0x9A7048)
        oval(76, 30, 12, 12, 0x9A7048)
        oval(15, 31, 80, 61, 0xC9A075)
        oval(39, 64, 32, 22, 0xB58A5E)
        smile(40, 62, 7, 0x5A4034)
        smile(70, 62, 7, 0x5A4034)
        oval(49, 69, 3.2, 4, 0x6B4A33)
        oval(57.8, 69, 3.2, 4, 0x6B4A33)
        smile(52.2, 78, 5.6, 0x6B4A33)
        smile(57.8, 78, 5.6, 0x6B4A33)
        blush(67, 0xEFA58E)
        oval(47.5, 20, 15, 13.5, 0xF7B04A)
        oval(55, 17.5, 9, 4, 0x7FBF66, -20)
    }
}
