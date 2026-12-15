import AppKit

// Run in a logged-in macOS GUI session. The executable has no bundle ID and
// uses isolated test preferences, and never changes the running pet.
@main
enum DesktopSmoke {
    static func main() {
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)
        let pet = PetView(frame: NSRect(origin: .zero, size: PetView.preferredSize))
        pet.onRecord = { [weak pet] row in pet?.counts[row] += 1 }
        let buttons = pet.subviews.compactMap { $0 as? NSButton }
        precondition(buttons.count == 3)
        for size in [PetView.minimumSize, PetView.preferredSize, NSSize(width: 620, height: 390)] {
            pet.setFrameSize(size); pet.layoutSubtreeIfNeeded()
            precondition(buttons.allSatisfy { !$0.frame.isEmpty && pet.bounds.contains($0.frame) })
        }
        for row in 0..<3 { buttons[row].performClick(nil) }
        precondition(pet.counts == [1, 1, 1])
        for size in [PetView.minimumSize, PetView.preferredSize, NSSize(width: 620, height: 390)] {
            let avatar = PetView.avatarFrame(in: size)
            precondition(NSRect(origin: .zero, size: size).contains(avatar) && avatar.width == avatar.height)
        }
        pet.collapsed = true; precondition(buttons.allSatisfy { $0.isHidden })
        pet.collapsed = false; precondition(buttons.allSatisfy { !$0.isHidden })
        let name = "DashboardSmoke.\(UUID().uuidString)"
        let prefs = UserDefaults(suiteName: name)!
        defer { prefs.removePersistentDomain(forName: name) }
        let dashboard = MoyuWindow(defaults: prefs)
        dashboard.show(); dashboard.refresh()
        guard let window = app.windows.first(where: { $0.title == "Salary Dashboard" }) else { preconditionFailure("Missing dashboard") }
        precondition(window.isVisible)
        func children(_ view: NSView) -> [NSView] { [view] + view.subviews.flatMap(children) }
        let views = children(window.contentView!)
        let controls = views.compactMap { $0 as? NSButton }
        let save = controls.first { $0.title == "Save & Use Monthly Pay" }!
        let hourly = controls.first { $0.title == "Use Hourly Pay" }!
        let salary = views.compactMap { $0 as? NSTextField }.first { $0.accessibilityLabel() == "Monthly salary in Singapore dollars" }!
        let content = window.contentView!; content.layoutSubtreeIfNeeded()
        for v in views where v is NSTextField || v is NSButton || v is NSProgressIndicator {
            let frame = v.convert(v.bounds, to: content)
            precondition(content.bounds.insetBy(dx: -1, dy: -1).contains(frame), "Dashboard control outside window: \(frame)")
        }
        save.performClick(nil); precondition(!dashboard.active)
        salary.stringValue = "S$4,800"; save.performClick(nil)
        precondition(dashboard.active && dashboard.snapshot != nil)
        precondition(MoyuWindow(defaults: prefs).active)
        hourly.performClick(nil); precondition(!dashboard.active && dashboard.snapshot == nil)
        precondition(!MoyuWindow(defaults: prefs).active)
        window.orderOut(nil)
        print("Native salary dashboard, pet layout and activity buttons passed.")
    }
}
