import AppKit

/// Private, on-device monthly settings. The pet's original hourly preferences are never changed here.
final class MoyuWindow: NSObject, NSTextFieldDelegate {
    var onChange: (() -> Void)?
    private let prefs: UserDefaults
    private let profileKey = "payroll.monthly.profile.v1"
    private let modeKey = "payroll.monthly.enabled.v1"
    private var saved: PayrollConfig?
    private(set) var active = false
    var shiftSeconds: Int { saved.map { ($0.end - $0.start) * 60 } ?? 0 }
    var snapshot: PayrollSnapshot? { active ? saved.map { Payroll.snapshot($0) } : nil }

    private var window: NSWindow?
    private let salary = NSTextField(), start = NSTextField(), end = NSTextField()
    private let lunchStart = NSTextField(), lunchEnd = NSTextField(), price = NSTextField()
    private let lunch = NSButton(checkboxWithTitle: "Exclude lunch break", target: nil, action: nil)
    private let hourlyButton = NSButton()
    private let progress = NSProgressIndicator()
    private let earned = NSTextField(labelWithString: "—"), state = NSTextField(labelWithString: "")
    private let clock = NSTextField(labelWithString: "—"), rates = NSTextField(labelWithString: "—")
    private let daily = NSTextField(labelWithString: "—")
    private let attendance = NSTextField(labelWithString: "—"), holiday = NSTextField(wrappingLabelWithString: "—")
    private let result = NSTextField(wrappingLabelWithString: ""), feedback = NSTextField(wrappingLabelWithString: "")

