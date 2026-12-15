import AppKit

/// Frosted backing behind the card: Liquid Glass on macOS 26, a blurred panel on older systems.
final class GlassBackdrop: NSView {
    private let pet: PetView
    private let effect: NSView
    private var radius: CGFloat = -1

    init(pet: PetView) {
        self.pet = pet
        var made: NSView?
        #if compiler(>=6.2)
        if #available(macOS 26.0, *) { made = NSGlassEffectView() }
        #endif
        if made == nil {
            let blur = NSVisualEffectView()
            blur.material = .popover; blur.blendingMode = .behindWindow; blur.state = .active
            made = blur
        }
        effect = made!
        super.init(frame: pet.frame)
        // The card's text is dark, so the glass stays light in Dark Mode too.
        appearance = NSAppearance(named: .aqua)
        addSubview(effect)
        pet.frame = bounds; pet.autoresizingMask = [.width, .height]
        pet.glass = true
        addSubview(pet)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    override func setFrameSize(_ newSize: NSSize) {
        super.setFrameSize(newSize)
        needsLayout = true
    }

    override func layout() {
        super.layout()
        effect.isHidden = pet.collapsed
        effect.frame = bounds.insetBy(dx: 1.5, dy: 1.5)
        let r = pet.cardRadius
        guard r != radius else { return }
        radius = r
        #if compiler(>=6.2)
        if #available(macOS 26.0, *), let glass = effect as? NSGlassEffectView { glass.cornerRadius = r; return }
        #endif
        guard let blur = effect as? NSVisualEffectView else { return }
        let side = r * 2 + 1
        let mask = NSImage(size: NSSize(width: side, height: side), flipped: false) { rect in
            NSColor.black.setFill(); NSBezierPath(roundedRect: rect, xRadius: r, yRadius: r).fill(); return true
        }
        mask.capInsets = NSEdgeInsets(top: r, left: r, bottom: r, right: r); mask.resizingMode = .stretch
        blur.maskImage = mask
    }
}
