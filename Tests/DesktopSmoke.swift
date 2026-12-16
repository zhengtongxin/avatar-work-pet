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
        pet.onUndo = { [weak pet] row in pet?.counts[row] -= 1 }
        let petControls = pet.subviews.compactMap { $0 as? NSButton }
        let buttons = petControls.filter { $0.tag < 3 }, minus = petControls.filter { (10...12).contains($0.tag) }
        let eye = petControls.first { $0.tag == 20 }!, coin = petControls.first { $0.tag == 30 }!
        precondition(minus.count == 3 && minus.allSatisfy { $0.isHidden })
        precondition(buttons.count == 3)
        for size in [PetView.minimumSize, PetView.preferredSize, NSSize(width: 620, height: 390)] {
            pet.setFrameSize(size); pet.layoutSubtreeIfNeeded()
            precondition((buttons + [eye, coin]).allSatisfy { !$0.frame.isEmpty && pet.bounds.contains($0.frame) })
        }
        for row in 0..<3 { buttons[row].performClick(nil) }
        precondition(pet.counts == [1, 1, 1])
        for size in [PetView.minimumSize, PetView.preferredSize, NSSize(width: 620, height: 390)] {
            let avatar = PetView.avatarFrame(in: size)
            precondition(NSRect(origin: .zero, size: size).contains(avatar) && avatar.width == avatar.height)
        }
        for _ in 0..<9 { buttons[2].performClick(nil) }
        precondition(pet.counts == [1, 1, 10])
        pet.layoutSubtreeIfNeeded()
        precondition(minus.allSatisfy { !$0.isHidden && pet.bounds.contains($0.frame) && !$0.frame.intersects(buttons[$0.tag - 10].frame) })
        minus[2].performClick(nil); minus[0].performClick(nil)
        precondition(pet.counts == [0, 1, 9] && minus[0].isHidden)
        var eyeClicks = 0; pet.onToggleEarnings = { eyeClicks += 1 }
        eye.performClick(nil); precondition(eyeClicks == 1)
        var coinClicks = 0; pet.onCoins = { coinClicks += 1 }
        pet.coins = 12345; pet.layoutSubtreeIfNeeded()
        coin.performClick(nil); precondition(coinClicks == 1 && pet.bounds.contains(coin.frame))
        // Every piece of text has a Chinese version, with the same placeholders in the same order.
        for (english, chinese) in Lang.chinese {
            func marks(_ s: String) -> [String] {
                var found: [String] = [], rest = Substring(s)
                while let at = rest.range(of: "%") {
                    let tail = rest[at.upperBound...]
                    let end = tail.firstIndex { "@dfs%".contains($0) } ?? tail.endIndex
                    if end < tail.endIndex { let mark = String(tail[tail.startIndex...end]); if mark != "%" { found.append(mark) }; rest = tail[tail.index(after: end)...] } else { break }
                }
                return found
            }
            precondition(!chinese.isEmpty && marks(english) == marks(chinese), "Placeholders differ: \(english)")
        }
        for avatar in Avatar.allCases { precondition(avatar.thumbnail.tiffRepresentation != nil) }
        pet.collapsed = true; precondition(petControls.allSatisfy { $0.isHidden })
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
        let save = controls.first { $0.title == "Save" }!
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
        window.orderOut(nil)
        print("Native salary dashboard, pet layout and activity buttons passed.")
    }
}
