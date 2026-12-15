import AppKit
import ImageIO
import ServiceManagement
import UniformTypeIdentifiers

final class PetWindow: NSPanel {
    override var canBecomeKey: Bool { true }
}

final class App: NSObject, NSApplicationDelegate {
    let prefs = UserDefaults.standard
    let pet = PetView(frame: NSRect(origin: .zero, size: PetView.preferredSize))
    let activity = ActivityLog()
    let moyu = MoyuWindow()
    var statusItem: NSStatusItem!
    var window: PetWindow!
    var timer: Timer?
    /// Last expanded position and the avatar spot it came from, so minimizing returns there.
    var parked: (card: NSRect, avatar: NSRect)?
    let currency = NumberFormatter()
    let avatarFile = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        .appendingPathComponent("AvatarWorkPet/avatar.png")

    func applicationDidFinishLaunching(_ note: Notification) {
        // A newly opened copy replaces an older one, so an update never leaves two pets.
        if let id = Bundle.main.bundleIdentifier {
            for other in NSRunningApplication.runningApplications(withBundleIdentifier: id) where other != .current { other.terminate() }
        }
        prefs.register(defaults: ["rate": 25.0, "start": 9 * 60, "end": 17 * 60,
                                  "cardWidth": Double(PetView.preferredSize.width), "cardHeight": Double(PetView.preferredSize.height)])
        currency.numberStyle = .currency
        window = PetWindow(contentRect: pet.bounds, styleMask: [.borderless, .nonactivatingPanel, .resizable], backing: .buffered, defer: false)
        pet.collapsed = prefs.bool(forKey: "collapsed")
        applySizeLimits()
        window.title = "Avatar Work Pet"
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = true
        window.level = .floating
        window.hidesOnDeactivate = false
        window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        window.contentView = pet
        window.center()
        // V3 is the compact card. Keep the old position, but not the old, taller size.
        if prefs.string(forKey: "NSWindow Frame WorkPetPositionV3") == nil, window.setFrameUsingName("WorkPetPositionV2") {
            window.setFrame(resized(window.frame, to: PetView.preferredSize), display: false)
        }
        _ = window.setFrameAutosaveName("WorkPetPositionV3")
        if pet.collapsed { window.setFrame(resized(window.frame, to: PetView.avatarFrame(in: cardSize).size), display: false) }
        keepOnScreen()
        NotificationCenter.default.addObserver(self, selector: #selector(keepOnScreen), name: NSApplication.didChangeScreenParametersNotification, object: nil)
        pet.onRecord = { [weak self] index in
            guard let self = self else { return }
            self.activity.record(index); self.refresh()
        }
        pet.onUndo = { [weak self] index in self?.activity.undo(index); self?.refresh() }
        pet.onToggle = { [weak self] in self?.toggleCollapsed() }
        pet.menu = makeMenu()
        moyu.onChange = { [weak self] in self?.refresh() }
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        statusItem.button?.image = NSImage(systemSymbolName: "pawprint.fill", accessibilityDescription: "Avatar Work Pet")
        statusItem.button?.toolTip = "Avatar Work Pet — salary, activities and window controls"
        statusItem.menu = makeMenu()
        if FileManager.default.fileExists(atPath: avatarFile.path) { pet.avatar = NSImage(contentsOf: avatarFile) }
        refresh()
        let firstLaunch = !prefs.bool(forKey: "welcomed") && prefs.object(forKey: "NSWindow Frame WorkPetPositionV3") == nil
        if firstLaunch, let area = NSScreen.main?.visibleFrame {
            window.setFrameOrigin(NSPoint(x: area.maxX - window.frame.width - 24, y: area.maxY - window.frame.height - 24))
        }
        window.orderFrontRegardless()
        if firstLaunch { DispatchQueue.main.async { [weak self] in self?.welcome() } }
        prefs.set(true, forKey: "welcomed")
        let clock = Timer(timeInterval: 1, repeats: true) { [weak self] _ in self?.refresh() }
        RunLoop.main.add(clock, forMode: .common)
        timer = clock
    }

    func makeMenu() -> NSMenu {
        let menu = NSMenu(); menu.delegate = self
        menu.addItem(withTitle: "Hide Pet", action: #selector(togglePet), keyEquivalent: "").target = self
        menu.addItem(withTitle: "Minimize to Avatar", action: #selector(toggleCollapsed), keyEquivalent: "").target = self
        menu.addItem(withTitle: "Restore Default Size", action: #selector(defaultSize), keyEquivalent: "").target = self
        menu.addItem(withTitle: "Hide Earnings", action: #selector(toggleEarnings), keyEquivalent: "").target = self
        menu.addItem(withTitle: "Salary Dashboard…", action: #selector(openMoyu), keyEquivalent: "").target = self
        menu.addItem(.separator())
        let undo = NSMenu()
        for (index, label) in ["Toilet visit", "Walk", "Bottle of water"].enumerated() {
            let item = undo.addItem(withTitle: label, action: #selector(undoActivity(_:)), keyEquivalent: ""); item.target = self; item.tag = index
        }
        menu.addItem(withTitle: "Undo One Today", action: nil, keyEquivalent: "").submenu = undo
        for (title, action) in [("Choose Avatar…", #selector(choose)), ("Restore Default Avatar", #selector(reset)), ("Hourly Pay & Shift…", #selector(settings))] {
            menu.addItem(withTitle: title, action: action, keyEquivalent: "").target = self
        }
        if #available(macOS 13.0, *) {
            menu.addItem(withTitle: "Start at Login", action: #selector(toggleLogin), keyEquivalent: "").target = self
        }
        menu.addItem(.separator())
        menu.addItem(withTitle: "About Avatar Work Pet", action: #selector(about), keyEquivalent: "").target = self
        menu.addItem(withTitle: "Quit Avatar Work Pet", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q").target = NSApp
        return menu
    }

    @objc func undoActivity(_ sender: NSMenuItem) { activity.undo(sender.tag); refresh() }
    @objc func togglePet() { if window.isVisible { window.orderOut(nil) } else { refresh(); window.orderFrontRegardless() } }
    @objc func toggleCollapsed() { setCollapsed(!pet.collapsed); window.orderFrontRegardless() }
    @objc func defaultSize() { setCollapsed(false); window.setContentSize(PetView.preferredSize); window.orderFrontRegardless() }
    @objc func toggleEarnings() { prefs.set(!prefs.bool(forKey: "hideEarnings"), forKey: "hideEarnings"); refresh() }
    @objc func about() { NSApp.activate(ignoringOtherApps: true); NSApp.orderFrontStandardAboutPanel(nil) }
    @objc func toggleLogin() {
        guard #available(macOS 13.0, *) else { return }
        let service = SMAppService.mainApp
        do {
            if service.status == .enabled { try service.unregister(); return }
            guard Bundle.main.bundlePath.contains("/Applications/") else {
                alert("Move Avatar Work Pet to your Applications folder first, then open it from there."); return
            }
            try service.register()
            if service.status == .requiresApproval { SMAppService.openSystemSettingsLoginItems() }
        } catch { alert(error.localizedDescription) }
    }
    @objc func openMoyu() { moyu.show() }
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool { window.orderFrontRegardless(); return true }

    /// Size of the expanded card, remembered while only the avatar is showing.
    var cardSize: NSSize {
        NSSize(width: max(PetView.minimumSize.width, CGFloat(prefs.double(forKey: "cardWidth"))),
               height: max(PetView.minimumSize.height, CGFloat(prefs.double(forKey: "cardHeight"))))
    }

    /// Same top-left corner, different size.
    func resized(_ frame: NSRect, to size: NSSize) -> NSRect {
        NSRect(x: frame.minX, y: frame.maxY - size.height, width: size.width, height: size.height)
    }

    func applySizeLimits() {
        let fixed = PetView.avatarFrame(in: cardSize).size
        let unlimited = NSSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude)
        window.contentMinSize = pet.collapsed ? fixed : PetView.minimumSize
        window.contentMaxSize = pet.collapsed ? fixed : unlimited
    }

    func setCollapsed(_ collapse: Bool) {
        guard collapse != pet.collapsed else { return }
        let old = window.frame
        var target: NSRect
        if collapse {
            prefs.set(Double(old.width), forKey: "cardWidth"); prefs.set(Double(old.height), forKey: "cardHeight")
            let box = PetView.avatarFrame(in: old.size)
            target = NSRect(x: old.minX + box.minX, y: old.maxY - box.maxY, width: box.width, height: box.height)
            if let parked = parked, parked.card == old { target = parked.avatar }
        } else {
            let size = cardSize, box = PetView.avatarFrame(in: size)
            target = NSRect(x: old.minX - box.minX, y: old.maxY + box.minY - size.height, width: size.width, height: size.height)
            // An avatar parked at a screen edge must still open into a fully visible card.
            if let screen = (window.screen ?? NSScreen.main)?.visibleFrame {
                target.origin.x = max(screen.minX, min(target.minX, screen.maxX - size.width))
                target.origin.y = min(screen.maxY - size.height, max(target.minY, screen.minY))
            }
        }
        pet.collapsed = collapse
        prefs.set(collapse, forKey: "collapsed")
        applySizeLimits()
        window.setFrame(target, display: true)
        window.invalidateShadow()
        parked = collapse ? nil : (card: window.frame, avatar: old)
    }

    func refresh() {
        let counts = activity.counts(); if counts != pet.counts { pet.counts = counts }
        moyu.refresh()
        let hidden = prefs.bool(forKey: "hideEarnings")
        if let s = moyu.snapshot {
            pet.earnings = hidden ? "••••••" : String(format: "S$%.2f", s.earned)
            pet.status = s.status; pet.progress = s.progress
            pet.countdown = countdown(s.status, toEnd: s.remaining, shift: moyu.shiftSeconds)
            return
        }
        let s = Shift.snapshot(now: Date(), start: prefs.integer(forKey: "start"), end: prefs.integer(forKey: "end"), rate: prefs.double(forKey: "rate"))
        pet.earnings = hidden ? "••••••" : currency.string(from: NSNumber(value: s.earnings)) ?? "—"
        pet.countdown = countdown(s.status, toEnd: s.seconds, shift: hourlyShiftSeconds)
        pet.status = s.status
        pet.progress = s.status == "Before shift" ? 0 : min(1, max(0, 1 - Double(s.seconds) / Double(max(1, hourlyShiftSeconds))))
    }

    /// Scheduled length of the hourly shift; an earlier end means it runs overnight.
    var hourlyShiftSeconds: Int { (prefs.integer(forKey: "end") - prefs.integer(forKey: "start") + 1440) % 1440 * 60 }

    func countdown(_ status: String, toEnd: Int, shift: Int) -> String {
        if status == "Weekend" || status == "Public holiday" { return "Enjoy your day off" }
        if toEnd <= 0 { return "Done for today" }
        let early = status == "Before shift", t = early ? max(0, toEnd - shift) : toEnd
        return String(format: early ? "Shift starts in %02d:%02d:%02d" : "Shift ends in %02d:%02d:%02d", t / 3600, t / 60 % 60, t % 60)
    }

    /// Brings the pet back when the display it was on is unplugged.
    @objc func keepOnScreen() {
        let visible = NSScreen.screens.contains {
            let part = $0.visibleFrame.intersection(window.frame); return part.width >= 60 && part.height >= 30
        }
        if !visible { window.center() }
    }

    func welcome() {
        NSApp.activate(ignoringOtherApps: true)
        let a = NSAlert(); a.messageText = "Meet your work pet"
        a.informativeText = "How are you paid? The pet uses this to show what you have earned today. It stays on this Mac.\n\nClick the cat to minimize it. Right-click it, or click the paw in the menu bar, for everything else."
        a.addButton(withTitle: "Monthly (SGD)…"); a.addButton(withTitle: "Hourly…"); a.addButton(withTitle: "Later")
        a.window.level = .modalPanel
        switch a.runModal() {
        case .alertFirstButtonReturn: moyu.show()
        case .alertSecondButtonReturn: settings()
        default: break
        }
    }

    func alert(_ message: String) {
        let a = NSAlert(); a.messageText = message; a.window.level = .modalPanel; a.runModal()
    }

    @objc func choose() {
        NSApp.activate(ignoringOtherApps: true)
        let p = NSOpenPanel(); p.allowedContentTypes = [.png, .jpeg]; p.level = .modalPanel
        guard p.runModal() == .OK, let url = p.url else { return }
        guard let src = CGImageSourceCreateWithURL(url as CFURL, nil), let type = CGImageSourceGetType(src),
              [UTType.png.identifier, UTType.jpeg.identifier].contains(type as String),
              let image = CGImageSourceCreateThumbnailAtIndex(src, 0, [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceCreateThumbnailWithTransform: true, kCGImageSourceThumbnailMaxPixelSize: 512] as CFDictionary),
              let png = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:]) else { alert("Choose a readable PNG or JPEG image."); return }
        do {
            try FileManager.default.createDirectory(at: avatarFile.deletingLastPathComponent(), withIntermediateDirectories: true)
            try png.write(to: avatarFile, options: .atomic)
            pet.avatar = NSImage(cgImage: image, size: .zero)
        } catch { alert(error.localizedDescription) }
    }

    @objc func reset() {
        do {
            if FileManager.default.fileExists(atPath: avatarFile.path) { try FileManager.default.removeItem(at: avatarFile) }
            pet.avatar = nil
        } catch { alert(error.localizedDescription) }
    }

    @objc func settings() {
        NSApp.activate(ignoringOtherApps: true)
        let cal = Calendar.current
        func picker(_ key: String) -> NSDatePicker {
            let p = NSDatePicker(); p.datePickerStyle = .textFieldAndStepper; p.datePickerElements = .hourMinute
            let m = prefs.integer(forKey: key)
            p.dateValue = cal.date(from: DateComponents(year: 2001, month: 1, day: 15, hour: m / 60, minute: m % 60)) ?? Date()
            return p
        }
        let fmt = NumberFormatter(); fmt.numberStyle = .decimal; fmt.usesGroupingSeparator = false; fmt.maximumFractionDigits = 2
        let pay = NSTextField(string: fmt.string(from: NSNumber(value: prefs.double(forKey: "rate"))) ?? "25")
        let start = picker("start"), end = picker("end")
        let grid = NSGridView(views: [[NSTextField(labelWithString: "Hourly pay (\(currency.currencyCode ?? "local"))"), pay], [NSTextField(labelWithString: "Shift starts"), start], [NSTextField(labelWithString: "Shift ends"), end]])
        grid.rowSpacing = 8; grid.columnSpacing = 16; grid.frame.size = grid.fittingSize
        let a = NSAlert(); a.messageText = "Pay & Shift"; a.informativeText = "Your shift repeats daily in local time. An earlier end time means the shift runs overnight."; a.accessoryView = grid
        a.addButton(withTitle: "Save"); a.addButton(withTitle: "Cancel"); a.window.initialFirstResponder = pay; a.window.level = .modalPanel
        func minute(_ p: NSDatePicker) -> Int { cal.component(.hour, from: p.dateValue) * 60 + cal.component(.minute, from: p.dateValue) }
        while a.runModal() == .alertFirstButtonReturn {
            let raw = pay.stringValue.trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: fmt.decimalSeparator ?? ".", with: ".")
            guard raw.range(of: #"^[0-9]+(?:\.[0-9]{1,2})?$"#, options: .regularExpression) != nil, let rate = Double(raw), rate <= 1_000_000 else { a.informativeText = "Enter an hourly pay from 0 to 1,000,000, with up to two decimal places."; continue }
            guard minute(start) != minute(end) else { a.informativeText = "Choose different start and end times."; continue }
            prefs.set(rate, forKey: "rate"); prefs.set(minute(start), forKey: "start"); prefs.set(minute(end), forKey: "end"); refresh(); return
        }
    }
}

extension App: NSMenuDelegate, NSMenuItemValidation {
    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.items.first(where: { $0.action == #selector(togglePet) })?.title = window.isVisible ? "Hide Pet" : "Show Pet"
        menu.items.first(where: { $0.action == #selector(toggleCollapsed) })?.title = pet.collapsed ? "Expand Card" : "Minimize to Avatar"
        if #available(macOS 13.0, *) {
            menu.items.first(where: { $0.action == #selector(toggleLogin) })?.state = SMAppService.mainApp.status == .enabled ? .on : .off
        }
        menu.items.first(where: { $0.action == #selector(toggleEarnings) })?.title = prefs.bool(forKey: "hideEarnings") ? "Show Earnings" : "Hide Earnings"
    }
    func validateMenuItem(_ item: NSMenuItem) -> Bool {
        if item.action == #selector(settings) { return !moyu.active }
        return item.action != #selector(undoActivity(_:)) || activity.counts()[item.tag] > 0
    }
}

let app = NSApplication.shared
let delegate = App()
app.setActivationPolicy(.accessory)
app.delegate = delegate
app.run()
