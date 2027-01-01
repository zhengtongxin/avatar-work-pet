import Foundation

@main enum GameTests {
    static func testCourierTrail() {
        func solve(_ round: CourierTrail) -> [Int]? {
            if round.solved { return round.path }
            for index in 0..<16 where round.canMove(index) {
                var next = round; precondition(next.move(index))
                if let result = solve(next) { return result }
            }
            return nil
        }
        for id in 0..<CourierTrail.layoutCount {
            var round = CourierTrail(layoutID: id)
            precondition(round.parcels.count == 3 && round.walls.count == 2 && round.moves == 0 && !round.solved)
            precondition(!round.move(-1) && !round.move(16) && !round.move(round.home) && !round.move(round.start))
            let solution = solve(round)!
            precondition(solution.first == round.start && solution.last == round.home && Set(solution).count == solution.count)
            for index in solution.dropFirst() { precondition(round.move(index)) }
            precondition(round.solved && round.collected == 3 && round.moves == solution.count - 1)
            precondition(!round.move(round.start))
            round.undo(); precondition(!round.solved && round.canMove(round.home))
            precondition(round.move(round.home) && round.solved)
            round.retry(); precondition(round.moves == 0 && round.collected == 0 && !round.canUndo)
            precondition(CourierTrail.fresh(excluding: id) { _ in 0 }.layoutID != id)
        }
    }

    /// End-to-end v8 migration: old gift, shop, care, free-puzzle records, event chest and pending wager survive every milestone.
    static func testV8Upgrade(defaultsPrefix: String) {
        let key = defaultsPrefix + ".V8Upgrade"
        let prefs = UserDefaults(suiteName: key)!
        defer { prefs.removePersistentDomain(forName: key) }
        let old = GameStore(defaults: prefs)
        var day = "2027-01-01"; old.today = { day }
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        old.coins = 100_000_000_000_000
        precondition(old.claimV7WelcomeGift(.keep) == 88_000_000_000_000)
        old.recordUpdateBuild(104)
        old.shopLevels = Array(repeating: 60, count: GameStore.stations.count)
        prefs.set(Int(now.timeIntervalSince1970), forKey: "game.shop.since")
        prefs.set(Int(now.timeIntervalSince1970), forKey: "game.shop.orders")
        old.owned = ["👑"]; old.wearing = "👑"
        old.board = Board2048.fresh { _ in 0 }
        for next in ["2027-01-01", "2027-01-02", "2027-01-03"] {
            day = next; precondition(old.brushPet())
        }
        precondition(old.careJournal.total == 3 && old.careJournal.title == "Trusted companion")
        var cafe = CafeRush(menu: [0], mode: .quick) { _ in 0 }
        while !cafe.over { precondition(cafe.serve(0, { _ in 0 }) > 0); cafe.step(0.2, { _ in 0 }) }
        precondition(old.recordCafeShift(cafe) && !old.recordCafeShift(cafe))
        var lantern = LanternFlip.fresh { _ in 0 }
        var courier = CourierTrail(layoutID: 0)
        let beforePuzzles = (old.coins, old.energy)
        precondition(!old.recordLanternSolve(lantern) && !old.recordCourierSolve(courier))
        while let hint = lantern.hint { lantern.press(hint) }
        for cell in [1, 2, 6, 7, 11, 15] { precondition(courier.move(cell)) }
        precondition(old.recordLanternSolve(lantern) && !old.recordLanternSolve(lantern))
        precondition(old.recordCourierSolve(courier) && !old.recordCourierSolve(courier))
        precondition(old.coins == beforePuzzles.0 && old.energy == beforePuzzles.1)
        _ = old.drawWorldEvent { _ in 0 }
        for mission in old.eventMissions { for _ in 0..<mission.goal {
            old.recordEventGame(mission.game, score: max(1, mission.minimum))
        } }
        precondition(old.claimReadyEvents().count == 5 && old.claimReadyEvents().count == 0)
        precondition(old.eventFinished && old.collectedEventTypes == 1 && old.totalEventChests == 1)
        old.energy = 22
        for _ in 0..<5 { precondition(old.feed(2, now: now)) }
        precondition(old.energy == 62 && old.feedingsToday == 5 && !old.feed(2, now: now))
        let balance = old.coins, board = old.board, xp = old.xp, net = old.casinoNetToday
        let stake = 2_000_000_000_001, extra = 1_000_000_000_007
        let id = old.beginCasino(bet: stake)!
        precondition(old.raiseCasino(id: id, bet: extra))
        let later = now.addingTimeInterval(100 * 24 * 3600), pending = old.shopPending(now: later)
        precondition(pending > 1_000_000_000_000)
        for build in 105...114 {
            let opened = GameStore(defaults: prefs); opened.today = { day }
            opened.recordUpdateBuild(build)
            precondition(opened.v7Choice == .keep && opened.claimV7WelcomeGift(.keep) == 0)
            precondition(opened.coins == balance - stake - extra && opened.xp == xp)
            precondition(opened.energy == 62 && opened.feedingsToday == 5 && opened.feedingEnergyToday == 40)
            precondition(opened.shopStars == 360 && opened.shopMaxedStations == 6 && opened.shopPending(now: later) == pending)
            precondition(opened.careJournal.total == 3 && !opened.canBrushPet)
            precondition(opened.record(CafeShiftMode.quick.ordersRecord) == 4 && opened.record(CafeShiftMode.quick.comboRecord) == 4)
            precondition(opened.record(lantern.recordKey) == lantern.moves && opened.record(courier.recordKey) == courier.moves)
            precondition(opened.eventFinished && opened.collectedEventTypes == 1 && opened.totalEventChests == 1)
            precondition(opened.owned == ["👑"] && opened.wearing == "👑" && opened.board == board)
        }
        let final = GameStore(defaults: prefs); final.today = { day }
        precondition(final.refundInterruptedCasinoWager() == stake + extra && final.refundInterruptedCasinoWager() == 0)
        precondition(final.coins == balance && final.casinoNetToday == net)
        precondition(final.collectShop(now: later) == pending && final.collectShop(now: later) == 0)
        precondition(final.coins == balance + pending && final.energy == 62)
        precondition(prefs.dictionary(forKey: "game.updateEnergy")?["build"] as? Int == 114)
    }

    static func testLargeCoinCredits(defaultsPrefix: String) {
        let key = defaultsPrefix + ".LargeCoinCredits"
        let prefs = UserDefaults(suiteName: key)!
        defer { prefs.removePersistentDomain(forName: key) }
        let store = GameStore(defaults: prefs); store.today = { "2027-06-01" }
        precondition(PetCare.boost(11) == 13 && PetCare.boost(Int.max) == Int.max)
        precondition(PetCare.gameBoost(Int.max / 2) == Int.max / 2 + Int.max / 10)
        store.coins = Int.max - 2
        precondition(store.creditCoins(Int.max) == 2 && store.coins == Int.max)
        precondition(store.creditCoins(1) == 0 && store.creditCoins(-1) == 0)
        store.setRecord("snake", 15)
        precondition(store.badgeReady("snake") && store.claimBadge("snake") == 0 && store.badgeClaimed("snake"))
        precondition(store.claimCheckIn() == 0 && !store.checkInReady)
        store.catchFish(Fishing.all[1])
        precondition(store.sellFish() == 0 && store.basket.isEmpty)
        let id = store.beginCasino(bet: 100)!
        precondition(store.coins == Int.max - 100 && store.settleCasino(id: id, returned: 500) == 100)
        precondition(store.coins == Int.max && store.settleCasino(id: id, returned: 500) == 0)
        let interrupted = store.beginCasino(bet: 100)!
        precondition(store.raiseCasino(id: interrupted, bet: 100))
        precondition(store.creditCoins(150) == 150)
        precondition(store.refundInterruptedCasinoWager() == 50 && store.coins == Int.max)
        precondition(store.refundInterruptedCasinoWager() == 0)
        prefs.set(["Golden Day": 3, "Blackout": 1, "Mystery Day": -1, "Unknown legacy event": 10], forKey: "game.eventCollection")
        precondition(store.collectedEventTypes == 2 && store.totalEventChests == 4)
        prefs.set(["Golden Day": Int.max, "Blackout": 1], forKey: "game.eventCollection")
        precondition(store.collectedEventTypes == 2 && store.totalEventChests == Int.max)
        prefs.set(-1, forKey: "game.coins")
        precondition(store.coins == 0 && store.creditCoins(Int.max) == Int.max)
    }

    static func testLanternFlip() {
        var round = LanternFlip.fresh { _ in 0 } // scramble presses 0, 1, 2
        precondition(round.mask == 58 && round.moves == 0 && !round.solved)
        precondition(round.optimalRemainingMoves == 3 && round.hint != nil && round.recordKey == LanternFlip.recordKey(for: 58))
        round.press(-1); round.press(9)
        precondition(round.mask == 58 && round.moves == 0)
        round.press(0)
        precondition(round.mask == 49 && round.moves == 1 && round.litCount == 3 && round.canUndo)
        round.undo()
        precondition(round.mask == 58 && round.moves == 0 && !round.canUndo)
        round.undo()
        precondition(round.mask == 58)
        round.press(0); round.press(1); round.retry()
        precondition(round.mask == 58 && round.moves == 0 && !round.canUndo)
        round.press(0); round.press(1); round.press(2)
        precondition(round.solved && round.moves == 3)
        round.press(4)
        precondition(round.solved && round.moves == 3)
        round.undo()
        precondition(!round.solved && round.moves == 2)
        round.press(2); precondition(round.solved)
        round.retry(); precondition(round.mask == 58 && round.moves == 0)
        for a in 0..<9 { for b in 0..<8 { for c in 0..<7 {
            let choices = [a, b, c]
            var available = Array(0..<9)
            let presses = choices.map { available.remove(at: $0) }
            var i = 0
            var puzzle = LanternFlip.fresh { _ in
                defer { i += 1 }
                return choices[i]
            }
            precondition(!puzzle.solved && LanternFlip.startingMasks.contains(puzzle.mask))
            var assisted = puzzle
            let minimum = assisted.optimalRemainingMoves
            precondition(minimum > 0 && minimum <= 3)
            for remaining in (1...minimum).reversed() {
                precondition(assisted.optimalRemainingMoves == remaining)
                guard let hint = assisted.hint else { preconditionFailure("missing lantern hint") }
                assisted.press(hint)
            }
            precondition(assisted.solved && assisted.hint == nil && assisted.moves == minimum)
            for press in presses { puzzle.press(press) }
            precondition(puzzle.solved)
        } } }
    }

