import Foundation

@main enum GameTests {
    static func main() {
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

        let name = "AvatarWorkPet.GameTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!; defer { defaults.removePersistentDomain(forName: name) }
        let store = GameStore(defaults: defaults); var day = "2026-12-15"; store.today = { day }
        precondition(store.bait == 10 && !store.feed(0))
        let t0 = Date(timeIntervalSince1970: 1_800_000_000)
        precondition(store.recordActivity(2, now: t0) && store.coins == 1 && store.bait == 11)
        // Clicking again straight away earns nothing.
        for _ in 0..<10 { precondition(!store.recordActivity(2, now: t0.addingTimeInterval(60))) }
        precondition(store.coins == 1 && store.bait == 11 && store.wait(for: 2, now: t0.addingTimeInterval(60)) == 1140)
        precondition(store.recordActivity(1, now: t0.addingTimeInterval(60)) && store.coins == 2)
        precondition(store.recordActivity(2, now: t0.addingTimeInterval(1200)) && store.coins == 3)
        // Undo takes the coin back, and logging again right away restores it without a gain.
        store.undoActivity(2); precondition(store.coins == 2 && store.bait == 12 && store.earnedToday == 2)
        store.undoActivity(2); precondition(store.coins == 2)
        precondition(store.recordActivity(2, now: t0.addingTimeInterval(1210)) && store.coins == 3)
        for step in 1...40 { store.recordActivity(step % 3, now: t0.addingTimeInterval(1210 + Double(step) * 1300)) }
        precondition(store.coins == 15 && store.bait == 25 && store.earnedToday == 15)
        precondition(store.feed(0) && store.coins == 10 && store.xp == 10)
        precondition(!store.chooseAccessory(0) && store.wearing == nil)
        store.coins = 40
        precondition(store.chooseAccessory(0) && store.coins == 10 && store.wearing == "🎀")
        precondition(store.chooseAccessory(0) && store.wearing == nil && store.coins == 10 && store.chooseAccessory(0) && store.wearing == "🎀")
        precondition(store.drawFortune(3) == 3 && store.drawFortune(9) == 3 && store.coins == 12)
        store.catchFish(Fishing.all[4]); precondition(store.fish["🦀"] == 1 && store.coins == 15)
        store.board = fresh; precondition(GameStore(defaults: defaults).board == fresh)
        precondition(store.tileReached(64) == 0 && store.tileReached(128) == 3 && store.tileReached(128) == 0 && store.tileReached(2048) == 20 && store.coins == 38)
        precondition(WeekStats.streak([]) == 0 && WeekStats.streak([1, 0, 2, 3]) == 2 && WeekStats.streak([1, 2, 0]) == 2 && WeekStats.streak([1, 0, 0]) == 0)
        store.coins = 15
        day = "2026-12-16"
        precondition(store.bait == 10 && store.fortune == nil && store.earnedToday == 0 && store.coins == 15)
        print("Game rules, 2048 moves and daily limits passed.")
    }
}
