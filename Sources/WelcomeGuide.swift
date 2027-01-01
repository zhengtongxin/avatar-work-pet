import AppKit

/// A first-launch introduction, separate from the one-time V7 gift and save migration.
enum WelcomeGuide {
    enum Destination: Equatable { case games, salary, later }

    static func shouldShow(defaults: UserDefaults) -> Bool {
        !defaults.bool(forKey: "welcomed")
            && defaults.object(forKey: "NSWindow Frame WorkPetPositionV3") == nil
            && defaults.object(forKey: "NSWindow Frame WorkPetPositionV2") == nil
    }

    static func makeAlert() -> NSAlert {
        let alert = NSAlert()
        alert.messageText = L("Meet your work pet")
        alert.informativeText = L("Choose your own adventure!\n\nGames: try free Lantern Flip or earn virtual coins in mini-games.\nTasks: discover today’s event and missions.\nShop & Pet: collect the till, upgrade your shop and care for your pet.\n\nClick the pet to expand or collapse it. Open Play from the coins or the menu-bar paw. Salary tracking is optional and stays on this Mac.")
        alert.addButton(withTitle: L("Play now"))
        alert.addButton(withTitle: L("Set Salary…"))
        alert.addButton(withTitle: L("Later"))
        return alert
    }

    static func destination(for response: NSApplication.ModalResponse) -> Destination {
        switch response {
        case .alertFirstButtonReturn: return .games
        case .alertSecondButtonReturn: return .salary
        default: return .later
        }
    }
}