    /// Combined returning-player fixture: update across all foundation builds with an interrupted high-stakes hand.
    static func testFoundationUpgrade(defaultsPrefix: String) {
        let key = defaultsPrefix + ".FoundationUpgrade"
        let defaults = UserDefaults(suiteName: key)!
        defer { defaults.removePersistentDomain(forName: key) }
        let day = "2027-01-01", now = Date(timeIntervalSince1970: 1_800_000_000)
        let old = GameStore(defaults: defaults)
        old.today = { day }
        old.coins = 100_000_000_000_000
        precondition(old.claimV7WelcomeGift(.keep) == 88_000_000_000_000)
        old.recordUpdateBuild(95)
        old.shopLevels = [40, 41, 42, 43, 44, 45]
        defaults.set([true, true, false, false, true, false], forKey: "game.shop.dishes")
        defaults.set([true, true, true], forKey: "game.shop.staff")
        defaults.set(Int(now.timeIntervalSince1970), forKey: "game.shop.since")
        defaults.set(Int(now.timeIntervalSince1970), forKey: "game.shop.orders")
        old.owned = ["👑", "🎀"]; old.wearing = "👑"
        old.fish = ["🐟": 12]; old.basket = ["🐟": 3]
        old.setRecord("snake", 24)
        old.board = Board2048.fresh { _ in 0 }
        _ = old.drawWorldEvent { _ in 0 }
        old.recordEventGame(.mine, score: 1)
        precondition(old.claimEvent(0) > 0)
        defaults.set(["Golden Day": 2], forKey: "game.eventCollection")
        old.energy = 22
        for _ in 0..<5 { precondition(old.feed(2, now: now)) }
        precondition(old.energy == 62 && old.feedingsToday == 5 && old.feedingEnergyToday == 40)
        let balance = old.coins, xp = old.xp, board = old.board, net = old.casinoNetToday
        let levels = old.shopLevels, dishes = old.shopDishes, staff = old.shopStaff
        let fish = old.fish, basket = old.basket, owned = old.owned, event = old.eventIndex
        let later = now.addingTimeInterval(100 * 24 * 3600)
        let pending = old.shopPending(now: later)
        precondition(pending > 1_000_000_000_000)
        let stake = 2_000_000_000_001, raise = 1_000_000_000_007
        let id = old.beginCasino(bet: stake)!
        precondition(old.raiseCasino(id: id, bet: raise))
        let reopened = GameStore(defaults: defaults)
        reopened.today = { day }
        for build in 96...104 {
            reopened.recordUpdateBuild(build)
            precondition(reopened.claimV7WelcomeGift(.keep) == 0)
            precondition(reopened.coins == balance - stake - raise && reopened.energy == 62)
        }
        precondition(reopened.refundInterruptedCasinoWager() == stake + raise)
        precondition(reopened.refundInterruptedCasinoWager() == 0 && reopened.coins == balance && reopened.casinoNetToday == net)
        precondition(reopened.v7Choice == .keep && reopened.xp == xp && reopened.feedingsToday == 5 && reopened.feedingEnergyToday == 40)
        precondition(reopened.shopLevels == levels && reopened.shopDishes == dishes && reopened.shopStaff == staff)
        precondition(reopened.owned == owned && reopened.wearing == "👑" && reopened.fish == fish && reopened.basket == basket)
        precondition(reopened.board == board && reopened.record("snake") == 24)
        precondition(reopened.eventIndex == event && reopened.eventClaimed(0) && reopened.eventCollection["Golden Day"] == 2)
        precondition(reopened.shopPending(now: later) == pending)
        precondition(reopened.collectShop(now: later) == pending && reopened.coins == balance + pending)
        precondition(reopened.collectShop(now: later) == 0)
        let final = GameStore(defaults: defaults); final.today = { day }
        precondition(final.coins == balance + pending && final.energy == 62 && final.eventClaimed(0) && final.v7Choice == .keep)
        precondition(defaults.dictionary(forKey: "game.updateEnergy")?["build"] as? Int == 104)
    }

    static func testBulkEventClaims(defaultsPrefix: String) {
        for (index, event) in WorldEvent.all.enumerated() {
            let key = defaultsPrefix + ".BulkEvent.\(index)"
            let prefs = UserDefaults(suiteName: key)!
            defer { prefs.removePersistentDomain(forName: key) }
            let store = GameStore(defaults: prefs); store.today = { "2027-01-01" }
            let ticket = WorldEvent.all.prefix(index).reduce(0) { $0 + $1.weight }
            _ = store.drawWorldEvent { n in min(ticket, n - 1) }
            precondition(store.eventClaimableCount == 0 && store.claimReadyEvents().count == 0)
            let missions = store.eventMissions
            precondition(store.eventLocked(-1) && store.eventLocked(missions.count))
            let first = missions[0]
            for _ in 0..<first.goal { store.recordEventGame(first.game, score: max(1, first.minimum)) }
            precondition(store.eventClaimableCount == 1)
            let firstReward = store.eventReward(0)
            let partial = store.claimReadyEvents()
            precondition(partial.count == 1 && partial.coins == firstReward && !partial.chest && store.eventClaimedCount == 1)
            for mission in missions.dropFirst() {
                for _ in 0..<mission.goal { store.recordEventGame(mission.game, score: max(1, mission.minimum)) }
            }
            store.coins = Int.max // zero payout must still mark completed rewards and chest as claimed.
            precondition(store.eventClaimableCount == 4)
            let done = store.claimReadyEvents()
            precondition(done.count == 4 && done.coins == 0 && done.chest && store.eventFinished && store.eventClaimedCount == 4)
            precondition(store.eventCollection[event.name] == 1 && store.eventClaimableCount == 0 && store.claimReadyEvents().count == 0)
            precondition(store.coins == Int.max)
        }
    }

    static func testCareJournal(defaultsPrefix: String) {
        let key = defaultsPrefix + ".CareJournal"
        let prefs = UserDefaults(suiteName: key)!
        defer { prefs.removePersistentDomain(forName: key) }
        let store = GameStore(defaults: prefs)
        var day = "2027-01-01"; store.today = { day }
        store.coins = 123_456; store.energy = 18; store.xp = 100
        precondition(store.canBrushPet && store.careJournal.title == "New friend" && store.careStreak == 0)
        precondition(store.brushPet() && !store.brushPet() && store.careJournal.total == 1 && store.careStreak == 1)
        day = "2027-01-02"; precondition(store.brushPet() && store.careStreak == 2)
        day = "2027-01-03"; precondition(store.brushPet() && store.careJournal.title == "Trusted companion")
        day = "2027-01-05"; precondition(store.careStreak == 0 && store.brushPet() && store.careStreak == 1)
        day = "2027-01-04"; precondition(!store.canBrushPet && !store.brushPet()) // a clock rollback cannot double-count.
        day = "2027-01-05"
        let reopened = GameStore(defaults: prefs); reopened.today = { day }
        precondition(reopened.careJournal.total == 4 && reopened.careJournal.best == 3 && reopened.careStreak == 1 && !reopened.canBrushPet)
        precondition(reopened.coins == 123_456 && reopened.xp == 100)
        // A date change may reset the ordinary daily pool; brushing itself never grants or spends energy.
        let energy = reopened.energy
        precondition(!reopened.brushPet() && reopened.energy == energy)
    }

    static func testExpandedShop(defaultsPrefix: String) {
        let key = defaultsPrefix + ".ExpandedShop"
        let prefs = UserDefaults(suiteName: key)!
        defer { prefs.removePersistentDomain(forName: key) }
        let store = GameStore(defaults: prefs)
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        store.coins = 100_000_000_000_000_000
        store.shopLevels = Array(repeating: 50, count: GameStore.stations.count)
        prefs.set(Int(now.timeIntervalSince1970), forKey: "game.shop.since")
        prefs.set(Int(now.timeIntervalSince1970), forKey: "game.shop.orders")
        precondition(store.shopStars == 300 && store.shopMaximumStars == 360 && store.shopMaxedStations == 0)
        precondition(GameStore.ranks[store.shopRank].1 == "World empire" && store.nextRankStars == 330)
        precondition(ArcadeEconomy.multiplier(stars: 300) == 101 && ArcadeEconomy.multiplier(stars: 360) == 121 && ArcadeEconomy.multiplier(stars: 999) == 121)
        let firstCost = store.stationCost(0)!, initialCapital = store.shopCapital, initialBalance = store.coins
        precondition(store.cheapestShopUpgrade?.index == 0)
        precondition(store.buyStation(0, now: now) && store.shopLevels[0] == 51 && store.coins == initialBalance - firstCost)
        precondition(store.shopCapital == initialCapital + firstCost)
        for index in GameStore.stations.indices {
            while store.stationCost(index) != nil { precondition(store.buyStation(index, now: now)) }
        }
        precondition(store.shopStars == 360 && store.shopMaxedStations == 6 && store.nextRankStars == nil && store.cheapestShopUpgrade == nil)
        precondition(GameStore.ranks[store.shopRank].1 == "Legendary restaurateur")
        precondition(store.arcadeMultiplier == ArcadeEconomy.multiplier(stars: 360, spent: store.lifetimeSpent))
        let later = now.addingTimeInterval(100 * 24 * 3600), banked = store.shopPending(now: later)
        precondition(banked > 1_000_000_000_000)
        let reopened = GameStore(defaults: prefs), balance = store.coins
        precondition(reopened.shopLevels == store.shopLevels && reopened.shopPending(now: later) == banked)
        precondition(reopened.collectShop(now: later) == banked && reopened.coins == balance + banked && reopened.collectShop(now: later) == 0)
        precondition(!reopened.buyStation(0, now: later))
    }

    static func testExactCasinoWagers() {
        for (text, expected) in [("1", 1), (" 2,000,000,000,001 ", 2_000_000_000_001), ("9007199254740993", 9_007_199_254_740_993), (String(Int.max), Int.max)] {
            precondition(CasinoWager.parse(text) == expected)
        }
        for invalid in ["", "0", "-1", "+1", "1.5", "1e12", "1T", "1,00", "1,,000", "9,223,372,036,854,775,808", String(Int.max) + "0"] {
            precondition(CasinoWager.parse(invalid) == nil)
        }
        let deck = [CasinoCard(rank: 14, suit: 0), CasinoCard(rank: 13, suit: 1), CasinoCard(rank: 10, suit: 2), CasinoCard(rank: 7, suit: 3)]
        let large = CasinoRound(id: "large", mode: .blackjack, bet: 2_000_000_000_001, deck: Array(deck.reversed()))
        precondition(large.finished && large.returned == 5_000_000_000_002)
        let maximum = CasinoRound(id: "max", mode: .blackjack, bet: Int.max, deck: Array(deck.reversed()))
        precondition(maximum.finished && maximum.returned == Int.max)
    }

