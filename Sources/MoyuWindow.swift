import AppKit

/// Private, on-device salary settings and live estimates.
final class MoyuWindow: NSObject, NSTextFieldDelegate {
    var onChange: (() -> Void)?
    private let prefs: UserDefaults
    private let profileKey = "payroll.monthly.profile.v1"
    private var saved: PayrollConfig?
    var active: Bool { saved != nil }
    var shiftSeconds: Int { saved.map { ($0.end - $0.start) * 60 } ?? 0 }
    var snapshot: PayrollSnapshot? { saved.map { Payroll.snapshot($0) } }

    private var window: NSWindow?
    private let salary = NSTextField(), start = NSTextField(), end = NSTextField()
    private let lunchStart = NSTextField(), lunchEnd = NSTextField(), price = NSTextField()
    private let lunch = NSButton(checkboxWithTitle: "Exclude lunch break", target: nil, action: nil)
    private let progress = ProgressBar()
    private let earned = NSTextField(labelWithString: "—"), state = NSTextField(labelWithString: "")
    private let clock = NSTextField(labelWithString: "—")
    private let daily = NSTextField(labelWithString: "—"), hourly = NSTextField(labelWithString: "—"), second = NSTextField(labelWithString: "—")
    private let attendance = NSTextField(labelWithString: "—"), holiday = NSTextField(wrappingLabelWithString: "—")
    private let result = NSTextField(wrappingLabelWithString: ""), feedback = NSTextField(wrappingLabelWithString: "")
    private let ink = NSColor(srgbRed: 0.20, green: 0.24, blue: 0.21, alpha: 1)
    private let soft = NSColor(srgbRed: 0.42, green: 0.39, blue: 0.33, alpha: 1)
    static let green = NSColor(srgbRed: 0.30, green: 0.47, blue: 0.38, alpha: 1)

    init(defaults: UserDefaults = .standard) {
        prefs = defaults
        super.init()
        if let d = prefs.dictionary(forKey: profileKey), let pay = d["pay"] as? Double,
           let s = d["start"] as? Int, let e = d["end"] as? Int, let l = d["lunch"] as? Bool,
           let ls = d["breakStart"] as? Int, let le = d["breakEnd"] as? Int {
            let config = PayrollConfig(monthlySalary: pay, start: s, end: e, lunchEnabled: l, lunchStart: ls, lunchEnd: le)
            if config.isValid { saved = config }
        }
    }

    func show() {
        if window == nil { build() }
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
        refresh()
    }

    private func label(_ text: String, size: CGFloat = 12, weight: NSFont.Weight = .regular, muted: Bool = false) -> NSTextField {
        let v = NSTextField(labelWithString: text)
        v.font = .systemFont(ofSize: size, weight: weight)
        v.textColor = muted ? soft : ink
        return v
    }

    private func stack(_ views: [NSView], vertical: Bool = true, gap: CGFloat = 8) -> NSStackView {
        let v = NSStackView(views: views)
        v.orientation = vertical ? .vertical : .horizontal
        v.alignment = vertical ? .leading : .centerY
        v.spacing = gap
        return v
    }

    private func field(_ view: NSTextField, name: String, placeholder: String, width: CGFloat) {
        view.placeholderString = placeholder
        view.setAccessibilityLabel(name)
        view.font = .monospacedDigitSystemFont(ofSize: 14, weight: .regular)
        view.bezelStyle = .roundedBezel
        view.widthAnchor.constraint(equalToConstant: width).isActive = true
    }

