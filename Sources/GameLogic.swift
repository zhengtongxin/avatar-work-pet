import Foundation

/// Raising the pet: coins buy snacks (XP) and accessories.
enum PetCare {
    struct Snack { let name: String; let icon: String; let cost: Int; let xp: Int }
    struct Accessory { let name: String; let icon: String; let cost: Int }
    static let snacks = [Snack(name: "Biscuit", icon: "🍪", cost: 5, xp: 10),
                         Snack(name: "Milk", icon: "🥛", cost: 10, xp: 25),
                         Snack(name: "Cake", icon: "🍰", cost: 20, xp: 60)]
    static let accessories = [Accessory(name: "Bow", icon: "🎀", cost: 30),
                              Accessory(name: "Hat", icon: "🎩", cost: 60),
                              Accessory(name: "Crown", icon: "👑", cost: 120)]
    static func level(xp: Int) -> Int { Int((Double(max(0, xp)) / 25).squareRoot()) + 1 }
    /// XP at which a level starts.
    static func xp(forLevel level: Int) -> Int { 25 * (level - 1) * (level - 1) }
}

struct Fish { let icon: String; let name: String; let weight: Int; let coins: Int }

enum Fishing {
    /// Common first, rare last.
    static let all = [Fish(icon: "🥾", name: "Old boot", weight: 14, coins: 0),
                      Fish(icon: "🐟", name: "Sardine", weight: 30, coins: 1),
                      Fish(icon: "🐠", name: "Clownfish", weight: 20, coins: 2),
                      Fish(icon: "🦐", name: "Shrimp", weight: 14, coins: 2),
                      Fish(icon: "🦀", name: "Crab", weight: 9, coins: 3),
                      Fish(icon: "🐡", name: "Pufferfish", weight: 6, coins: 4),
                      Fish(icon: "🐙", name: "Octopus", weight: 4, coins: 6),
                      Fish(icon: "🦑", name: "Squid", weight: 2, coins: 8),
                      Fish(icon: "🐳", name: "Whale", weight: 1, coins: 15)]
    static var total: Int { all.reduce(0) { $0 + $1.weight } }
    /// `roll` is 0..<total.
    static func pick(_ roll: Int) -> Fish {
        var left = roll
        for fish in all {
            if left < fish.weight { return fish }
            left -= fish.weight
        }
        return all[all.count - 1]
    }
}

enum Fortune {
    static let levels = ["Great luck", "Good luck", "Small luck", "Steady day"]
    static let items = ["☕️", "🍀", "🎧", "🍊", "🧋", "🌂", "📎", "🍫"]
    static let lines: [(level: Int, text: String)] = [
        (0, "Your hardest task turns out easier than it looks."),
        (0, "Someone notices your good work today."),
        (0, "A lucky break arrives before lunch."),
        (0, "Today the meetings end early."),
        (1, "A small win is waiting in your inbox."),
        (1, "Your coffee tastes better than usual today."),
        (1, "A good idea shows up when you stand up and stretch."),
        (1, "You finish one thing you kept putting off."),
        (2, "Go slowly; the afternoon is kinder than the morning."),
        (2, "Drink water first, decide second."),
        (2, "One short walk fixes more than you expect."),
        (2, "Save your energy for the thing that matters."),
        (3, "Nothing dramatic today, and that is a gift."),
        (3, "Keep it simple and go home on time."),
        (3, "Double-check before you press send."),
        (3, "A quiet day is good for small tidy-ups."),
        (0, "The thing you were dreading gets cancelled."),
        (0, "You say the right thing at the right moment."),
        (0, "Something you lost turns up where you least expect it."),
        (0, "Lunch is exactly what you were craving."),
        (1, "A message you were waiting for arrives."),
        (1, "Your first try works today."),
        (1, "A colleague saves you ten minutes."),
        (1, "You leave one small thing better than you found it."),
        (2, "Do the boring task first; the rest feels lighter."),
        (2, "A snack at four makes the last hour easy."),
        (2, "Ask the question you think is too simple."),
        (2, "Close three tabs and breathe."),
        (3, "Not every day needs a headline."),
        (3, "Stretch your shoulders; they have carried a lot."),
        (3, "Write it down before you forget it."),
        (3, "An early night is today's best plan.")]
}