    static func testBlackjackHouseRules() {
        func deal(_ player: [Int], _ dealer: [Int], _ draws: [Int] = []) -> CasinoRound {
            var suits: [Int: Int] = [:]
            let cards = (player + dealer + draws).map { rank -> CasinoCard in
                let suit = suits[rank, default: 0]
                suits[rank] = suit + 1
                return CasinoCard(rank: rank, suit: suit)
            }
            return CasinoRound(id: "fixture", mode: .blackjack, bet: 20, deck: Array(cards.reversed()))
        }
        let natural = [14, 13], pair = [8, 8], ordinary = [10, 7]
        for (player, dealer, payout) in [
            (natural, pair, 50), (pair, natural, 0), (pair, ordinary, 40),
            (ordinary, pair, 0), (pair, [9, 9], 20), (natural, natural, 20)
        ] {
            let round = deal(player, dealer)
            precondition(round.finished && round.returned == payout)
        }
        for (draws, payout, dealerResult) in [
            ([6, 10], 40, "Dealer four-card 21"),
            ([4, 2, 5], 60, "Dealer five-card win"),
            ([4, 5, 7], 100, "Dealer five-card 21")
        ] {
            var player = deal([2, 3], ordinary, draws + [10])
            for _ in draws { player.hit() }
            player.hit()
            precondition(player.finished && player.returned == payout && player.deck.count == 1)
            precondition(player.player.count == draws.count + 2 && player.rival.count == 2)
            var dealer = deal(ordinary, [2, 3], draws + [10])
            dealer.stand()
            precondition(dealer.finished && dealer.returned == 0 && dealer.result == dealerResult)
            precondition(dealer.rival.count == draws.count + 2 && dealer.deck.count == 1)
        }
        var ace = deal([14, 6], ordinary, [5])
        ace.hit()
        precondition(CasinoRules.blackjack(ace.player) == 21 && ace.returned == 40)
        var bust = deal(ordinary, [2, 3], [4, 7, 9, 10])
        bust.stand()
        precondition(bust.rival.count == 5 && bust.returned == 40)
    }

    static func testChaosDay(defaultsPrefix: String) {
        let index = WorldEvent.all.firstIndex { $0.name == "Chaos Day" }!
        let ticket = WorldEvent.all.prefix(index).reduce(0) { $0 + $1.weight }
        let games: [EventGame] = [.dice, .higher, .match, .snake]
        let titles = ["Seal one", "Seal two", "Seal three", "Seal four"]

        for offset in games.indices {
            let key = defaultsPrefix + ".ChaosDay.\(offset)"
            let defaults = UserDefaults(suiteName: key)!
            defer { defaults.removePersistentDomain(forName: key) }
            let store = GameStore(defaults: defaults)
            store.today = { "2027-01-01" }
            precondition(store.drawWorldEvent { $0 == games.count ? offset : ticket } == index)

            let expectedGames = games.indices.map { games[($0 + offset) % games.count] }
            let missions = store.eventMissions
            precondition(missions.map(\.title) == titles, "Chaos Day seal titles are out of order for rotation \(offset)")
            precondition(missions.map(\.game) == expectedGames)
            precondition(missions.map(\.goal) == [1, 1, 1, 1])
            precondition(missions.map(\.minimum) == expectedGames.map { $0 == .snake ? 1 : 0 })

            for game in expectedGames.dropFirst() { store.recordEventGame(game, score: 1) }
            precondition(games.indices.map { store.eventProgress($0) } == [0, 0, 0, 0])
            store.recordEventGame(expectedGames[0], score: 1)
            let firstReward = store.eventReward(0)
            precondition(store.claimEvent(0) == firstReward)

            let reopened = GameStore(defaults: defaults)
            reopened.today = store.today
            precondition(reopened.drawWorldEvent { _ in preconditionFailure("Chaos Day rerolled on the same day") } == index)
            precondition(reopened.eventMissions.map(\.game) == expectedGames)
            precondition(reopened.eventMissions.map(\.title) == titles)
            precondition(games.indices.map { reopened.eventProgress($0) } == [1, 0, 0, 0])
            precondition(reopened.eventClaimed(0) && reopened.claimEvent(0) == 0)

            for stage in expectedGames.indices.dropFirst() {
                let game = expectedGames[stage]
                if game == .snake {
                    reopened.recordEventGame(game, score: 0)
                    precondition(reopened.eventProgress(stage) == 0)
                }
                reopened.recordEventGame(game, score: 1)
                precondition(reopened.eventProgress(stage) == 1)
                let reward = reopened.eventReward(stage)
                precondition(reopened.claimEvent(stage) == reward)
            }
            let chest = reopened.eventReward(4)
            precondition(reopened.eventChestReady && reopened.claimEvent(4) == chest)
            precondition(reopened.eventFinished && reopened.claimEvent(4) == 0)
        }
    }

    static func testGreatHeist(defaultsPrefix: String) {
        let index = WorldEvent.all.firstIndex { $0.name == "The Great Heist" }!
        let ticket = WorldEvent.all.prefix(index).reduce(0) { $0 + $1.weight }
        for code in [37, 9081] {
            let key = defaultsPrefix + ".Heist.\(code)"
            let defaults = UserDefaults(suiteName: key)!
            defer { defaults.removePersistentDomain(forName: key) }
            let store = GameStore(defaults: defaults)
            var day = "2027-01-01"
            store.today = { day }
            precondition(store.drawWorldEvent { n in n == 10_000 ? code : n == 4 ? 0 : ticket } == index)
            let digits = [1000, 100, 10, 1].map { String(code / $0 % 10) }
            precondition(store.eventVaultDigits == ["?", "?", "?", "?"])
            let missions = store.eventMissions
            store.recordEventGame(missions[1].game)
            precondition(store.eventVaultDigits == ["?", "?", "?", "?"])
            store.recordEventGame(missions[0].game)
            precondition(store.eventVaultDigits == [digits[0], "?", "?", "?"])
            let reopened = GameStore(defaults: defaults)
            reopened.today = { day }
            precondition(reopened.drawWorldEvent { _ in preconditionFailure("Heist rerolled") } == index)
            precondition(reopened.eventVaultDigits == [digits[0], "?", "?", "?"])
            for (i, mission) in missions.enumerated() {
                reopened.recordEventGame(mission.game)
                precondition(reopened.eventVaultDigits == Array(digits.prefix(i + 1)) + Array(repeating: "?", count: 3 - i))
                precondition(reopened.claimEvent(i) > 0 && reopened.claimEvent(i) == 0)
            }
            precondition(reopened.eventVaultDigits == digits && reopened.eventChestReady)
            precondition(reopened.claimEvent(4) > 0 && reopened.claimEvent(4) == 0)
            precondition(reopened.eventFinished && reopened.eventVaultDigits == digits)
            day = "2027-01-02"
            precondition(reopened.eventVaultDigits.isEmpty)
        }
        // A heist already drawn before this update must keep the old visible digits.
        let legacyKey = defaultsPrefix + ".Heist.legacy"
        let legacyDefaults = UserDefaults(suiteName: legacyKey)!
        defer { legacyDefaults.removePersistentDomain(forName: legacyKey) }
        let legacy = GameStore(defaults: legacyDefaults)
        legacy.today = { "2027-01-01" }
        legacyDefaults.set("2027-01-01", forKey: "game.day")
        legacyDefaults.set(["worldEvent": index, "eventProgress0": 1, "eventClaim0": 1], forKey: "game.daily")
        precondition(legacy.eventVaultDigits == ["7", "?", "?", "?"] && legacy.eventClaimed(0))
    }