    /// A translucent rounded panel that lets the glass window show through.
    private func card(_ body: NSView, width: CGFloat, radius: CGFloat = 18, pad: CGFloat = 16) -> NSBox {
        let box = NSBox()
        box.titlePosition = .noTitle; box.boxType = .custom; box.cornerRadius = radius
        box.fillColor = NSColor.white.withAlphaComponent(0.55)
        box.borderColor = NSColor.white.withAlphaComponent(0.8); box.borderWidth = 1
        let container = NSView(); box.contentView = container
        container.addSubview(body); body.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([box.widthAnchor.constraint(equalToConstant: width),
            body.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: pad),
            body.trailingAnchor.constraint(lessThanOrEqualTo: container.trailingAnchor, constant: -pad),
            body.topAnchor.constraint(equalTo: container.topAnchor, constant: pad - 2),
            body.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -(pad - 2))])
        return box
    }

    private func caption(_ text: String) -> NSTextField { label(text, size: 11, weight: .semibold, muted: true) }

    private func tile(_ value: NSTextField, _ text: String) -> NSBox {
        value.font = .monospacedDigitSystemFont(ofSize: 15, weight: .semibold); value.textColor = ink
        return card(stack([value, label(text, size: 11, muted: true)], gap: 3), width: 114, radius: 14, pad: 12)
    }

    private func build() {
        let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 700, height: 520), styleMask: [.titled, .closable, .miniaturizable, .fullSizeContentView], backing: .buffered, defer: false)
        w.title = L("Salary Dashboard"); w.isReleasedWhenClosed = false
        w.titlebarAppearsTransparent = true; w.titleVisibility = .hidden
        w.appearance = NSAppearance(named: .aqua); w.isMovableByWindowBackground = true
        let c = saved
        lunch.title = L("Exclude lunch break")
        field(salary, name: L("Monthly salary in Singapore dollars"), placeholder: L("e.g. 2000"), width: 226)
        field(start, name: L("Work start"), placeholder: "09:00", width: 92); field(end, name: L("Work end"), placeholder: "18:00", width: 92)
        field(lunchStart, name: L("Lunch start"), placeholder: "12:00", width: 92); field(lunchEnd, name: L("Lunch end"), placeholder: "13:00", width: 92)
        field(price, name: L("Purchase price in Singapore dollars"), placeholder: L("Price in SGD"), width: 140)
        if let c = c { salary.stringValue = c.monthlySalary.rounded() == c.monthlySalary ? String(Int(c.monthlySalary)) : String(c.monthlySalary) }
        func time(_ m: Int) -> String { String(format: "%02d:%02d", m / 60, m % 60) }
        start.stringValue = time(c?.start ?? 540); end.stringValue = time(c?.end ?? 1080)
        lunchStart.stringValue = time(c?.lunchStart ?? 720); lunchEnd.stringValue = time(c?.lunchEnd ?? 780)
        lunch.state = (c?.lunchEnabled ?? true) ? .on : .off
        lunch.target = self; lunch.action = #selector(toggleLunch); toggleLunch()
        price.delegate = self
        let save = NSButton(title: L("Save"), target: self, action: #selector(saveMonthly))
        save.bezelStyle = .rounded; save.controlSize = .large; save.keyEquivalent = "\r"; save.bezelColor = Self.green
        save.widthAnchor.constraint(equalToConstant: 226).isActive = true
        feedback.font = .systemFont(ofSize: 12); feedback.preferredMaxLayoutWidth = 226

        earned.font = .monospacedDigitSystemFont(ofSize: 42, weight: .bold); earned.textColor = Self.green
        state.font = .systemFont(ofSize: 12, weight: .medium); state.textColor = soft
        clock.font = .monospacedDigitSystemFont(ofSize: 13, weight: .medium); clock.textColor = ink
        progress.widthAnchor.constraint(equalToConstant: 330).isActive = true
        progress.heightAnchor.constraint(equalToConstant: 8).isActive = true
        progress.setAccessibilityLabel(L("Today's paid work progress"))
        let live = card(stack([caption(L("EARNED TODAY")), earned, progress, state, clock], gap: 8), width: 362)
        let tiles = stack([tile(daily, L("per day")), tile(hourly, L("per hour")), tile(second, L("per second"))], vertical: false, gap: 10)
        holiday.preferredMaxLayoutWidth = 330; holiday.textColor = ink; attendance.textColor = ink
        holiday.font = .systemFont(ofSize: 12); attendance.font = .systemFont(ofSize: 12)
        let month = card(stack([caption(L("THIS MONTH")), attendance, holiday], gap: 6), width: 362)
        result.font = .systemFont(ofSize: 12); result.textColor = ink; result.preferredMaxLayoutWidth = 330
        let calculator = card(stack([caption(L("HOW LONG DO I WORK FOR IT?")), price, result], gap: 8), width: 362)
        let settings = card(stack([caption(L("MY PAY")), label(L("Monthly salary (SGD)")), salary,
            label(L("Work hours (24-hour)")), stack([start, label(L("to"), muted: true), end], vertical: false),
            lunch, stack([lunchStart, label(L("to"), muted: true), lunchEnd], vertical: false), save, feedback], gap: 10), width: 258)

        let icon = NSImageView(image: NSApp.applicationIconImage)
        icon.widthAnchor.constraint(equalToConstant: 44).isActive = true; icon.heightAnchor.constraint(equalToConstant: 44).isActive = true
        let header = stack([icon, stack([label(L("Salary"), size: 24, weight: .bold), label(L("Estimates in SGD · weekdays · stays on this Mac"), size: 12, muted: true)], gap: 1)], vertical: false, gap: 12)
        let columns = stack([stack([live, tiles, month, calculator], gap: 10), settings], vertical: false, gap: 12); columns.alignment = .top
        let root = stack([header, columns], gap: 14)
        let glass = NSVisualEffectView(); glass.material = .popover; glass.blendingMode = .behindWindow; glass.state = .active
        w.contentView = glass; glass.addSubview(root); root.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([root.leadingAnchor.constraint(equalTo: glass.leadingAnchor, constant: 22), root.trailingAnchor.constraint(equalTo: glass.trailingAnchor, constant: -22),
            root.topAnchor.constraint(equalTo: glass.topAnchor, constant: 40), root.bottomAnchor.constraint(equalTo: glass.bottomAnchor, constant: -22)])
        glass.layoutSubtreeIfNeeded(); w.setContentSize(glass.fittingSize)
        w.center(); _ = w.setFrameAutosaveName("PayrollDashboardPositionV2"); w.initialFirstResponder = salary; window = w
    }

    @objc private func toggleLunch() { lunchStart.isEnabled = lunch.state == .on; lunchEnd.isEnabled = lunch.state == .on }

    private func minute(_ field: NSTextField) -> Int? {
        let parts = field.stringValue.trimmingCharacters(in: .whitespacesAndNewlines).split(separator: ":", omittingEmptySubsequences: false)
        guard parts.count == 2, (1...2).contains(parts[0].count), parts[1].count == 2,
              parts.allSatisfy({ $0.allSatisfy { ("0"..."9").contains($0) } }),
              let h = Int(parts[0]), let m = Int(parts[1]), h < 24, m < 60 else { return nil }
        return h * 60 + m
    }

    private func note(_ text: String, error: Bool = false) {
        feedback.textColor = error ? .systemRed : .secondaryLabelColor; feedback.stringValue = text
    }

    @objc private func saveMonthly() {
        guard let value = Payroll.amount(salary.stringValue), value.isFinite, value > 0 else { note(L("Enter a monthly salary greater than zero."), error: true); return }
        guard let s = minute(start), let e = minute(end), e > s else { note(L("Use HH:mm. Work must end later the same day."), error: true); return }
        let enabled = lunch.state == .on
        let ls = minute(lunchStart), le = minute(lunchEnd)
        if enabled && (ls == nil || le == nil) { note(L("Enter both lunch times as HH:mm."), error: true); return }
        let c = PayrollConfig(monthlySalary: value, start: s, end: e, lunchEnabled: enabled, lunchStart: ls ?? 720, lunchEnd: le ?? 780)
        guard c.isValid else { note(L("Check salary and times. Lunch must fit inside work hours and leave paid time."), error: true); return }
        prefs.set(["pay": value, "start": s, "end": e, "lunch": enabled, "breakStart": c.lunchStart, "breakEnd": c.lunchEnd] as [String: Any], forKey: profileKey)
        saved = c; note(L("Saved. Your pet is up to date.")); refresh(); onChange?()
    }

    /// Closes the window so it is built again in the current language.
    func reset() {
        let open = window?.isVisible == true
        window?.close(); window = nil
        if open { show() }
    }

    func refresh() {
        guard window?.isVisible == true else { return }
        let s = snapshot
        if let s = s {
            earned.stringValue = String(format: "S$%.2f", s.earned)
            state.stringValue = String(format: L("%@  ·  %d%% of today's paid time"), L(s.status), Int(s.progress * 100))
            progress.value = s.progress
            clock.stringValue = s.remaining > 0 ? String(format: L("Work ends in %02d:%02d:%02d"), s.remaining / 3600, s.remaining / 60 % 60, s.remaining % 60) : L("Done for today")
            if let c = saved, s.workdays > 0 { daily.stringValue = String(format: "S$%.2f", c.monthlySalary / Double(s.workdays)) }
            hourly.stringValue = String(format: "S$%.2f", s.hourly); second.stringValue = String(format: "S$%.4f", s.perSecond)
            attendance.stringValue = String(format: L("%d workdays this month"), s.workdays)
            holiday.stringValue = String(format: L("Next holiday: %@"), Lang.holiday(s.nextHoliday))
        } else {
            earned.stringValue = "S$ —"; state.stringValue = L("Enter your salary to get started"); progress.value = 0
            clock.stringValue = L("Your pet shows the same estimate.")
            daily.stringValue = "—"; hourly.stringValue = "—"; second.stringValue = "—"; attendance.stringValue = L("Workdays this month: —"); holiday.stringValue = L("Next holiday: —")
        }
        updatePrice(s)
    }

    func controlTextDidChange(_ obj: Notification) { updatePrice(snapshot) }

    private func updatePrice(_ s: PayrollSnapshot?) {
        guard let s = s else { result.stringValue = L("Save your salary first."); return }
        let text = price.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { result.stringValue = L("Enter a price to see how long you work to pay for it."); return }
        guard let p = Payroll.amount(text), let seconds = s.secondsToEarn(p), seconds >= 0, seconds.isFinite, seconds < Double(Int.max) else { result.stringValue = L("Enter a valid, nonnegative price."); return }
        let t = Int(ceil(seconds)); result.stringValue = String(format: L("%d hr  %d min  %d sec of paid work"), t / 3600, t / 60 % 60, t % 60)
    }
}

/// Rounded progress bar in the pet's green.
final class ProgressBar: NSView {
    var value = 0.0 { didSet { needsDisplay = true } }
    override func draw(_ dirtyRect: NSRect) {
        let r = bounds.height / 2
        NSColor.black.withAlphaComponent(0.08).setFill(); NSBezierPath(roundedRect: bounds, xRadius: r, yRadius: r).fill()
        guard value > 0 else { return }
        var bar = bounds; bar.size.width = max(bounds.height, bounds.width * CGFloat(min(1, value)))
        MoyuWindow.green.setFill(); NSBezierPath(roundedRect: bar, xRadius: r, yRadius: r).fill()
    }
}
