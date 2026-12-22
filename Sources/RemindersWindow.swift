import AppKit

/// The window where the owner adds and removes timed reminders.
final class RemindersWindow: NSObject {
    private let store: ReminderStore
    private var window: NSWindow?
    private let picker = NSDatePicker(), field = NSTextField(), repeats = NSPopUpButton(), list = NSStackView(), note = NSTextField(labelWithString: "")
    /// Called after the first reminder is added, so the app can ask to show notifications.
    var onAdd: (() -> Void)?

    init(store: ReminderStore) { self.store = store }

    func reset() { window?.close(); window = nil }

    func show() {
        if window == nil { build() }
        reload()
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }

    private func build() {
        let panel = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 420, height: 440), styleMask: [.titled, .closable], backing: .buffered, defer: false)
        panel.title = L("My Reminders"); panel.isReleasedWhenClosed = false; panel.center()
        picker.datePickerStyle = .textFieldAndStepper; picker.datePickerElements = .hourMinute
        picker.dateValue = Calendar.current.date(bySettingHour: 15, minute: 0, second: 0, of: Date()) ?? Date()
        field.placeholderString = L("What to remind you of, e.g. Go for a walk")
        field.target = self; field.action = #selector(add)
        repeats.removeAllItems(); repeats.addItems(withTitles: [L("Every day"), L("Weekdays"), L("Just once")])
        let addButton = NSButton(title: L("Add"), target: self, action: #selector(add))
        addButton.keyEquivalent = "\r"
        // One click fills in a common reminder.
        let quick = NSStackView(views: ["🚶 " + L("Go for a walk"), "📅 " + L("Meeting"), "💧 " + L("Drink water"), "👀 " + L("Rest your eyes")].map { title in
            let button = NSButton(title: title, target: self, action: #selector(fill(_:)))
            button.bezelStyle = .inline; button.controlSize = .small
            return button
        })
        quick.spacing = 6
        let top = NSStackView(views: [picker, repeats, addButton]); top.spacing = 8
        note.textColor = .secondaryLabelColor; note.font = .systemFont(ofSize: 11); note.lineBreakMode = .byWordWrapping; note.maximumNumberOfLines = 2
        note.preferredMaxLayoutWidth = 380
        list.orientation = .vertical; list.alignment = .leading; list.spacing = 6
        let scroll = NSScrollView(); scroll.hasVerticalScroller = true; scroll.drawsBackground = false
        let holder = NSView(); holder.translatesAutoresizingMaskIntoConstraints = false
        list.translatesAutoresizingMaskIntoConstraints = false; holder.addSubview(list)
        scroll.documentView = holder
        let root = NSStackView(views: [top, field, quick, note, scroll])
        root.orientation = .vertical; root.alignment = .leading; root.spacing = 10
        root.edgeInsets = NSEdgeInsets(top: 16, left: 16, bottom: 16, right: 16)
        root.translatesAutoresizingMaskIntoConstraints = false
        let content = NSView(); content.addSubview(root)
        NSLayoutConstraint.activate([
            root.topAnchor.constraint(equalTo: content.topAnchor), root.bottomAnchor.constraint(equalTo: content.bottomAnchor),
            root.leadingAnchor.constraint(equalTo: content.leadingAnchor), root.trailingAnchor.constraint(equalTo: content.trailingAnchor),
            field.widthAnchor.constraint(equalToConstant: 388), scroll.widthAnchor.constraint(equalToConstant: 388),
            scroll.heightAnchor.constraint(greaterThanOrEqualToConstant: 220),
            list.topAnchor.constraint(equalTo: holder.topAnchor), list.leadingAnchor.constraint(equalTo: holder.leadingAnchor),
            list.bottomAnchor.constraint(equalTo: holder.bottomAnchor), holder.widthAnchor.constraint(equalToConstant: 372)])
        panel.contentView = content
        window = panel
    }

    @objc private func fill(_ sender: NSButton) { field.stringValue = sender.title; window?.makeFirstResponder(field) }

    @objc private func add() {
        let parts = Calendar.current.dateComponents([.hour, .minute], from: picker.dateValue)
        let kind = Reminder.Repeat(rawValue: repeats.indexOfSelectedItem) ?? .everyDay
        guard store.add(hour: parts.hour ?? 0, minute: parts.minute ?? 0, text: field.stringValue, repeats: kind) else {
            note.stringValue = store.all.count >= ReminderStore.limit ? L("That is the most reminders the list can hold.") : L("Type what to be reminded of first.")
            return
        }
        field.stringValue = ""
        reload(); onAdd?()
    }

    @objc private func remove(_ sender: NSButton) {
        if let id = sender.identifier?.rawValue { store.remove(id); reload() }
    }

    private func reload() {
        list.arrangedSubviews.forEach { list.removeArrangedSubview($0); $0.removeFromSuperview() }
        let kinds = [L("Every day"), L("Weekdays"), L("Just once")]
        for item in store.all {
            let label = NSTextField(labelWithString: "\(item.time)   \(item.text)")
            label.font = .monospacedDigitSystemFont(ofSize: 13, weight: .medium); label.lineBreakMode = .byTruncatingTail
            label.widthAnchor.constraint(equalToConstant: 230).isActive = true
            let kind = NSTextField(labelWithString: kinds[item.repeats.rawValue]); kind.textColor = .secondaryLabelColor; kind.font = .systemFont(ofSize: 11)
            kind.widthAnchor.constraint(equalToConstant: 70).isActive = true
            let delete = NSButton(title: L("Remove"), target: self, action: #selector(remove(_:)))
            delete.bezelStyle = .inline; delete.controlSize = .small; delete.identifier = NSUserInterfaceItemIdentifier(item.id)
            let line = NSStackView(views: [label, kind, delete]); line.spacing = 8
            list.addArrangedSubview(line)
        }
        note.stringValue = store.all.isEmpty ? L("No reminders yet. Pick a time, type a few words and press Add.")
            : L("At the set time your pet waves, the card shows the reminder, and a notification appears if you allowed them.")
    }
}
