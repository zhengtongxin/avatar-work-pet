import AppKit

// Run in a logged-in macOS GUI session. The executable has no bundle ID and
// uses isolated test preferences, and never changes the running pet.
@main
enum DesktopSmoke {
    static func main() {
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)
        // Drawn sprites and custom photos both repeat complete cycles, not slowed-down frames.
        let activities: [PetView.Motion] = [.potty, .trot, .sip]
        for motion in activities {
            let spriteSeconds = Double(Avatar.timing[motion.action!]!.reduce(0, +)) / 1000
            for cycle in [spriteSeconds, Double(motion.seconds)] {
                let playback = PetView.Playback(cycle: cycle, activityTap: true)
                let end = cycle * Double(playback.cycles)
                precondition((4...5).contains(end))
                for i in 0..<playback.cycles {
                    precondition(abs(playback.phase(at: (Double(i) + 0.25) * cycle) - 0.25) < 0.00001)
                }
                precondition(playback.phase(at: end - 0.001) < 1 && playback.phase(at: end) == 1)
                precondition(PetView.Playback(cycle: cycle, activityTap: false).phase(at: cycle) == 1)
            }
        }
        // Long text fits without changing ordinary-size labels or shrinking below the readable floor.
        let shortFont = PetView.fittingFont(for: "Play", width: 200, size: 12, minimum: 9, weight: .medium)
        precondition(shortFont.pointSize == 12)
        let longText = "Work starts in 12:34:56"
        let fitted = PetView.fittingFont(for: longText, width: 122, size: 12, minimum: 9, weight: .medium)
        precondition((9...12).contains(fitted.pointSize))
        precondition((longText as NSString).size(withAttributes: [.font: fitted]).width <= 122 || fitted.pointSize == 9)
        let forcedFloor = PetView.fittingFont(for: longText, width: 1, size: 12, minimum: 9, weight: .medium)
        precondition(forcedFloor.pointSize == 9)
        // Pose transitions reach the complete image and return smoothly to rest.
        for duration in [CGFloat(0.6), 1.2, 4.0] {
            precondition(PetView.poseOpacity(phase: 0, duration: duration) == 0)
            precondition(PetView.poseOpacity(phase: 0.5, duration: duration) == 1)
            precondition(PetView.poseOpacity(phase: 1, duration: duration) == 0)
        }
        let pet = PetView(frame: NSRect(origin: .zero, size: PetView.preferredSize))
        pet.onRecord = { [weak pet] row in pet?.counts[row] += 1 }
        pet.onUndo = { [weak pet] row in pet?.counts[row] -= 1 }
        let petControls = pet.subviews.compactMap { $0 as? NSButton }
        let buttons = petControls.filter { $0.tag < 3 }, minus = petControls.filter { (10...12).contains($0.tag) }
        let eye = petControls.first { $0.tag == 20 }!, coin = petControls.first { $0.tag == 30 }!
        let eventButton = petControls.first { $0.tag == 40 }!
        precondition(minus.count == 3 && minus.allSatisfy { $0.isHidden })
        precondition(buttons.count == 3)
        for size in [PetView.minimumSize, PetView.preferredSize, NSSize(width: 620, height: 390)] {
            pet.setFrameSize(size); pet.layoutSubtreeIfNeeded()
            precondition((buttons + [eye, coin, eventButton]).allSatisfy { !$0.frame.isEmpty && pet.bounds.contains($0.frame) })
        }
        let petWindow = NSWindow(contentRect: pet.bounds, styleMask: .borderless, backing: .buffered, defer: false)
        petWindow.contentView = pet; petWindow.orderFrontRegardless()
        let reduced = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        for row in 0..<3 {
            buttons[row].performClick(nil)
            precondition(pet.activeMotion == (reduced ? nil : activities[row]))
        }
        if !reduced {
            // Give the actual view timer time to loop, then finish. Other moves cannot interrupt it.
            RunLoop.main.run(until: Date().addingTimeInterval(2))
            pet.play(.wave); precondition(pet.activeMotion == .sip)
            RunLoop.main.run(until: Date().addingTimeInterval(3.2))
            precondition(pet.activeMotion == nil)
        }
        precondition(pet.counts == [1, 1, 1])
        petWindow.orderOut(nil)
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
                    let end = tail.drop(while: { "0123456789.".contains($0) }).startIndex
                    guard end < tail.endIndex, "@dfs%".contains(tail[end]) else { rest = tail; continue }
                    if end < tail.endIndex { let mark = String(tail[tail.startIndex...end]); if mark != "%" { found.append(mark) }; rest = tail[tail.index(after: end)...] } else { break }
                }
                return found
            }
            precondition(!chinese.isEmpty && marks(english) == marks(chinese), "Placeholders differ: \(english)")
        }
        for avatar in Avatar.allCases { precondition(avatar.thumbnail.tiffRepresentation != nil) }
        pet.collapsed = true; precondition(petControls.allSatisfy { $0.isHidden })
        pet.setFrameSize(PetView.miniSize)
        let surface = pet.bitmapImageRepForCachingDisplay(in: pet.bounds)!
        pet.cacheDisplay(in: pet.bounds, to: surface)
        // Inside the old circular track but above the cat's ears: wallpaper must show through.
        let mid = surface.pixelsWide / 2
        precondition(surface.colorAt(x: mid, y: surface.pixelsHigh / 6)!.alphaComponent < 0.05)
        precondition(surface.colorAt(x: mid, y: surface.pixelsHigh / 2)!.alphaComponent > 0.5)
        pet.setFrameSize(PetView.preferredSize)
        pet.collapsed = false; precondition(buttons.allSatisfy { !$0.isHidden })
        let name = "DashboardSmoke.\(UUID().uuidString)"
        let prefs = UserDefaults(suiteName: name)!
        defer { prefs.removePersistentDomain(forName: name) }
        // First-launch detection must not mistake a restored window or returning player for a newcomer.
        precondition(WelcomeGuide.shouldShow(defaults: prefs))
        prefs.set("0 0 100 100", forKey: "NSWindow Frame WorkPetPositionV3")
        precondition(!WelcomeGuide.shouldShow(defaults: prefs))
        prefs.removeObject(forKey: "NSWindow Frame WorkPetPositionV3")
        prefs.set("0 0 100 100", forKey: "NSWindow Frame WorkPetPositionV2")
        precondition(!WelcomeGuide.shouldShow(defaults: prefs))
        prefs.removeObject(forKey: "NSWindow Frame WorkPetPositionV2")
        prefs.set(true, forKey: "welcomed")
        precondition(!WelcomeGuide.shouldShow(defaults: prefs))
        prefs.removeObject(forKey: "welcomed")
        precondition(WelcomeGuide.shouldShow(defaults: prefs))
        precondition(WelcomeGuide.destination(for: .alertFirstButtonReturn) == .games)
        precondition(WelcomeGuide.destination(for: .alertSecondButtonReturn) == .salary)
        precondition(WelcomeGuide.destination(for: .alertThirdButtonReturn) == .later)
        precondition(WelcomeGuide.destination(for: .cancel) == .later)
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
        // Verify every cat action frame and use the real bundled artwork in the screenshots.
        Avatar.frameDirectoryForTests = URL(fileURLWithPath: "Resources/Frames", isDirectory: true)
        defer { Avatar.frameDirectoryForTests = nil }
        // Cover the bundled sprite, built-in fallback art, custom photos and every accessory.
        let fallbackAvatars: [Avatar] = [.cat, .shiba, .panda, .rabbit, .bear, .frog, .penguin, .capybara]
        for character in fallbackAvatars {
            precondition(Avatar.frameRect.contains(character.headwearRect))
            let plain = character.portrait()
            precondition(plain.size == NSSize(width: 108, height: 108) && plain.tiffRepresentation != nil)
            for accessory in PetCare.accessories {
                let dressed = character.portrait(accessory: accessory.icon)
                precondition(dressed.tiffRepresentation != nil && dressed.tiffRepresentation != plain.tiffRepresentation)
            }
        }
        for visible in [NSRect(x: 35, y: 4, width: 12, height: 90), NSRect(x: -18, y: 2, width: 160, height: 100), NSRect(x: 80, y: 92, width: 20, height: 20)] {
            precondition(Avatar.frameRect.contains(Avatar.headwearRect(for: visible)))
        }
        let photoFixture = NSImage(size: NSSize(width: 180, height: 90), flipped: true) { rect in
            NSColor.systemBlue.setFill(); NSBezierPath(rect: rect).fill(); return true
        }
        let plainPhoto = Avatar.cat.portrait(photo: photoFixture)
        let dressedPhoto = Avatar.cat.portrait(photo: photoFixture, accessory: "👑")
        precondition(plainPhoto.tiffRepresentation != nil && dressedPhoto.tiffRepresentation != plainPhoto.tiffRepresentation)
        for (action, milliseconds) in Avatar.timing {
            for index in milliseconds.indices {
                guard let image = Avatar.cat.frame(action, index), let bitmap = image.representations.first as? NSBitmapImageRep else {
                    preconditionFailure("Missing bundled cat frame: \(action)/\(index)")
                }
                precondition(bitmap.pixelsWide == 256 && bitmap.pixelsHigh == 256 && bitmap.hasAlpha)
            }
        }
        // Capture the actual native game screens in both languages for visual review in CI.
        let oldLanguage = Lang.choice
        defer { Lang.choice = oldLanguage }
        let captureDir = URL(fileURLWithPath: "build/screenshots", isDirectory: true)
        try! FileManager.default.createDirectory(at: captureDir, withIntermediateDirectories: true)
        prefs.set([6, 3, 2, 3, 1, 2], forKey: "game.shop.levels")
        prefs.set([true, true, false, true, false, false], forKey: "game.shop.dishes")
        prefs.set([true, true, true], forKey: "game.shop.staff")
        prefs.set(50_000, forKey: "game.coins")
        for language in ["en", "zh"] {
            Lang.choice = language
            // Exact balances and event controls remain understandable, and hiding salary also hides it from accessibility.
            pet.coins = 188_000_000_000_000; pet.energy = 42
            pet.earnings = "S$123.45"; pet.status = "At work"
            pet.fortune = nil; pet.earningsHidden = false
            pet.reloadText(); pet.layoutSubtreeIfNeeded()
            let balanceLabel = coin.accessibilityLabel() ?? ""
            precondition(balanceLabel.contains("188000000000000") && balanceLabel.contains("42"))
            precondition(balanceLabel == coin.toolTip)
            precondition(balanceLabel.contains(language == "zh" ? "准确余额" : "Exact balance"))
            precondition(eventButton.accessibilityLabel() == (language == "zh" ? "抽取今日事件" : "Draw today's event"))
            pet.fortune = "🌟 " + L("Chaos Day"); pet.layoutSubtreeIfNeeded()
            precondition(eventButton.accessibilityLabel() == pet.fortune)
            precondition((pet.accessibilityLabel() ?? "").contains("S$123.45"))
            pet.earningsHidden = true
            let hiddenLabel = pet.accessibilityLabel() ?? ""
            precondition(!hiddenLabel.contains("123.45") && hiddenLabel.contains(language == "zh" ? "金额已隐藏" : "Earnings hidden"))
            pet.earningsHidden = false
            pet.coins = Int.max; pet.energy = Int.max; pet.gift = true
            for (size, label) in [(PetView.minimumSize, "compact"), (PetView.preferredSize, "standard"), (NSSize(width: 620, height: 390), "wide")] {
                pet.setFrameSize(size); pet.layoutSubtreeIfNeeded()
                precondition(pet.bounds.contains(coin.frame) && pet.bounds.contains(eventButton.frame))
                precondition(!coin.frame.intersects(eventButton.frame))
                precondition((buttons + minus + [eye]).allSatisfy { !coin.frame.intersects($0.frame) })
                precondition(coin.frame.minY > eventButton.frame.maxY)
                let image = pet.bitmapImageRepForCachingDisplay(in: pet.bounds)!
                pet.cacheDisplay(in: pet.bounds, to: image)
                try! image.representation(using: .png, properties: [:])!.write(to: captureDir.appendingPathComponent("pet-card-\(label)-\(language).png"))
            }
            pet.setFrameSize(PetView.preferredSize); pet.gift = false
            let welcome = WelcomeGuide.makeAlert()
            let expectedButtons = language == "zh" ? ["开始游戏", "设置工资…", "以后再说"] : ["Play now", "Set Salary…", "Later"]
            precondition(welcome.buttons.map { $0.title } == expectedButtons)
            precondition(welcome.informativeText.contains(language == "zh" ? "翻灯笼" : "Lantern Flip"))
            precondition(welcome.informativeText.contains(language == "zh" ? "工资记录为可选功能" : "Salary tracking is optional"))
            precondition(welcome.informativeText.contains(language == "zh" ? "今日活动" : "today’s event"))
            let gameStore = GameStore(defaults: prefs)
            _ = gameStore.drawWorldEvent { _ in 0 }
            let games = GameWindow(store: gameStore)
            games.avatarImage = { Avatar.cat.thumbnail }
            games.avatarName = { Avatar.cat.rawValue }
            // Exercise real navigation controls, not just direct screenshot page selection.
            let navigation = games.previewForTests(section: "Tasks")
            let navWindow = NSWindow(contentRect: navigation.bounds, styleMask: .borderless, backing: .buffered, defer: false)
            navWindow.contentView = navigation; navWindow.orderFrontRegardless()
            navigation.layoutSubtreeIfNeeded()
            func visibleButton(_ title: String) -> NSButton {
                children(navigation).compactMap { $0 as? NSButton }.first {
                    $0.title == title && !$0.isHiddenOrHasHiddenAncestor && $0.isEnabled
                }!
            }
            let sectionPicker = children(navigation).compactMap { $0 as? NSSegmentedControl }.first {
                $0.segmentCount == 5 && $0.label(forSegment: 0) == L("Shop")
            }!
            func selectSection(_ index: Int) {
                sectionPicker.selectedSegment = index
                NSApp.sendAction(sectionPicker.action!, to: sectionPicker.target, from: sectionPicker)
            }
            func backTo(_ label: String, page: String, selected: Int) {
                let back = visibleButton("‹ " + L(label))
                precondition(back.accessibilityLabel() == String(format: L("Back to %@"), L(label)))
                precondition(back.toolTip == back.accessibilityLabel())
                precondition(navigation.bounds.contains(back.convert(back.bounds, to: navigation)))
                back.performClick(nil)
                precondition(gameStore.tab == page && sectionPicker.selectedSegment == selected)
            }
            let coinsBeforeNavigation = gameStore.coins
            let missionsBeforeNavigation = gameStore.eventMissions.indices.map { gameStore.eventProgress($0) }
            visibleButton(L("How to play")).performClick(nil)
            precondition(gameStore.tab == "Guide" && sectionPicker.selectedSegment == 3)
            backTo("Events", page: "Tasks", selected: 3)
            // Economic Crisis begins with Mine. The mission shortcut must return to Events.
            precondition(gameStore.eventMissions.first?.game == .mine)
            visibleButton(L("Play")).performClick(nil)
            precondition(gameStore.tab == "Mine" && sectionPicker.selectedSegment == 3)
            backTo("Events", page: "Tasks", selected: 3)
            selectSection(2)
            precondition(gameStore.tab == "Games")
            visibleButton(L("How to play")).performClick(nil)
            backTo("Games", page: "Games", selected: 2)
            _ = games.previewForTests(section: "Lantern Flip")
            backTo("Mini Games", page: "Mini Games", selected: 2)
            backTo("Games", page: "Games", selected: 2)
            _ = games.previewForTests(section: "Casino Table")
            backTo("Casino", page: "Casino", selected: 2)
            backTo("Games", page: "Games", selected: 2)
            for (index, page) in [(0, "Shop"), (1, "Pet"), (3, "Tasks"), (4, "Week")] {
                selectSection(index)
                precondition(gameStore.tab == page)
            }
            precondition(GameWindow.quickDestinations.map { $0.page } == ["Games", "Mini Games", "Casino", "Shop", "Pet", "Tasks", "Week"])
            precondition(gameStore.coins == coinsBeforeNavigation)
            precondition(gameStore.eventMissions.indices.map { gameStore.eventProgress($0) } == missionsBeforeNavigation)
            navWindow.contentView = nil; navWindow.orderOut(nil)
            // Isolated wardrobe fixture: purchasing once, taking off and re-wearing must not change prices.
            let wardrobeKey = name + ".Wardrobe." + language
            let wardrobePrefs = UserDefaults(suiteName: wardrobeKey)!
            defer { wardrobePrefs.removePersistentDomain(forName: wardrobeKey) }
            let wardrobeStore = GameStore(defaults: wardrobePrefs)
            wardrobeStore.coins = 1000
            let wardrobe = GameWindow(store: wardrobeStore)
            wardrobe.avatarName = { "cat" }
            let wardrobePanel = wardrobe.previewForTests(section: "Pet")
            let wardrobeWindow = NSWindow(contentRect: wardrobePanel.bounds, styleMask: .borderless, backing: .buffered, defer: false)
            wardrobeWindow.contentView = wardrobePanel; wardrobeWindow.orderFrontRegardless()
            wardrobePanel.layoutSubtreeIfNeeded()
            let flower = PetCare.accessories[0]
            let buyLabel = String(format: L("Buy %@ for %@ coins"), L(flower.name), String(flower.cost))
            let buy = children(wardrobePanel).compactMap { $0 as? NSButton }.first { $0.accessibilityLabel() == buyLabel }!
            let portrait = children(wardrobePanel).compactMap { $0 as? NSImageView }.first {
                ($0.accessibilityLabel() ?? "").hasPrefix(String(format: L("Pet preview: %@"), ""))
            }!
            let before = portrait.image?.tiffRepresentation
            buy.performClick(nil)
            precondition(wardrobeStore.coins == 1000 - flower.cost && wardrobeStore.owned == [flower.icon] && wardrobeStore.wearing == flower.icon)
            precondition(portrait.image?.tiffRepresentation != before)
            precondition(buy.accessibilityLabel() == String(format: L("Take off %@"), L(flower.name)))
            buy.performClick(nil)
            precondition(wardrobeStore.coins == 1000 - flower.cost && wardrobeStore.owned == [flower.icon] && wardrobeStore.wearing == nil)
            precondition(portrait.image?.tiffRepresentation == before)
            buy.performClick(nil)
            precondition(wardrobeStore.coins == 1000 - flower.cost && wardrobeStore.wearing == flower.icon)
            let wardrobeImage = wardrobePanel.bitmapImageRepForCachingDisplay(in: wardrobePanel.bounds)!
            wardrobePanel.cacheDisplay(in: wardrobePanel.bounds, to: wardrobeImage)
            try! wardrobeImage.representation(using: .png, properties: [:])!.write(to: captureDir.appendingPathComponent("wardrobe-\(language).png"))
            let petModes = children(wardrobePanel).compactMap { $0 as? NSSegmentedControl }.first { $0.segmentCount == 3 && $0.label(forSegment: 2) == L("Care journal") }!
            petModes.selectedSegment = 2
            NSApp.sendAction(petModes.action!, to: petModes.target, from: petModes)
            wardrobePanel.layoutSubtreeIfNeeded()
            let brush = children(wardrobePanel).compactMap { $0 as? NSButton }.first { $0.title == L("Brush your pet") }!
            let careCoins = wardrobeStore.coins, careEnergy = wardrobeStore.energy, careXP = wardrobeStore.xp
            precondition(brush.isEnabled && !brush.isHiddenOrHasHiddenAncestor)
            brush.performClick(nil)
            precondition(!brush.isEnabled && brush.title == L("Brushed today") && wardrobeStore.careJournal.total == 1)
            precondition(wardrobeStore.coins == careCoins && wardrobeStore.energy == careEnergy && wardrobeStore.xp == careXP)
            let journalImage = wardrobePanel.bitmapImageRepForCachingDisplay(in: wardrobePanel.bounds)!
            wardrobePanel.cacheDisplay(in: wardrobePanel.bounds, to: journalImage)
            try! journalImage.representation(using: .png, properties: [:])!.write(to: captureDir.appendingPathComponent("care-journal-\(language).png"))
            wardrobeWindow.contentView = nil; wardrobeWindow.orderOut(nil)
            // Exercise exact typed wagers and Max in an isolated high-balance wallet without placing a bet.
            let wagerKey = name + ".Wager." + language
            let wagerPrefs = UserDefaults(suiteName: wagerKey)!
            defer { wagerPrefs.removePersistentDomain(forName: wagerKey) }
            let wagerStore = GameStore(defaults: wagerPrefs)
            wagerStore.coins = 9_007_199_254_740_993
            let wagerGames = GameWindow(store: wagerStore)
            let wagerPanel = wagerGames.previewForTests(section: "Casino Table")
            let wagerWindow = NSWindow(contentRect: wagerPanel.bounds, styleMask: .borderless, backing: .buffered, defer: false)
            wagerWindow.contentView = wagerPanel; wagerWindow.orderFrontRegardless(); wagerPanel.layoutSubtreeIfNeeded()
            let wager = children(wagerPanel).compactMap { $0 as? NSTextField }.first { $0.accessibilityLabel() == L("Virtual coin wager") }!
            let maxBet = children(wagerPanel).compactMap { $0 as? NSButton }.first { $0.title == L("Max bet") }!
            let deal = children(wagerPanel).compactMap { $0 as? NSButton }.first { $0.title == String(format: L("Deal · %@ coins"), Num.short(100)) }!
            func enterWager(_ amount: String) {
                wager.stringValue = amount
                wagerGames.controlTextDidChange(Notification(name: NSControl.textDidChangeNotification, object: wager))
            }
            enterWager("2,000,000,000,001")
            precondition(deal.isEnabled && wager.toolTip == String(format: L("Exact wager: %@ coins"), "2000000000001"))
            enterWager("9007199254740994")
            precondition(!deal.isEnabled && wager.stringValue == "9007199254740994")
            enterWager("0.5"); precondition(!deal.isEnabled && wager.stringValue == "0.5")
            maxBet.performClick(nil)
            precondition(wager.stringValue == "9007199254740993" && deal.isEnabled)
            precondition(wagerStore.coins == 9_007_199_254_740_993 && wagerStore.casinoRoundsToday == 0)
            wagerWindow.contentView = nil; wagerWindow.orderOut(nil)
            for (section, manage, filename) in [
                ("Shop", false, "cafe"), ("Shop", true, "management"), ("Sudoku", false, "mewdoku"),
                ("Pet", false, "pet"), ("Games", false, "games"), ("Mini Games", false, "mini-games"),
                ("Lantern Flip", false, "lantern-flip"), ("Courier Trail", false, "courier-trail"), ("Casino", false, "casino"), ("Casino Table", false, "casino-blackjack"),
                ("Casino Table", true, "casino-texas"), ("Tasks", false, "tasks"), ("Guide", false, "guide")
            ] {
                let panel = games.previewForTests(section: section, management: manage)
                let fixture = NSWindow(contentRect: panel.bounds, styleMask: .borderless, backing: .buffered, defer: false)
                fixture.contentView = panel; fixture.orderFrontRegardless()
                panel.layoutSubtreeIfNeeded()
                if section == "Shop" && manage {
                    let levels = gameStore.shopLevels, coins = gameStore.coins
                    gameStore.shopLevels = Array(repeating: 50, count: GameStore.stations.count); games.refresh()
                    let labels = { children(panel).compactMap { ($0 as? NSTextField)?.stringValue } }
                    precondition(labels().contains { $0.contains(String(format: L("Shop levels %d/%d · Maxed stations %d/%d"), 300, 360, 0, 6)) && $0.contains(L("Culinary dynasty")) })
                    gameStore.shopLevels = Array(repeating: 60, count: GameStore.stations.count); games.refresh()
                    precondition(labels().contains { $0.contains(String(format: L("Shop levels %d/%d · Maxed stations %d/%d"), 360, 360, 6, 6)) && $0.contains(L("All six stations are fully upgraded!")) })
                    precondition(gameStore.coins == coins)
                    gameStore.shopLevels = levels; games.refresh()
                }
                if section == "Mini Games" {
                    let beforeEnergy = gameStore.energy
                    gameStore.energy = 0; games.refresh()
                    let labels = children(panel).compactMap { $0.accessibilityLabel() }
                    precondition(labels.contains { $0.hasPrefix(L("Fishing") + ".") && $0.contains(L("Need 1 energy")) })
                    precondition(labels.contains { $0.hasPrefix(L("Mine") + ".") && $0.contains(L("Practice · no coins")) })
                    precondition(labels.contains { $0.hasPrefix("2048.") && $0.contains(L("No energy cost")) })
                    precondition(labels.contains { $0.hasPrefix(L("Lantern Flip") + ".") && $0.contains(L("Free · no coins")) })
                    precondition(labels.contains { $0.hasPrefix(L("Courier Trail") + ".") && $0.contains(L("Free · no coins")) })
                    gameStore.energy = max(1, beforeEnergy); games.refresh()
                    precondition(children(panel).compactMap { $0.accessibilityLabel() }.contains { $0.hasPrefix(L("Fishing") + ".") && $0.contains(L("1 energy · Rewarded")) })
                    gameStore.energy = beforeEnergy; games.refresh()
                    let mineTile = children(panel).first { $0.accessibilityLabel()?.hasPrefix(L("Mine") + ".") == true }!
                    let fishingTile = children(panel).first { $0.accessibilityLabel()?.hasPrefix(L("Fishing") + ".") == true }!
                    precondition(mineTile.acceptsFirstResponder && fixture.makeFirstResponder(mineTile))
                    func key(_ code: UInt16) -> NSEvent {
                        NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: fixture.windowNumber,
                                         context: nil, characters: "", charactersIgnoringModifiers: "", isARepeat: false, keyCode: code)!
                    }
                    mineTile.keyDown(with: key(124))
                    precondition(fixture.firstResponder === fishingTile)
                    let wallet = gameStore.coins
                    fishingTile.keyDown(with: key(36))
                    precondition(gameStore.tab == "Fishing" && gameStore.energy == beforeEnergy && gameStore.coins == wallet)
                    _ = games.previewForTests(section: "Mini Games")
                }
                if section == "Courier Trail" {
                    let buttons = children(panel).compactMap { $0 as? NSButton }
                    let squares = buttons.filter { ["🐾", "■", "·", "📦", "🏠", "○"].contains($0.title) }
                    precondition(squares.count == 16 && squares.filter { $0.title == "📦" }.count == 3)
                    let initial = squares.map { $0.title }, energy = gameStore.energy, coins = gameStore.coins
                    let move = squares.first { $0.isEnabled }!
                    let undo = buttons.first { $0.title == L("Undo") }!, retry = buttons.first { $0.title == L("Retry puzzle") }!
                    precondition(!undo.isEnabled && !retry.isEnabled)
                    move.performClick(nil)
                    precondition(move.title == "🐾" && undo.isEnabled && retry.isEnabled)
                    undo.performClick(nil)
                    precondition(squares.map { $0.title } == initial)
                    precondition(gameStore.energy == energy && gameStore.coins == coins)
                    move.performClick(nil); retry.performClick(nil)
                    precondition(squares.map { $0.title } == initial && !retry.isEnabled)
                }
                if section == "Lantern Flip" {
                    let buttons = children(panel).compactMap { $0 as? NSButton }
                    let on = language == "zh" ? "灯亮" : "Lantern on"
                    let off = language == "zh" ? "灯灭" : "Lantern off"
                    let lanterns = buttons.filter { $0.title == on || $0.title == off }
                    precondition(lanterns.count == 9 && lanterns.allSatisfy { $0.isEnabled })
                    let target = lanterns[0]
                    let title = target.title
                    let initial = lanterns.map { $0.title }
                    let energy = gameStore.energy, coins = gameStore.coins
                    let hint = buttons.first { $0.title == L("Show hint") }!
                    precondition(hint.isEnabled)
                    hint.performClick(nil)
                    precondition(lanterns.map { $0.title } == initial && gameStore.energy == energy && gameStore.coins == coins)
                    let undo = buttons.first { $0.title == L("Undo") }!
                    let retry = buttons.first { $0.title == L("Retry puzzle") }!
                    precondition(!undo.isEnabled && !retry.isEnabled)
                    target.performClick(nil)
                    precondition(target.title != title && gameStore.energy == energy && gameStore.coins == coins)
                    precondition(undo.isEnabled && retry.isEnabled)
                    undo.performClick(nil)
                    precondition(lanterns.map { $0.title } == initial && !undo.isEnabled)
                    target.performClick(nil); retry.performClick(nil)
                    precondition(lanterns.map { $0.title } == initial && !retry.isEnabled && gameStore.energy == energy && gameStore.coins == coins)
                    let restart = buttons.first { $0.title == L("New game") }!
                    restart.performClick(nil)
                    precondition(lanterns.allSatisfy { $0.isEnabled } && gameStore.energy == energy && gameStore.coins == coins)
                }
                let image = panel.bitmapImageRepForCachingDisplay(in: panel.bounds)!
                panel.cacheDisplay(in: panel.bounds, to: image)
                try! image.representation(using: .png, properties: [:])!.write(to: captureDir.appendingPathComponent("\(filename)-\(language).png"))
                fixture.contentView = nil; fixture.orderOut(nil)
            }
            // The player can choose cafe challenges in both languages without spending anything.
            let cafePanel = games.previewForTests(section: "Shop")
            let cafeWindow = NSWindow(contentRect: cafePanel.bounds, styleMask: .borderless, backing: .buffered, defer: false)
            cafeWindow.contentView = cafePanel; cafeWindow.orderFrontRegardless()
            let cafeSelectors = children(cafePanel).compactMap { $0 as? NSSegmentedControl }
            let shopPicker = cafeSelectors.first { $0.segmentCount == 4 && $0.label(forSegment: 1) == L("Cafe shift") }!
            shopPicker.selectedSegment = 1
            NSApp.sendAction(shopPicker.action!, to: shopPicker.target, from: shopPicker)
            cafePanel.layoutSubtreeIfNeeded()
            let challenges = children(cafePanel).compactMap { $0 as? NSSegmentedControl }.first { $0.segmentCount == 3 && $0.label(forSegment: 0) == L("Quick shift") }!
            precondition(challenges.selectedSegment == 1 && challenges.isEnabled && !challenges.isHiddenOrHasHiddenAncestor)
            let beforeCafeCoins = gameStore.coins, beforeCafeEnergy = gameStore.energy
            for (index, mode) in CafeShiftMode.allCases.enumerated() {
                challenges.selectedSegment = index
                NSApp.sendAction(challenges.action!, to: challenges.target, from: challenges)
                cafePanel.layoutSubtreeIfNeeded()
                let visibleLabels = children(cafePanel).compactMap { $0 as? NSTextField }.filter { !$0.isHiddenOrHasHiddenAncestor }.map { $0.stringValue }
                let expected = String(format: L("%d s · %d orders · Rewards ×%d"), Int(mode.duration), mode.baseOrders + (gameStore.shopStaff[2] ? 2 : 0), gameStore.arcadeMultiplier)
                precondition(visibleLabels.contains(expected))
                precondition(gameStore.coins == beforeCafeCoins && gameStore.energy == beforeCafeEnergy)
            }
            let cafeImage = cafePanel.bitmapImageRepForCachingDisplay(in: cafePanel.bounds)!
            cafePanel.cacheDisplay(in: cafePanel.bounds, to: cafeImage)
            try! cafeImage.representation(using: .png, properties: [:])!.write(to: captureDir.appendingPathComponent("cafe-challenges-\(language).png"))
            cafeWindow.contentView = nil; cafeWindow.orderOut(nil)
            // Collect all ready event rewards using the real button in both languages.
            let bulkKey = name + ".Bulk." + language
            let bulkPrefs = UserDefaults(suiteName: bulkKey)!
            defer { bulkPrefs.removePersistentDomain(forName: bulkKey) }
            let bulk = GameStore(defaults: bulkPrefs)
            _ = bulk.drawWorldEvent { _ in 0 }
            for mission in bulk.eventMissions {
                for _ in 0..<mission.goal { bulk.recordEventGame(mission.game, score: max(1, mission.minimum)) }
            }
            let bulkGames = GameWindow(store: bulk)
            let bulkPanel = bulkGames.previewForTests(section: "Tasks")
            let bulkWindow = NSWindow(contentRect: bulkPanel.bounds, styleMask: .borderless, backing: .buffered, defer: false)
            bulkWindow.contentView = bulkPanel; bulkWindow.orderFrontRegardless()
            bulkPanel.layoutSubtreeIfNeeded()
            let claimAll = children(bulkPanel).compactMap { $0 as? NSButton }.first {
                $0.title == String(format: L("Claim ready rewards (%d)"), 5)
            }!
            precondition(claimAll.isEnabled)
            claimAll.performClick(nil)
            precondition(bulk.eventFinished && bulk.eventClaimedCount == 4 && !claimAll.isEnabled)
            precondition(claimAll.title == String(format: L("Claim ready rewards (%d)"), 0))
            let eventPicker = children(bulkPanel).compactMap { $0 as? NSSegmentedControl }.first {
                $0.segmentCount == 3 && $0.label(forSegment: 1) == L("Event collection")
            }!
            eventPicker.selectedSegment = 1
            NSApp.sendAction(eventPicker.action!, to: eventPicker.target, from: eventPicker)
            bulkPanel.layoutSubtreeIfNeeded()
            let collectionLabels = children(bulkPanel).compactMap { $0 as? NSTextField }.filter { !$0.isHiddenOrHasHiddenAncestor }
            precondition(collectionLabels.contains { $0.stringValue == String(format: L("%d/%d event types · %@ total chests"), 1, 10, "1") })
            for event in WorldEvent.all {
                precondition(collectionLabels.contains { $0.stringValue.contains(L(event.name)) && $0.stringValue.contains(L(event.chest)) })
            }
            let collectionImage = bulkPanel.bitmapImageRepForCachingDisplay(in: bulkPanel.bounds)!
            bulkPanel.cacheDisplay(in: bulkPanel.bounds, to: collectionImage)
            try! collectionImage.representation(using: .png, properties: [:])!.write(to: captureDir.appendingPathComponent("event-collection-\(language).png"))
            eventPicker.selectedSegment = 2
            NSApp.sendAction(eventPicker.action!, to: eventPicker.target, from: eventPicker)
            precondition(eventPicker.selectedSegment == 2)
            bulkWindow.contentView = nil; bulkWindow.orderOut(nil)
            // Rotated Chaos Day must show stage numbers in order in both languages.
            let chaosKey = name + ".Chaos." + language
            let chaosPrefs = UserDefaults(suiteName: chaosKey)!
            defer { chaosPrefs.removePersistentDomain(forName: chaosKey) }
            let chaos = GameStore(defaults: chaosPrefs)
            let chaosIndex = WorldEvent.all.firstIndex { $0.name == "Chaos Day" }!
            let chaosTicket = WorldEvent.all.prefix(chaosIndex).reduce(0) { $0 + $1.weight }
            _ = chaos.drawWorldEvent { n in n == 4 ? 2 : chaosTicket }
            let chaosGames = GameWindow(store: chaos)
            let chaosPanel = chaosGames.previewForTests(section: "Tasks")
            let labels = children(chaosPanel).compactMap { ($0 as? NSTextField)?.stringValue }
            let stages = language == "zh" ? ["封印一", "封印二", "封印三", "封印四"] : ["Seal one", "Seal two", "Seal three", "Seal four"]
            let expectedGames: [EventGame] = [.match, .snake, .dice, .higher]
            for (i, stage) in stages.enumerated() {
                precondition(labels.contains { $0.hasPrefix(stage + "\n" + L(expectedGames[i].rawValue) + " · ") },
                             "Wrong Chaos Day mission label: \(stage), \(language)")
            }
            let fixture = NSWindow(contentRect: chaosPanel.bounds, styleMask: .borderless, backing: .buffered, defer: false)
            fixture.contentView = chaosPanel; fixture.orderFrontRegardless()
            chaosPanel.layoutSubtreeIfNeeded()
            let image = chaosPanel.bitmapImageRepForCachingDisplay(in: chaosPanel.bounds)!
            chaosPanel.cacheDisplay(in: chaosPanel.bounds, to: image)
            try! image.representation(using: .png, properties: [:])!.write(to: captureDir.appendingPathComponent("chaos-\(language).png"))
            fixture.contentView = nil; fixture.orderOut(nil)
        }
        print("Native salary dashboard, pet layout, activity buttons and game screenshot fixtures passed.")
    }
}