    static func main() {
        testLanternFlip()
        testLargeCoinCredits(defaultsPrefix: "game.tests." + UUID().uuidString)
        testV8Upgrade(defaultsPrefix: "game.tests." + UUID().uuidString)
        testCourierTrail()
        precondition(Board2048.merge([2, 2, 4, 0]) == ([4, 4, 0, 0], 4))
        precondition(Board2048.merge([2, 2, 2, 2]) == ([4, 4, 0, 0], 8))
        precondition(Board2048.merge([4, 0, 4, 8]) == ([8, 8, 0, 0], 8))
        precondition(Board2048.merge([2, 4, 2, 4]) == ([2, 4, 2, 4], 0))
        var board = Board2048(); board.cells[3] = 2; board.cells[15] = 2
        precondition(board.slide(.left) && board.cells[0] == 2 && board.cells[12] == 2 && !board.slide(.left))
        precondition(board.slide(.down) && board.cells[12] == 4 && board.score == 4)
        precondition(board.slide(.right) && board.cells[15] == 4 && board.slide(.up) && board.cells[3] == 4)
        var full = Board2048(); full.cells = [2, 4, 2, 4, 4, 2, 4, 2, 2, 4, 2, 4, 4, 2, 4, 2]
        precondition(full.isOver); full.cells[15] = 4; precondition(!full.isOver)
        var n = 0; let fresh = Board2048.fresh { _ in n += 1; return 0 }
        precondition(fresh.cells.filter { $0 > 0 }.count == 2 && n == 4)

        precondition(PetCare.level(xp: 0) == 1 && PetCare.level(xp: 24) == 1 && PetCare.level(xp: 25) == 2 && PetCare.level(xp: 100) == 3)
        precondition(PetCare.xp(forLevel: 3) == 100)
        precondition(Fishing.pick(0).icon == "🥾" && Fishing.pick(Fishing.total - 1).icon == "🐳" && Fishing.total == 100)
        precondition(Fortune.lines.allSatisfy { Fortune.levels.indices.contains($0.level) })
        // Fortunes must fit any schedule: no digits, clock times or parts of the day.
        let fixed = ["one o", "two o", "three", "four", "five", "six", "seven", "eight", "nine", "ten ", "eleven", "twelve", "noon", "midnight",
                     "morning", "afternoon", "evening", "lunch", "dinner", "breakfast", "o'clock", " am", " pm", "monday", "friday", "weekend"]
        for line in Fortune.lines {
            let text = line.text.lowercased()
            precondition(!text.contains(where: { $0.isNumber }), line.text)
            for word in fixed { precondition(!text.contains(word), line.text) }
        }

        let name = "AvatarWorkPet.GameTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!; defer { defaults.removePersistentDomain(forName: name) }
        defaults.set(["🐟": 2, "🥾": 1], forKey: "game.fish")
        let old = GameStore(defaults: defaults)
        precondition(old.basketValue == 4 && old.sellFish() == 4 && old.basket.isEmpty)
        // The old catch is offered once, not again after it is sold.
        precondition(GameStore(defaults: defaults).basket.isEmpty)
        defaults.removeObject(forKey: "game.fish"); defaults.removeObject(forKey: "game.coins")
        let store = GameStore(defaults: defaults); var day = "2026-12-15"; store.today = { day }
        precondition(store.energy == 10 && !store.feed(0))
        let t0 = Date(timeIntervalSince1970: 1_800_000_000)
        // Logging gives energy, never coins.
        precondition(store.recordActivity(2, now: t0) && store.energy == 11 && store.coins == 0)
        for _ in 0..<10 { precondition(!store.recordActivity(2, now: t0.addingTimeInterval(60))) }
        precondition(store.energy == 11 && store.wait(for: 2, now: t0.addingTimeInterval(60)) == 1740)
        // Logging a different activity does not get around the wait.
        precondition(!store.recordActivity(1, now: t0.addingTimeInterval(60)) && !store.recordActivity(0, now: t0.addingTimeInterval(1700)) && store.energy == 11)
        precondition(store.recordActivity(1, now: t0.addingTimeInterval(1800)) && store.energy == 12)
        store.undoActivity(1); precondition(store.energy == 11 && store.earnedToday == 1)
        store.undoActivity(1); precondition(store.energy == 11)
        for step in 1...40 { store.recordActivity(step % 3, now: t0.addingTimeInterval(1800 + Double(step) * 1900)) }
        precondition(store.earnedToday == 15 && store.energy == 25 && store.coins == 0)
        // Fish pay only when sold.
        store.catchFish(Fishing.all[4]); store.catchFish(Fishing.all[0])
        precondition(store.coins == 0 && store.fish["🦀"] == 1 && store.basketValue == 6)
        precondition(store.sellFish() == 6 && store.coins == 6 && store.sellFish() == 0 && store.fish["🦀"] == 1)
        // Without energy a catch sells for half.
        store.catchFish(Fishing.all[4], half: true); store.catchFish(Fishing.all[1], half: true); store.catchFish(Fishing.all[1])
        precondition(store.basketValue == 3 + 1 + 2 && store.sellFish() == 6 && store.basketValue == 0)
        store.catchFish(Fishing.all[1]); precondition(store.sellFish() == 2)
        store.coins = 20
        precondition(store.feed(0) && store.coins == 5 && store.xp == 10)
        // The biscuit keeps the pet full for 6 hours, and a full pet earns a fifth more.
        precondition(store.isFull() && store.fullSeconds() > 5 * 3600 && store.fullSeconds() <= 6 * 3600)
        precondition(store.arcadePay(10) == 12)
        precondition(store.withBonus(10) == 12 && store.withBonus(4) == 4 && !store.isFull(now: Date().addingTimeInterval(7 * 3600)))
        precondition(store.withBonus(10, now: Date().addingTimeInterval(7 * 3600)) == 10)
        defaults.removeObject(forKey: "game.fedUntil")
        precondition(!store.isFull() && store.startEnergy == 10)
        // Levels: more energy each morning and fewer old boots.
        precondition(PetCare.perk(level: 1) == 0 && PetCare.perk(level: 3) == 2 && PetCare.perk(level: 9) == 5)
        precondition(Fishing.pick(3, level: 6).icon == "🥾" && Fishing.pick(4, level: 6).icon == "🐟" && Fishing.pick(99, level: 6).icon == "🐳")
        var sum = 0
        for roll in 0..<100 { sum += Fishing.pick(roll, level: 6).weight > 0 ? 1 : 0 }
        precondition(sum == 100)
        precondition(!store.chooseAccessory(1) && store.wearing == nil)
        store.coins = 160
        precondition(store.chooseAccessory(1) && store.coins == 10 && store.wearing == "🎀")
        precondition(store.chooseAccessory(1) && store.wearing == nil && store.coins == 10 && store.chooseAccessory(1) && store.wearing == "🎀")
        precondition(store.drawFortune(3) == 3 && store.drawFortune(9) == 3 && store.coins == 10 && store.energy == 29)
        // Each 2048 game pays at 512, 1024 and 2048, once per game.
        let money = store.coins
        precondition(store.nextTilePay(top: 64)?.tile == 512 && store.record("snake") == 0)
        store.setRecord("snake", 9); precondition(store.record("snake") == 9)
        precondition(store.gameTile(256) == 0 && store.gameTile(512) == 3 && store.gameTile(512) == 0 && store.gameTile(2048) == 33)
        precondition(store.nextTilePay(top: 2048) == nil)
        store.boardPaid = 0
        precondition(store.gameTile(1024) == 11 && store.coins == money + 47)
        store.coins = money
        precondition(store.tileReached(64) == 0 && store.tileReached(128) == 3 && store.tileReached(128) == 0 && store.tileReached(2048) == 20 && store.coins == 33)
        precondition(WeekStats.streak([]) == 0 && WeekStats.streak([1, 0, 2, 3]) == 2 && WeekStats.streak([1, 2, 0]) == 2 && WeekStats.streak([1, 0, 0]) == 0)
        store.board = fresh; precondition(GameStore(defaults: defaults).board == fresh)
        day = "2026-12-16"
        precondition(store.energy == 10 && store.fortune == nil && store.earnedToday == 0 && store.coins == 33)

        // Renewable energy, fed recovery, success limit and non-repeating fortunes.
        let rechargeName = name + ".Recharge"
        let rechargeDefaults = UserDefaults(suiteName: rechargeName)!
        defer { rechargeDefaults.removePersistentDomain(forName: rechargeName) }
        let recharge = GameStore(defaults: rechargeDefaults)
        var rechargeDay = "2027-01-01"; recharge.today = { rechargeDay }
        precondition(recharge.energy == 10 && recharge.energyRegenLimit == 12)
        precondition(recharge.regenerateEnergy(now: t0) == 0 && recharge.nextEnergySeconds(now: t0) == 600)
        precondition(recharge.regenerateEnergy(now: t0.addingTimeInterval(599)) == 0)
        precondition(recharge.regenerateEnergy(now: t0.addingTimeInterval(600)) == 1 && recharge.energy == 11)
        precondition(recharge.regenerateEnergy(now: t0.addingTimeInterval(1200)) == 1 && recharge.energy == 12)
        precondition(recharge.regenerateEnergy(now: t0.addingTimeInterval(3600)) == 0 && recharge.nextEnergySeconds(now: t0.addingTimeInterval(3600)) == nil)
        let t1 = t0.addingTimeInterval(3600)
        precondition(recharge.consumeEnergy(now: t1) && recharge.energy == 11)
        precondition(recharge.regenerateEnergy(now: t1.addingTimeInterval(600)) == 1)
        recharge.energy = 0; recharge.coins = 15
        let t2 = t1.addingTimeInterval(600)
        precondition(recharge.feed(0, now: t2) && recharge.energy == 2)
        precondition(recharge.nextEnergySeconds(now: t2) == 300 && recharge.arcadePay(10, now: t2) == 12)
        precondition(recharge.regenerateEnergy(now: t2.addingTimeInterval(299)) == 0)
        precondition(recharge.regenerateEnergy(now: t2.addingTimeInterval(300)) == 1 && recharge.energy == 3)
        let t3 = t2.addingTimeInterval(300)
        rechargeDefaults.set(Int(t3.timeIntervalSince1970) + 100, forKey: "game.fedUntil")
        precondition(recharge.nextEnergySeconds(now: t3) == 500)
        precondition(recharge.regenerateEnergy(now: t3.addingTimeInterval(499)) == 0)
        precondition(recharge.regenerateEnergy(now: t3.addingTimeInterval(500)) == 1)
        precondition(recharge.recordGameFinish(baseCoins: 2) == 0)
        let startingPower = recharge.energy
        for _ in 0..<20 { recharge.recordGameFinish(baseCoins: 3) }
        precondition(recharge.energy == startingPower + 6 && recharge.earnedGameEnergy == 6)
        precondition(GameStore.checkInEnergy(day: 1) == 3 && GameStore.checkInEnergy(day: 7) == 5)
        precondition(Fortune.lines.count == 128 && Set(Fortune.lines.map { $0.text }).count == 128)
        var draws = Set<Int>()
        for index in 0..<31 {
            rechargeDay = "fortune-\(index)"
            let draw = recharge.drawDailyFortune { _ in 0 }
            precondition(draws.insert(draw).inserted && recharge.energy == recharge.startEnergy + 2)
            precondition(recharge.drawDailyFortune { $0 - 1 } == draw && recharge.energy == recharge.startEnergy + 2)
        }
        rechargeDay = "fortune-31"
        precondition(recharge.drawDailyFortune { _ in 0 } == 0 && recharge.fortuneHistory.count == 30)

        // Miner: a find straight below the claw comes up and pays; a miss pays nothing; the clock ends the dig.
        var dig = MinerRound(items: [MinerRound.Item(kind: .gold, x: 180, y: 200, radius: 15, value: 3, speed: 115)])
        dig.fire(); precondition(dig.hook == .out)
        for _ in 0..<90 { dig.step(1.0 / 30) }
        precondition(dig.earned == 3 && dig.collected == 1 && dig.items.isEmpty && dig.hook == .swinging)
        dig.fire(); for _ in 0..<90 { dig.step(1.0 / 30) }
        precondition(dig.earned == 3 && dig.hook == .swinging && !dig.finished)
        for _ in 0..<900 { dig.step(1.0 / 30) }
        precondition(dig.finished); dig.fire(); precondition(dig.hook == .swinging)
        var tired = MinerRound(items: [MinerRound.Item(kind: .gold, x: 180, y: 200, radius: 23, value: 5, speed: 115)])
        tired.half = true; tired.fire(); for _ in 0..<90 { tired.step(1.0 / 30) }
        precondition(tired.earned == 2 && tired.lastValue == 2)
        // Sudoku: valid, one answer, right picks fill, wrong picks count.
        var dice = 11
        let roll: (Int) -> Int = { n in dice = (dice * 1103515245 + 12345) & 0x7fffffff; return (dice >> 8) % n }
        var puzzle = Sudoku6.make(roll)
        for line in 0..<6 {
            var row = Set<Int>(), column = Set<Int>(), box = Set<Int>()
            let top = line / 2 * 2, left = line % 2 * 3
            for k in 0..<6 {
                row.insert(puzzle.solution[line * 6 + k])
                column.insert(puzzle.solution[k * 6 + line])
                box.insert(puzzle.solution[(top + k / 3) * 6 + left + k % 3])
            }
            precondition(row.count == 6); precondition(column.count == 6); precondition(box.count == 6)
        }
        let blanks = puzzle.cells.filter { $0 == nil }.count
        precondition(blanks >= 12 && blanks <= 20); precondition(Sudoku6.count(puzzle.cells, limit: 2) == 1); precondition(!puzzle.solved)
        let empty = puzzle.cells.firstIndex(where: { $0 == nil })!
        let wrong = (puzzle.solution[empty] + 1) % 6
        precondition(!puzzle.place(wrong, at: empty)); precondition(puzzle.mistakes == 1); precondition(puzzle.cells[empty] == nil)
        for index in 0..<36 where puzzle.cells[index] == nil { precondition(puzzle.place(puzzle.solution[index], at: index)) }
        precondition(puzzle.solved); precondition(Sudoku6.reward(mistakes: 1) == 8); precondition(Sudoku6.reward(mistakes: 0) == 10 && Sudoku6.reward(mistakes: 9) == 1)

        // Memory: pairs match, misses close, fewer tries pay more.
        var memory = MemoryGame.make(roll)
        precondition(memory.cards.count == 16)
        for id in 0..<8 { precondition(memory.cards.filter { $0 == id }.count == 2) }
        let a = 0
        let twin = memory.cards.indices.first(where: { $0 != a && memory.cards[$0] == memory.cards[a] })!
        let other = memory.cards.indices.first(where: { memory.cards[$0] != memory.cards[a] })!
        precondition(memory.flip(a) == .first); precondition(memory.flip(a) == .ignored)
        precondition(memory.flip(other) == .miss); precondition(memory.flip(twin) == .ignored)
        memory.closeOpen()
        precondition(memory.flip(a) == .first); precondition(memory.flip(twin) == .match)
        precondition(memory.attempts == 2); precondition(memory.matched == Set([a, twin])); precondition(!memory.finished)
        precondition(MemoryGame.reward(attempts: 8) == 10); precondition(MemoryGame.reward(attempts: 12) == 6); precondition(MemoryGame.reward(attempts: 40) == 1)

        // Snake: eats, grows, cannot reverse, dies at the wall.
        var snake = SnakeGame.make(roll)
        snake.food = snake.body[0] + 1
        snake.turn(.left); snake.step(roll)
        precondition(snake.eaten == 1 && snake.body.count == 4); precondition(snake.direction == .right && !snake.over)
        precondition(!snake.body.contains(snake.food))
        snake.food = 0
        for _ in 0..<20 { snake.step(roll) }
        precondition(snake.over); precondition(SnakeGame.reward(eaten: 5) == 2); precondition(SnakeGame.reward(eaten: 99) == 12)
        // Gomoku: five in a row wins; the rival takes a win and blocks a four.
        var five = Gomoku()
        for x in 0..<4 { precondition(five.place(x, 1) && five.winner == 0) }
        precondition(!five.place(0, 2) && five.bestMove(roll) == 4)
        precondition(five.place(4, 1) && five.winner == 1 && !five.place(20, 2) && five.bestMove(roll) == nil)
        var duel = Gomoku()
        for x in 3..<7 { duel.place(13 * 5 + x, 2); duel.place(13 * 8 + x, 1) }
        precondition([13 * 5 + 2, 13 * 5 + 7].contains(duel.bestMove(roll) ?? -1))
        var diagonal = Gomoku()
        for k in 0..<5 { diagonal.place(k * 14, 2) }
        precondition(diagonal.winner == 2 && Gomoku().bestMove(roll) == 84)
        precondition(PetCare.halved(1) == 1 && PetCare.halved(9) == 4 && PetCare.halved(0) == 0)
        precondition(SnakeGame.interval(eaten: 0) == 0.15 && SnakeGame.interval(eaten: 50) == 0.09)
        precondition(five.line.sorted() == [0, 1, 2, 3, 4] && diagonal.line.count == 5)
        // The rival stops an open three from becoming an open four.
        var three = Gomoku()
        for x in 5..<8 { three.place(13 * 6 + x, 1) }
        three.moves = 3
        precondition([13 * 6 + 4, 13 * 6 + 8].contains(three.bestMove(roll) ?? -1))
        // Grab: treats score, bombs cost, the clock ends the game.
        var grab = GrabGame()
        grab.slots[0] = 1; grab.ttl[0] = 1; grab.slots[1] = GrabGame.bomb; grab.ttl[1] = 1
        precondition(grab.hit(0) == 1 && grab.hit(0) == 0 && grab.score == 1 && grab.hit(1) == -2 && grab.score == 0)
        for _ in 0..<200 { grab.step(0.1, roll); for hole in 0..<9 where grab.slots[hole] != nil && grab.slots[hole] != GrabGame.bomb { grab.hit(hole) } }
        precondition(grab.left < 6 && grab.score > 5)
        for _ in 0..<100 { grab.step(0.1, roll) }
        precondition(grab.over && grab.hit(0) == 0 && GrabGame.reward(score: 7) == 2 && GrabGame.reward(score: 99) == 10)
        // A fast reel keeps the best of several fish.
        precondition(Fishing.draws(reaction: 0.3) == 3 && Fishing.draws(reaction: 0.6) == 2 && Fishing.draws(reaction: 1.2) == 1)
        precondition(Fishing.best([0, 20, 99]).icon == "🐳" && Fishing.best([0]).icon == "🥾" && Fishing.best([20, 0]).icon == "🐟")
        // The avatar list from the art repository: bad ids and repeats are dropped.
        let listing = Data("""
        {"avatars":[{"id":"fox","name":"Fox","name_zh":"狐狸","background":"FFE0B2","version":2,"symbols":["a","b","c","d","e","f"],"sudoku":"Foxdoku"},
        {"id":"../x","name":"Bad"},{"id":"fox","name":"Again"},{"id":"photo","name":"Photo"},{"id":"owl-2","name":"Owl"}]}
        """.utf8)
        let parsed = AvatarCatalog.parse(listing)
        precondition(parsed.map { $0.id } == ["fox", "owl-2"] && parsed[0].nameZh == "狐狸" && parsed[0].colour == 0xFFE0B2 && parsed[1].colour == 0xEDE7DC)
        precondition(AvatarCatalog.parse(Data("nonsense".utf8)).isEmpty && !AvatarCatalog.validID("A") && !AvatarCatalog.validID("a/b") && AvatarCatalog.validID("red-panda2"))
        precondition(AvatarCatalog.files(timing: ["idle": [800], "hello": [1, 2]]) == ["hello/00.png", "hello/01.png", "idle/00.png"])
        precondition(AvatarCatalog.isPNG(Data([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0])) && !AvatarCatalog.isPNG(Data("<html>".utf8)))
        // The easy rival still wins and blocks, and the badge counter reports progress.
        precondition(duel.bestMove(roll, easy: true).map { [13 * 5 + 2, 13 * 5 + 7].contains($0) } == true && five.bestMove(roll, easy: true) == nil)
        precondition([13 * 6 + 4, 13 * 6 + 8].contains(three.bestMove(roll, easy: true) ?? -1) && Gomoku.easyReward < Gomoku.reward)
        // Timed reminders: ring once at their time, skip weekends when asked, and a one-time reminder goes away.
        let alarmDefaults = UserDefaults(suiteName: "reminder-tests")!
        alarmDefaults.removePersistentDomain(forName: "reminder-tests")
        let alarms = ReminderStore(defaults: alarmDefaults)
        var utc = Calendar(identifier: .gregorian); utc.timeZone = TimeZone(identifier: "UTC")!
        func moment(_ day: Int, _ hour: Int, _ minute: Int) -> Date { utc.date(from: DateComponents(year: 2027, month: 3, day: day, hour: hour, minute: minute))! }
        precondition(!alarms.add(hour: 15, minute: 0, text: "  ", repeats: .everyDay) && !alarms.add(hour: 25, minute: 0, text: "x", repeats: .everyDay))
        precondition(alarms.add(hour: 15, minute: 0, text: " Go for a walk ", repeats: .everyDay, id: "walk"))
        precondition(alarms.add(hour: 9, minute: 30, text: "Standup", repeats: .weekdays, id: "standup") && alarms.add(hour: 15, minute: 0, text: "Call", repeats: .once, id: "call"))
        precondition(alarms.all.map { $0.id } == ["standup", "walk", "call"] && alarms.all[1].text == "Go for a walk" && alarms.all[0].time == "09:30")
        // 1 March 2027 is a Monday.
        precondition(alarms.due(now: moment(1, 14, 59), calendar: utc).isEmpty)
        precondition(Set(alarms.due(now: moment(1, 15, 0), calendar: utc).map { $0.id }) == ["walk", "call"] && alarms.due(now: moment(1, 15, 1), calendar: utc).isEmpty)
        precondition(alarms.all.map { $0.id } == ["standup", "walk"])
        precondition(alarms.due(now: moment(2, 9, 35), calendar: utc).map { $0.id } == ["standup"] && alarms.due(now: moment(2, 15, 11), calendar: utc).isEmpty)
        precondition(alarms.due(now: moment(6, 9, 30), calendar: utc).isEmpty && alarms.due(now: moment(6, 15, 4), calendar: utc).map { $0.id } == ["walk"])
        alarms.remove("walk"); precondition(alarms.all.map { $0.id } == ["standup"])
        for index in 0..<30 { alarms.add(hour: 8, minute: index, text: "n", repeats: .everyDay) }
        precondition(alarms.all.count == ReminderStore.limit)
        // Mole field: the first tap is always safe, empty ground opens up, a mole ends the round.
        var field = MoleField()
        field.tap(40, roll)
        precondition(field.hidden.count == MoleField.moles && !field.hidden.contains(40) && field.neighbours(40).allSatisfy { !field.hidden.contains($0) })
        precondition(field.open.count >= 9 && field.state == .playing && field.neighbours(0).count == 3 && field.neighbours(40).count == 8)
        let mole = field.hidden.first!
        field.mark(mole); field.tap(mole, roll); precondition(field.state == .playing && field.flags == [mole])
        var careful = field
        for index in 0..<81 where !careful.hidden.contains(index) { careful.tap(index, roll) }
        precondition(careful.state == .won && careful.open.count == 71)
        field.mark(mole); field.tap(mole, roll); precondition(field.state == .lost && field.woken == mole)
        field.tap(0, roll); precondition(field.state == .lost)
        // Original territory puzzles: connected regions, no touching, exactly one logical solution.
        for width in PatchPuzzle.sizes {
            let count = width == 20 ? 4 : 8
            for template in 0..<count {
                for transform in 0..<8 {
                    var picks = [template, transform]
                    let board = PatchPuzzle.make(size: width) { _ in picks.removeFirst() }
                    precondition(board.patch.count == width * width && Set(board.patch) == Set(0..<width))
                    precondition(Set(board.answer) == Set(0..<width))
                    for row in 0..<width {
                        precondition(board.patch[row * width + board.answer[row]] == row)
                        if row > 0 { precondition(abs(board.answer[row] - board.answer[row - 1]) > 1) }
                    }
                    if transform == 0 { precondition(PatchPuzzle.answers(size: width, patch: board.patch) == [board.answer]) }
                    var play = board
                    var hints = 0
                    while play.hint() { hints += 1 }
                    precondition(play.solved && hints == width && play.clashes().isEmpty)
                }
            }
            var play = PatchPuzzle.make(size: width, roll)
            let right = play.answer[0]
            play.cross(right); precondition(play.crosses.contains(right))
            play.undo(); precondition(play.crosses.isEmpty)
            play.toggle(right); precondition(play.pets == [right])
            if right < width - 1 { precondition(play.covered(width + right + 1)) }
            if right > 0 { precondition(play.covered(width + right - 1)) }
            play.undo(); precondition(play.pets.isEmpty)
            let wrong = play.patch.indices.filter { play.answer[$0 / width] != $0 % width }
            for index in wrong.prefix(3) { play.toggle(index) }
            precondition(play.lost && play.lives == 0 && play.wrong.count == 3 && play.pets.isEmpty)
            play.toggle(right); precondition(play.pets.isEmpty && !play.hint())
        }
        precondition(PatchPuzzle.reward(size: 6) < PatchPuzzle.reward(size: 8) && PatchPuzzle.reward(size: 20) > PatchPuzzle.reward(size: 10))
        // Cafe: ordered preparation is immediate, with combos, wrong dish, impatience and completion.
        var cafe = CafeRush(menu: [0, 1]) { _ in 0 }
        precondition(cafe.order == [0, 0] && cafe.serve(1, roll) == -1 && cafe.combo == 0)
        precondition(cafe.serve(0, roll) == 1)
        precondition(cafe.serve(0, roll) == 2 && cafe.served == 1 && cafe.combo == 1 && cafe.earned == 6)
        cafe.step(12, roll); precondition(cafe.combo == 0 && cafe.progress == 0)
        cafe.step(45, roll); precondition(cafe.over && cafe.serve(0, roll) == 0)
        var perfect = CafeRush(menu: [0]) { _ in 0 }
        while !perfect.over {
            precondition(perfect.serve(0, roll) > 0)
            perfect.step(0.4, roll)
        }
        precondition(perfect.served == CafeRush.maxOrders && perfect.bestCombo == 8 && perfect.earned > 60)
        var helped = CafeRush(menu: [0], cashier: true, cleaner: true, greeter: true) { _ in 0 }
        precondition(helped.orderLimit == 10 && helped.patience == 11)
        precondition(helped.serve(0, roll) == 1)
        helped.step(0.4, roll)
        precondition(helped.serve(0, roll) == 2 && helped.earned == 8)
        // All three modes have distinct time/skill targets; Classic remains unchanged.
        precondition(CafeShiftMode.allCases == [.quick, .classic, .rush])
        var quick = CafeRush(menu: [0], mode: .quick, roll)
        var rushShift = CafeRush(menu: [0], mode: .rush, roll)
        precondition(quick.left == 25 && quick.orderLimit == 4 && quick.patience == 11 && quick.order.count == 2)
        precondition(rushShift.left == 60 && rushShift.orderLimit == 12 && rushShift.patience == 7 && rushShift.order.count == 3)
        let cafeBalance = store.coins, cafeEnergy = store.energy
        precondition(!store.recordCafeShift(quick))
        while !quick.over { precondition(quick.serve(0, roll) > 0); quick.step(0.2, roll) }
        while !rushShift.over { precondition(rushShift.serve(0, roll) > 0); rushShift.step(0.2, roll) }
        precondition(quick.served == 4 && quick.bestCombo == 4)
        precondition(rushShift.served == 12 && rushShift.bestCombo == 12 && rushShift.earned > perfect.earned)
        precondition(store.recordCafeShift(quick) && store.recordCafeShift(rushShift) && !store.recordCafeShift(quick))
        precondition(store.record(CafeShiftMode.classic.ordersRecord) == 0)
        let reopenedCafe = GameStore(defaults: defaults)
        precondition(reopenedCafe.record(CafeShiftMode.quick.ordersRecord) == 4 && reopenedCafe.record(CafeShiftMode.rush.comboRecord) == 12)
        precondition(store.coins == cafeBalance && store.energy == cafeEnergy)
        var interrupted = CafeRush(menu: [0], mode: .rush, roll)
        interrupted.step(60, roll)
        precondition(interrupted.over && !store.recordCafeShift(interrupted))
        precondition(ArcadeEconomy.multiplier(stars: 0) == 1 && ArcadeEconomy.multiplier(stars: 17) == 6)
        precondition(ArcadeEconomy.reward(10, stars: 17) == 60 && ArcadeEconomy.passiveRate(612, stars: 17) == 117)
        precondition(ArcadeEconomy.spendingMultiplier(spent: 999) == 1 && ArcadeEconomy.spendingMultiplier(spent: 1_000) == 2)
        precondition(ArcadeEconomy.spendingMultiplier(spent: 50_000_000_000_000) == 13)
        precondition(ArcadeEconomy.spendingMultiplier(spent: 61_000_000_000_000) == 13)
        precondition(ArcadeEconomy.nextSpendingMilestone(spent: 61_000_000_000_000) == 100_000_000_000_000)
        precondition(ArcadeEconomy.multiplier(stars: 17, spent: 61_000_000_000_000) == 18)
        precondition(ArcadeEconomy.multiplier(stars: 17, spent: 1_000_000_000_000_000) == 21)
        precondition(ArcadeEconomy.reward(10, stars: 17, spent: 61_000_000_000_000) == 180)
        // Golden snake food and treat combo rewards.
        var golden = SnakeGame.make(roll)
        golden.eaten = 4; golden.food = golden.body[0] + 1
        precondition(golden.goldenFood)
        golden.step(roll); precondition(golden.goldenBites == 1 && golden.eaten == 5 && !golden.goldenFood)
        var streakGrab = GrabGame()
        for _ in 0..<5 { streakGrab.slots[0] = 0; precondition(streakGrab.hit(0) == 1) }
        precondition(streakGrab.combo == 5 && streakGrab.bonusCoins == 2)
        streakGrab.slots[0] = GrabGame.bomb; _ = streakGrab.hit(0)
        precondition(streakGrab.combo == 0 && streakGrab.bestCombo == 5)
        var seed = 7
        let made = MinerRound.make { n in seed = (seed * 1103515245 + 12345) & 0x7fffffff; return (seed >> 8) % n }
        precondition(made.items.count == 9)
        for (a, one) in made.items.enumerated() {
            precondition(one.x >= 30 && one.x <= 330 && one.y >= 115 && one.y <= 276)
            for other in made.items[(a + 1)...] { precondition(hypot(one.x - other.x, one.y - other.y) >= one.radius + other.radius) }
        }
        // The shop: buy and upgrade, earn by the hour without a time limit, double on a shift, serve customers.
        day = "2027-02-20"
        let opening = Date(timeIntervalSince1970: 1_800_000_000)
        func later(_ minutes: Int) -> Date { opening.addingTimeInterval(Double(minutes) * 60) }
        defaults.removeObject(forKey: "game.fedUntil")
        store.coins = 10
        precondition(store.shopRate == 0 && store.shopRank == 0 && !store.buyStation(0, now: opening) && store.shopPending(now: later(60)) == 0)
        store.coins = 60
        precondition(store.stationCost(0) == 20 && store.buyStation(0, now: opening) && store.coins == 40 && store.shopRate == 2 && store.stationCost(0) == 32)
        precondition(store.shopPending(now: later(60)) == 2 && store.shopPending(now: later(300)) == 10 && store.shopPending(now: later(2000)) == 66)
        precondition(store.shopPending(now: later(24 * 60)) == 48)
        precondition(GameStore(defaults: defaults).shopPending(now: later(7 * 1440)) == 336)
        precondition(store.collectShop(now: later(120)) == 4 && store.coins == 44 && store.collectShop(now: later(120)) == 0)
        // A level bought later banks what was earned first.
        precondition(store.buyStation(0, now: later(180)) && store.coins == 44 + 2 - 32 && store.shopRate == 4 && store.shopStars == 2)
        // A shift doubles the time it covers.
        store.addShift(now: later(180)); precondition(store.shiftSeconds(now: later(180)) == 600 && store.shopPending(now: later(240)) == 4 * 70 / 60)
        for _ in 0..<9 { store.addShift(now: later(180)) }
        precondition(store.shiftSeconds(now: later(180)) == 3600 && store.shopPending(now: later(240)) == 8)
        // Customers: one every 20 minutes, three at most.
        precondition(store.ordersWaiting(now: later(19)) == 0 && store.ordersWaiting(now: later(45)) == 2 && store.ordersWaiting(now: later(600)) == 3 && store.orderPay == 3)
        let before = store.coins
        precondition(store.serveOrder(now: later(600)) == 3 && store.ordersWaiting(now: later(600)) == 2 && store.serveOrder(now: later(600)) == 3 && store.serveOrder(now: later(600)) == 3)
        precondition(store.serveOrder(now: later(600)) == 0 && store.coins == before + 9 && store.ordersWaiting(now: later(621)) == 1)
        // Ranks follow the total of all levels and lift income by 5% each.
        defaults.set([10, 0, 0, 0, 0, 0], forKey: "game.shop.levels")
        precondition(store.shopStars == 10 && store.shopRank == 1 && store.shopRate == 21 && store.stationCost(0) == 2_199 && store.nextRankStars == 12)
        defaults.set([GameStore.stationMax, 0, 0, 0, 0, 0], forKey: "game.shop.levels")
        precondition(store.stationCost(0) == nil && store.nextRankStars == 75)
        store.coins = 99_999; precondition(!store.buyStation(0, now: later(700)) && store.buyStation(5, now: later(700)) && store.shopLevels[5] == 1)
        // Dishes, helpers and decorations.
        for key in ["levels", "since", "shift", "orders"] { defaults.removeObject(forKey: "game.shop." + key) }
        store.coins = 10_000
        precondition(!store.hire(0, now: opening) && !store.decorate(0, now: opening) && !store.learnDish(0, now: opening))
        precondition(store.buyStation(0, now: opening) && store.buyStation(0, now: opening) && !store.dishReady(0) && store.buyStation(0, now: opening) && store.dishReady(0))
        precondition(store.shopRate == 6 && store.dishCost(0) == 60 && store.learnDish(0, now: opening) && !store.learnDish(0, now: opening) && store.stationRate(0) == 9 && store.shopRate == 9)
        precondition(store.decorate(0, now: opening) && !store.decorate(0, now: opening) && store.decorate(1, now: opening) && store.shopRate == 9 * 110 / 100)
        // No cashier: customers wait. With one, they are served into the till.
        precondition(store.ordersWaiting(now: later(65)) == 3 && store.servedByCashier(now: later(65)) == 0 && store.orderGap == 1200)
        precondition(store.hire(0, now: later(60)) && store.ordersWaiting(now: later(200)) == 0 && store.servedByCashier(now: later(60)) == 3 && store.servedByCashier(now: later(120)) == 6)
        let takings = store.shopPending(now: later(120))
        precondition(takings == store.passiveShopRate + 6 * store.orderPay && store.collectShop(now: later(120)) == takings && store.servedByCashier(now: later(121)) == 0 && store.taskProgress(7, logs: []) == 1)
        precondition(store.hire(1, now: later(120)) && store.shopStaff[1])
        precondition(store.servedByCashier(now: later(120 + 1440)) == 72)
        precondition(store.hire(2, now: later(120)) && store.orderGap == 720 && store.servedByCashier(now: later(120 + 720)) == 60 && store.servedByCashier(now: later(9999)) == 823)
        // A rush triples 15 minutes, then rests for 4 hours. Big decorations need a bigger shop.
        precondition(store.collectShop(now: later(2000)) > 0 && store.rushWait(now: later(2000)) == 0 && store.startRush(now: later(2000)) && !store.startRush(now: later(2010)))
        precondition(store.rushSecondsLeft(now: later(2005)) == 600 && store.rushWait(now: later(2000 + 239)) == 60 && store.rushWait(now: later(2000 + 240)) == 0)
        let calm = store.passiveShopRate
        precondition(store.shopPending(now: later(2015)) - store.servedByCashier(now: later(2015)) * store.orderPay == store.passiveShopRate * 45 / 60)
        precondition(store.shopPending(now: later(2060)) - store.servedByCashier(now: later(2060)) * store.orderPay == calm + store.passiveShopRate * 30 / 60)
        store.coins = 99_999
        precondition(store.shopRank < 2 && !store.decorate(4, now: later(2060)) && store.decorate(3, now: later(2060)))
        precondition(Num.short(9500) == "9500" && Num.short(12_345) == "12.3k" && Num.short(250_900) == "250k" && Num.short(1_250_000) == "1.2M")
        store.coins = 0
        precondition(store.stationCost(0) == 82 && store.nextGoal()?.index == 1 && store.nextGoal()?.short == 80)
        for key in ["levels", "since", "shift", "orders", "dishes", "staff", "decor", "rush"] { defaults.removeObject(forKey: "game.shop." + key) }
        store.coins = 0

        // Daily tasks: four a day, each collected once when done, then the bonus for all four.
        day = "2027-03-01"
        let list = store.todayTasks
        precondition(list.count == 4 && Set(list).count == 4 && list == store.todayTasks)
        // Daily check-in: rising reward, the streak breaks after a missed day, the seventh day adds energy.
        precondition(store.checkInReady && store.giftWaiting(logs: [0, 0, 0]) && store.nextStreak == 1)
        let wallet = store.coins
        precondition(store.claimCheckIn() == 1 && store.claimCheckIn() == 0 && store.streak == 1 && store.coins == wallet + 1)
        precondition(GameStore.dayBefore("2027-03-01") == "2027-02-28" && GameStore.checkInCoins(day: 3) == 3 && GameStore.checkInCoins(day: 7) == 10 && GameStore.checkInCoins(day: 9) == 5)
        for id in GameStore.badges.map({ $0.id }) where store.badgeReady(id) { store.claimBadge(id) }
        precondition(!store.checkInReady && !GameStore.badges.contains { store.badgeReady($0.id) })
        let purse = store.coins, power = store.energy
        for _ in 0..<3 { store.notePlay(); store.catchFish(Fishing.all[1]) }
        store.noteTill()
        store.coins += 15
        precondition(store.feed(0))
        defaults.removeObject(forKey: "game.fedUntil")
        let logs = [9, 9, 9]
        var collected = 0
        for index in list {
            precondition(store.taskReady(index, logs: logs))
            collected += store.claimTask(index, logs: logs)
            precondition(store.claimTask(index, logs: logs) == 0)
        }
        precondition(collected == list.reduce(0) { $0 + GameStore.tasks[$1].coins })
        let unset = (0..<GameStore.tasks.count).first { !list.contains($0) }!
        precondition(store.claimTask(unset, logs: logs) == 0)
        precondition(store.claimAllTasks() == 6 && store.claimAllTasks() == 0 && store.energy == power + 9 && !store.giftWaiting(logs: logs))
        precondition(store.coins == purse + collected + 6)
        for id in GameStore.badges.map({ $0.id }) where store.badgeReady(id) { store.claimBadge(id) }
        day = "2027-03-02"
        precondition(store.todayTasks.count == 4 && store.nextStreak == 2 && store.claimCheckIn() == 2 && store.streak == 2 && !store.giftWaiting(logs: [0, 0, 0]))
        day = "2027-03-05"
        precondition(store.nextStreak == 1 && store.claimCheckIn() == 1 && store.streak == 1)
        // Badges: earned by play, collected once.
        precondition(Set(GameStore.badges.map { $0.id }).count == 12 && PetCare.accessories.count == 6)
        defaults.removeObject(forKey: "game.badges")
        store.setRecord("snake", 14); precondition(!store.badgeEarned("snake") && store.badgeProgress("snake")?.have == 14 && store.badgeProgress("whale") == nil)
        store.setRecord("snake", 15); let pocket = store.coins
        precondition(store.badgeReady("snake") && store.giftWaiting(logs: []) && store.claimBadge("snake") == 15 && store.claimBadge("snake") == 0 && store.coins == pocket + 15)
        store.setRecord("match", 0); precondition(!store.badgeEarned("match"))
        store.setRecord("match", 9); precondition(store.badgeEarned("match") && store.badgeEarned("fish") && !store.badgeEarned("whale"))

        var hinted = Sudoku6.make(roll)
        let gap = hinted.cells.firstIndex(where: { $0 == nil })!
        precondition(hinted.reveal(gap) && !hinted.reveal(gap) && hinted.cells[gap] == hinted.solution[gap] && hinted.mistakes == 0)
        let feedingDefaults = UserDefaults(suiteName: name + ".FeedingEnergy")!
        defer { feedingDefaults.removePersistentDomain(forName: name + ".FeedingEnergy") }
        let feedingStore = GameStore(defaults: feedingDefaults)
        feedingStore.today = { "2026-12-31" }
        feedingDefaults.set("2026-12-31", forKey: "game.day")
        feedingStore.coins = 1_000
        feedingStore.energy = 22
        let feedingNow = Date(timeIntervalSince1970: 1_800_000_000)
        for _ in 0..<5 { precondition(feedingStore.feed(2, now: feedingNow)) }
        precondition(feedingStore.energy == 62 && feedingStore.updateBonusEnergy == 32 && feedingStore.feedingEnergyToday == 40 && feedingStore.feedingsToday == 5)
        let giftDefaults = UserDefaults(suiteName: name + ".UpdateCoinGift")!
        defer { giftDefaults.removePersistentDomain(forName: name + ".UpdateCoinGift") }
        let giftStore = GameStore(defaults: giftDefaults)
        giftStore.coins = 12_345
        let priorGiftAmount = 50_000_000_000_000
        precondition(giftStore.grantUpdateCoinGift(version: "6.25.4", amount: priorGiftAmount, existingInstall: false) == 0)
        precondition(giftStore.coins == 12_345)
        precondition(giftStore.grantUpdateCoinGift(version: "6.25.4", amount: priorGiftAmount, existingInstall: true) == priorGiftAmount)
        precondition(giftStore.coins == 50_000_000_012_345)
        precondition(giftStore.grantUpdateCoinGift(version: "6.25.4", amount: priorGiftAmount, existingInstall: true) == 0)
        let updateGiftAmount = 100_000_000_000_000
        precondition(giftStore.grantUpdateCoinGift(version: "6.25.6", amount: updateGiftAmount, existingInstall: false) == 0)
        precondition(giftStore.grantUpdateCoinGift(version: "6.25.6", amount: updateGiftAmount, existingInstall: true) == updateGiftAmount)
        precondition(giftStore.coins == 150_000_000_012_345)
        precondition(giftStore.grantUpdateCoinGift(version: "6.25.6", amount: updateGiftAmount, existingInstall: true) == 0)
        precondition(giftStore.coins == 150_000_000_012_345)
        let followUpGiftAmount = 50_000_000_000_000
        precondition(giftStore.grantUpdateCoinGift(version: "6.25.7", amount: followUpGiftAmount, existingInstall: false) == 0)
        precondition(giftStore.grantUpdateCoinGift(version: "6.25.7", amount: followUpGiftAmount, existingInstall: true) == followUpGiftAmount)
        precondition(giftStore.coins == 200_000_000_012_345)
        precondition(giftStore.grantUpdateCoinGift(version: "6.25.7", amount: followUpGiftAmount, existingInstall: true) == 0)
        precondition(giftStore.coins == 200_000_000_012_345)
        // Prior daily casino results and new unrestricted payouts are preserved.
        let casinoDefaults = UserDefaults(suiteName: name + ".Casino")!
        defer { casinoDefaults.removePersistentDomain(forName: name + ".Casino") }
        let casino = GameStore(defaults: casinoDefaults)
        casino.today = { "2026-12-30" }
        casinoDefaults.set("2026-12-30", forKey: "game.day")
        let legacyNet = 71_600_000_000_000
        casinoDefaults.set(["casinoNet": legacyNet - 1_000, "casinoRounds": 669], forKey: "game.daily")
        casinoDefaults.set(UUID().uuidString, forKey: "game.casino.id")
        casinoDefaults.set(1_000, forKey: "game.casino.stake")
        casinoDefaults.set(2_000_000_000_000, forKey: "game.coins")
        let oldRoundID = casinoDefaults.string(forKey: "game.casino.id")!
        precondition(casino.settleCasino(id: oldRoundID, returned: 2_000) == 2_000 && casino.coins == 2_000_000_002_000)
        precondition(casino.casinoNetToday == legacyNet + 1_000)
        let cappedRound = casino.beginCasino(bet: 1_000)!
        precondition(casino.settleCasino(id: cappedRound, returned: 2_000) == 2_000)
        precondition(casino.coins == 2_000_000_003_000 && casino.casinoNetToday == legacyNet + 2_000)
        let trillion = 1_000_000_000_000
        let largeRound = casino.beginCasino(bet: trillion)!
        precondition(casino.beginCasino(bet: 1) == nil)
        precondition(casino.settleCasino(id: largeRound, returned: trillion * 2) == trillion * 2)
        precondition(casino.casinoNetToday == legacyNet + trillion + 2_000)
        let beyondCap = casino.beginCasino(bet: trillion)!
        precondition(casino.settleCasino(id: beyondCap, returned: trillion * 2) == trillion * 2)
        precondition(casino.casinoNetToday == legacyNet + trillion * 2 + 2_000)
        precondition(casino.settleCasino(id: beyondCap, returned: trillion * 2) == 0)

        let bigBet = casino.beginCasino(bet: 2 * trillion)!
        precondition(casino.settleCasino(id: bigBet, returned: 4 * trillion) == 4 * trillion)
        precondition(casino.settleCasino(id: bigBet, returned: 4 * trillion) == 0)
        testBlackjackHouseRules()
        testExactCasinoWagers()

        // Hold'em rank order, kickers, river closure and an exact-balance all-in call.
        func card(_ rank: Int, _ suit: Int) -> CasinoCard { CasinoCard(rank: rank, suit: suit) }
        let wheel = [card(14,0), card(2,1), card(3,0), card(4,2), card(5,3)]
        precondition(CasinoRules.pokerRank(wheel) == [4,5])
        let boardCards = [card(2,0), card(5,1), card(8,2), card(11,3), card(13,0)]
        var river = CasinoRound(id: "river", mode: .poker, bet: 100)
        river.board = boardCards; river.street = 3
        river.player = [card(13,1), card(14,1)]
        river.rival = [card(13,2), card(12,2)]
        river.rivalStake = 200
        precondition(river.pokerCallAmount == 100 && river.pokerRaiseCost(multiplier: 2) == 300)
        river.advancePoker(callAmount: 100, walletExhausted: true)
        precondition(river.finished && river.result == "You win!" && river.stake == 200 && river.returned == 390)
        var shortCall = CasinoRound(id: "short", mode: .poker, bet: 100)
        shortCall.board = boardCards; shortCall.street = 3
        shortCall.player = [card(13,1), card(14,1)]; shortCall.rival = [card(13,2), card(12,2)]
        shortCall.rivalStake = 300
        shortCall.goAllIn(additional: 50)
        precondition(shortCall.finished && shortCall.stake == 150 && shortCall.rivalStake == 150 && shortCall.returned == 292)
        var emptyWallet = CasinoRound(id: "empty", mode: .poker, bet: 100)
        emptyWallet.beginPoker(balance: 0)
        precondition(emptyWallet.finished && emptyWallet.board.count == 5)
        let royal = [card(10,0), card(11,0), card(12,0), card(13,0), card(14,0)]
        precondition(CasinoRules.pokerRank(royal + [card(2,1), card(2,2)]) == [8,14])
        var split = CasinoRound(id: "split", mode: .poker, bet: 100)
        split.board = royal; split.street = 3; split.player = [card(2,1), card(2,2)]
        split.rival = [card(3,1), card(3,2)]; split.rivalStake = 200
        split.advancePoker(callAmount: 100)
        precondition(split.finished && split.result == "Split pot" && split.returned == 200)

        // V7: all users get the same one-time gift, not a wallet reset or a spend milestone.
        let v7Key = name + ".V7"
        let v7Defaults = UserDefaults(suiteName: v7Key)!
        defer { v7Defaults.removePersistentDomain(forName: v7Key) }
        let v7 = GameStore(defaults: v7Defaults)
        precondition(v7.coins == 0 && v7.claimV7WelcomeGift(.keep) == 88_000_000_000_000)
        precondition(v7.coins == 88_000_000_000_000 && v7.claimV7WelcomeGift(.keep) == 0 && v7.lifetimeSpent == 0)
        precondition(giftStore.claimV7WelcomeGift(.keep) == 88_000_000_000_000)
        precondition(giftStore.coins == 288_000_000_012_345 && giftStore.claimV7WelcomeGift(.keep) == 0)
        precondition(v7.claimV7WelcomeGift(.restart) == 0 && v7.v7Choice == .keep)
        let restartKey = name + ".V7Restart"
        let restartDefaults = UserDefaults(suiteName: restartKey)!
        defer { restartDefaults.removePersistentDomain(forName: restartKey) }
        let restart = GameStore(defaults: restartDefaults)
        restart.coins = 200_000_000_000_000
        restart.shopLevels = [12, 14, 25, 0, 0, 0]
        restart.xp = 100; restartDefaults.set("zh", forKey: "language")
        restartDefaults.set(true, forKey: "game.updateCoinGift.6.25.7")
        precondition(restart.claimV7WelcomeGift(.restart) == 188_000_000_000_000)
        precondition(restart.coins == 188_000_000_000_000 && restart.shopStars == 0 && restart.xp == 0 && restart.lifetimeSpent == 0)
        precondition(restartDefaults.string(forKey: "language") == "zh" && restartDefaults.bool(forKey: "game.updateCoinGift.6.25.7"))
        precondition(restart.claimV7WelcomeGift(.keep) == 0 && restart.claimV7WelcomeGift(.restart) == 0)
        precondition(GameStore(defaults: restartDefaults).v7Choice == .restart)
        // Every existing owned level earns an investment return, even if lifetime spending was not tracked.
        v7.shopLevels = [40, 40, 40, 40, 40, 40]
        precondition(v7.shopCapital > 1_000_000_000_000 && v7.investmentYield == v7.shopCapital / 240)
        precondition(v7.arcadeMultiplier == 81 && v7.passiveShopRate >= v7.investmentYield)
        let cap = v7.shopCapital, rate = v7.passiveShopRate, expectedYield = v7.upgradeYield(5)
        let price = v7.stationCost(5)!
        precondition(v7.buyStation(5, now: opening))
        precondition(v7.shopCapital == cap + price && v7.passiveShopRate >= rate + expectedYield)
        v7.shopLevels = Array(repeating: 50, count: 6)
        precondition(v7.shopCapital > cap && v7.arcadeMultiplier >= 101 && v7.passiveShopRate > rate)
        // All ten events: persistent draws, exact completed-game progress, one-time rewards.
        precondition(WorldEvent.all.count == 10 && WorldEvent.all.reduce(0) { $0 + $1.weight } == 100)
        for (index, event) in WorldEvent.all.enumerated() {
            let key = name + ".Event.\(index)"
            let eventDefaults = UserDefaults(suiteName: key)!
            defer { eventDefaults.removePersistentDomain(forName: key) }
            let eventStore = GameStore(defaults: eventDefaults)
            var eventDay = "2027-01-01"
            eventStore.today = { eventDay }
            let ticket = WorldEvent.all.prefix(index).reduce(0) { $0 + $1.weight }
            precondition(eventStore.drawWorldEvent { n in min(n - 1, ticket) } == index)
            let energy = eventStore.energy
            precondition(eventStore.drawWorldEvent { _ in 0 } == index && eventStore.energy == energy)
            precondition(event.missions.count == 4 && Set(event.missions.map { $0.game }).count == 4)
            precondition(event.missions.reduce(0) { $0 + $1.game.energyCost * $1.goal } <= GameStore.energyCap)
            precondition(eventStore.claimEvent(4) == 0 && eventStore.claimEvent(0) == 0)
            let missions = eventStore.eventMissions
            if event.ordered {
                eventStore.recordEventGame(missions[1].game, score: Int.max)
                precondition(eventStore.eventProgress(1) == 0)
            }
            for (i, mission) in missions.enumerated() {
                if mission.minimum > 0 {
                    eventStore.recordEventGame(mission.game, score: mission.minimum - 1)
                    precondition(eventStore.eventProgress(i) == 0)
                }
                for _ in 0..<(mission.goal + 2) { eventStore.recordEventGame(mission.game, score: max(5, mission.minimum)) }
                precondition(eventStore.eventProgress(i) == mission.goal)
                let expected = eventStore.eventReward(i)
                precondition(eventStore.claimEvent(i) == expected && eventStore.claimEvent(i) == 0)
            }
            precondition(eventStore.eventChestReady && eventStore.eventCompleteCount == 4)
            let chest = eventStore.eventReward(4)
            precondition(eventStore.claimEvent(4) == chest && eventStore.claimEvent(4) == 0)
            precondition(eventStore.eventCollection[event.name] == 1)
            let reopened = GameStore(defaults: eventDefaults); reopened.today = { eventDay }
            precondition(reopened.eventFinished && reopened.eventIndex == index)
            eventDay = "2027-01-02"
            precondition(eventStore.eventIndex == nil && !eventStore.eventFinished)
            precondition(eventStore.drawWorldEvent { _ in 0 } != index && eventStore.eventCollection[event.name] == 1)
        }
        testFoundationUpgrade(defaultsPrefix: name)
        testExpandedShop(defaultsPrefix: name)
        testCareJournal(defaultsPrefix: name)
        testBulkEventClaims(defaultsPrefix: name)
        testChaosDay(defaultsPrefix: name)
        testGreatHeist(defaultsPrefix: name)
        // Casino rewards count only once per actual settled wager, never on repeated callbacks.
        let eventsKey = name + ".CasinoEvent"
        let eventsDefaults = UserDefaults(suiteName: eventsKey)!
        defer { eventsDefaults.removePersistentDomain(forName: eventsKey) }
        let eventsCasino = GameStore(defaults: eventsDefaults)
        eventsCasino.today = { "2027-01-01" }
        eventsCasino.coins = 1000
        _ = eventsCasino.drawWorldEvent { _ in 52 }
        precondition(eventsCasino.worldEvent?.name == "Casino Royale")
        let hand = eventsCasino.beginCasino(bet: 10)!
        precondition(eventsCasino.eventProgress(0) == 0)
        _ = eventsCasino.settleCasino(id: hand, returned: 0, eventGame: .blackjack)
        precondition(eventsCasino.eventProgress(0) == 1)
        _ = eventsCasino.settleCasino(id: hand, returned: 20, eventGame: .blackjack)
        precondition(eventsCasino.eventProgress(0) == 1)
        store.xp -= 10
        print("Game rules, uncapped casino payouts, poker settlement, miner, sudoku, memory, snake, 2048 and daily limits passed.")
    }
}
