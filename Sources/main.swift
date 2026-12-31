import AppKit
import UserNotifications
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
    let reminderStore = ReminderStore()
    lazy var remindersWindow = RemindersWindow(store: reminderStore)
    private var lastReminderCheck = 0
    var statusItem: NSStatusItem!
    var window: PetWindow!
    var timer: Timer?
    /// A newer published version, once one is known.
    var update: String?
    private var updateInProgress = false
    private var nextAutoAttempt: TimeInterval = 0
    private var stagedUpdate: (folder: URL, automatic: Bool)?
    private var autoUpdates: Bool { prefs.bool(forKey: "autoUpdates") }
    private var canRestartForUpdate: Bool { !playWindow.isShowing && !playWindow.hasPendingCasinoRound && NSApp.modalWindow == nil }
    let gameStore = GameStore()
    lazy var playWindow = GameWindow(store: gameStore)
    var nextReminder: Date?, nudgeShown: Date?, reminderTurn = 0
    private var wasFull: Bool?
    private var lastCoins = 0
    var lastStatus: String?, partyUntil: Date?
    /// Last expanded position and the avatar spot it came from, so minimizing returns there.
    var parked: (card: NSRect, avatar: NSRect)?
    let avatarFile = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        .appendingPathComponent("AvatarWorkPet/avatar.png")

    func applicationDidFinishLaunching(_ note: Notification) {
        // A newly opened copy replaces an older one, so an update never leaves two pets.
        if let id = Bundle.main.bundleIdentifier {
            for other in NSRunningApplication.runningApplications(withBundleIdentifier: id) where other != .current { other.terminate() }
        }
        let updateBuild = Int(Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "") ?? 0
        let existingInstall = prefs.bool(forKey: "welcomed")
        let updateCoinGifts = chooseV7WelcomeGift(existingInstall: existingInstall)
        let updateGift = gameStore.grantUpdateEnergy(build: updateBuild, existingInstall: existingInstall)
        prefs.register(defaults: ["autoUpdates": true, "collapsed": true, "reminderMinutes": 60, "cardWidth": Double(PetView.preferredSize.width), "cardHeight": Double(PetView.preferredSize.height)])
        window = PetWindow(contentRect: pet.bounds, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        pet.collapsed = prefs.bool(forKey: "collapsed")
        applySizeLimits()
        window.title = "Avatar Work Pet"
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = !pet.collapsed
        window.level = .floating
        window.hidesOnDeactivate = false
        window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        window.contentView = GlassBackdrop(pet: pet)
        window.center()
        // V3 is the compact card. Keep the old position, but not the old, taller size.
        if prefs.string(forKey: "NSWindow Frame WorkPetPositionV3") == nil, window.setFrameUsingName("WorkPetPositionV2") {
            window.setFrame(resized(window.frame, to: PetView.preferredSize), display: false)
        }
        _ = window.setFrameAutosaveName("WorkPetPositionV3")
        window.setFrame(resized(window.frame, to: pet.collapsed ? PetView.miniSize : PetView.preferredSize), display: false)
        keepOnScreen()
        NotificationCenter.default.addObserver(self, selector: #selector(keepOnScreen), name: NSApplication.didChangeScreenParametersNotification, object: nil)
        pet.onRecord = { [weak self] index in
            guard let self = self else { return }
            self.activity.record(index); self.pet.nudge = nil; self.ding("Pop")
            let earned = self.gameStore.recordActivity(index), wait = self.gameStore.wait(for: index)
            self.refresh()
            if earned { self.pet.flash(String(format: L("⚡ +1  ·  %d energy to play"), self.gameStore.energy)) }
            else if wait > 0 { self.pet.flash(String(format: L("⚡ Next energy in %d min"), (wait + 59) / 60)) }
            else { self.pet.flash(L("⚡ Daily energy limit reached")) }
        }
        pet.onUndo = { [weak self] index in self?.activity.undo(index); self?.gameStore.undoActivity(index); self?.refresh() }
        pet.onToggleEarnings = { [weak self] in self?.toggleEarnings() }
        pet.accessory = gameStore.wearing; pet.coins = gameStore.coins; pet.energy = gameStore.energy; pet.hungry = !gameStore.isFull()
        pet.onCoins = { [weak self] in self?.openPlay() }
        pet.onFortune = { [weak self] in
            guard let self = self else { return }
            if self.gameStore.eventIndex == nil {
                self.gameStore.drawWorldEvent { Int.random(in: 0..<$0) }
                self.refresh()
                self.pet.play(.pop)
            }
            self.openPlaySection("Tasks")
        }
        lastCoins = gameStore.coins
        gameStore.onChange = { [weak self] in
            guard let self = self else { return }
            // Coins arriving show on the card for a moment.
            let gained = self.gameStore.coins - self.lastCoins
            self.lastCoins = self.gameStore.coins
            if gained > 0 { self.pet.flash(String(format: "💰 +%d", gained), seconds: 2.5); self.ding("Tink") }
            self.pet.accessory = self.gameStore.wearing; self.pet.coins = self.gameStore.coins; self.pet.energy = self.gameStore.energy; self.pet.gift = self.gameStore.giftWaiting(logs: self.activity.counts()); self.pet.hungry = !self.gameStore.isFull(); self.pet.fortune = self.fortuneText(); self.playWindow.refresh()
        }
        pet.onToggle = { [weak self] in self?.toggleCollapsed() }
        pet.menu = makeMenu()
        moyu.onChange = { [weak self] in self?.refresh() }
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        statusItem.button?.image = NSImage(systemSymbolName: "pawprint.fill", accessibilityDescription: "Avatar Work Pet")
        statusItem.menu = makeMenu()
        showAvatar()
        refresh()
        let firstLaunch = !prefs.bool(forKey: "welcomed") && prefs.object(forKey: "NSWindow Frame WorkPetPositionV3") == nil
        if firstLaunch, let area = NSScreen.main?.visibleFrame {
            window.setFrameOrigin(NSPoint(x: area.maxX - window.frame.width - 24, y: area.maxY - window.frame.height - 24))
        }
        window.orderFrontRegardless()
        if updateCoinGifts > 0 || updateGift > 0 {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) { [weak self] in
                let message: String
                if updateCoinGifts > 0 && self?.gameStore.v7Choice == .restart {
                    message = String(format: L("🎁 V7 fresh start: %@ coins"), Num.short(updateCoinGifts))
                } else if updateCoinGifts > 0 && updateGift > 0 {
                    message = String(format: L("🎁 V7 gift: +%@ coins · +%d energy"), Num.short(updateCoinGifts), updateGift)
                } else if updateCoinGifts > 0 {
                    message = String(format: L("🎁 V7 welcome gift: +%@ coins"), Num.short(updateCoinGifts))
                } else {
                    message = String(format: L("🎁 Update gift: +%d energy"), updateGift)
                }
                self?.pet.flash(message, seconds: 6)
            }
        }
        if firstLaunch { DispatchQueue.main.async { [weak self] in self?.welcome() } }
        prefs.set(true, forKey: "welcomed")
        checkDaily()
        refreshAvatars(); fetchChosenAvatar()
        let listing = Timer(timeInterval: 6 * 3600, repeats: true) { [weak self] _ in self?.refreshAvatars() }
        RunLoop.main.add(listing, forMode: .common)
        let clock = Timer(timeInterval: 1, repeats: true) { [weak self] _ in self?.refresh(); self?.checkDaily() }
        RunLoop.main.add(clock, forMode: .common)
        timer = clock
    }

    /// Make the one-time irreversible choice before any game window or timer loads.
    private func chooseV7WelcomeGift(existingInstall: Bool) -> Int {
        guard gameStore.v7Choice == nil else { return 0 }
        if !existingInstall && gameStore.coins == 0 && gameStore.shopStars == 0 {
            return gameStore.claimV7WelcomeGift(.restart)
        }
        NSApp.activate(ignoringOtherApps: true)
        while true {
            let alert = NSAlert()
            alert.messageText = L("Welcome to Avatar V7!")
            alert.informativeText = L("Choose your one-time gift. Keep: add 88T coins to your existing balance and preserve all game progress. Restart: erase your balance, shop, upgrades, items, game records and event collections, then start with 188T coins. Your work records and app settings stay unchanged.")
            alert.addButton(withTitle: L("Keep progress +88T"))
            alert.addButton(withTitle: L("Restart with 188T"))
            if alert.runModal() != .alertSecondButtonReturn { return gameStore.claimV7WelcomeGift(.keep) }
            let confirm = NSAlert()
            confirm.alertStyle = .critical
            confirm.messageText = L("Permanently reset game progress?")
            confirm.informativeText = L("This deletes all existing game progress and replaces your balance with 188T. It cannot be undone. If you want to keep your shop and coins, go back and choose +88T.")
            confirm.addButton(withTitle: L("Go back"))
            confirm.addButton(withTitle: L("Erase progress and start over"))
            if confirm.runModal() == .alertSecondButtonReturn { return gameStore.claimV7WelcomeGift(.restart) }
        }
    }

    /// The right-click menu, in three short groups: things to open, how the pet looks and behaves, and the rest.
    func makeMenu() -> NSMenu {
        let menu = NSMenu(); menu.delegate = self
        menu.addItem(withTitle: L("Play…"), action: #selector(openPlay), keyEquivalent: "").target = self
        menu.addItem(withTitle: L("Salary Dashboard…"), action: #selector(openMoyu), keyEquivalent: "").target = self
        menu.addItem(withTitle: L("My Reminders…"), action: #selector(openReminders), keyEquivalent: "").target = self
        menu.addItem(.separator())
        let avatars = NSMenu(); avatars.delegate = self
        for avatar in Avatar.allCases {
            let item = avatars.addItem(withTitle: avatar.displayName, action: #selector(pickAvatar(_:)), keyEquivalent: "")
            item.target = self; item.representedObject = avatar.rawValue; item.image = avatar.thumbnail
        }
        avatars.addItem(.separator())
        let photo = avatars.addItem(withTitle: L("My Photo"), action: #selector(pickAvatar(_:)), keyEquivalent: "")
        photo.target = self; photo.representedObject = "photo"
        avatars.addItem(withTitle: L("Choose Photo…"), action: #selector(choose), keyEquivalent: "").target = self
        avatars.addItem(withTitle: L("Delete My Photo"), action: #selector(deletePhoto), keyEquivalent: "").target = self
        menu.addItem(withTitle: L("Avatar"), action: nil, keyEquivalent: "").submenu = avatars
        let settings = NSMenu(); settings.delegate = self
        let reminders = NSMenu(); reminders.delegate = self
        for (title, minutes) in [("Off", 0), ("Every 30 minutes", 30), ("Every hour", 60), ("Every 90 minutes", 90)] {
            let item = reminders.addItem(withTitle: L(title), action: #selector(setReminder(_:)), keyEquivalent: "")
            item.target = self; item.tag = minutes
        }
        settings.addItem(withTitle: L("Water & Walk Reminders"), action: nil, keyEquivalent: "").submenu = reminders
        let languages = NSMenu(); languages.delegate = self
        for (title, code) in [(L("Same as This Mac"), "auto"), ("English", "en"), ("中文", "zh")] {
            let item = languages.addItem(withTitle: title, action: #selector(setLanguage(_:)), keyEquivalent: "")
            item.target = self; item.representedObject = code
        }
        settings.addItem(withTitle: "Language · 语言", action: nil, keyEquivalent: "").submenu = languages
        settings.addItem(withTitle: L("Sounds"), action: #selector(toggleSounds(_:)), keyEquivalent: "").target = self
        settings.addItem(withTitle: L("Automatic updates"), action: #selector(toggleAutoUpdates(_:)), keyEquivalent: "").target = self
        if #available(macOS 13.0, *) {
            settings.addItem(withTitle: L("Start at Login"), action: #selector(toggleLogin), keyEquivalent: "").target = self
        }
        menu.addItem(withTitle: L("Settings"), action: nil, keyEquivalent: "").submenu = settings
        let more = NSMenu(); more.delegate = self
        more.addItem(withTitle: L("Copy Today's Summary"), action: #selector(copySummary), keyEquivalent: "").target = self
        more.addItem(withTitle: L("Check for Updates…"), action: #selector(updateClicked), keyEquivalent: "").target = self
        more.addItem(withTitle: L("About Avatar Work Pet"), action: #selector(about), keyEquivalent: "").target = self
        menu.addItem(withTitle: L("More"), action: nil, keyEquivalent: "").submenu = more
        menu.addItem(.separator())
        menu.addItem(withTitle: L("Hide Pet"), action: #selector(togglePet), keyEquivalent: "").target = self
        menu.addItem(withTitle: L("Quit Avatar Work Pet"), action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q").target = NSApp
        return menu
    }

    @objc func togglePet() { if window.isVisible { window.orderOut(nil) } else { refresh(); window.orderFrontRegardless() } }
    @objc func toggleCollapsed() { setCollapsed(!pet.collapsed); window.orderFrontRegardless() }
    @objc func toggleEarnings() { prefs.set(!prefs.bool(forKey: "hideEarnings"), forKey: "hideEarnings"); refresh() }
    @objc func about() { NSApp.activate(ignoringOtherApps: true); 
        let centered = NSMutableParagraphStyle(); centered.alignment = .center
        NSApp.orderFrontStandardAboutPanel(options: [.credits: NSAttributedString(string: "Made by TX (zhengtongxin)", attributes: [
            .font: NSFont.systemFont(ofSize: 11), .foregroundColor: NSColor.labelColor, .paragraphStyle: centered])])
    }
    @objc func toggleLogin() {
        guard #available(macOS 13.0, *) else { return }
        let service = SMAppService.mainApp
        do {
            if service.status == .enabled { try service.unregister(); return }
            guard Bundle.main.bundlePath.contains("/Applications/") else {
                alert(L("Move Avatar Work Pet to your Applications folder first, then open it from there.")); return
            }
            try service.register()
            if service.status == .requiresApproval { SMAppService.openSystemSettingsLoginItems() }
        } catch { alert(error.localizedDescription) }
    }
    @objc func openPlay() { openPlaySection(nil) }
    private func openPlaySection(_ section: String?) {
        playWindow.avatarImage = { [weak self] in self?.pet.avatar ?? self?.pet.character.thumbnail }
        playWindow.avatarName = { [weak self] in self?.avatarChoice ?? "" }
        playWindow.onCheer = { [weak self] line in
            self?.pet.react(.spin); self?.ding("Glass")
            if let line = line { self?.pet.flash(line, seconds: 4) }
        }
        playWindow.onFed = { [weak self] in self?.pet.react(.sip) }
        playWindow.history = { [weak self] count in
            guard let self = self else { return [] }
            let names = DateFormatter(); names.locale = Locale(identifier: Lang.zh ? "zh_CN" : "en_US_POSIX"); names.dateFormat = "EEE"
            return (0..<count).reversed().map { back -> (label: String, counts: [Int]) in
                let date = Calendar.current.date(byAdding: .day, value: -back, to: Date()) ?? Date()
                return (label: names.string(from: date), counts: self.activity.counts(on: date))
            }
        }
        if !window.isVisible { window.orderFrontRegardless() }
        playWindow.show(from: pet, rect: pet.bounds, section: section)
    }

    @objc func setLanguage(_ sender: NSMenuItem) {
        let code = sender.representedObject as? String
        Lang.choice = code == "auto" ? nil : code
        // Everything that holds text is made again in the new language.
        pet.menu = makeMenu(); statusItem.menu = makeMenu()
        pet.reloadText(); moyu.reset(); playWindow.reset(); remindersWindow.reset()
        refresh()
    }
    @objc func openMoyu() { moyu.show() }

    @objc func openReminders() {
        remindersWindow.onAdd = { [weak self] in self?.askToNotify() }
        remindersWindow.show()
    }

    /// Asks once for permission to show notifications, so a reminder is seen even when the pet is hidden.
    private func askToNotify() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
    }

    /// Once a minute: any reminder whose time has come shows on the card, the pet waves, and a notification goes out.
    private func ringReminders() {
        let minute = Int(Date().timeIntervalSince1970) / 60
        guard minute != lastReminderCheck else { return }
        lastReminderCheck = minute
        for item in reminderStore.due() {
            // A small pet has no room for words, so the card opens to show the reminder.
            if pet.collapsed { setCollapsed(false) }
            window.orderFrontRegardless()
            pet.flash("⏰ " + item.text, seconds: 300)
            pet.react(.wave); ding("Glass")
            let content = UNMutableNotificationContent()
            content.title = item.text; content.body = String(format: L("Your %@ reminder"), item.time)
            if prefs.bool(forKey: "sounds") { content.sound = .default }
            UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: item.id + "-" + String(minute), content: content, trigger: nil)) { _ in }
        }
    }
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool { window.orderFrontRegardless(); return true }

    /// Size of the expanded card, remembered while only the avatar is showing.
    /// The card has one fixed size.
    var cardSize: NSSize { PetView.preferredSize }

    /// Same top-left corner, different size.
    func resized(_ frame: NSRect, to size: NSSize) -> NSRect {
        NSRect(x: frame.minX, y: frame.maxY - size.height, width: size.width, height: size.height)
    }

    func applySizeLimits() {
        let fixed = PetView.miniSize
        window.contentMinSize = pet.collapsed ? fixed : PetView.preferredSize
        window.contentMaxSize = pet.collapsed ? fixed : PetView.preferredSize
    }

    func setCollapsed(_ collapse: Bool) {
        guard collapse != pet.collapsed else { return }
        let old = window.frame
        var target: NSRect
        if collapse {
            prefs.set(Double(old.width), forKey: "cardWidth"); prefs.set(Double(old.height), forKey: "cardHeight")
            let box = PetView.avatarFrame(in: old.size)
            let mini = PetView.miniSize
            // The small avatar sits on the centre of the card's avatar.
            target = NSRect(x: (old.minX + box.midX - mini.width / 2).rounded(), y: (old.maxY - box.midY - mini.height / 2).rounded(), width: mini.width, height: mini.height)
            if let parked = parked, parked.card == old { target = parked.avatar }
        } else {
            let size = cardSize, box = PetView.avatarFrame(in: size)
            target = NSRect(x: (old.midX - box.midX).rounded(), y: (old.midY + box.midY - size.height).rounded(), width: size.width, height: size.height)
            // An avatar parked at a screen edge must still open into a fully visible card.
            if let screen = (window.screen ?? NSScreen.main)?.visibleFrame {
                target.origin.x = max(screen.minX, min(target.minX, screen.maxX - size.width))
                target.origin.y = min(screen.maxY - size.height, max(target.minY, screen.minY))
            }
        }
        pet.collapsed = collapse
        window.hasShadow = !collapse
        window.contentView?.needsLayout = true
        prefs.set(collapse, forKey: "collapsed")
        applySizeLimits()
        window.setFrame(target, display: true)
        window.invalidateShadow()
        parked = collapse ? nil : (card: window.frame, avatar: old)
    }

    /// Today's fortune as one line, or nil before it is drawn.
    func fortuneText() -> String? {
        guard let event = gameStore.worldEvent else { return nil }
        return event.icon + " " + L(event.name) + " · \(gameStore.eventCompleteCount)/4"
    }

    func refresh() {
        gameStore.regenerateEnergy()
        playWindow.refreshEnergyClock()
        pet.hungry = !gameStore.isFull(); pet.energy = gameStore.energy; pet.gift = gameStore.giftWaiting(logs: activity.counts())
        ringReminders()
        pet.fortune = fortuneText()
        let counts = activity.counts(); if counts != pet.counts { pet.counts = counts }
        moyu.refresh()
        let hidden = prefs.bool(forKey: "hideEarnings")
        pet.earningsHidden = hidden
        guard let s = moyu.snapshot else {
            pet.earnings = "S$ —"; pet.status = "Not set up"; pet.progress = 0
            pet.countdown = L("Right-click to set salary")
            // Without a salary there are no work hours yet, so assume weekdays 9 to 6.
            let time = Calendar.current.dateComponents([.weekday, .hour], from: Date())
            remind(atWork: (2...6).contains(time.weekday ?? 0) && (9..<18).contains(time.hour ?? 0))
            return
        }
        // Tell the owner once, at the moment the pet gets hungry.
        let full = gameStore.isFull()
        if wasFull == true, !full { pet.flash(L("🍽️ Your pet is hungry"), seconds: 8) }
        wasFull = full
        pet.hungry = !full; pet.energy = gameStore.energy; pet.gift = gameStore.giftWaiting(logs: activity.counts())
        pet.earnings = hidden ? "••••••" : String(format: "S$%.2f", s.earned)
        pet.status = s.status; pet.progress = s.progress
        pet.countdown = countdown(s.status, toEnd: s.remaining, shift: moyu.shiftSeconds)
        remind(atWork: s.status == "At work")
        // The moment work ends, the pet celebrates and shows the day's total.
        if lastStatus == "At work", s.status == "Work ended" {
            pet.party = true; partyUntil = Date().addingTimeInterval(90)
            pet.play(.spin)
            pet.flash(hidden ? L("🎉 Done for today!") : String(format: L("🎉 Done! S$%.2f today"), s.earned), seconds: 20)
        }
        lastStatus = s.status
        if let until = partyUntil, Date() > until { pet.party = false; partyUntil = nil }
    }

    /// Alternates a water and a walk reminder on the pet itself; nothing pops up over other apps.
    func remind(atWork: Bool) {
        let minutes = prefs.integer(forKey: "reminderMinutes"), now = Date()
        guard minutes > 0 else { pet.nudge = nil; nextReminder = nil; return }
        if let shown = nudgeShown, now.timeIntervalSince(shown) > 300 { pet.nudge = nil; nudgeShown = nil }
        guard let due = nextReminder else { nextReminder = now.addingTimeInterval(Double(minutes) * 60); return }
        guard now >= due else { return }
        nextReminder = now.addingTimeInterval(Double(minutes) * 60)
        // Long overdue means the Mac was asleep; start the interval again instead of nagging on wake.
        guard now.timeIntervalSince(due) < 120 else { return }
        guard atWork else { return }
        reminderTurn += 1
        pet.nudge = reminderTurn % 2 == 1 ? 2 : 1; nudgeShown = now
    }

    @objc func setReminder(_ sender: NSMenuItem) {
        prefs.set(sender.tag, forKey: "reminderMinutes"); nextReminder = nil; pet.nudge = nil
    }

    func countdown(_ status: String, toEnd: Int, shift: Int) -> String {
        if status == "Weekend" || status == "Public holiday" { return L("Enjoy your day off") }
        if toEnd <= 0 { return L("Done for today") }
        let early = status == "Before work", t = early ? max(0, toEnd - shift) : toEnd
        return String(format: early ? L("Work starts in %02d:%02d:%02d") : L("Work ends in %02d:%02d:%02d"), t / 3600, t / 60 % 60, t % 60)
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
        let a = NSAlert(); a.messageText = L("Meet your work pet")
        a.informativeText = L("Enter your monthly salary in Singapore dollars and the pet shows what you have earned today. It stays on this Mac.\n\nClick the avatar to minimize it. Right-click it, or click the paw in the menu bar, for everything else.\n\nLog water and walks to get energy, then click the coins to dig for gold and raise your pet.")
        a.addButton(withTitle: L("Set Salary…")); a.addButton(withTitle: L("Later"))
        a.window.level = .modalPanel
        if a.runModal() == .alertFirstButtonReturn { moyu.show() }
    }

    /// Check every 30 minutes, retry network failures after 10 minutes.
    func checkDaily() {
        let now = Date().timeIntervalSince1970
        if let staged = stagedUpdate, (!staged.automatic || autoUpdates), canRestartForUpdate {
            applyStagedUpdate(staged.folder, automatic: staged.automatic)
            return
        }
        if let staged = stagedUpdate, staged.automatic && !autoUpdates {
            try? FileManager.default.removeItem(at: staged.folder)
            stagedUpdate = nil; updateInProgress = false
        }
        if autoUpdates, update != nil, !updateInProgress, now >= nextAutoAttempt {
            if canRestartForUpdate { installUpdate(automatic: true) }
            return
        }
        let next = prefs.double(forKey: "nextUpdateCheck")
        guard now >= next || next > now + 1800 else { return }
        prefs.set(now + 600, forKey: "nextUpdateCheck")
        Updates.check { [weak self] latest in
            guard let self = self, let latest = latest else { return }
            self.prefs.set(now + 1800, forKey: "nextUpdateCheck")
            self.found(latest)
            if let new = self.update {
                if self.autoUpdates {
                    if self.canRestartForUpdate { self.installUpdate(automatic: true) }
                } else if new != self.prefs.string(forKey: "remindedVersion") {
                    self.prefs.set(new, forKey: "remindedVersion"); self.offerUpdate(new)
                }
            }
        }
    }

    func found(_ latest: String) {
        update = Updates.isNewer(latest, than: Updates.current) ? latest : nil
        statusItem.length = update == nil ? NSStatusItem.squareLength : NSStatusItem.variableLength
        statusItem.button?.imagePosition = .imageLeading
        statusItem.button?.title = update == nil ? "" : L(" Update")
    }

    @objc func updateClicked() {
        if let new = update { offerUpdate(new); return }
        Updates.check { [weak self] latest in
            guard let self = self else { return }
            NSApp.activate(ignoringOtherApps: true)
            guard let latest = latest else { self.alert(L("Couldn’t check for updates. Check your internet connection and try again.")); return }
            self.found(latest)
            if let new = self.update { self.offerUpdate(new) } else { self.alert(String(format: L("You have the latest version (%@)."), Updates.current)) }
        }
    }

    func offerUpdate(_ new: String) {
        NSApp.activate(ignoringOtherApps: true)
        let a = NSAlert(); a.messageText = String(format: L("Version %@ is ready"), new)
        a.informativeText = String(format: L("You have %@. Update Now downloads it, replaces this app and opens it again. Your salary, counts and avatar are kept."), Updates.current)
        // No Return shortcut: this can appear while someone is typing.
        a.addButton(withTitle: L("Update Now")).keyEquivalent = ""
        a.addButton(withTitle: L("Later"))
        a.window.level = .modalPanel
        if a.runModal() == .alertFirstButtonReturn { installUpdate() }
    }

    /// Download the exact announced version and validate it before touching the running app.
    func installUpdate(automatic: Bool = false) {
        guard !updateInProgress, let version = update, Updates.isNewer(version, than: Updates.current) else { return }
        let app = Bundle.main.bundleURL, files = FileManager.default
        guard app.pathExtension == "app", files.isWritableFile(atPath: app.deletingLastPathComponent().path) else {
            updateFailed(automatic: automatic); return
        }
        guard let url = URL(string: "https://github.com/zhengtongxin/avatar-work-pet/releases/download/v\(version)/Avatar-Work-Pet.zip") else { return }
        let bundleIdentifier = Bundle.main.bundleIdentifier
        updateInProgress = true
        statusItem.button?.title = L(" Updating…")
        let work = files.temporaryDirectory.appendingPathComponent("AvatarWorkPetUpdate-\(UUID().uuidString)")
        URLSession.shared.downloadTask(with: url) { [weak self] file, response, _ in
            var ready = false
            if let file = file, (response as? HTTPURLResponse)?.statusCode == 200 {
                let zip = work.appendingPathComponent("pet.zip")
                let candidate = work.appendingPathComponent("Avatar Work Pet.app")
                try? files.createDirectory(at: work, withIntermediateDirectories: true)
                let unzip = Process(); unzip.executableURL = URL(fileURLWithPath: "/usr/bin/ditto")
                unzip.arguments = ["-x", "-k", zip.path, work.path]
                if (try? files.moveItem(at: file, to: zip)) != nil, (try? unzip.run()) != nil {
                    unzip.waitUntilExit()
                    if unzip.terminationStatus == 0,
                       let bundle = Bundle(url: candidate), bundle.bundleIdentifier == bundleIdentifier,
                       bundle.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String == version,
                       files.isExecutableFile(atPath: candidate.appendingPathComponent("Contents/MacOS/AvatarWorkPet").path) {
                        let verify = Process(); verify.executableURL = URL(fileURLWithPath: "/usr/bin/codesign")
                        verify.arguments = ["--verify", "--strict", candidate.path]
                        if (try? verify.run()) != nil { verify.waitUntilExit(); ready = verify.terminationStatus == 0 }
                    }
                }
            }
            DispatchQueue.main.async {
                guard let self = self else { try? files.removeItem(at: work); return }
                guard ready else { try? files.removeItem(at: work); self.updateFailed(automatic: automatic); return }
                self.stagedUpdate = (work, automatic)
                if !automatic || (self.autoUpdates && self.canRestartForUpdate) {
                    self.applyStagedUpdate(work, automatic: automatic)
                }
            }
        }.resume()
    }

    private func updateFailed(automatic: Bool) {
        updateInProgress = false; stagedUpdate = nil
        statusItem.button?.title = L(" Update")
        nextAutoAttempt = Date().timeIntervalSince1970 + 1800
        if !automatic { manualUpdate() }
    }

    private func applyStagedUpdate(_ work: URL, automatic: Bool) {
        let app = Bundle.main.bundleURL
        let swap = Process(); swap.executableURL = URL(fileURLWithPath: "/bin/zsh")
        // Retain the old app until the new one has been moved in and opened successfully.
        let script = """
        sleep 2
        backup="$2.backup-$$"
        if mv "$2" "$backup"; then
            if mv "$1/Avatar Work Pet.app" "$2"; then
                if open -g "$2"; then rm -rf "$backup"; else rm -rf "$2"; mv "$backup" "$2"; open -g "$2"; fi
            else
                rm -rf "$2"; mv "$backup" "$2"; open -g "$2"
            fi
        else
            open -g "$2"
        fi
        rm -rf "$1"
        """
        swap.arguments = ["-c", script, "zsh", work.path, app.path]
        guard (try? swap.run()) != nil else {
            try? FileManager.default.removeItem(at: work); updateFailed(automatic: automatic); return
        }
        stagedUpdate = nil
        NSApp.terminate(nil)
    }

    func manualUpdate() {
        NSApp.activate(ignoringOtherApps: true)
        let a = NSAlert(); a.messageText = L("Couldn’t update automatically")
        a.informativeText = L("Check your internet connection and try again. Or copy the command, paste it in Terminal and press Return.")
        a.addButton(withTitle: L("Copy Terminal Command")).keyEquivalent = ""
        a.addButton(withTitle: L("Later"))
        a.window.level = .modalPanel
        guard a.runModal() == .alertFirstButtonReturn else { return }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(Updates.command, forType: .string)
    }

    var hasPhoto: Bool { FileManager.default.fileExists(atPath: avatarFile.path) }
    /// "photo" or a built-in name. Photos chosen before built-in avatars existed stay selected.
    var avatarChoice: String { prefs.string(forKey: "avatar") ?? (hasPhoto ? "photo" : Avatar.cat.rawValue) }

    /// Downloads the chosen avatar's action frames if they are not on this Mac yet, then shows them.
    func fetchChosenAvatar() {
        AvatarStore.shared.ensure(avatarChoice, files: AvatarCatalog.files(timing: Avatar.timing)) { [weak self] in
            Avatar.forgetFrames(); self?.showAvatar()
        }
    }

    /// Asks the art repository which avatars exist. New ones appear in the menu without an app update.
    func refreshAvatars() {
        AvatarStore.shared.refresh { [weak self] in
            guard let self = self else { return }
            Avatar.forgetFrames()
            self.pet.menu = self.makeMenu(); self.statusItem.menu = self.makeMenu()
            self.showAvatar(); self.fetchChosenAvatar()
        }
    }

    /// A soft system sound, only when the owner has turned Sounds on.
    func ding(_ name: String) {
        if prefs.bool(forKey: "sounds") { NSSound(named: NSSound.Name(name))?.play() }
    }

    @objc func toggleAutoUpdates(_ sender: NSMenuItem) {
        prefs.set(!autoUpdates, forKey: "autoUpdates")
        if autoUpdates { prefs.set(0, forKey: "nextUpdateCheck"); nextAutoAttempt = 0; checkDaily() }
    }

    @objc func toggleSounds(_ sender: NSMenuItem) {
        prefs.set(!prefs.bool(forKey: "sounds"), forKey: "sounds"); ding("Pop")
    }

    /// Puts a one-line account of today on the clipboard, to share with a friend.
    @objc func copySummary() {
        let counts = activity.counts()
        let line = String(format: L("Avatar Work Pet today: 🚽 %d  🚶 %d  💧 %d  ·  💰 %d coins  ·  pet level %d  ·  🔥 %d-day streak"),
                          counts.indices.contains(0) ? counts[0] : 0, counts.indices.contains(1) ? counts[1] : 0, counts.indices.contains(2) ? counts[2] : 0,
                          gameStore.coins, gameStore.level, gameStore.streak)
        NSPasteboard.general.clearContents(); NSPasteboard.general.setString(line, forType: .string)
        pet.flash(L("Copied. Paste it to a friend."), seconds: 3)
    }

    func showAvatar() {
        pet.avatar = avatarChoice == "photo" ? NSImage(contentsOf: avatarFile) : nil
        pet.character = Avatar(rawValue: avatarChoice) ?? .cat
        // The games use the avatar and its pictures, so they follow a change at once.
        playWindow.refresh()
    }

    @objc func pickAvatar(_ sender: NSMenuItem) {
        prefs.set(sender.representedObject as? String, forKey: "avatar"); showAvatar(); fetchChosenAvatar()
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
              let png = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:]) else { alert(L("Choose a readable PNG or JPEG image.")); return }
        do {
            try FileManager.default.createDirectory(at: avatarFile.deletingLastPathComponent(), withIntermediateDirectories: true)
            try png.write(to: avatarFile, options: .atomic)
            prefs.set("photo", forKey: "avatar"); showAvatar()
        } catch { alert(error.localizedDescription) }
    }

    @objc func deletePhoto() {
        do {
            let showing = avatarChoice == "photo"
            try FileManager.default.removeItem(at: avatarFile)
            if showing { prefs.set(Avatar.cat.rawValue, forKey: "avatar") }
            showAvatar()
        } catch { alert(error.localizedDescription) }
    }
}

extension App: NSMenuDelegate, NSMenuItemValidation {
    func menuNeedsUpdate(_ menu: NSMenu) {
        for item in menu.items where item.action == #selector(setLanguage(_:)) {
            item.state = item.representedObject as? String == (Lang.choice ?? "auto") ? .on : .off
        }
        menu.items.first(where: { $0.action == #selector(toggleSounds(_:)) })?.state = prefs.bool(forKey: "sounds") ? .on : .off
        menu.items.first(where: { $0.action == #selector(toggleAutoUpdates(_:)) })?.state = autoUpdates ? .on : .off
        for item in menu.items where item.action == #selector(setReminder(_:)) {
            item.state = item.tag == prefs.integer(forKey: "reminderMinutes") ? .on : .off
        }
        for item in menu.items where item.action == #selector(pickAvatar(_:)) {
            item.state = item.representedObject as? String == avatarChoice ? .on : .off
            if item.representedObject as? String == "photo" { item.isHidden = !hasPhoto }
        }
        menu.items.first(where: { $0.action == #selector(updateClicked) })?.title = update.map { String(format: L("Update to Version %@…"), $0) } ?? L("Check for Updates…")
        // When a new version is waiting, More says so, so nobody has to go looking.
        if let more = menu.items.first(where: { $0.submenu?.items.contains { $0.action == #selector(updateClicked) } == true }) {
            more.title = update == nil ? L("More") : L("More  ·  update ready")
        }
        menu.items.first(where: { $0.action == #selector(deletePhoto) })?.isHidden = !hasPhoto
        menu.items.first(where: { $0.action == #selector(togglePet) })?.title = window.isVisible ? L("Hide Pet") : L("Show Pet")
        if #available(macOS 13.0, *) {
            menu.items.first(where: { $0.action == #selector(toggleLogin) })?.state = SMAppService.mainApp.status == .enabled ? .on : .off
        }
    }
    func validateMenuItem(_ item: NSMenuItem) -> Bool {
        true
    }
}

let app = NSApplication.shared
let delegate = App()
app.setActivationPolicy(.accessory)
app.delegate = delegate
app.run()