enum WeekStats {
    /// Days in a row with at least one entry, ending today. A day that has not started yet does not break it.
    static func streak(_ values: [Int]) -> Int {
        var days = values
        if days.last == 0 { days.removeLast() }
        return days.reversed().prefix { $0 > 0 }.count
    }
}

struct Board2048: Equatable {
    enum Move { case left, right, up, down }
    var cells = [Int](repeating: 0, count: 16)
    var score = 0

    /// Slides one line toward its start and merges equal neighbours once.
    static func merge(_ line: [Int]) -> (line: [Int], gained: Int) {
        let tiles = line.filter { $0 > 0 }
        var out: [Int] = [], gained = 0, i = 0
        while i < tiles.count {
            if i + 1 < tiles.count, tiles[i] == tiles[i + 1] {
                out.append(tiles[i] * 2); gained += tiles[i] * 2; i += 2
            } else {
                out.append(tiles[i]); i += 1
            }
        }
        return (out + [Int](repeating: 0, count: line.count - out.count), gained)
    }

    private static func lines(_ move: Move) -> [[Int]] {
        (0..<4).map { n -> [Int] in
            let base = (0..<4).map { move == .left || move == .right ? n * 4 + $0 : $0 * 4 + n }
            return move == .right || move == .down ? Array(base.reversed()) : base
        }
    }

    /// Returns false when nothing moved.
    @discardableResult mutating func slide(_ move: Move) -> Bool {
        let before = cells
        for indexes in Self.lines(move) {
            let result = Self.merge(indexes.map { cells[$0] })
            for (k, index) in indexes.enumerated() { cells[index] = result.line[k] }
            score += result.gained
        }
        return cells != before
    }

    var empty: [Int] { cells.indices.filter { cells[$0] == 0 } }

    /// `roll(n)` returns 0..<n.
    mutating func spawn(_ roll: (Int) -> Int) {
        let free = empty
        guard !free.isEmpty else { return }
        cells[free[roll(free.count)]] = roll(10) == 0 ? 4 : 2
    }

    var isOver: Bool {
        guard empty.isEmpty else { return false }
        for move in [Move.left, .up] {
            var copy = self
            if copy.slide(move) { return false }
        }
        return true
    }

    static func fresh(_ roll: (Int) -> Int) -> Board2048 {
        var board = Board2048(); board.spawn(roll); board.spawn(roll)
        return board
    }
}

/// Game progress, saved on this Mac.
final class GameStore {
    private let d: UserDefaults
    var onChange: (() -> Void)?
    var today: () -> String = { GameStore.day() }
    init(defaults: UserDefaults = .standard) { d = defaults }

    static func day(_ date: Date = Date()) -> String {
        let f = DateFormatter(); f.locale = Locale(identifier: "en_US_POSIX"); f.dateFormat = "yyyy-MM-dd"
        return f.string(from: date)
    }

    var coins: Int {
        get { d.integer(forKey: "game.coins") }
        set { d.set(max(0, newValue), forKey: "game.coins"); onChange?() }
    }
    var xp: Int {
        get { d.integer(forKey: "game.xp") }
        set { d.set(max(0, newValue), forKey: "game.xp"); onChange?() }
    }
    var owned: [String] {
        get { d.stringArray(forKey: "game.owned") ?? [] }
        set { d.set(newValue, forKey: "game.owned") }
    }
    var wearing: String? {
        get { d.string(forKey: "game.wearing") }
        set {
            if let icon = newValue { d.set(icon, forKey: "game.wearing") } else { d.removeObject(forKey: "game.wearing") }
            onChange?()
        }
    }
    var fish: [String: Int] {
        get { d.dictionary(forKey: "game.fish") as? [String: Int] ?? [:] }
        set { d.set(newValue, forKey: "game.fish") }
    }
    var best: Int {
        get { d.integer(forKey: "game.best2048") }
        set { d.set(newValue, forKey: "game.best2048") }
    }
    var bestTile: Int {
        get { d.integer(forKey: "game.bestTile") }
        set { d.set(newValue, forKey: "game.bestTile") }
    }
    static func reward(forTile tile: Int) -> Int { [128: 3, 256: 5, 512: 8, 1024: 12][tile] ?? (tile >= 2048 ? 20 : 0) }
    /// Pays once each time 2048 reaches a new highest tile. Returns the coins paid.
    func tileReached(_ tile: Int) -> Int {
        guard tile > bestTile else { return 0 }
        bestTile = tile
        let paid = Self.reward(forTile: tile)
        if paid > 0 { coins += paid }
        return paid
    }
    var tab: String? {
        get { d.string(forKey: "game.tab") }
        set { d.set(newValue, forKey: "game.tab") }
    }
    var board: Board2048? {
        get {
            guard let saved = d.array(forKey: "game.board") as? [Int], saved.count == 17 else { return nil }
            var board = Board2048(); board.cells = Array(saved[0..<16]); board.score = saved[16]
            return board
        }
        set {
            if let board = newValue { d.set(board.cells + [board.score], forKey: "game.board") } else { d.removeObject(forKey: "game.board") }
        }
    }