    init(defaults: UserDefaults = .standard) {
        prefs = defaults
        super.init()
        if let d = prefs.dictionary(forKey: profileKey), let pay = d["pay"] as? Double,
           let s = d["start"] as? Int, let e = d["end"] as? Int, let l = d["lunch"] as? Bool,
           let ls = d["breakStart"] as? Int, let le = d["breakEnd"] as? Int {
            let config = PayrollConfig(monthlySalary: pay, start: s, end: e, lunchEnabled: l, lunchStart: ls, lunchEnd: le)
            if config.isValid { saved = config; active = prefs.bool(forKey: modeKey) }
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
        v.textColor = muted ? .secondaryLabelColor : .labelColor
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
        view.widthAnchor.constraint(equalToConstant: width).isActive = true
    }

    private func section(_ title: String, _ body: NSStackView, width: CGFloat) -> NSBox {
        let box = NSBox()
        box.titlePosition = .noTitle; box.boxType = .custom; box.cornerRadius = 10
        box.fillColor = .controlBackgroundColor; box.borderColor = .separatorColor; box.borderWidth = 1
        let content = stack([label(title, size: 11, weight: .semibold, muted: true), body], gap: 12)
        let container = NSView(); box.contentView = container
        container.addSubview(content); content.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([box.widthAnchor.constraint(equalToConstant: width),
            content.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 16),
            content.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -16),
            content.topAnchor.constraint(equalTo: container.topAnchor, constant: 14),
            content.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -14)])
        return box
    }

    private func build() {
        let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 714, height: 611), styleMask: [.titled, .closable, .miniaturizable], backing: .buffered, defer: false)
        w.title = "Salary Dashboard"; w.isReleasedWhenClosed = false
        let c = saved
        field(salary, name: "Monthly salary in Singapore dollars", placeholder: "Enter monthly pay", width: 227)
        field(start, name: "Shift start", placeholder: "09:00", width: 86); field(end, name: "Shift end", placeholder: "18:00", width: 86)
        field(lunchStart, name: "Lunch start", placeholder: "12:00", width: 86); field(lunchEnd, name: "Lunch end", placeholder: "13:00", width: 86)
        field(price, name: "Purchase price in Singapore dollars", placeholder: "Price in SGD", width: 130)
        if let c = c { salary.stringValue = String(c.monthlySalary) }
        func time(_ m: Int) -> String { String(format: "%02d:%02d", m / 60, m % 60) }
        start.stringValue = time(c?.start ?? 540); end.stringValue = time(c?.end ?? 1080)
        lunchStart.stringValue = time(c?.lunchStart ?? 720); lunchEnd.stringValue = time(c?.lunchEnd ?? 780)
        lunch.state = (c?.lunchEnabled ?? true) ? .on : .off
        lunch.target = self; lunch.action = #selector(toggleLunch); toggleLunch()
        price.delegate = self
        let save = NSButton(title: "Save & Use Monthly Pay", target: self, action: #selector(saveMonthly)); save.bezelStyle = .rounded
        hourlyButton.title = "Use Hourly Pay"; hourlyButton.target = self; hourlyButton.action = #selector(useHourly); hourlyButton.bezelStyle = .rounded
        feedback.font = .systemFont(ofSize: 12); feedback.preferredMaxLayoutWidth = 245
        let settings = section("PAY SETTINGS", stack([label("Monthly salary · SGD"), salary,
            label("Shift · 24-hour time"), stack([start,label("to", muted: true),end], vertical: false),
            lunch, stack([lunchStart,label("to", muted: true),lunchEnd], vertical: false), save, hourlyButton, feedback], gap: 10), width: 283)
        earned.font = .monospacedDigitSystemFont(ofSize: 34, weight: .semibold); earned.textColor = .systemTeal
        state.font = .systemFont(ofSize: 12, weight: .medium); state.textColor = .secondaryLabelColor
        progress.isIndeterminate = false; progress.style = .bar; progress.maxValue = 1
        progress.widthAnchor.constraint(equalToConstant: 312).isActive = true
        progress.setAccessibilityLabel("Today's paid shift progress")
        let live = section("EARNED TODAY", stack([earned, state, progress, clock]), width: 361)
        holiday.preferredMaxLayoutWidth = 312
        let details = section("THIS MONTH", stack([daily, rates, attendance, holiday]), width: 361)
        result.font = .systemFont(ofSize: 12); result.preferredMaxLayoutWidth = 312
        let calculator = section("PRICE → PAID WORK TIME", stack([price, result]), width: 361)
        let columns = stack([stack([live, details, calculator], gap: 12), settings], vertical: false, gap: 16); columns.alignment = .top
        let root = stack([label("Salary dashboard", size: 26, weight: .bold), label("Singapore dollar estimates  ·  Weekdays  ·  Stored on this Mac", size: 13, muted: true), columns], gap: 10)
        let view = NSView(); w.contentView = view; view.addSubview(root); root.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([root.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 26), root.topAnchor.constraint(equalTo: view.topAnchor, constant: 20)])
        w.center(); _ = w.setFrameAutosaveName("PayrollDashboardPositionV1"); window = w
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
        guard let value = Double(salary.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)), value.isFinite, value > 0 else { note("Enter a monthly salary greater than zero.", error: true); return }
        guard let s = minute(start), let e = minute(end), e > s else { note("Use HH:mm. The shift must end later the same day.", error: true); return }
        let enabled = lunch.state == .on
        let ls = minute(lunchStart), le = minute(lunchEnd)
        if enabled && (ls == nil || le == nil) { note("Enter both lunch times as HH:mm.", error: true); return }
        let c = PayrollConfig(monthlySalary: value, start: s, end: e, lunchEnabled: enabled, lunchStart: ls ?? 720, lunchEnd: le ?? 780)
        guard c.isValid else { note("Check salary and times. Lunch must fit inside the shift and leave paid time.", error: true); return }
        prefs.set(["pay": value, "start": s, "end": e, "lunch": enabled, "breakStart": c.lunchStart, "breakEnd": c.lunchEnd] as [String: Any], forKey: profileKey)
        saved = c; active = true; prefs.set(true, forKey: modeKey); note("Saved. Your pet uses monthly pay."); refresh(); onChange?()
    }

    @objc private func useHourly() {
        active = false; prefs.set(false, forKey: modeKey); note("Your pet uses hourly pay. Monthly settings are kept."); refresh(); onChange?()
    }

    func refresh() {
        guard window?.isVisible == true else { return }
        hourlyButton.isEnabled = active
        let s = snapshot
        if let s = s {
            earned.stringValue = String(format: "S$%.2f", s.earned)
            state.stringValue = "\(s.status)  ·  \(Int(s.progress * 100))% of paid time"
            progress.doubleValue = s.progress
            clock.stringValue = String(format: "Time to shift end   %02d:%02d:%02d", s.remaining / 3600, s.remaining / 60 % 60, s.remaining % 60)
            if let c = saved, s.workdays > 0 { daily.stringValue = String(format: "Full working day: S$%.2f", c.monthlySalary / Double(s.workdays)) }
            rates.stringValue = String(format: "S$%.2f / hour   ·   S$%.4f / sec", s.hourly, s.perSecond)
            attendance.stringValue = "Scheduled attendance: \(s.workdays) workdays"
            holiday.stringValue = "Next holiday: \(s.nextHoliday)"
        } else {
            earned.stringValue = "—"; state.stringValue = "Hourly pay is active on your pet"; progress.doubleValue = 0
            clock.stringValue = "Save monthly pay to see today’s estimate."
            daily.stringValue = "Full working day: —"; rates.stringValue = "Hourly rate: —   ·   Per second: —"; attendance.stringValue = "Scheduled attendance: —"; holiday.stringValue = "Next holiday: —"
        }
        updatePrice(s)
    }

    func controlTextDidChange(_ obj: Notification) { updatePrice(snapshot) }

    private func updatePrice(_ s: PayrollSnapshot?) {
        guard let s = s else { result.stringValue = "Available in monthly mode."; return }
        let text = price.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { result.stringValue = "Enter a price to see its equivalent in paid time."; return }
        guard let p = Double(text), let seconds = s.secondsToEarn(p), seconds >= 0, seconds.isFinite, seconds < Double(Int.max) else { result.stringValue = "Enter a valid, nonnegative price."; return }
        let t = Int(ceil(seconds)); result.stringValue = "\(t / 3600) hr  \(t / 60 % 60) min  \(t % 60) sec of paid work"
    }
}