    /// Values that start again each day.
    private var daily: [String: Int] {
        get {
            guard d.string(forKey: "game.day") == today(), let values = d.dictionary(forKey: "game.daily") as? [String: Int] else { return [:] }
            return values
        }
        set { d.set(today(), forKey: "game.day"); d.set(newValue, forKey: "game.daily") }
    }
    var bait: Int {
        get { daily["bait"] ?? 10 }
        set { var values = daily; values["bait"] = max(0, newValue); daily = values }
    }
    var earnedToday: Int { daily["earned"] ?? 0 }
    var fortune: Int? { daily["fortune"] }

    /// Seconds between coins for the same activity.
    static let cooldown = 20 * 60

    /// Seconds until logging this activity can earn again; 0 when it can.
    func wait(for index: Int, now: Date = Date()) -> Int {
        max(0, (daily["last\(index)"] ?? 0) + Self.cooldown - Int(now.timeIntervalSince1970))
    }

    /// A logged toilet break, walk or water earns 1 coin and 1 bait, but only once every
    /// 20 minutes per activity and 15 times a day, so extra clicks earn nothing.
    @discardableResult func recordActivity(_ index: Int, now: Date = Date()) -> Bool {
        var values = daily
        let earned = values["earned"] ?? 0
        guard earned < 15, wait(for: index, now: now) == 0 else {
            values["paid\(index)"] = 0; daily = values
            return false
        }
        values["earned"] = earned + 1
        values["bait"] = (values["bait"] ?? 10) + 1
        values["last\(index)"] = Int(now.timeIntervalSince1970)
        values["paid\(index)"] = 1
        daily = values
        coins += 1
        return true
    }

    /// Taking a log back also takes back the coin and bait it earned.
    func undoActivity(_ index: Int) {
        var values = daily
        guard values["paid\(index)"] == 1 else { return }
        values["paid\(index)"] = 0; values["last\(index)"] = 0
        values["earned"] = max(0, (values["earned"] ?? 1) - 1)
        values["bait"] = max(0, (values["bait"] ?? 11) - 1)
        daily = values
        coins -= 1
    }

    func feed(_ index: Int) -> Bool {
        let snack = PetCare.snacks[index]
        guard coins >= snack.cost else { return false }
        xp += snack.xp; coins -= snack.cost
        return true
    }

    /// Buys the accessory, or puts it on / takes it off once owned.
    func chooseAccessory(_ index: Int) -> Bool {
        let item = PetCare.accessories[index]
        if owned.contains(item.icon) { wearing = wearing == item.icon ? nil : item.icon; return true }
        guard coins >= item.cost else { return false }
        owned = owned + [item.icon]; coins -= item.cost; wearing = item.icon
        return true
    }

    func catchFish(_ caught: Fish) {
        var all = fish; all[caught.icon, default: 0] += 1; fish = all
        coins += caught.coins
    }

    /// One draw a day; the first draw pays 2 coins.
    func drawFortune(_ roll: Int) -> Int {
        if let drawn = fortune { return drawn }
        var values = daily; values["fortune"] = roll; daily = values
        coins += 2
        return roll
    }
}
