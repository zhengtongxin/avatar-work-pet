import Foundation

/// A small, independent puzzle. A press flips its own lantern and orthogonal neighbors.
struct LanternFlip {
    private(set) var mask: Int = 0
    private var startingMask = 0
    private var history: [Int] = []
    /// Each press toggles a fixed mask. Enumerating the 512 press subsets once yields exact shortest solutions.
    private static let solutions: [Int: Int] = {
        let toggles = (0..<9).map { LanternFlip.toggleMask($0) }
        var result: [Int: Int] = [:]
        for subset in 0..<512 {
            var affected = 0
            for index in 0..<9 where subset & (1 << index) != 0 { affected ^= toggles[index] }
            if let previous = result[affected], previous.nonzeroBitCount <= subset.nonzeroBitCount { continue }
            result[affected] = subset
        }
        return result
    }()
    var optimalRemainingMoves: Int { Self.solutions[mask]?.nonzeroBitCount ?? 0 }
    var hint: Int? {
        guard let subset = Self.solutions[mask], subset != 0 else { return nil }
        return (0..<9).first { subset & (1 << $0) != 0 }
    }
    var recordKey: String { "lantern.\(startingMask).moves" }
    static let startingMasks: [Int] = {
        var masks = Set<Int>()
        for a in 0..<9 { for b in (a + 1)..<9 { for c in (b + 1)..<9 {
            let mask = LanternFlip.toggleMask(a) ^ LanternFlip.toggleMask(b) ^ LanternFlip.toggleMask(c)
            if mask != 0 { masks.insert(mask) }
        } } }
        return masks.sorted()
    }()
    static func recordKey(for mask: Int) -> String { "lantern.\(mask).moves" }
    var moves: Int { history.count }
    var canUndo: Bool { !history.isEmpty }
    var litCount: Int { mask.nonzeroBitCount }
    var solved: Bool { mask == 0 }
    func lit(_ index: Int) -> Bool { (0..<9).contains(index) && mask & (1 << index) != 0 }

    static func fresh(_ roll: (Int) -> Int) -> LanternFlip {
        var round = LanternFlip()
        var candidates = Array(0..<9)
        for _ in 0..<3 {
            let index = candidates.remove(at: roll(candidates.count))
            round.mask ^= toggleMask(index)
        }
        if round.solved { round.mask = toggleMask(4) }
        round.startingMask = round.mask
        return round
    }

    mutating func press(_ index: Int) {
        guard !solved, (0..<9).contains(index) else { return }
        mask ^= Self.toggleMask(index)
        history.append(index)
    }

    mutating func undo() {
        guard let index = history.popLast() else { return }
        mask ^= Self.toggleMask(index)
    }

    mutating func retry() {
        mask = startingMask
        history.removeAll()
    }

    private static func toggleMask(_ index: Int) -> Int {
        (0..<9).reduce(0) { mask, other in
            let distance = abs(index / 3 - other / 3) + abs(index % 3 - other % 3)
            return distance <= 1 ? mask | (1 << other) : mask
        }
    }
}

/// A delivery puzzle: collect every parcel on a non-repeating path, then reach home.
struct CourierTrail {
    static let layouts: [(start: Int, home: Int, parcels: [Int], walls: [Int])] = [
        (0, 15, [2, 6, 11], [5, 10]),
        (1, 12, [3, 7, 14], [6, 8]),
        (0, 11, [4, 9, 15], [2, 10])
    ]
    static let layoutCount = layouts.count * 8
    let layoutID: Int
    let start: Int, home: Int, parcels: Set<Int>, walls: Set<Int>
    private(set) var path: [Int]
    init(layoutID: Int) {
        let id = min(Self.layoutCount - 1, max(0, layoutID))
        self.layoutID = id
        let base = Self.layouts[id / 8], transform = id % 8
        func cell(_ index: Int) -> Int {
            var x = index % 4, y = index / 4
            if transform >= 4 { x = 3 - x }
            for _ in 0..<(transform % 4) { (x, y) = (3 - y, x) }
            return y * 4 + x
        }
        let origin = cell(base.start)
        start = origin; home = cell(base.home)
        parcels = Set(base.parcels.map(cell)); walls = Set(base.walls.map(cell))
        path = [origin]
    }
    static func fresh(excluding previous: Int? = nil, _ roll: (Int) -> Int) -> CourierTrail {
        let choices = (0..<layoutCount).filter { $0 != previous }
        return CourierTrail(layoutID: choices[min(choices.count - 1, max(0, roll(choices.count)))])
    }
    var position: Int { path.last ?? start }
    var collected: Int { parcels.intersection(path).count }
    var moves: Int { max(0, path.count - 1) }
    var solved: Bool { position == home && collected == parcels.count }
    var canUndo: Bool { path.count > 1 }
    var stuck: Bool { !solved && !(0..<16).contains(where: canMove) }
    func canMove(_ index: Int) -> Bool {
        guard !solved, (0..<16).contains(index), !walls.contains(index), !path.contains(index) else { return false }
        guard index != home || collected == parcels.count else { return false }
        return abs(index / 4 - position / 4) + abs(index % 4 - position % 4) == 1
    }
    @discardableResult mutating func move(_ index: Int) -> Bool {
        guard canMove(index) else { return false }
        path.append(index); return true
    }
    mutating func undo() { if canUndo { path.removeLast() } }
    mutating func retry() { path = [start] }
    var recordKey: String { "courier.\(layoutID).moves" }
}

/// Exact positive integer wager parsing without floating-point or an arbitrary 1T ceiling.
enum CasinoWager {
    static func parse(_ text: String) -> Int? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let groups = trimmed.split(separator: ",", omittingEmptySubsequences: false)
        guard !groups.isEmpty, groups.allSatisfy({ !$0.isEmpty && $0.utf8.allSatisfy { (48...57).contains($0) } }) else { return nil }
        if groups.count > 1 {
            guard (1...3).contains(groups[0].count), groups.dropFirst().allSatisfy({ $0.count == 3 }) else { return nil }
        }
        guard let value = Int(groups.joined()), value > 0 else { return nil }
        return value
    }
}

/// Original, local virtual-coin casino. A fresh shuffled deck is used for each round.
struct CasinoCard: Equatable {
    let rank: Int
    let suit: Int
    var rankName: String { rank == 14 ? "A" : rank == 13 ? "K" : rank == 12 ? "Q" : rank == 11 ? "J" : String(rank) }
    var suitName: String { ["♠", "♥", "♣", "♦"][suit] }
    var red: Bool { suit == 1 || suit == 3 }
    var baccaratValue: Int { rank == 14 ? 1 : min(rank, 10) % 10 }
}

enum CasinoRules {
    static func deck() -> [CasinoCard] {
        (0..<4).flatMap { suit in (2...14).map { CasinoCard(rank: $0, suit: suit) } }.shuffled()
    }
    static func blackjack(_ hand: [CasinoCard]) -> Int {
        // In a three-card hand an Ace may be worth 1 or 10; otherwise it is 1 or 11.
        let aceValue = hand.count == 3 ? 10 : 11
        let aceReduction = aceValue - 1
        var value = hand.reduce(0) { $0 + ($1.rank == 14 ? aceValue : min(10, $1.rank)) }
        var aces = hand.filter { $0.rank == 14 }.count
        while value > 21 && aces > 0 { value -= aceReduction; aces -= 1 }
        return value
    }
    /// Both sides use the same special-hand ranking.
    enum BlackjackHand: Int {
        case bust, ordinary, pair, fourCard21, fiveCard, blackjack, fiveCard21
    }
    static func blackjackHand(_ hand: [CasinoCard]) -> BlackjackHand {
        let total = blackjack(hand)
        if total > 21 { return .bust }
        if hand.count == 5 { return total == 21 ? .fiveCard21 : .fiveCard }
        if hand.count == 4 && total == 21 { return .fourCard21 }
        if hand.count == 2 && total == 21 { return .blackjack }
        if hand.count == 2 && hand[0].rank == hand[1].rank { return .pair }
        return .ordinary
    }
    static func baccarat(_ hand: [CasinoCard]) -> Int { hand.reduce(0) { $0 + $1.baccaratValue } % 10 }

    // Lexicographically comparable five-card rank: category, followed by ordered kickers.
    static func pokerFive(_ cards: [CasinoCard]) -> [Int] {
        let ranks = cards.map(\.rank).sorted(by: >)
        let unique = Array(Set(ranks)).sorted(by: >)
        let flush = Set(cards.map(\.suit)).count == 1
        let straight = unique == [14, 5, 4, 3, 2] ? 5 : (unique.count == 5 && unique[0] - unique[4] == 4 ? unique[0] : 0)
        var counts: [Int: Int] = [:]
        for rank in ranks { counts[rank, default: 0] += 1 }
        var groups: [(rank: Int, count: Int)] = []
        for (rank, count) in counts { groups.append((rank: rank, count: count)) }
        groups.sort { left, right in
            if left.count != right.count { return left.count > right.count }
            return left.rank > right.rank
        }
        if flush && straight > 0 { return [8, straight] }
        if groups[0].count == 4 { return [7, groups[0].rank, groups[1].rank] }
        if groups[0].count == 3 && groups[1].count == 2 { return [6, groups[0].rank, groups[1].rank] }
        if flush { return [5] + ranks }
        if straight > 0 { return [4, straight] }
        if groups[0].count == 3 { return [3] + groups.map { $0.rank } }
        if groups[0].count == 2 && groups[1].count == 2 { return [2] + groups.map { $0.rank } }
        if groups[0].count == 2 { return [1] + groups.map { $0.rank } }
        return [0] + ranks
    }
    static func pokerRank(_ cards: [CasinoCard]) -> [Int] {
        guard cards.count >= 5 else { return [0] }
        var best = [0]
        let n = cards.count
        for a in 0..<(n - 4) {
            for b in (a + 1)..<(n - 3) {
                for c in (b + 1)..<(n - 2) {
                    for d in (c + 1)..<(n - 1) {
                        for e in (d + 1)..<n {
                            let score = pokerFive([cards[a], cards[b], cards[c], cards[d], cards[e]])
                            if best.lexicographicallyPrecedes(score) { best = score }
                        }
                    }
                }
            }
        }
        return best
    }
    static let handNames = ["High card", "One pair", "Two pair", "Three of a kind", "Straight", "Flush", "Full house", "Four of a kind", "Straight flush"]
}

/// One concealed opponent personality is chosen for each Hold'em hand.
/// All five use estimated equity and pot odds; they differ in risk tolerance, bluff frequency and sizing.
enum PokerPersona: String, CaseIterable {
    case aggressor = "Aggressor", safe = "Safe player", trapper = "Trapper", loose = "Loose caller", balanced = "Balanced player"

    func betChance(equity: Double, street: Int) -> Double {
        switch self {
        case .aggressor: return min(0.94, 0.32 + equity * 0.75)
        case .safe: return equity >= 0.65 ? 0.22 + equity * 0.55 : 0.03 + equity * 0.17
        case .trapper: return equity >= 0.75 && street < 3 ? 0.23 : 0.12 + equity * 0.63
        case .loose: return 0.12 + equity * 0.44
        case .balanced: return 0.10 + equity * 0.70
        }
    }

    func raiseChance(equity: Double) -> Double {
        let strength = min(1, max(0, (equity - 0.50) / 0.35))
        switch self {
        case .aggressor: return 0.09 + strength * 0.48
        case .safe: return strength * 0.23
        case .trapper: return strength * 0.62
        case .loose: return 0.015 + strength * 0.15
        case .balanced: return 0.025 + strength * 0.33
        }
    }

    func calls(equity: Double, odds: Double, allIn: Bool) -> Bool {
        let margin: Double
        let variation: Double
        switch self {
        case .aggressor: margin = 0.015; variation = 0.10
        case .safe: margin = 0.12; variation = 0.045
        case .trapper: margin = 0.055; variation = 0.07
        case .loose: margin = -0.035; variation = 0.085
        case .balanced: margin = 0.055; variation = 0.065
        }
        let pressure = allIn ? 0.085 : 0
        let noise = Double.random(in: -variation...variation)
        return equity + noise >= min(0.97, max(0.02, odds + margin + pressure))
    }

    func wagerUnits(equity: Double) -> Int {
        let roll = Int.random(in: 0..<100)
        switch self {
        case .aggressor: return roll < 20 ? 1 : roll < 55 ? 2 : 3
        case .safe: return roll < 75 ? 1 : roll < 95 ? 2 : 3
        case .trapper:
            return equity >= 0.75 ? (roll < 20 ? 1 : roll < 45 ? 2 : 3) : (roll < 75 ? 1 : roll < 95 ? 2 : 3)
        case .loose: return roll < 65 ? 1 : roll < 90 ? 2 : 3
        case .balanced: return roll < 45 ? 1 : roll < 80 ? 2 : 3
        }
    }
}

struct CasinoRound {
    enum Mode: Int { case blackjack, poker, baccarat }
    let id: String
    let mode: Mode
    let initialBet: Int
    var stake: Int
    var rivalStake: Int
    var deck: [CasinoCard]
    var player: [CasinoCard] = [], rival: [CasinoCard] = [], board: [CasinoCard] = []
    var street = 0
    private(set) var pokerPersona: PokerPersona = .balanced
    private var rivalRaisesThisStreet = 0
    private var rivalCheckedThisStreet = false
    let playerOnButton: Bool
    private(set) var minimumRaise: Int
    var pokerCallAmount: Int { mode == .poker ? max(0, rivalStake - stake) : 0 }
    var pendingCall: Bool { !finished && pokerCallAmount > 0 }
    var prompt = ""
    var finished = false
    var returned = 0
    var result = ""
    var playerBet = true

    /// Cap a player's total contribution in this round at ten times the opening wager.
    var maxAllInTotal: Int {
        let result = initialBet.multipliedReportingOverflow(by: 10)
        return result.overflow ? Int.max : result.partialValue
    }
    var maxAllInAdditional: Int { max(0, maxAllInTotal - min(maxAllInTotal, stake)) }

    /// A bet starts at the opening wager; a raise must match the last full raise size.
    func pokerRaiseCost(multiplier: Int) -> Int? {
        guard mode == .poker, (1...3).contains(multiplier) else { return nil }
        let (raise, overflow) = minimumRaise.multipliedReportingOverflow(by: multiplier)
        let (cost, sumOverflow) = raise.addingReportingOverflow(pokerCallAmount)
        guard !overflow, !sumOverflow, cost > 0, cost <= maxAllInAdditional else { return nil }
        return cost
    }

    /// Maximum available contribution, including a possible short all-in call.
    func pokerAllInAmount(balance: Int) -> Int {
        max(0, min(balance, maxAllInAdditional))
    }

    var pokerPot: Int {
        let (total, overflow) = stake.addingReportingOverflow(rivalStake)
        return overflow ? Int.max : total
    }

    init(id: String, mode: Mode, bet: Int, playerBet: Bool = true, playerOnButton: Bool = true, deck: [CasinoCard] = CasinoRules.deck()) {
        self.deck = deck
        self.id = id; self.mode = mode; initialBet = bet; stake = bet; rivalStake = bet; self.playerBet = playerBet
        self.playerOnButton = playerOnButton; minimumRaise = bet
        player = [self.deck.removeLast(), self.deck.removeLast()]
        rival = [self.deck.removeLast(), self.deck.removeLast()]
        if mode == .blackjack {
            if CasinoRules.blackjackHand(player) != .ordinary || CasinoRules.blackjackHand(rival) != .ordinary {
                resolveBlackjack()
            }
        } else if mode == .baccarat { playBaccarat() }
        else { pokerPersona = PokerPersona.allCases.randomElement() ?? .balanced }
    }

    mutating func finish(_ message: String, returned: Int) {
        guard !finished else { return }
        finished = true; result = message; self.returned = max(0, returned)
    }

    mutating func hit() {
        guard mode == .blackjack, !finished, player.count < 5 else { return }
        player.append(deck.removeLast())
        let p = CasinoRules.blackjack(player)
        if p > 21 { finish("Bust", returned: 0) }
        else if player.count == 5 || p == 21 { stand() }
    }

    mutating func stand() {
        guard mode == .blackjack, !finished else { return }
        // Both sides stop at five cards. The dealer still follows the stand-on-17 rule.
        while rival.count < 5 && CasinoRules.blackjack(rival) < 17 {
            rival.append(deck.removeLast())
        }
        resolveBlackjack()
    }

    private mutating func resolveBlackjack() {
        let p = CasinoRules.blackjackHand(player), r = CasinoRules.blackjackHand(rival)
        if p == .bust { finish("Bust", returned: 0); return }
        let playerTotal = CasinoRules.blackjack(player), rivalTotal = CasinoRules.blackjack(rival)
        let compareTotals = p == r && (p == .ordinary || p == .fiveCard)
        if p == r && (!compareTotals || playerTotal == rivalTotal) {
            finish("Push", returned: stake); return
        }
        let playerWins = p.rawValue > r.rawValue || (compareTotals && playerTotal > rivalTotal)
        if !playerWins {
            switch r {
            case .blackjack: finish("Dealer blackjack", returned: 0)
            case .pair: finish("Dealer pair bonus", returned: 0)
            case .fourCard21: finish("Dealer four-card 21", returned: 0)
            case .fiveCard: finish("Dealer five-card win", returned: 0)
            case .fiveCard21: finish("Dealer five-card 21", returned: 0)
            default: finish("Dealer wins", returned: 0)
            }
            return
        }
        let multiplier = p == .fiveCard21 ? 5 : p == .fiveCard ? 3 : 2
        let (product, overflow) = stake.multipliedReportingOverflow(by: multiplier)
        var payout = overflow ? Int.max : product
        if p == .blackjack {
            let (naturalPayout, naturalOverflow) = payout.addingReportingOverflow(stake / 2)
            payout = naturalOverflow ? Int.max : naturalPayout
        }
        switch p {
        case .blackjack: finish("Blackjack!", returned: payout)
        case .pair: finish("Pair bonus!", returned: payout)
        case .fourCard21: finish("Four-card 21!", returned: payout)
        case .fiveCard: finish("Five-card win!", returned: payout)
        case .fiveCard21: finish("Five-card 21!", returned: payout)
        default: finish("You win!", returned: payout)
        }
    }

    private mutating func playBaccarat() {
        let p = CasinoRules.baccarat(player), b = CasinoRules.baccarat(rival)
        if p < 8 && b < 8 {
            var third: Int?
            if p <= 5 { let card = deck.removeLast(); player.append(card); third = card.baccaratValue }
            var bankerDraws = b <= 5
            if let t = third {
                switch b {
                case 0...2: bankerDraws = true
                case 3: bankerDraws = t != 8
                case 4: bankerDraws = (2...7).contains(t)
                case 5: bankerDraws = (4...7).contains(t)
                case 6: bankerDraws = (6...7).contains(t)
                default: bankerDraws = false
                }
            }
            if bankerDraws { rival.append(deck.removeLast()) }
        }
        let finalP = CasinoRules.baccarat(player), finalB = CasinoRules.baccarat(rival)
        if finalP == finalB { finish("Tie — stake returned", returned: stake) }
        else if (finalP > finalB) == playerBet {
            let profit = playerBet ? stake : (stake / 100) * 95 + (stake % 100) * 95 / 100
            let (payout, overflow) = stake.addingReportingOverflow(profit)
            finish(finalP > finalB ? "Player wins" : "Banker wins", returned: overflow ? Int.max : payout)
        } else { finish(finalP > finalB ? "Player wins" : "Banker wins", returned: 0) }
    }

    // Estimate the rival's equity against a random hidden player hand and remaining board.
    // The AI only samples its own cards and the public board, so it does not peek at the player's hand.
    private func rivalEquity(samples: Int = 160) -> Double {
        let unavailable = rival + board
        let pool = CasinoRules.deck().filter { !unavailable.contains($0) }
        let boardDraws = max(0, 5 - board.count)
        var wins = 0.0
        for _ in 0..<samples {
            let draw = pool.shuffled()
            guard draw.count >= 2 + boardDraws else { continue }
            let hiddenPlayer = Array(draw.prefix(2))
            let completedBoard = board + Array(draw.dropFirst(2).prefix(boardDraws))
            let rivalRank = CasinoRules.pokerRank(rival + completedBoard)
            let playerRank = CasinoRules.pokerRank(hiddenPlayer + completedBoard)
            if playerRank.lexicographicallyPrecedes(rivalRank) { wins += 1 }
            else if rivalRank == playerRank { wins += 0.5 }
        }
        return wins / Double(max(1, samples))
    }

    private func pokerWinningReturn() -> Int {
        // Commission is 5% of the opponent's actual contribution; avoid overflowing on large wallets.
        let commission = rivalStake / 20 + (rivalStake % 20 == 0 ? 0 : 1)
        let (total, overflow) = stake.addingReportingOverflow(rivalStake - commission)
        return overflow ? Int.max : total
    }

    private mutating func advancePokerStreet() {
        if street == 0 { for _ in 0..<3 { board.append(deck.removeLast()) } }
        else if street < 3 { board.append(deck.removeLast()) }
        else {
            let p = CasinoRules.pokerRank(player + board), r = CasinoRules.pokerRank(rival + board)
            if p == r { finish("Split pot", returned: stake) }
            else if r.lexicographicallyPrecedes(p) { finish("You win!", returned: pokerWinningReturn()) }
            else { finish("Opponent wins", returned: 0) }
            return
        }
        street += 1
        rivalRaisesThisStreet = 0
        rivalCheckedThisStreet = false
        minimumRaise = initialBet
    }

    private mutating func runOutPoker() {
        while street < 3 && !finished { advancePokerStreet() }
        if !finished { advancePokerStreet() }
    }

    private mutating func closePokerStreet() {
        if stake >= maxAllInTotal { runOutPoker(); return }
        advancePokerStreet()
        if !finished { beginPokerStreet() }
    }

    /// Each side antes the opening wager. The button acts first pre-flop and last thereafter.
    mutating func beginPoker(balance: Int) {
        guard mode == .poker, !finished else { return }
        if balance <= 0 { runOutPoker() } else { beginPokerStreet() }
    }

    private mutating func beginPokerStreet() {
        prompt = "Your move"
        let playerFirst = street == 0 ? playerOnButton : !playerOnButton
        if !playerFirst { opponentCheckOrBet() }
    }

    private mutating func opponentCheckOrBet() {
        let equity = rivalEquity()
        if Double.random(in: 0..<1) < pokerPersona.betChance(equity: equity, street: street) {
            let extra = rivalExtraWager(equity: equity)
            if extra > 0 {
                rivalStake += extra
                minimumRaise = max(minimumRaise, extra)
                prompt = "Opponent bets."
                return
            }
        }
        rivalCheckedThisStreet = true
        prompt = "Opponent checks."
    }

    private func rivalExtraWager(equity: Double) -> Int {
        let units = pokerPersona.wagerUnits(equity: equity)
        let (amount, overflow) = minimumRaise.multipliedReportingOverflow(by: units)
        let room = max(0, maxAllInTotal - min(maxAllInTotal, rivalStake))
        return min(room, overflow ? Int.max : amount)
    }

    /// Resolve an opponent facing a player's bet. Both players have the same contribution cap.
    private mutating func rivalResponds(allIn: Bool) {
        let cost = max(0, stake - rivalStake)
        if cost > 0 {
            let equity = rivalEquity()
            let potBeforeCall = Double(stake) + Double(rivalStake)
            let odds = Double(cost) / max(1, potBeforeCall + Double(cost))
            guard pokerPersona.calls(equity: equity, odds: odds, allIn: allIn) else {
                finish("Opponent folds", returned: pokerWinningReturn())
                return
            }
            rivalStake = stake
            if !allIn && rivalRaisesThisStreet < 2 && stake < maxAllInTotal &&
                Double.random(in: 0..<1) < pokerPersona.raiseChance(equity: equity) {
                let extra = rivalExtraWager(equity: equity)
                if extra > 0 {
                    rivalStake += extra
                    minimumRaise = max(minimumRaise, extra)
                    rivalRaisesThisStreet += 1
                    prompt = "Opponent raises."
                    return
                }
            }
        }
        prompt = "Opponent calls."
        if allIn { runOutPoker() } else { closePokerStreet() }
    }

    /// Check, call (including a short all-in call), or raise by the selected opening-wager multiple.
    mutating func advancePoker(raiseBy: Int? = nil, callAmount: Int? = nil, walletExhausted: Bool = false) {
        guard mode == .poker, !finished else { return }
        if let multiplier = raiseBy {
            guard let cost = pokerRaiseCost(multiplier: multiplier) else { return }
            minimumRaise = cost - pokerCallAmount
            stake += cost
            rivalResponds(allIn: walletExhausted || stake >= maxAllInTotal)
            return
        }
        if pendingCall {
            let due = pokerCallAmount
            let paid = min(due, min(maxAllInAdditional, max(0, callAmount ?? due)))
            guard paid > 0 else { return }
            stake += paid
            if paid < due || walletExhausted {
                // No side pot: unmatched opponent chips are removed before showdown.
                rivalStake = stake
                prompt = "All-in call."
                runOutPoker()
            } else {
                prompt = "You call."
                closePokerStreet()
            }
            return
        }
        if walletExhausted || stake >= maxAllInTotal { runOutPoker(); return }
        if rivalCheckedThisStreet { closePokerStreet(); return }
        opponentCheckOrBet()
        if rivalCheckedThisStreet { closePokerStreet() }
    }

    /// All-in ends betting: the opponent folds, calls or matches a short call.
    mutating func goAllIn(additional: Int) {
        guard mode == .poker, !finished, additional > 0, additional <= maxAllInAdditional else { return }
        stake += additional
        if stake <= rivalStake {
            rivalStake = stake
            prompt = "All-in call."
            runOutPoker()
        } else {
            rivalResponds(allIn: true)
        }
    }

    mutating func fold() {
        guard mode == .poker, !finished else { return }
        finish("You folded", returned: 0)
    }
}

/// Raising the pet: coins buy snacks (XP) and accessories.
enum PetCare {
    /// `hours`: how long the snack keeps the pet full.
    struct Snack { let name: String; let icon: String; let cost: Int; let xp: Int; let hours: Int; let energy: Int }
    struct Accessory { let name: String; let icon: String; let cost: Int }
    static let snacks = [Snack(name: "Biscuit", icon: "🍪", cost: 15, xp: 10, hours: 6, energy: 2),
                         Snack(name: "Milk", icon: "🥛", cost: 30, xp: 25, hours: 12, energy: 4),
                         Snack(name: "Cake", icon: "🍰", cost: 60, xp: 60, hours: 30, energy: 8)]
    static let accessories = [Accessory(name: "Flower", icon: "🌸", cost: 100),
                              Accessory(name: "Bow", icon: "🎀", cost: 150),
                              Accessory(name: "Cap", icon: "🧢", cost: 220),
                              Accessory(name: "Hat", icon: "🎩", cost: 300),
                              Accessory(name: "Mortarboard", icon: "🎓", cost: 450),
                              Accessory(name: "Crown", icon: "👑", cost: 600)]
    static func level(xp: Int) -> Int { Int((Double(max(0, xp)) / 25).squareRoot()) + 1 }
    /// Each level up to 6 gives 1 more energy every morning and better luck at the pond.
    static func perk(level: Int) -> Int { min(5, max(0, level - 1)) }
    /// A full pet earns a fifth more coins, rounded down.
    static func boost(_ coins: Int) -> Int {
        let base = max(0, coins)
        return base + min(base / 5, Int.max - base)
    }
    /// Active games get a larger reward for caring for the pet.
    static func gameBoost(_ coins: Int) -> Int { boost(coins) }
    /// Half pay for a game played without energy. A real reward never drops to nothing.
    static func halved(_ coins: Int) -> Int { coins > 0 ? max(1, coins / 2) : 0 }
    /// XP at which a level starts.
    static func xp(forLevel level: Int) -> Int { 25 * (level - 1) * (level - 1) }
}

/// A cosmetic care journal. One brushing per local calendar day, with no monetary or energy payout.
struct CareJournal {
    var lastDay: String? = nil
    var total = 0, streak = 0, best = 0
    static let milestones: [(days: Int, title: String)] = [
        (0, "New friend"), (3, "Trusted companion"), (7, "Close companion"),
        (30, "Lifelong companion"), (100, "Legendary companion")
    ]
    var title: String { Self.milestones.last(where: { $0.days <= total })?.title ?? "New friend" }
    var next: (days: Int, title: String)? { Self.milestones.first { $0.days > total } }
    func canBrush(day: String) -> Bool {
        guard GameStore.dayBefore(day) != nil else { return false }
        return lastDay.map { $0 < day } ?? true
    }
    func currentStreak(day: String) -> Int {
        guard let last = lastDay, last == day || last == GameStore.dayBefore(day) else { return 0 }
        return streak
    }
    @discardableResult mutating func brush(day: String) -> Bool {
        guard canBrush(day: day) else { return false }
        streak = lastDay != nil && lastDay == GameStore.dayBefore(day) ? min(Int.max - 1, streak) + 1 : 1
        total = min(Int.max - 1, total) + 1
        best = max(best, streak); lastDay = day
        return true
    }
}

struct Fish { let icon: String; let name: String; let weight: Int; let coins: Int }

enum Fishing {
    /// Common first, rare last.
    static let all = [Fish(icon: "🥾", name: "Old boot", weight: 14, coins: 0),
                      Fish(icon: "🐟", name: "Sardine", weight: 30, coins: 2),
                      Fish(icon: "🐠", name: "Clownfish", weight: 20, coins: 4),
                      Fish(icon: "🦐", name: "Shrimp", weight: 14, coins: 4),
                      Fish(icon: "🦀", name: "Crab", weight: 9, coins: 6),
                      Fish(icon: "🐡", name: "Pufferfish", weight: 6, coins: 8),
                      Fish(icon: "🐙", name: "Octopus", weight: 4, coins: 12),
                      Fish(icon: "🦑", name: "Squid", weight: 2, coins: 16),
                      Fish(icon: "🐳", name: "Whale", weight: 1, coins: 30)]
    static var total: Int { all.reduce(0) { $0 + $1.weight } }
    /// How many fish are drawn, the best one kept: 3 for reeling in within 0.4 s of the bite, 2 within 0.8 s, else 1.
    static func draws(reaction: Double) -> Int { reaction <= 0.4 ? 3 : reaction <= 0.8 ? 2 : 1 }
    /// The most valuable of several draws.
    static func best(_ rolls: [Int], level: Int = 1) -> Fish {
        rolls.map { pick($0, level: level) }.max { $0.coins < $1.coins } ?? pick(0, level: level)
    }
    /// `roll` is 0..<total. Each pet level above 1 turns 2 old boots in 100 into a pufferfish and an octopus.
    static func pick(_ roll: Int, level: Int = 1) -> Fish {
        var left = roll
        let luck = PetCare.perk(level: level)
        for item in all {
            let weight = item.icon == "🥾" ? item.weight - 2 * luck : item.icon == "🐡" || item.icon == "🐙" ? item.weight + luck : item.weight
            let fish = Fish(icon: item.icon, name: item.name, weight: weight, coins: item.coins)
            if left < fish.weight { return fish }
            left -= fish.weight
        }
        return all[all.count - 1]
    }
}

enum Fortune {
    static let levels = ["Great luck", "Good luck", "Small luck", "Steady day"]
    static let items = ["☕️", "🍀", "🎧", "🍊", "🧋", "🌂", "📎", "🍫"]
    /// Lines must suit any working hours: no clock times, no morning, afternoon or lunch. A test checks this.
    static let lines: [(level: Int, text: String)] = [
        (0, "Your hardest task turns out easier than it looks."),
        (0, "Someone notices your good work today."),
        (0, "A lucky break arrives sooner than you expect."),
        (0, "Today the meetings end early."),
        (1, "A small win is waiting in your inbox."),
        (1, "Your coffee tastes better than usual today."),
        (1, "A good idea shows up when you stand up and stretch."),
        (1, "You finish one thing you kept putting off."),
        (2, "Go slowly; the second half of your day is kinder than the first."),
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
        (0, "Your next meal is exactly what you were craving."),
        (1, "A message you were waiting for arrives."),
        (1, "Your first try works today."),
        (1, "A colleague saves you some time."),
        (1, "You leave one small thing better than you found it."),
        (2, "Do the boring task first; the rest feels lighter."),
        (2, "A snack before your last hour makes it easy."),
        (2, "Ask the question you think is too simple."),
        (2, "Close a few tabs and breathe."),
        (3, "Not every day needs a headline."),
        (3, "Stretch your shoulders; they have carried a lot."),
        (3, "Write it down before you forget it."),
        (3, "An early night is today's best plan."),
        (0, "A thoughtful reply opens a new door."),
        (0, "Your quiet effort gets noticed."),
        (0, "A clever shortcut saves the day."),
        (0, "Good news finds its way to you."),
        (0, "A difficult conversation goes smoothly."),
        (0, "You find exactly what you need."),
        (0, "A fresh idea makes things click."),
        (0, "Your patience pays off beautifully."),
        (0, "A tiny surprise makes you smile."),
        (0, "The right person lends a hand."),
        (0, "An unexpected compliment lifts you."),
        (0, "A bold little step brings progress."),
        (0, "What seemed stuck begins to move."),
        (0, "A promising idea becomes real."),
        (0, "Your kindness comes back to you."),
        (0, "A lucky detail makes the difference."),
        (0, "Good timing is on your side."),
        (0, "A solution appears in plain sight."),
        (0, "You handle a surprise with grace."),
        (0, "A plan finally falls into place."),
        (0, "A small reward feels truly earned."),
        (0, "You are closer than you think."),
        (0, "A useful connection finds you."),
        (0, "A little courage brings a big smile."),
        (1, "A tidy desk clears your thoughts."),
        (1, "Your next idea deserves a chance."),
        (1, "A friend brings an unexpected laugh."),
        (1, "Small changes make work feel lighter."),
        (1, "You find a better way to begin."),
        (1, "A kind word stays with you."),
        (1, "Something familiar feels fresh again."),
        (1, "Your effort is adding up."),
        (1, "A clear plan gives you confidence."),
        (1, "A useful lesson stays with you."),
        (1, "A favourite tune lifts your mood."),
        (1, "A simple fix brings relief."),
        (1, "Your best ideas need breathing room."),
        (1, "A little focus takes you far."),
        (1, "A friendly face brightens your day."),
        (1, "You learn something worth keeping."),
        (1, "A fresh perspective helps you grow."),
        (1, "Your pet believes in you."),
        (1, "A comfortable rhythm finds you."),
        (1, "A small choice brings peace."),
        (1, "A task feels easier after a break."),
        (1, "A useful note saves future effort."),
        (1, "A shared laugh brings people closer."),
        (1, "A pleasant surprise awaits."),
        (2, "Give your eyes a little rest."),
        (2, "Make space for a deep breath."),
        (2, "Pick progress over perfection."),
        (2, "Begin with the smallest step."),
        (2, "A pause can be productive too."),
        (2, "Put the tangled thoughts on paper."),
        (2, "Let the easy task build momentum."),
        (2, "Ask for help before feeling stuck."),
        (2, "Treat yourself with kindness."),
        (2, "A little movement brings new energy."),
        (2, "Your pace is perfectly yours."),
        (2, "Keep what matters within reach."),
        (2, "Take a sip and reset."),
        (2, "A question can unlock a solution."),
        (2, "Let a messy draft be a beginning."),
        (2, "Finish what is within reach."),
        (2, "Protect a pocket of quiet."),
        (2, "Release what you cannot control."),
        (2, "A softer approach may work better."),
        (2, "Notice the little victories."),
        (2, "You can change your approach."),
        (2, "Give your shoulders a stretch."),
        (2, "Keep your favourite snack nearby."),
        (2, "Try curiosity instead of worry."),
        (3, "Steady steps are still progress."),
        (3, "Not every problem needs fixing."),
        (3, "Your quiet moments have value."),
        (3, "Leave some room for yourself."),
        (3, "You do not have to rush."),
        (3, "A clean workspace feels peaceful."),
        (3, "Choose the effort you can sustain."),
        (3, "Patience is a useful skill."),
        (3, "Your pet is happy you are here."),
        (3, "A routine can be comforting."),
        (3, "Let your mind wander for a moment."),
        (3, "A little order feels reassuring."),
        (3, "Today is enough as it is."),
        (3, "Rest is part of doing well."),
        (3, "A familiar task builds confidence."),
        (3, "Do what you can with care."),
        (3, "A simple plan suits a steady day."),
        (3, "You deserve a peaceful moment."),
        (3, "Leave perfection to another day."),
        (3, "Small comforts make a difference."),
        (3, "The world can wait a little."),
        (3, "Your next breath is a fresh start."),
        (3, "Enjoy the familiar things."),
        (3, "Let your pet keep you company.")]
}

/// One 30-second dig: a claw swings from the top, drops when fired, and pulls up whatever it hits.
/// Heavier finds come up more slowly, so a dig only has time for a few grabs.
struct MinerRound {
    enum Kind { case gold, rock, diamond }
    struct Item { let kind: Kind; var x: Double; var y: Double; let radius: Double; let value: Int; let speed: Double }
    enum Hook { case swinging, out, back }

    static let width = 360.0, height = 300.0, pivotX = 180.0, pivotY = 40.0, rest = 26.0, duration = 30.0

    var items: [Item]
    var time = 0.0, phase = 0.0
    /// Radians from straight down; positive is to the right.
    var angle = 0.0
    var hook = Hook.swinging
    var length = MinerRound.rest
    var held: Item?
    var earned = 0, collected = 0, lastValue = 0, combo = 0
    /// A dig started without energy pays half, rounded down.
    var half = false

    init(items: [Item]) { self.items = items }

    var tip: (x: Double, y: Double) { (Self.pivotX + sin(angle) * length, Self.pivotY + cos(angle) * length) }
    /// The clock stops new drops, but a find already on the claw still comes up.
    var finished: Bool { time >= Self.duration && hook == .swinging }

    mutating func fire() { if hook == .swinging, time < Self.duration { hook = .out } }

    mutating func step(_ dt: Double) {
        time += dt
        switch hook {
        case .swinging:
            phase += dt; angle = 1.2 * sin(phase * 2.4)
        case .out:
            length += 300 * dt
            let end = tip
            if let index = items.firstIndex(where: { hypot($0.x - end.x, $0.y - end.y) <= $0.radius + 4 }) {
                held = items.remove(at: index); hook = .back
            } else if end.x < 4 || end.x > Self.width - 4 || end.y > Self.height - 4 {
                hook = .back
            }
        case .back:
            length -= (held?.speed ?? 340) * dt
            if length <= Self.rest {
                length = Self.rest
                if let item = held {
                    combo = item.value > 0 ? combo + 1 : 0
                    let value = item.value + min(3, max(0, combo - 1))
                    lastValue = half ? value / 2 : value; earned += lastValue; collected += 1
                } else { combo = 0 }
                held = nil; hook = .swinging
            }
        }
    }

    /// `roll(n)` returns 0..<n. Mostly small gold and rocks; big gold and diamonds are rare.
    static func make(_ roll: (Int) -> Int) -> MinerRound {
        let kinds: [(kind: Kind, radius: Double, value: Int, speed: Double, weight: Int)] = [
            (.rock, 17, 0, 75, 33), (.gold, 10, 1, 180, 32), (.gold, 15, 2, 115, 22), (.gold, 23, 5, 60, 9), (.diamond, 10, 6, 200, 4)]
        var items: [Item] = []
        var tries = 0
        while items.count < 9, tries < 200 {
            tries += 1
            var pick = roll(100), chosen = kinds[0]
            for kind in kinds { if pick < kind.weight { chosen = kind; break }; pick -= kind.weight }
            let x = 30 + Double(roll(301)), y = 115 + Double(roll(161))
            if items.contains(where: { hypot($0.x - x, $0.y - y) < $0.radius + chosen.radius + 8 }) { continue }
            items.append(Item(kind: chosen.kind, x: x, y: y, radius: chosen.radius, value: chosen.value, speed: chosen.speed))
        }
        return MinerRound(items: items)
    }
}

/// A briefcase game: offers are discounted from the mean of all values still in play.
struct DealRound {
    static let prizes = [1, 5, 10, 20, 50, 100, 250, 500, 1_000, 2_500, 5_000, 10_000]
    static let offerAt = [3, 6, 9, 10]
    var cases: [Int]
    var own: Int?
    var ownIndex: Int?
    var opened = Set<Int>()
    var offer: Int?
    var offerNumber = 0
    var finished = false
    var result = 0
    var swapped = false

    var lastOtherIndex: Int? {
        guard let ownIndex = ownIndex, opened.count == cases.count - 2 else { return nil }
        return cases.indices.first { $0 != ownIndex && !opened.contains($0) }
    }
    var canChooseFinal: Bool { !finished && offer == nil && lastOtherIndex != nil }

    static func make(_ roll: (Int) -> Int) -> DealRound {
        DealRound(cases: Shuffle.indexes(prizes.count, roll).map { prizes[$0] })
    }

    mutating func chooseOwn(_ index: Int) -> Bool {
        guard cases.indices.contains(index), own == nil else { return false }
        ownIndex = index; own = cases[index]; return true
    }

    /// Reveals a case and creates the next expert offer at each scheduled point.
    @discardableResult mutating func open(_ index: Int) -> Int? {
        guard own != nil, cases.indices.contains(index), index != ownIndex,
              !opened.contains(index), offer == nil, !finished, lastOtherIndex == nil else { return nil }
        opened.insert(index)
        let count = opened.count
        guard Self.offerAt.contains(count) else { return cases[index] }
        let remaining = cases.indices.filter { $0 != ownIndex && !opened.contains($0) }.map { cases[$0] } + [own!]
        let average = remaining.reduce(0, +) / max(1, remaining.count)
        let discount = [0.48, 0.62, 0.76, 0.88][min(offerNumber, 3)]
        offer = max(1, Int(Double(average) * discount))
        offerNumber += 1
        return cases[index]
    }

    /// Accepting pays the offer only when the player's case is worth more.
    mutating func accept() -> Int {
        guard let own = own, let offer = offer, !finished else { return result }
        result = own > offer ? offer : 0
        finished = true; self.offer = nil
        return result
    }

    mutating func reject() {
        guard offer != nil, !finished else { return }
        offer = nil
    }

    mutating func keepCase() -> Int {
        guard let own = own, canChooseFinal else { return result }
        result = own; finished = true
        return result
    }

    mutating func swapCase() -> Int {
        guard canChooseFinal, let index = lastOtherIndex else { return result }
        result = cases[index]; swapped = true; finished = true
        return result
    }
}

enum Shuffle {
    /// 0..<n in random order. `roll(k)` returns 0..<k.
    static func indexes(_ n: Int, _ roll: (Int) -> Int) -> [Int] {
        var order = Array(0..<n)
        for i in stride(from: n - 1, to: 0, by: -1) { order.swapAt(i, roll(i + 1)) }
        return order
    }
}

/// A 6 by 6 picture sudoku: every row, column and 2-by-3 box holds each of six pictures once.
struct Sudoku6 {
    var solution: [Int]
    var given: [Bool]
    var cells: [Int?]
    var mistakes = 0

    var solved: Bool { !cells.contains(where: { $0 == nil }) }
    static func reward(mistakes: Int) -> Int { max(1, 10 - 2 * mistakes) }

    static func fits(_ cells: [Int?], _ index: Int, _ value: Int) -> Bool {
        let r = index / 6, c = index % 6
        for k in 0..<6 where cells[r * 6 + k] == value || cells[k * 6 + c] == value { return false }
        let top = r / 2 * 2, left = c / 3 * 3
        for rr in top..<(top + 2) { for cc in left..<(left + 3) where cells[rr * 6 + cc] == value { return false } }
        return true
    }

    /// Number of ways to finish the grid, counted up to `limit`.
    static func count(_ cells: [Int?], limit: Int) -> Int {
        var work = cells
        func solve() -> Int {
            guard let index = work.firstIndex(where: { $0 == nil }) else { return 1 }
            var total = 0
            for value in 0..<6 where fits(work, index, value) {
                work[index] = value; total += solve(); work[index] = nil
                if total >= limit { break }
            }
            return total
        }
        return solve()
    }

    /// A shuffled valid grid with squares removed while it still has exactly one answer.
    static func make(_ roll: (Int) -> Int, blanks: Int = 20) -> Sudoku6 {
        let pictures = Shuffle.indexes(6, roll)
        var rows: [Int] = []
        for band in Shuffle.indexes(3, roll) { rows += roll(2) == 1 ? [band * 2 + 1, band * 2] : [band * 2, band * 2 + 1] }
        var columns: [Int] = []
        for stack in Shuffle.indexes(2, roll) { columns += Shuffle.indexes(3, roll).map { stack * 3 + $0 } }
        var solution = [Int](repeating: 0, count: 36)
        for r in 0..<6 {
            for c in 0..<6 {
                let row = rows[r], column = columns[c]
                solution[r * 6 + c] = pictures[(3 * (row % 2) + row / 2 + column) % 6]
            }
        }
        var cells: [Int?] = solution.map { Optional($0) }
        var removed = 0
        for index in Shuffle.indexes(36, roll) {
            if removed >= blanks { break }
            let kept = cells[index]; cells[index] = nil
            if count(cells, limit: 2) == 1 { removed += 1 } else { cells[index] = kept }
        }
        return Sudoku6(solution: solution, given: cells.map { $0 != nil }, cells: cells)
    }

    /// Fills an empty square with the right picture, as a hint.
    @discardableResult mutating func reveal(_ index: Int) -> Bool {
        guard cells.indices.contains(index), cells[index] == nil else { return false }
        cells[index] = solution[index]
        return true
    }

    /// Fills an empty square if the picture is right; a wrong pick counts as a mistake.
    mutating func place(_ value: Int, at index: Int) -> Bool {
        guard cells.indices.contains(index), cells[index] == nil else { return false }
        if solution[index] == value { cells[index] = value; return true }
        mistakes += 1
        return false
    }
}

/// Original territory puzzles: one pet per row, column and region; no touching, including corners.
struct PatchPuzzle {
    let size: Int
    var patch: [Int]
    var answer: [Int]
    var pets = Set<Int>()
    var crosses = Set<Int>()
    private(set) var wrong = Set<Int>()
    private(set) var mistakes = 0
    private var history: [(Set<Int>, Set<Int>)] = []
    var lives: Int { max(0, 3 - mistakes) }
    var lost: Bool { lives == 0 }
    var active: Bool { !solved && !lost }
    var canUndo: Bool { active && !history.isEmpty }
    static let sizes = [4, 6, 8, 10, 20]
    static func reward(size: Int) -> Int { size <= 4 ? 6 : size <= 6 ? 12 : size <= 8 ? 20 : size <= 10 ? 30 : 50 }

    // Original, prevalidated layouts; all can be solved by forced placements and candidate elimination.
    // Dihedral transforms and colour relabelling vary the board without changing its solution.
    private static let layouts: [Int: [String]] = [
        4: [
            "BBAABBAACCCCCDCC",
            "BABBBBBBCCBDCCDD",
            "AAAABDAADDACDDDC",
            "AAAAAABBCDDBDDDD",
            "AADDCCDBCCDDCCDD",
            "BAACBBACBCCCBDCC",
            "AAAABAAAAAACADDD",
            "AAAABAACDAACDDCC",
        ],
        6: [
            "DCCCCADBCCCCDDDCCCDDDDCCEDDFCCDDFFCC",
            "DBBAABDBBBBBDDDBCBDDDFFFDDEFFFDDDFFF",
            "BBACCCBBBCCCEECCCCEEECCDEEECCFEEEFFF",
            "AABBBBAABBBBACBBBBFFFDDBFFFDDEFFFDDD",
            "ACBBBBACBBBBCCCCBBCCEEBDCCEEEECCCEFE",
            "AAADDDAADBDDCADDDDAAEEDDEEEEDFEEEEEF",
            "AAAAAAAABBBBACDDDBEEDDDDEEDDDDEEEDDF",
            "CCCAABCCCABBCCCCCBDCCCCCCCCCECFFCCCC",
        ],
        8: [
            "AAAAAAAAAAAAAAABCCAADDDDCCAADDDDFFFEFDDDFFFFFFDDFGHHHFDFHHHHHFFF",
            "CCEEEEEACCBEEEEECCEEEEEEHHHGDEEEHHHGGEEEHHHFGGEEHHHGGGGEHHHHHHGG",
            "DDAAABBBDDAAABBBDDCCDBBBDDDDDBBBDDDDDEFFDDDDDFFFGDDDFFFFDDDDHFFF",
            "AAAAABBBAADBBBBBADDDDBCEADDDDDDEDDDDDDDEDFFDDDEEFFFGDDEEFFFDDHEE",
            "BBBBBAAABBBBDAAAEDDDDCAAEEDFDDAAEEFFFFFAEFFFFFFFEEFFFFFGEEFFHFFF",
            "GGGGFAFFBGGGFFFFGGGDFFFCEGGDDFFFEEGFFFFFEGGGGFFFGGGGGHFFGGGHHHFF",
            "BBBBABBDBBBBBBBDCBBBBBBDGGBBBFFDGGEGFFFFHGGGFFFFHHGGFFFFHHHHHFFF",
            "ACCCDDDDCCCBDDDDCCCCDDDDCCCDDDDDCCFDDDEGCFFDDGGGCFFDDGGGFFFFGGGH",
        ],
        10: [
            "DDDDDCCCCADDDDDCCBBBDDDDDCEEEBDDDDDCEEEBDDDDDCEEEEGFGGGGGEEEGGGGGGGEEEIIIGGGGEHEIIGGGGGEGGIIJGGGGGGG",
            "HHEEEEEBAAHHEEEEEBBBHHCHEEEEEEHHHHDEEEEEHHHHEEEEEEFHHHEEEEEEHHHHJGEEJEHHHHJJEJJJHHHJJJJJIJHHHJJJJJJJ",
            "CCCCFAAAAACCBCFAAAAACCCCFFAAFFCCCFFFDAFFCCCFFFFFFEHGGFFFFFFFHGGGFFFFFFHHHGJJFFFFHHHJJJFIJJHHHJJJJJJJ",
            "BAAAAAAACCBBAAAAACCCBBBBAAACCCEBDAAAACCHEBEAAACCCHEEEEAAIHFHIIIIIGIHHHIIIIIIIIHHIIIIIIIIIHIIIJIIIIIH",
            "AAAAAAACCCAAADDBDCCCAADDDDDCCCDDDDDDDCCCDDDDDDDEEEDDDDDDDDFFGDDDDDDDFFIIDHDIIIIIIIIIDIIIIIIJIIIIIIII",
            "AAAAADDDDDAAABDDDDDDAAAADDDDDCAAAADDDDDFAEADDDDDFFHHAHDDDFFFHHHHGGDFFFHHHHJJJJFFHHHJJJIJFFHHJJJJJJFF",
            "EECCCCCABBEECCCCCBBBEECCCCCBBBEECCCCCBDBEEGGCCHHHHGGGHHFHHHHGGGHHHHHHHGGHHHHHHHHGIHHHHHHJHGHHHHJJJJJ",
            "FFFACCBBBBFFFFCCCBBBFFFFFCCCEBFFFFFDDEEEFFFFFDDEEEFFFFFFEEEEFGFFFFFEEEFFFFFFHEEEJJIFFFEEEEJJJFFFEEEE",
        ],
        20: [
            "IIIIIIHHHAHCCCCCCDDDIIIIIIIHHHHCCCCCCBDDIIIIIIIHHHHHHCCCCDDDIIIIIIIHHHHHCCCCCDDDIIIIIIIIEHHHHHHHDDDDIIIIIIIIHHHFHHHHHHHHIIGIIIIIIHHHHHHHHHHHIIIIIIIIIHHHHHHHHHHHIIIIIIIIIHHHHHHHHHHHIIIIIIJIIHHHHHHHHHHHIIIIIIIIIHHHKHHHHHHHIIIIIIIPPHPPHHHHHHHLIIIPPPPPPPPPPHHMHHHHIIIINPPPPPPPPHHHHHHHOIPPPPPPPPPPPHHHHHHHPPPPPPPPPPPPPPHHHHHHPPPPPPPPPPPPPQPHHHHHPPPPPPPRPPPPPPPPHHHHPPPPPPPPPPSPPPPPPHHHPPPTPPPPPPPPPPPPPHHH",
            "CCAAAAAAAAAAJJJJJJJJCCAAAAAAAAAJJJBJJJJJCCCAAAAAAAAJJJJJJJJJCCCCCAAAADAJJJJJJJJJCCCCCAAAAAAJJJJJEJJJCCCCAAFKKKJJJJJJJJJJCCCCCCCKKKKJJGJJJJJJCCCCCCCHKKKJJJJJJJJJCICCKKKKKKKJJJJJJJJJCCCCCKKKKKKJJJJJJJJJCCCKKKKKKKKKJJJJJJJJCCCLKKKKKKKKJJJJJJJJCCCKKKKKKKKKKKKKJMJJCCCKNKKKKKKKKKKKRRJJCCKKKKKKKKKKOKRRRRRJCCKKKKKKPKKRRRRRRRRJKKKKKKKKRRRRRRRRRRRQKKKKKRRRRRRRRRRRRRRRKKKKKSRRRRRRRRRRRRRRKKKKKKKRRRTRRRRRRRRR",
            "GGGGAGGGGCCCCCCEEEEEGBGGGGGGGGCCCCCCEEEEGGGGGGGGGGGCCCCCCEEEGGGGGGGGGGDCCCCCCEEEGGGGGGGGGGGCCCCEEEEEGGGFGGGGGGGGCCCEEEEEGGGGGGGGGGGGGEEEEEEEGGGGGGGGIGGGEEEEEEHEGGGGGGGGIIGGEEEEEEEENGJGGGIIIIGGEEEEEEEENNNGGGIIIIGGGEEEEEEKNNGGGGIIIIIIGEEELEEENNNNNNNIIIIIGGMEEEEENNNNNNNIIIIIIIIIIIEENNNNNNOIIIIIIIIIIIIENNNNNNNNNIIIPIIIIIIENNNNNQNNNNNNNNIIIIIINNNNNNNNNNNNNRIIIIIINNNNNNNNNNNSNNNIIIIINNNNNNNNNTNNNNNIIIII",
            "JJJJJJJJJGGGGGAGGGGGJJJJJJBJJGGGGGGGGGGGJJJJJJJJJJGGGCGGGGGGJJJJJJJJJJGGGGGGGDGGJJJJJJJJJJEGGGGGGGGGJJFJJJJJJJJGGGGGGGGGJJJJJJJJJJJJGGGGGGGGJJJJJJJJJJJJJGGGGGGHIJJJJJJJJJJJJGMMGGGGPPPJJJJJJMJJMMMMGGGGPPPJJJJJMMMMMMMMGGKGPPPPLJJJMMMMMMMMMMMMPPPPJJJMMMMMMMMMMMMMPPPPPJJMMMMMNMMMMMMMPPPPRRJMMMMMMMMMOMMMPPPRRRRRMMMMMMMMMMMMPPRRRRRRQMMMMMMMMMMMRRRRRRRRMMMMMMMMMMMMRRRRRRRRMMMSMMMMMMMMRRRRRTMMMMMMMMMMMMMM",
        ],
    ]
    private static let solutions: [Int: [String]] = [
        4: [
            "CADB",
            "BDAC",
            "CADB",
            "BDAC",
            "BDAC",
            "CADB",
            "CADB",
            "CADB",
        ],
        6: [
            "FBECAD",
            "DBEACF",
            "CADFBE",
            "AEBDFC",
            "ADBFCE",
            "BDAECF",
            "CEBDAF",
            "DFCAEB",
        ],
        8: [
            "CHAGDFBE",
            "HCAEGDFB",
            "CGDBFHAE",
            "AEGCHBDF",
            "GBFCADHE",
            "FAHDBGCE",
            "EGAHCFDB",
            "ADBEGCFH",
        ],
        10: [
            "JHFDGBEIAC",
            "JHCEGAFBID",
            "ICAGJFDBHE",
            "EBHCAIFJGD",
            "CFIEHJADGB",
            "ADJHBIFCGE",
            "HJDIAFCEBG",
            "DJHFIEBGCA",
        ],
        20: [
            "JROSILCQBGMTPEAFNHKD",
            "COAJQGNHBSLDREMITPFK",
            "EBPKRDHSICTQOAGMFNLJ",
            "OGNRKCPTAHSEJMQBIDLF",
        ],
    ]

    static func make(size requested: Int, _ roll: (Int) -> Int) -> PatchPuzzle {
        let size = sizes.contains(requested) ? requested : 6
        let options = layouts[size]!
        let selection = roll(options.count)
        let original = options[selection].utf8.map { Int($0) - 65 }
        let solution = solutions[size]![selection].utf8.map { Int($0) - 65 }
        let transform = roll(8)
        func move(_ index: Int) -> Int {
            var x = index % size, y = index / size
            if transform >= 4 { x = size - 1 - x }
            for _ in 0..<(transform % 4) { (x, y) = (size - 1 - y, x) }
            return y * size + x
        }
        var patch = original, answer = solution, labels = [Int](repeating: 0, count: size)
        for row in 0..<size {
            let target = move(row * size + solution[row])
            answer[target / size] = target % size
            labels[row] = target / size
        }
        for index in original.indices { patch[move(index)] = labels[original[index]] }
        return PatchPuzzle(size: size, patch: patch, answer: answer)
    }

    private static func conflict(_ a: Int, _ b: Int, size: Int, patch: [Int]) -> Bool {
        a / size == b / size || a % size == b % size || patch[a] == patch[b] ||
        (abs(a / size - b / size) <= 1 && abs(a % size - b % size) <= 1)
    }
    private func conflict(_ a: Int, _ b: Int) -> Bool { Self.conflict(a, b, size: size, patch: patch) }

    private var groups: [[Int]] {
        let rows = (0..<size).map { r in (0..<size).map { r * size + $0 } }
        let columns = (0..<size).map { c in (0..<size).map { $0 * size + c } }
        let regions = (0..<size).map { colour in patch.indices.filter { patch[$0] == colour } }
        return rows + columns + regions
    }

    /// Find at most two solutions, branching on the most constrained remaining group.
    static func answers(size: Int, patch: [Int]) -> [[Int]] {
        let board = PatchPuzzle(size: size, patch: patch, answer: [])
        let groups = board.groups
        var found: [[Int]] = []
        func search(_ pets: [Int], _ remaining: Set<Int>) {
            if found.count >= 2 { return }
            if pets.count == size {
                var answer = [Int](repeating: 0, count: size)
                for pet in pets { answer[pet / size] = pet % size }
                found.append(answer); return
            }
            let pending = groups.filter { group in !pets.contains(where: group.contains) }
            guard let candidates = pending.map({ $0.filter { remaining.contains($0) } }).min(by: { $0.count < $1.count }), !candidates.isEmpty else { return }
            for cell in candidates {
                search(pets + [cell], Set(remaining.filter { !board.conflict(cell, $0) }))
                if found.count >= 2 { return }
            }
        }
        search([], Set(patch.indices))
        return found
    }

    func clashes() -> Set<Int> { Set(pets.filter { a in pets.contains { b in a != b && conflict(a, b) } }) }
    var solved: Bool { pets.count == size && clashes().isEmpty }
    func covered(_ index: Int) -> Bool { pets.contains { $0 != index && conflict($0, index) } }

    /// Wrong placements spend a heart and remain visibly crossed out; correct pets are reversible.
    mutating func toggle(_ index: Int) {
        guard patch.indices.contains(index), active, !wrong.contains(index) else { return }
        if pets.contains(index) {
            history.append((pets, crosses)); pets.remove(index); return
        }
        guard answer[index / size] == index % size else {
            mistakes += 1; wrong.insert(index); crosses.remove(index); return
        }
        history.append((pets, crosses)); pets.insert(index); crosses.remove(index)
    }
    mutating func cross(_ index: Int) {
        guard patch.indices.contains(index), active, !pets.contains(index), !wrong.contains(index), !covered(index) else { return }
        history.append((pets, crosses))
        if crosses.contains(index) { crosses.remove(index) } else { crosses.insert(index) }
    }
    mutating func undo() {
        guard active, let previous = history.popLast() else { return }
        pets = previous.0; crosses = previous.1.subtracting(wrong)
    }
    /// A hint is a logically forced pet, not a guessed solution. Ignore speculative player marks.
    func forcedPet() -> Int? {
        guard active else { return nil }
        let pending = groups.filter { group in !pets.contains(where: group.contains) }
        var remaining = Set(patch.indices.filter { !pets.contains($0) && !covered($0) })
        while !remaining.isEmpty {
            let candidates = pending.map { $0.filter { remaining.contains($0) } }
            if let single = candidates.first(where: { $0.count == 1 }) { return single[0] }
            if candidates.contains(where: { $0.isEmpty }) { return nil }
            let removed = remaining.filter { cell in
                candidates.contains { group in !group.contains(cell) && group.allSatisfy { conflict(cell, $0) } }
            }
            if removed.isEmpty { return nil }
            remaining.subtract(removed)
        }
        return nil
    }
    @discardableResult mutating func hint() -> Bool {
        guard let cell = forcedPet() else { return false }
        toggle(cell); return pets.contains(cell)
    }
}

/// Three skill-based cafe challenges; the classic mode retains the original rules.
enum CafeShiftMode: String, CaseIterable {
    case quick, classic, rush
    var title: String {
        switch self { case .quick: return "Quick shift"; case .classic: return "Classic shift"; case .rush: return "Rush shift" }
    }
    var duration: Double {
        switch self { case .quick: return 25; case .classic: return 45; case .rush: return 60 }
    }
    var baseOrders: Int {
        switch self { case .quick: return 4; case .classic: return 8; case .rush: return 12 }
    }
    func patience(served: Int) -> Double {
        switch self {
        case .quick: return max(6, 11 - Double(served) * 0.5)
        case .classic: return max(4, 9 - Double(served) * 0.5)
        case .rush: return max(3, 7 - Double(served) * 0.4)
        }
    }
    func dishes(served: Int) -> Int {
        switch self {
        case .quick: return 2 + min(1, served / 2)
        case .classic: return 2 + min(2, served / 2)
        case .rush: return 3 + min(2, served / 3)
        }
    }
    var ordersRecord: String { "cafe.\(rawValue).orders" }
    var comboRecord: String { "cafe.\(rawValue).combo" }
}

/// A short active cafe round. Build each customer's order in sequence before patience runs out.
struct CafeRush {
    static let duration = 45.0
    static let maxOrders = 8
    let menu: [Int]
    let cashier: Bool, cleaner: Bool, greeter: Bool
    let mode: CafeShiftMode
    var orderLimit: Int { mode.baseOrders + (greeter ? 2 : 0) }
    var patienceLimit: Double { mode.patience(served: served) + (cleaner ? 2 : 0) }
    var order: [Int] = []
    var progress = 0, served = 0, combo = 0, bestCombo = 0, earned = 0
    var left: Double, patience = 0.0
    var over: Bool { left <= 0 || served >= orderLimit || menu.isEmpty }
    init(menu: [Int], cashier: Bool = false, cleaner: Bool = false, greeter: Bool = false, mode: CafeShiftMode = .classic, _ roll: (Int) -> Int) {
        self.menu = menu; self.cashier = cashier; self.cleaner = cleaner; self.greeter = greeter
        self.mode = mode; self.left = mode.duration
        next(roll)
    }
    private mutating func next(_ roll: (Int) -> Int) {
        guard !over else { order = []; return }
        let count = mode.dishes(served: served)
        order = (0..<count).map { _ in menu[roll(menu.count)] }
        progress = 0; patience = patienceLimit
    }
    mutating func step(_ dt: Double, _ roll: (Int) -> Int) {
        guard !over else { return }
        let elapsed = max(0, dt)
        left = max(0, left - elapsed); patience -= elapsed
        if !over && patience <= 0 { combo = 0; next(roll) }
    }
    /// 0 ignored, -1 incorrect dish, 1 correct step, 2 completed order.
    @discardableResult mutating func serve(_ station: Int, _ roll: (Int) -> Int) -> Int {
        guard !over, order.indices.contains(progress), menu.contains(station) else { return 0 }
        guard station == order[progress] else {
            combo = 0; progress = 0; patience -= 2
            if patience <= 0 { next(roll) }
            return -1
        }
        progress += 1
        guard progress == order.count else { return 1 }
        served += 1; combo += 1; bestCombo = max(bestCombo, combo)
        earned += 3 + min(5, combo) + order.count + (cashier ? 2 : 0)
        next(roll)
        return 2
    }
}

/// Scale active rewards with shop progression so established players can still earn meaningful coins.
enum ArcadeEconomy {
    /// Every cumulative spending milestone permanently adds one reward multiplier.
    static let spendingMilestones = [0, 1_000, 10_000, 100_000, 1_000_000, 10_000_000, 100_000_000,
                                     1_000_000_000, 10_000_000_000, 100_000_000_000,
                                     1_000_000_000_000, 10_000_000_000_000, 50_000_000_000_000,
                                     100_000_000_000_000, 500_000_000_000_000, 1_000_000_000_000_000]
    static func spendingMultiplier(spent: Int) -> Int {
        spendingMilestones.lastIndex { $0 <= max(0, spent) }.map { $0 + 1 } ?? 1
    }
    static func nextSpendingMilestone(spent: Int) -> Int? {
        spendingMilestones.first { $0 > max(0, spent) }
    }
    /// Every three shop levels add a permanent multiplier, all the way to the current maximum.
    static func multiplier(stars: Int, spent: Int = 0) -> Int {
        let shopMultiplier = 1 + max(0, min(GameStore.stationMax * GameStore.stations.count, stars)) / 3
        return shopMultiplier + spendingMultiplier(spent: spent) - 1
    }
    static func reward(_ base: Int, stars: Int, spent: Int = 0) -> Int {
        let (paid, overflow) = max(0, base).multipliedReportingOverflow(by: multiplier(stars: stars, spent: spent))
        return overflow ? Int.max : paid
    }
    static func passiveRate(_ rate: Int, stars: Int) -> Int {
        let threshold = 30 + max(0, stars)
        return min(max(0, rate), threshold) + max(0, rate - threshold) / 8
    }
}

/// Sixteen cards, eight pairs.
struct MemoryGame {
    enum Outcome { case ignored, first, match, miss }
    var cards: [Int]
    var matched: Set<Int> = []
    /// Face-up cards that are not matched yet; two at most.
    var open: [Int] = []
    var attempts = 0
    var streak = 0, bestStreak = 0

    var finished: Bool { matched.count == cards.count }
    /// 10 coins for a nearly perfect game, less for each extra try.
    static func reward(attempts: Int) -> Int { max(1, min(10, 18 - attempts)) }

    static func make(_ roll: (Int) -> Int) -> MemoryGame { MemoryGame(cards: Shuffle.indexes(16, roll).map { $0 / 2 }) }

    mutating func flip(_ index: Int) -> Outcome {
        guard cards.indices.contains(index), !matched.contains(index), !open.contains(index), open.count < 2 else { return .ignored }
        open.append(index)
        guard open.count == 2 else { return .first }
        attempts += 1
        if cards[open[0]] == cards[open[1]] { matched.formUnion(open); open = []; streak += 1; bestStreak = max(bestStreak, streak); return .match }
        streak = 0; return .miss
    }

    mutating func closeOpen() { if open.count == 2 { open = [] } }
}

struct SnakeGame {
    enum Direction { case up, down, left, right }
    static let columns = 15, rows = 13
    /// Cell numbers, head first.
    var body: [Int]
    var direction = Direction.right, pending = Direction.right
    var food: Int
    var eaten = 0
    var goldenBites = 0
    var goldenFood: Bool { eaten % 5 == 4 }
    var over = false

    /// Every 2 bites pay 1 coin, up to 12.
    static func reward(eaten: Int) -> Int { min(12, eaten / 2) }
    /// Seconds between steps. The snake gets a little faster with every bite.
    static func interval(eaten: Int) -> Double { max(0.09, 0.15 - 0.004 * Double(eaten)) }

    static func make(_ roll: (Int) -> Int) -> SnakeGame {
        let row = rows / 2 * columns
        var game = SnakeGame(body: [row + 7, row + 6, row + 5], food: 0)
        game.placeFood(roll)
        return game
    }

    private mutating func placeFood(_ roll: (Int) -> Int) {
        let free = (0..<(Self.columns * Self.rows)).filter { !body.contains($0) }
        if free.isEmpty { over = true } else { food = free[roll(free.count)] }
    }

    /// A snake cannot turn straight back on itself.
    mutating func turn(_ to: Direction) {
        switch (direction, to) {
        case (.up, .down), (.down, .up), (.left, .right), (.right, .left): return
        default: pending = to
        }
    }

    mutating func step(_ roll: (Int) -> Int) {
        guard !over, let head = body.first else { return }
        direction = pending
        var x = head % Self.columns, y = head / Self.columns
        switch direction {
        case .up: y -= 1
        case .down: y += 1
        case .left: x -= 1
        case .right: x += 1
        }
        guard x >= 0, x < Self.columns, y >= 0, y < Self.rows else { over = true; return }
        let next = y * Self.columns + x, grows = next == food
        // The tail moves away this step unless the snake grows, so its square is free.
        if (grows ? body : Array(body.dropLast())).contains(next) { over = true; return }
        body.insert(next, at: 0)
        if grows { if goldenFood { goldenBites += 1 }; eaten += 1; placeFood(roll) } else { body.removeLast() }
    }
}

/// Five in a row on a 13 by 13 board. The player is 1, the rival is 2.
struct Gomoku {
    static let size = 13
    static let reward = 8, easyReward = 5, drawReward = 2
    var cells = [Int](repeating: 0, count: size * size)
    /// 0 while playing, 1 or 2 for the winner, 3 for a full board.
    var winner = 0
    var last: Int?
    var moves = 0
    /// The five (or more) winning squares.
    var line: [Int] = []

    /// Stones of `who` touching `index` along one line, both ways, and how many ends of that run are empty.
    private func run(_ index: Int, _ dx: Int, _ dy: Int, _ who: Int) -> (count: Int, open: Int) {
        var count = 0, open = 0
        for sign in [1, -1] {
            var x = index % Self.size + dx * sign, y = index / Self.size + dy * sign
            while x >= 0, x < Self.size, y >= 0, y < Self.size, cells[y * Self.size + x] == who { count += 1; x += dx * sign; y += dy * sign }
            if x >= 0, x < Self.size, y >= 0, y < Self.size, cells[y * Self.size + x] == 0 { open += 1 }
        }
        return (count, open)
    }
    private static let lines = [(1, 0), (0, 1), (1, 1), (1, -1)]

    @discardableResult mutating func place(_ index: Int, _ who: Int) -> Bool {
        guard winner == 0, cells.indices.contains(index), cells[index] == 0 else { return false }
        cells[index] = who; last = index; moves += 1
        if let way = Self.lines.first(where: { run(index, $0.0, $0.1, who).count >= 4 }) {
            winner = who; line = [index]
            for sign in [1, -1] {
                var x = index % Self.size + way.0 * sign, y = index / Self.size + way.1 * sign
                while x >= 0, x < Self.size, y >= 0, y < Self.size, cells[y * Self.size + x] == who {
                    line.append(y * Self.size + x); x += way.0 * sign; y += way.1 * sign
                }
            }
        }
        else if moves == cells.count { winner = 3 }
        return true
    }

    /// How much a stone of `who` at `index` would be worth.
    func value(_ index: Int, _ who: Int) -> Int {
        var total = 0
        for line in Self.lines {
            let found = run(index, line.0, line.1, who)
            switch (found.count, found.open) {
            case (4..., _): total += 100_000
            case (3, 2): total += 10_000
            case (3, 1): total += 900
            case (2, 2): total += 800
            case (2, 1): total += 60
            case (1, 2): total += 40
            case (1, 1): total += 6
            default: total += 1
            }
        }
        return total
    }

    /// The rival's move: win if it can, block if it must, otherwise build next to the stones on the board.
    /// `easy`: the rival does not think about the player's answer, so traps work on it.
    func bestMove(_ roll: (Int) -> Int, easy: Bool = false) -> Int? {
        guard winner == 0 else { return nil }
        if moves == 0 { return cells.count / 2 }
        let open = candidates()
        guard !open.isEmpty else { return cells.firstIndex(of: 0) }
        // Win at once, or stop the player winning at once.
        if let win = open.first(where: { value($0, 2) >= 100_000 }) { return win }
        if let block = open.first(where: { value($0, 1) >= 100_000 }) { return block }
        if easy {
            let top = open.map { value($0, 2) * 11 / 10 + value($0, 1) }.max() ?? 0
            let best = open.filter { value($0, 2) * 11 / 10 + value($0, 1) == top }
            return best[roll(best.count)]
        }
        // Otherwise weigh the best few moves against the player's strongest answer to each.
        let scored = open.map { (index: $0, score: value($0, 2) * 11 / 10 + value($0, 1)) }.sorted { $0.score > $1.score }
        var best: [Int] = [], top = Int.min
        for move in scored.prefix(6) {
            var after = self
            after.cells[move.index] = 2
            let answer = after.candidates().map { after.value($0, 1) }.max() ?? 0
            let score = move.score - answer / 2
            if score > top { top = score; best = [move.index] } else if score == top { best.append(move.index) }
        }
        return best[roll(best.count)]
    }

    /// Empty squares within two steps of a stone.
    func candidates() -> [Int] {
        cells.indices.filter { index in
            guard cells[index] == 0 else { return false }
            let x = index % Self.size, y = index / Self.size
            for yy in max(0, y - 2)...min(Self.size - 1, y + 2) {
                for xx in max(0, x - 2)...min(Self.size - 1, x + 2) where cells[yy * Self.size + xx] != 0 { return true }
            }
            return false
        }
    }
}

/// Treats pop out of nine holes for 25 seconds. Tap the treats, leave the bombs.
struct GrabGame {
    static let bomb = 9
    /// What sits in each hole: nil, a treat (0...3) or a bomb.
    var slots = [Int?](repeating: nil, count: 9)
    var ttl = [Double](repeating: 0, count: 9)
    var score = 0
    var combo = 0, bestCombo = 0, bonusCoins = 0
    var left = 25.0
    var spawnIn = 0.4
    var over: Bool { left <= 0 }
    /// Every 3 treats pay 1 coin, up to 10.
    static func reward(score: Int) -> Int { min(10, score / 3) }

    mutating func step(_ dt: Double, _ roll: (Int) -> Int) {
        guard !over else { return }
        left -= dt
        for hole in slots.indices where slots[hole] != nil {
            ttl[hole] -= dt
            if ttl[hole] <= 0 { if slots[hole] != Self.bomb { combo = 0 }; slots[hole] = nil }
        }
        if left <= 0 { slots = slots.map { _ in nil }; return }
        spawnIn -= dt
        guard spawnIn <= 0 else { return }
        // Things come faster and leave sooner as the clock runs down.
        let elapsed = 25 - left
        spawnIn = max(0.35, 0.7 - 0.012 * elapsed)
        let empty = slots.indices.filter { slots[$0] == nil }
        guard !empty.isEmpty else { return }
        let hole = empty[roll(empty.count)]
        slots[hole] = roll(5) == 0 ? Self.bomb : roll(4)
        ttl[hole] = max(0.6, 1.05 - 0.015 * elapsed)
    }

    /// +1 for a treat, -2 for a bomb, 0 for an empty hole.
    @discardableResult mutating func hit(_ hole: Int) -> Int {
        guard !over, slots.indices.contains(hole), let found = slots[hole] else { return 0 }
        slots[hole] = nil
        if found == Self.bomb { score = max(0, score - 2); combo = 0; return -2 }
        combo += 1; bestCombo = max(bestCombo, combo)
        if combo % 5 == 0 { bonusCoins += 2 }
        score += 1
        return 1
    }
}

/// `kind`: what is counted (water, walk, toilet, play, feed, fish or earn).
enum Num {
    /// Compact balances from thousands through trillions.
    static func short(_ value: Int) -> String {
        let magnitude = abs(Double(value))
        if magnitude >= 1_000_000_000_000 { return String(format: "%.1fT", Double(value) / 1_000_000_000_000) }
        if magnitude >= 1_000_000_000 { return String(format: "%.1fB", Double(value) / 1_000_000_000) }
        if magnitude >= 1_000_000 { return String(format: "%.1fM", Double(value) / 1_000_000) }
        if magnitude >= 100_000 { return "\(value / 1_000)k" }
        if magnitude >= 10_000 { return String(format: "%.1fk", Double(value) / 1_000) }
        return "\(value)"
    }
}

/// One thing the pet's shop can sell. Each level adds `base` coins an hour.
struct Station { let icon: String; let name: String; let base: Int; let cost: Int }

/// A grid of grass where some squares hide a sleeping mole. A number tells how many of the eight squares around it hide one.
/// Uncover every square without a mole to win; uncover a mole and the round is over.
struct MoleField {
    enum State { case playing, won, lost }
    static let size = 9, moles = 10
    var hidden = Set<Int>()
    var open = Set<Int>()
    var flags = Set<Int>()
    var state = State.playing
    var woken: Int?
    static let reward = 8

    func neighbours(_ index: Int) -> [Int] {
        let x = index % Self.size, y = index / Self.size
        var result: [Int] = []
        for yy in max(0, y - 1)...min(Self.size - 1, y + 1) {
            for xx in max(0, x - 1)...min(Self.size - 1, x + 1) where !(xx == x && yy == y) { result.append(yy * Self.size + xx) }
        }
        return result
    }
    func count(_ index: Int) -> Int { neighbours(index).filter { hidden.contains($0) }.count }

    /// Moles are placed at the first tap, never on that square or next to it, so nobody loses on the first go.
    private mutating func place(avoiding first: Int, _ roll: (Int) -> Int) {
        let safe = Set(neighbours(first) + [first])
        let free = (0..<(Self.size * Self.size)).filter { !safe.contains($0) }
        hidden = Set(Shuffle.indexes(free.count, roll).prefix(Self.moles).map { free[$0] })
    }

    mutating func tap(_ index: Int, _ roll: (Int) -> Int) {
        guard state == .playing, (0..<(Self.size * Self.size)).contains(index), !open.contains(index), !flags.contains(index) else { return }
        if hidden.isEmpty { place(avoiding: index, roll) }
        if hidden.contains(index) { state = .lost; woken = index; return }
        // A square with no moles around it opens its neighbours too, and so on.
        var queue = [index]
        while let next = queue.popLast() {
            guard !open.contains(next), !hidden.contains(next) else { continue }
            open.insert(next); flags.remove(next)
            if count(next) == 0 { queue.append(contentsOf: neighbours(next).filter { !open.contains($0) }) }
        }
        if open.count == Self.size * Self.size - Self.moles { state = .won }
    }

    /// Marks or unmarks a square the player thinks hides a mole.
    mutating func mark(_ index: Int) {
        guard state == .playing, !open.contains(index) else { return }
        if flags.contains(index) { flags.remove(index) } else { flags.insert(index) }
    }
}

/// A one-time goal with a coin reward.
struct Badge { let id: String; let icon: String; let name: String; let need: String; let coins: Int }

// Daily events use real completed games, not clicks, wagers or coins earned.
enum EventGame: String, CaseIterable {
    case mine = "Mine", fish = "Fishing", snake = "Snake", match = "Match", sudoku = "Sudoku"
    case gomoku = "Gomoku", grab = "Grab", moles = "Moles", tiles = "2048"
    case blackjack = "Blackjack", poker = "Texas Hold’em", banker = "Player / Banker"
    case deal = "Deal or No Deal", higher = "Higher or Lower", dice = "Lucky Dice"
    var energyCost: Int {
        switch self {
        case .blackjack, .poker, .banker, .tiles: return 0
        case .deal: return 10 // worst case, today's first round is free
        default: return 1
        }
    }
}

struct EventMission {
    let game: EventGame
    let title: String
    let goal: Int
    let minimum: Int
    init(_ game: EventGame, _ title: String, _ goal: Int = 1, minimum: Int = 0) {
        self.game = game; self.title = title; self.goal = goal; self.minimum = minimum
    }
}

struct WorldEvent {
    let name: String
    let icon: String
    let description: String
    let unit: String
    let weight: Int
    let chest: String
    let missions: [EventMission]
    var ordered: Bool { name == "The Great Heist" || name == "Chaos Day" }
    var rewardFactor: Int { name == "Golden Day" ? 2 : 1 }
    static let all: [WorldEvent] = [
        .init(name: "Economic Crisis", icon: "📉", description: "Recover the economy by restoring four sources of activity. Each completed mission restores one quarter of the recovery plan. Your existing balance stays safe.", unit: "Recovery", weight: 12, chest: "Recovery Chest", missions: [
            .init(.mine, "Restart production", minimum: 1), .init(.match, "Restore trade"), .init(.dice, "Reopen entertainment", 2), .init(.grab, "Rebuild supply", minimum: 1)]),
        .init(name: "Golden Day", icon: "🌟", description: "Complete four different games to celebrate. Every event mission and the final chest pay double their usual event coins.", unit: "Gold stars", weight: 12, chest: "Golden Chest", missions: [
            .init(.dice, "Golden roll"), .init(.fish, "Golden catch"), .init(.match, "Golden pair"), .init(.mine, "Golden mine", minimum: 1)]),
        .init(name: "The Great Heist", icon: "🕵️", description: "Recover four vault digits in order. Finish each challenge before moving to the next. The vault opens when all four digits are revealed.", unit: "Vault digits", weight: 10, chest: "Secret Vault", missions: [
            .init(.match, "Decode security"), .init(.dice, "Find the combination"), .init(.sudoku, "Crack the lock"), .init(.deal, "Open the vault")]),
        .init(name: "Boss Battle", icon: "🐉", description: "Each mission removes 250 HP from the dragon. Finish all four to defeat it and earn the treasure. Losing a round never damages your pet.", unit: "Dragon HP", weight: 8, chest: "Dragon Treasure", missions: [
            .init(.mine, "Break its armor", minimum: 1), .init(.snake, "Dodge its attack", minimum: 1), .init(.grab, "Gather ammunition", minimum: 1), .init(.dice, "Final strike", 2)]),
        .init(name: "Championship Day", icon: "🏆", description: "Earn medals by reaching the listed base-coin targets, before multipliers. Practice runs do not count.", unit: "Medals", weight: 10, chest: "Champion Trophy", missions: [
            .init(.snake, "Snake medal", minimum: 2), .init(.grab, "Grab medal", minimum: 2), .init(.mine, "Mining medal", minimum: 2), .init(.match, "Memory medal", minimum: 3)]),
        .init(name: "Casino Royale", icon: "♠️", description: "Complete four casino challenges at any affordable stake. Results count even if you lose; no high wagers or winning streaks required. Table games use virtual coins only.", unit: "VIP stamps", weight: 12, chest: "VIP Chest", missions: [
            .init(.blackjack, "Finish a blackjack hand"), .init(.poker, "Finish a poker hand"), .init(.banker, "Finish a Player / Banker hand"), .init(.dice, "Roll the dice")]),
        .init(name: "Gold Rush", icon: "💎", description: "Collect ten gold fragments across four activities. One eligible finish gives one fragment. Collect all ten to claim the reserve.", unit: "Gold fragments", weight: 10, chest: "Gold Reserve", missions: [
            .init(.mine, "Mine fragments", 3, minimum: 1), .init(.fish, "River fragments", 3), .init(.dice, "Lucky fragments", 2), .init(.grab, "Hidden fragments", 2, minimum: 1)]),
        .init(name: "Chaos Day", icon: "🌀", description: "An unpredictable chain of four games awaits. Follow the order shown; each stage unlocks the next. The challenge changes with each draw.", unit: "Chaos seals", weight: 8, chest: "Chaos Chest", missions: [
            .init(.dice, "Seal one"), .init(.higher, "Seal two"), .init(.match, "Seal three"), .init(.snake, "Seal four", minimum: 1)]),
        .init(name: "Blackout", icon: "⚡", description: "Restore four districts by completing their repair challenges. Each completed district turns its lights back on.", unit: "Districts restored", weight: 10, chest: "Power Core", missions: [
            .init(.sudoku, "Control room"), .init(.match, "Substation"), .init(.mine, "Generator", minimum: 1), .init(.grab, "Distribution grid", minimum: 1)]),
        .init(name: "Mystery Day", icon: "🎁", description: "Unlock four sealed parcels. Individual rewards are revealed as you claim them; finish all four for the grand mystery box.", unit: "Parcels", weight: 8, chest: "Grand Mystery Box", missions: [
            .init(.fish, "Parcel A"), .init(.dice, "Parcel B"), .init(.match, "Parcel C"), .init(.grab, "Parcel D", minimum: 1)])
    ]
}

struct DailyTask { let kind: String; let icon: String; let title: String; let goal: Int; let coins: Int }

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
    init(defaults: UserDefaults = .standard) {
        d = defaults
        // Fish caught before catches could be sold go into the basket once.
        if !d.bool(forKey: "game.basketMigrated") {
            d.set(true, forKey: "game.basketMigrated")
            if basket.isEmpty, !fish.isEmpty { basket = fish }
        }
        if !d.bool(forKey: "game.economy.v2") {
            // Bank the existing till using the old economy before applying the new rate.
            let now = Date()
            let old = pendingShop(now: now, rate: shopRate, cashierPay: max(3, shopRate / 4))
            if tillSince > 0 {
                let time = Int(now.timeIntervalSince1970)
                if time > tillSince { tillSince = time }
                if shopStaff[0], ordersSince > 0, time >= ordersSince {
                    ordersSince = time - min(orderGap - 1, (time - ordersSince) % orderGap)
                }
            }
            if old > 0 { creditCoins(old) }
            d.set(true, forKey: "game.economy.v2")
        }
        if !d.bool(forKey: "game.economy.v7") {
            let now = Date()
            let legacyRate = ArcadeEconomy.passiveRate(shopRate, stars: shopStars)
            let old = pendingShop(now: now, rate: legacyRate, cashierPay: max(3, min(8, legacyRate / 4)))
            if tillSince > 0 {
                let time = Int(now.timeIntervalSince1970)
                if time > tillSince { tillSince = time }
                if shopStaff[0], ordersSince > 0, time >= ordersSince {
                    ordersSince = time - min(orderGap - 1, (time - ordersSince) % orderGap)
                }
            }
            if old > 0 { coins += min(old, Int.max - coins) }
            d.set(true, forKey: "game.economy.v7")
        }
    }

    static func day(_ date: Date = Date()) -> String {
        let f = DateFormatter(); f.locale = Locale(identifier: "en_US_POSIX"); f.dateFormat = "yyyy-MM-dd"
        return f.string(from: date)
    }

    // The old balance stays intact; only future spending counts toward collection status.
    var lifetimeSpent: Int { max(0, d.integer(forKey: "game.lifetimeSpent")) }
    private func recordSpending(_ amount: Int) {
        if amount > 0 { let (sum, overflow) = lifetimeSpent.addingReportingOverflow(amount); d.set(overflow ? Int.max : sum, forKey: "game.lifetimeSpent") }
    }
    static let spendingRanks = [(0, "Member"), (10_000, "Collector"), (100_000, "VIP"), (500_000, "Diamond VIP"), (1_000_000, "Pet Tycoon"), (5_000_000, "Pet Emperor"), (100_000_000, "Superstar collector"), (1_000_000_000_000, "Galactic tycoon"), (50_000_000_000_000, "Coin legend"),
                                      (100_000_000_000_000, "Celestial collector"), (500_000_000_000_000, "Universal tycoon"),
                                      (1_000_000_000_000_000, "Infinity collector")]
    var spendingRank: String { Self.spendingRanks.last(where: { $0.0 <= lifetimeSpent })?.1 ?? "Member" }

    struct LuxuryItem {
        let id: String; let name: String; let icon: String; let cost: Int
    }
    static let luxuryItems = [
        LuxuryItem(id: "home.cottage", name: "Garden cottage", icon: "🏡", cost: 5_000),
        LuxuryItem(id: "home.villa", name: "Lakeside villa", icon: "🏘️", cost: 50_000),
        LuxuryItem(id: "home.palace", name: "Royal palace", icon: "🏰", cost: 500_000),
        LuxuryItem(id: "style.royal", name: "Royal wardrobe", icon: "👑", cost: 10_000),
        LuxuryItem(id: "style.star", name: "Starlight collection", icon: "🌟", cost: 75_000),
        LuxuryItem(id: "style.diamond", name: "Diamond collection", icon: "💎", cost: 200_000),
        LuxuryItem(id: "branch.garden", name: "Garden café", icon: "🌷", cost: 50_000),
        LuxuryItem(id: "branch.ocean", name: "Ocean restaurant", icon: "🐚", cost: 250_000),
        LuxuryItem(id: "branch.sky", name: "Sky restaurant", icon: "🌌", cost: 1_000_000),
        LuxuryItem(id: "home.cloud", name: "Cloud palace", icon: "🏯", cost: 1_000_000_000_000),
        LuxuryItem(id: "style.cosmic", name: "Cosmic wardrobe", icon: "🌠", cost: 10_000_000_000_000),
        LuxuryItem(id: "branch.orbit", name: "Orbital resort", icon: "🛰️", cost: 50_000_000_000_000)]
    var luxuryOwned: [String] { d.stringArray(forKey: "game.luxuryOwned") ?? [] }
    var luxurySelected: [String: String] {
        get { d.dictionary(forKey: "game.luxurySelected") as? [String: String] ?? [:] }
        set { d.set(newValue, forKey: "game.luxurySelected") }
    }
    static let weeklyItems = [
        LuxuryItem(id: "lantern", name: "Moon lantern", icon: "🏮", cost: 5_000),
        LuxuryItem(id: "snow", name: "Snow globe", icon: "❄️", cost: 15_000),
        LuxuryItem(id: "music", name: "Music box", icon: "🎵", cost: 30_000),
        LuxuryItem(id: "gem", name: "Crystal trophy", icon: "🏆", cost: 60_000),
        LuxuryItem(id: "star", name: "Golden star", icon: "🌟", cost: 100_000)]
    private var weekNumber: Int {
        let start = Calendar(identifier: .iso8601).dateInterval(of: .weekOfYear, for: Date())?.start ?? Date()
        return Int((start.timeIntervalSince1970 + 3 * 86_400 + 43_200) / (7 * 86_400))
    }
    var weeklyItem: LuxuryItem {
        let item = Self.weeklyItems[weekNumber % Self.weeklyItems.count]
        return LuxuryItem(id: "weekly.\(weekNumber)", name: item.name, icon: item.icon, cost: item.cost)
    }
    var weeklyCollectionCount: Int { luxuryOwned.filter { $0.hasPrefix("weekly.") }.count }
    @discardableResult func buyLuxury(_ item: LuxuryItem) -> Bool {
        // Validate the identifier against the current catalogue (including this week's offer).
        guard let canonical = (Self.luxuryItems + [weeklyItem]).first(where: { $0.id == item.id }) else { return false }
        let group = String(canonical.id.split(separator: ".")[0])
        var selections = luxurySelected
        if luxuryOwned.contains(canonical.id) {
            guard group != "weekly" else { return false }
            selections[group] = canonical.id; luxurySelected = selections; onChange?(); return true
        }
        guard coins >= canonical.cost else { return false }
        d.set(luxuryOwned + [canonical.id], forKey: "game.luxuryOwned")
        selections[group] = canonical.id; luxurySelected = selections
        coins -= canonical.cost
        return true
    }

    // Separate casino accounting: wagers don't count as luxury spending and returns don't inflate task rewards.
    var casinoRoundsToday: Int { daily["casinoRounds"] ?? 0 }
    var casinoNetToday: Int { daily["casinoNet"] ?? 0 }
    func beginCasino(bet: Int) -> String? {
        guard bet > 0, coins >= bet, d.string(forKey: "game.casino.id") == nil else { return nil }
        let id = UUID().uuidString
        var values = daily
        values["casinoRounds"] = casinoRoundsToday == Int.max ? Int.max : casinoRoundsToday + 1
        let (net, overflow) = casinoNetToday.subtractingReportingOverflow(bet)
        values["casinoNet"] = overflow ? Int.min : net
        daily = values
        d.set(id, forKey: "game.casino.id")
        d.set(bet, forKey: "game.casino.stake")
        d.set(coins - bet, forKey: "game.coins")
        onChange?()
        return id
    }
    func raiseCasino(id: String, bet: Int) -> Bool {
        let paid = d.integer(forKey: "game.casino.stake")
        guard d.string(forKey: "game.casino.id") == id, bet > 0, paid > 0,
              paid <= Int.max - bet, coins >= bet else { return false }
        d.set(paid + bet, forKey: "game.casino.stake")
        var values = daily
        let (net, overflow) = casinoNetToday.subtractingReportingOverflow(bet)
        values["casinoNet"] = overflow ? Int.min : net; daily = values
        d.set(coins - bet, forKey: "game.coins")
        onChange?(); return true
    }
    @discardableResult func settleCasino(id: String, returned: Int, eventGame: EventGame? = nil) -> Int {
        guard d.string(forKey: "game.casino.id") == id else { return 0 }
        let stake = max(0, d.integer(forKey: "game.casino.stake"))
        let perRoundCap = stake > Int.max / 5 ? Int.max : stake * 5
        var values = daily
        // No daily profit cap. Retain legitimate per-hand payout limits and integer safety.
        let payout = min(max(0, returned), perRoundCap, Int.max - coins)
        // Clear the token before crediting, so a repeated UI callback cannot pay twice.
        d.removeObject(forKey: "game.casino.id"); d.removeObject(forKey: "game.casino.stake")
        let (net, netOverflow) = casinoNetToday.addingReportingOverflow(payout)
        values["casinoNet"] = netOverflow ? Int.max : net
        daily = values
        let (balance, balanceOverflow) = coins.addingReportingOverflow(payout)
        d.set(balanceOverflow ? Int.max : balance, forKey: "game.coins")
        if let eventGame = eventGame { recordEventGame(eventGame) }
        onChange?()
        return payout
    }

    /// A game round is kept in memory, but its wager token survives app updates.
    /// If the app relaunched before settlement, return that wager exactly once.
    @discardableResult func refundInterruptedCasinoWager() -> Int {
        guard d.string(forKey: "game.casino.id") != nil else { return 0 }
        let stake = max(0, d.integer(forKey: "game.casino.stake"))
        d.removeObject(forKey: "game.casino.id"); d.removeObject(forKey: "game.casino.stake")
        guard stake > 0 else { return 0 }
        var values = daily
        let balance = coins, paid = min(stake, Int.max - balance)
        let (net, overflow) = casinoNetToday.addingReportingOverflow(paid)
        values["casinoNet"] = overflow ? Int.max : net
        daily = values
        d.set(balance + paid, forKey: "game.coins")
        onChange?()
        return paid
    }

    var coins: Int {
        get { max(0, d.integer(forKey: "game.coins")) }
        set {
            let before = coins
            d.set(max(0, newValue), forKey: "game.coins")
            if newValue < before { recordSpending(before - max(0, newValue)) }
            // Coins that come in today count towards the "earn" task.
            if newValue > before { var values = daily; let gain = newValue - before; let (sum, overflow) = (values["won"] ?? 0).addingReportingOverflow(gain); values["won"] = overflow ? Int.max : sum; daily = values }
            onChange?()
        }
    }
    /// Credits only representable coins; returns the actual deposited amount, not a nominal reward.
    @discardableResult func creditCoins(_ amount: Int) -> Int {
        let paid = min(max(0, amount), Int.max - coins)
        if paid > 0 { coins += paid } else { onChange?() }
        return paid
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
    // MARK: Daily world events
    var eventIndex: Int? {
        guard let index = daily["worldEvent"], WorldEvent.all.indices.contains(index) else { return nil }
        return index
    }
    var worldEvent: WorldEvent? { eventIndex.map { WorldEvent.all[$0] } }
    var eventMissions: [EventMission] {
        guard let event = worldEvent else { return [] }
        if event.name == "Chaos Day" {
            let count = event.missions.count
            let offset = ((daily["eventChaos"] ?? 0) % count + count) % count
            let rotated = Array(event.missions.dropFirst(offset)) + Array(event.missions.prefix(offset))
            // The saved rotation changes the games, not the stage numbers.
            // Keep progress and claims indexed by the same positions as before.
            return zip(event.missions, rotated).map { stage, mission in
                EventMission(mission.game, stage.title, mission.goal, minimum: mission.minimum)
            }
        }
        return event.missions
    }
    @discardableResult func drawWorldEvent(_ roll: (Int) -> Int) -> Int {
        if let index = eventIndex { return index }
        let prior = d.object(forKey: "game.lastWorldEvent") as? Int
        let choices = WorldEvent.all.indices.filter { $0 != prior }
        let total = choices.reduce(0) { $0 + WorldEvent.all[$1].weight }
        var ticket = min(total - 1, max(0, roll(total)))
        var chosen = choices[0]
        for i in choices {
            if ticket < WorldEvent.all[i].weight { chosen = i; break }
            ticket -= WorldEvent.all[i].weight
        }
        var values = daily
        values["worldEvent"] = chosen
        values["eventChaos"] = min(3, max(0, roll(4)))
        if WorldEvent.all[chosen].name == "The Great Heist" {
            values["eventVaultCode"] = min(9999, max(0, roll(10_000)))
        }
        // Existing fortune reward from an upgrade earlier today cannot be claimed twice.
        if values["fortune"] == nil {
            values["energy"] = min(Self.energyCap, (values["energy"] ?? startEnergy) + Self.fortuneEnergy)
        }
        daily = values
        d.set(chosen, forKey: "game.lastWorldEvent")
        onChange?()
        return chosen
    }
    /// Reveal only completed stages. Legacy in-progress heists retain their original code.
    var eventVaultDigits: [String] {
        guard worldEvent?.name == "The Great Heist" else { return [] }
        let code = min(9999, max(0, daily["eventVaultCode"] ?? 7294))
        let digits = [1000, 100, 10, 1].map { String(code / $0 % 10) }
        let missions = eventMissions
        return digits.enumerated().map { i, digit in
            missions.indices.contains(i) && eventProgress(i) >= missions[i].goal ? digit : "?"
        }
    }
    func eventProgress(_ index: Int) -> Int { daily["eventProgress\(index)"] ?? 0 }
    func eventClaimed(_ index: Int) -> Bool { daily["eventClaim\(index)"] == 1 }
    func eventReady(_ index: Int) -> Bool {
        eventMissions.indices.contains(index) && eventProgress(index) >= eventMissions[index].goal && !eventClaimed(index)
    }
    var eventCompleteCount: Int { eventMissions.indices.filter { eventProgress($0) >= eventMissions[$0].goal }.count }
    var eventClaimedCount: Int { eventMissions.indices.filter { eventClaimed($0) }.count }
    /// Includes the final chest when taking all currently ready missions would unlock it.
    var eventClaimableCount: Int {
        guard worldEvent != nil else { return 0 }
        let ready = eventMissions.indices.filter { eventReady($0) }.count
        return ready + (!eventFinished && eventCompleteCount == eventMissions.count ? 1 : 0)
    }
    var eventFinished: Bool { daily["eventFinished"] == 1 }
    var eventChestReady: Bool { worldEvent != nil && !eventFinished && eventCompleteCount == eventMissions.count && eventMissions.indices.allSatisfy { eventClaimed($0) } }
    var eventCollection: [String: Int] { d.dictionary(forKey: "game.eventCollection") as? [String: Int] ?? [:] }
    func eventCollectionCount(_ event: WorldEvent) -> Int { max(0, eventCollection[event.name] ?? 0) }
    var collectedEventTypes: Int { WorldEvent.all.filter { eventCollectionCount($0) > 0 }.count }
    var totalEventChests: Int {
        WorldEvent.all.reduce(0) { total, event in total + min(eventCollectionCount(event), Int.max - total) }
    }
    func eventLocked(_ index: Int) -> Bool {
        let missions = eventMissions
        guard missions.indices.contains(index) else { return true }
        return worldEvent?.ordered == true && (0..<index).contains { eventProgress($0) < missions[$0].goal }
    }
    /// Call only from completed gameplay paths; practice and interrupted rounds never count.
    func recordEventGame(_ game: EventGame, score: Int = 0) {
        guard worldEvent != nil else { return }
        for (i, mission) in eventMissions.enumerated() {
            guard mission.game == game, !eventLocked(i), score >= mission.minimum, eventProgress(i) < mission.goal else { continue }
            var values = daily; values["eventProgress\(i)"] = eventProgress(i) + 1; daily = values
            onChange?()
            return
        }
    }
    func eventReward(_ index: Int) -> Int {
        guard let event = worldEvent else { return 0 }
        let base = index == eventMissions.count ? 80 : event.name == "Mystery Day" ? [12, 24, 18, 36][max(0, min(3, index))] : 12
        // No effect on casino payouts, return limits or other games.
        let reward = base * event.rewardFactor * arcadeMultiplier
        return min(reward, Int.max - coins)
    }
    @discardableResult func claimEvent(_ index: Int) -> Int {
        guard let event = worldEvent else { return 0 }
        let chest = index == eventMissions.count
        guard chest ? eventChestReady : eventReady(index) else { return 0 }
        let paid = eventReward(index)
        var values = daily
        values[chest ? "eventFinished" : "eventClaim\(index)"] = 1
        values["energy"] = min(Self.energyCap, (values["energy"] ?? startEnergy) + (chest ? Self.allTasksEnergy : Self.taskEnergy))
        daily = values
        if chest {
            var collection = eventCollection
            collection[event.name] = min(Int.max - 1, max(0, collection[event.name] ?? 0)) + 1
            d.set(collection, forKey: "game.eventCollection")
        }
        if paid > 0 { coins += paid } else { onChange?() }
        return paid
    }

    /// Collect only completed, unclaimed missions, then the chest if it is unlocked.
    /// The existing individual claim path preserves all caps, collection and duplicate protections.
    @discardableResult func claimReadyEvents() -> (count: Int, coins: Int, chest: Bool) {
        var count = 0, paid = 0
        for index in eventMissions.indices where eventReady(index) {
            let reward = claimEvent(index)
            paid += min(reward, Int.max - paid)
            count += 1
        }
        let chest = eventChestReady
        if chest {
            let reward = claimEvent(eventMissions.count)
            paid += min(reward, Int.max - paid)
            count += 1
        }
        return (count, paid, chest)
    }

    // MARK: Daily tasks

    /// Four of these are set each day.
    static let tasks = [DailyTask(kind: "water", icon: "💧", title: "Log water %d times", goal: 3, coins: 3),
                        DailyTask(kind: "walk", icon: "🚶", title: "Log %d walks", goal: 2, coins: 3),
                        DailyTask(kind: "play", icon: "🎮", title: "Play %d games", goal: 3, coins: 4),
                        DailyTask(kind: "feed", icon: "🍪", title: "Feed your pet", goal: 1, coins: 3),
                        DailyTask(kind: "toilet", icon: "🚽", title: "Log %d toilet breaks", goal: 2, coins: 3),
                        DailyTask(kind: "fish", icon: "🎣", title: "Catch %d fish", goal: 3, coins: 4),
                        DailyTask(kind: "earn", icon: "💰", title: "Earn %d coins", goal: 15, coins: 4),
                        DailyTask(kind: "till", icon: "🏪", title: "Empty your shop's till", goal: 1, coins: 3)]
    static let allTasksCoins = 6
    static let sudokuHintCost = 2
    /// Today's four tasks, as places in `tasks`. The same all day, different from day to day.
    var todayTasks: [Int] {
        var seed = today().unicodeScalars.reduce(7) { ($0 &* 31 &+ Int($1.value)) & 0x7fffffff }
        let order = Shuffle.indexes(Self.tasks.count) { n in seed = (seed &* 1103515245 &+ 12345) & 0x7fffffff; return (seed >> 8) % n }
        return Array(order.prefix(4)).sorted()
    }
    /// Counts a game that was started, for the daily task.
    func notePlay() { var values = daily; values["games"] = (values["games"] ?? 0) + 1; daily = values; addShift() }

    /// The first briefcase round is free each day. Further rounds cost 10 energy.
    @discardableResult func beginDealRound() -> Bool {
        regenerateEnergy()
        var values = daily
        if values["dealPlayed"] == 1 {
            guard deductEnergy(10, values: &values, now: Date()) else { return false }
        }
        values["dealPlayed"] = 1
        values["games"] = (values["games"] ?? 0) + 1
        daily = values
        addShift(); onChange?()
        return true
    }
    var dealPlayedToday: Bool { daily["dealPlayed"] == 1 }

    // MARK: The pet's shop

    static let stations = [Station(icon: "🍋", name: "Lemonade stand", base: 2, cost: 20),
                           Station(icon: "🍪", name: "Cookie oven", base: 5, cost: 80),
                           Station(icon: "🍜", name: "Noodle pot", base: 12, cost: 250),
                           Station(icon: "🍣", name: "Sushi counter", base: 28, cost: 700),
                           Station(icon: "🍰", name: "Cake case", base: 60, cost: 1800),
                           Station(icon: "🧋", name: "Tea bar", base: 130, cost: 4500)]
    /// The signature dish each station can learn. A station that knows its dish earns half as much again.
    static let dishes = ["Honey lemonade", "Chip cookies", "Beef noodles", "Rainbow rolls", "Berry shortcake", "Pearl milk tea"]
    static let dishLevel = 3
    /// Helpers, hired once each: (icon, name, what they do, price).
    static let staff = [("🐹", "Hamster cashier", "Automatically serves waiting customers into the till. Adds 2 base coins to every completed cafe order.", 400),
                        ("🦝", "Raccoon cleaner", "Adds 2 seconds of patience to each cafe customer.", 1200),
                        ("🦜", "Parrot greeter", "Brings a passive customer every 12 instead of 20 minutes. Adds 2 orders to every cafe shift.", 3000)]
    /// Decorations, bought once each. Every one lifts income by 5%.
    static let decor = [("🪴", "Potted plant", 150), ("🏮", "Paper lantern", 500), ("🖼️", "Painting", 1500), ("⛲", "Fountain", 5000),
                        ("🎐", "Wind chime", 12_000), ("🎪", "Striped awning", 30_000)]
    /// The shop rank each decoration needs; the last two only fit a bigger shop.
    static let decorRank = [0, 0, 0, 0, 2, 4]
    /// A rush triples income for 15 minutes and can be called once every 4 hours.
    static let rushSeconds = 900, rushRest = 4 * 3600
    static let stationMax = 60
    static let ranks = [(0, "Street stall"), (5, "Corner kiosk"), (12, "Cosy café"), (20, "Busy restaurant"), (35, "Food hall"), (50, "Food empire"), (75, "Regional chain"), (125, "National brand"), (200, "Global franchise"), (300, "World empire"), (330, "Culinary dynasty"), (360, "Legendary restaurateur")]

    var shopLevels: [Int] {
        get {
            let saved = d.array(forKey: "game.shop.levels") as? [Int] ?? []
            return Self.stations.indices.map { saved.indices.contains($0) ? min(Self.stationMax, max(0, saved[$0])) : 0 }
        }
        set { d.set(newValue, forKey: "game.shop.levels") }
    }
    private func flags(_ key: String, _ count: Int) -> [Bool] {
        let saved = d.array(forKey: key) as? [Bool] ?? []
        return (0..<count).map { saved.indices.contains($0) && saved[$0] }
    }
    var shopDishes: [Bool] { flags("game.shop.dishes", Self.stations.count) }
    var shopStaff: [Bool] { flags("game.shop.staff", Self.staff.count) }
    var shopDecor: [Bool] { flags("game.shop.decor", Self.decor.count) }
    private var tillSince: Int { get { d.integer(forKey: "game.shop.since") } set { d.set(newValue, forKey: "game.shop.since") } }
    private var shiftUntil: Int { get { d.integer(forKey: "game.shop.shift") } set { d.set(newValue, forKey: "game.shop.shift") } }
    private var ordersSince: Int { get { d.integer(forKey: "game.shop.orders") } set { d.set(newValue, forKey: "game.shop.orders") } }

    var shopStars: Int { shopLevels.reduce(0, +) }
    /// 0 for a street stall, rising with the total of all levels.
    var shopRank: Int { Self.ranks.lastIndex { $0.0 <= shopStars } ?? 0 }
    var nextRankStars: Int? { Self.ranks.indices.contains(shopRank + 1) ? Self.ranks[shopRank + 1].0 : nil }
    var shopMaximumStars: Int { Self.stationMax * Self.stations.count }
    var shopMaxedStations: Int { shopLevels.filter { $0 >= Self.stationMax }.count }
    /// Cheapest remaining station purchase, regardless of affordability. Nil means fully upgraded.
    var cheapestShopUpgrade: (index: Int, cost: Int)? {
        Self.stations.indices.compactMap { index in stationCost(index).map { (index: index, cost: $0) } }
            .min { $0.cost < $1.cost }
    }
    /// Coins an hour from one station: base times level, half as much again once it knows its dish.
    func stationRate(_ index: Int) -> Int { Self.stations[index].base * shopLevels[index] * (shopDishes[index] ? 3 : 2) / 2 }
    /// Coins an hour for the whole shop, plus 5% for each rank above the first and for each decoration.
    var shopRate: Int {
        let plain = Self.stations.indices.reduce(0) { $0 + stationRate($1) }
        return plain * (100 + 5 * shopRank + 5 * shopDecor.filter { $0 }.count) / 100
    }
    /// Owned shop capital is reconstructed from saved levels and purchases, including old upgrades.
    /// 240 accrued operating hours recover the nominal purchase cost; rush and full-pet bonuses are extra.
    static let shopPaybackHours = 240
    static func priceForStation(_ index: Int, level: Int) -> Int {
        var cost = Double(stations[index].cost)
        for _ in 0..<max(0, min(stationMax, level)) { cost *= 1.6 }
        return Int(cost.rounded())
    }
    func stationCapital(_ index: Int) -> Int {
        (0..<shopLevels[index]).reduce(0) { $0 + Self.priceForStation(index, level: $1) } + (shopDishes[index] ? dishCost(index) : 0)
    }
    var shopCapital: Int {
        Self.stations.indices.reduce(0) { $0 + stationCapital($1) }
        + Self.staff.indices.reduce(0) { $0 + (shopStaff[$1] ? Self.staff[$1].3 : 0) }
        + Self.decor.indices.reduce(0) { $0 + (shopDecor[$1] ? Self.decor[$1].2 : 0) }
    }
    var investmentYield: Int { shopCapital / Self.shopPaybackHours }
    var passiveShopRate: Int { ArcadeEconomy.passiveRate(shopRate, stars: shopStars) + investmentYield }
    /// Guaranteed marginal capital income; ordinary base-rate gains are additional.
    func upgradeYield(_ index: Int) -> Int {
        guard let price = stationCost(index) else { return 0 }
        return (shopCapital + price) / Self.shopPaybackHours - investmentYield
    }
    var arcadeMultiplier: Int { ArcadeEconomy.multiplier(stars: shopStars, spent: lifetimeSpent) }
    func arcadePay(_ base: Int, now: Date = Date()) -> Int {
        let reward = ArcadeEconomy.reward(base, stars: shopStars, spent: lifetimeSpent)
        return isFull(now: now) ? PetCare.gameBoost(reward) : reward
    }
    /// Seconds between customers.
    var orderGap: Int { shopStaff[2] ? 720 : 1200 }
    /// The first level costs the list price; each further level costs 1.6 times the one before.
    func stationCost(_ index: Int) -> Int? {
        let level = shopLevels[index]
        guard level < Self.stationMax else { return nil }
        return Self.priceForStation(index, level: level)
    }
    /// A dish costs three times its station's list price and needs the station at level 3.
    func dishCost(_ index: Int) -> Int { Self.stations[index].cost * 3 }
    func dishReady(_ index: Int) -> Bool { !shopDishes[index] && shopLevels[index] >= Self.dishLevel }

    /// Pays for something in the shop, first banking what the shop earned at its old rate.
    private func spend(_ cost: Int, now: Date, _ change: () -> Void) -> Bool {
        guard coins >= cost else { return false }
        let earned = settle(now: now)
        change()
        let time = Int(now.timeIntervalSince1970)
        if ordersSince == 0 { ordersSince = time }
        if tillSince == 0 { tillSince = time }
        recordSpending(min(cost, earned))
        coins += min(earned - cost, Int.max - coins)
        return true
    }
    private func setFlag(_ key: String, _ list: [Bool], _ index: Int) { var next = list; next[index] = true; d.set(next, forKey: key) }

    @discardableResult func buyStation(_ index: Int, now: Date = Date()) -> Bool {
        guard Self.stations.indices.contains(index), let cost = stationCost(index) else { return false }
        return spend(cost, now: now) { var levels = shopLevels; levels[index] += 1; shopLevels = levels }
    }
    @discardableResult func learnDish(_ index: Int, now: Date = Date()) -> Bool {
        guard Self.stations.indices.contains(index), dishReady(index) else { return false }
        return spend(dishCost(index), now: now) { setFlag("game.shop.dishes", shopDishes, index) }
    }
    @discardableResult func hire(_ index: Int, now: Date = Date()) -> Bool {
        guard Self.staff.indices.contains(index), !shopStaff[index], shopRate > 0 else { return false }
        // A new cashier serves whoever is in line, but no backlog from before they were hired.
        let line = ordersWaiting(now: now), time = Int(now.timeIntervalSince1970), gap = orderGap
        return spend(Self.staff[index].3, now: now) {
            if index == 0, ordersSince > 0 { ordersSince = time - line * gap }
            setFlag("game.shop.staff", shopStaff, index)
        }
    }
    @discardableResult func decorate(_ index: Int, now: Date = Date()) -> Bool {
        guard Self.decor.indices.contains(index), !shopDecor[index], shopRate > 0, shopRank >= Self.decorRank[index] else { return false }
        return spend(Self.decor[index].2, now: now) { setFlag("game.shop.decor", shopDecor, index) }
    }

    /// Seconds of double income left from working shifts in the games.
    func shiftSeconds(now: Date = Date()) -> Int { max(0, shiftUntil - Int(now.timeIntervalSince1970)) }
    /// Every game played is a shift: 10 more minutes of double income, up to an hour ahead.
    func addShift(now: Date = Date()) {
        let time = Int(now.timeIntervalSince1970)
        shiftUntil = min(time + 3600, max(shiftUntil, time) + 600)
    }
    private var rushStart: Int { get { d.integer(forKey: "game.shop.rush") } set { d.set(newValue, forKey: "game.shop.rush") } }
    /// Seconds of the current rush left.
    func rushSecondsLeft(now: Date = Date()) -> Int { max(0, rushStart + Self.rushSeconds - Int(now.timeIntervalSince1970)) }
    /// Seconds until a rush can be called again; 0 when one is ready.
    func rushWait(now: Date = Date()) -> Int { rushStart == 0 ? 0 : max(0, rushStart + Self.rushRest - Int(now.timeIntervalSince1970)) }
    /// Calls a rush: 15 minutes of triple income.
    @discardableResult func startRush(now: Date = Date()) -> Bool {
        guard shopRate > 0, rushWait(now: now) == 0 else { return false }
        rushStart = Int(now.timeIntervalSince1970)
        return true
    }
    /// Customers the cashier has served since the till was last emptied.
    func servedByCashier(now: Date = Date()) -> Int {
        guard shopStaff[0], shopRate > 0, ordersSince > 0 else { return 0 }
        return max(0, (Int(now.timeIntervalSince1970) - ordersSince) / orderGap)
    }
    /// What is waiting in the till. Time on a shift counts double; a full pet adds a fifth; the cashier's sales are added.
    func shopPending(now: Date = Date()) -> Int {
        pendingShop(now: now, rate: passiveShopRate, cashierPay: orderPay)
    }
    private func pendingShop(now: Date, rate: Int, cashierPay: Int) -> Int {
        let time = Int(now.timeIntervalSince1970)
        guard shopRate > 0, tillSince > 0, time > tillSince else { return 0 }
        let plain = time - tillSince, end = time
        let doubled = min(plain, max(0, min(time, shiftUntil) - tillSince))
        // A rush counts three times over, so it adds two more shares for the seconds it covers.
        let rushed = max(0, min(end, rushStart + Self.rushSeconds) - max(tillSince, rushStart))
        // Divide the full-width product so long absences at high rates don't overflow.
        let seconds = plain + doubled + 2 * rushed
        let product = rate.multipliedFullWidth(by: seconds)
        guard product.high < 1800 else { return Int.max }
        let base = Int(3600).dividingFullWidth(product).quotient
        let bonus = isFull(now: now) ? base / 5 : 0
        let (sales, overflow) = servedByCashier(now: now).multipliedReportingOverflow(by: cashierPay)
        guard !overflow, bonus <= Int.max - base, sales <= Int.max - base - bonus else { return Int.max }
        return base + bonus + sales
    }
    /// Takes what is in the till and starts counting again. Returns the amount without adding it to the purse.
    private func settle(now: Date) -> Int {
        let paid = shopPending(now: now)
        let time = Int(now.timeIntervalSince1970)
        if tillSince > 0 { tillSince = time }
        // The cashier keeps any part of a wait already under way.
        if shopStaff[0], ordersSince > 0 { ordersSince = time - min(orderGap - 1, max(0, time - ordersSince) % orderGap) }
        return paid
    }
    @discardableResult func collectShop(now: Date = Date()) -> Int {
        let paid = min(settle(now: now), Int.max - coins)
        guard paid > 0 else { return 0 }
        coins += min(paid, Int.max - coins)
        noteTill()
        return paid
    }
    /// Counts an emptied till, for the daily task.
    func noteTill() { var values = daily; values["till"] = 1; daily = values }
    /// A customer turns up every 20 minutes (12 with a greeter); up to 3 wait in line. With a cashier nobody waits.
    func ordersWaiting(now: Date = Date()) -> Int {
        guard shopRate > 0, ordersSince > 0, !shopStaff[0] else { return 0 }
        return min(3, max(0, (Int(now.timeIntervalSince1970) - ordersSince) / orderGap))
    }
    /// Serving a customer pays a quarter of an hour's income, at least 3 coins.
    var orderPay: Int { max(3, min(8, ArcadeEconomy.passiveRate(shopRate, stars: shopStars) / 4)) + investmentYield / 12 }
    @discardableResult func serveOrder(now: Date = Date()) -> Int {
        let waiting = ordersWaiting(now: now)
        guard waiting > 0 else { return 0 }
        ordersSince = waiting == 3 ? Int(now.timeIntervalSince1970) - 2 * orderGap : ordersSince + orderGap
        let paid = min(orderPay, Int.max - coins)
        coins += paid
        return paid
    }
    /// The cheapest next station level the purse cannot pay for yet: which one, and how many coins short.
    func nextGoal() -> (index: Int, short: Int)? {
        Self.stations.indices.compactMap { index in stationCost(index).map { (index: index, short: $0 - coins) } }
            .filter { $0.short > 0 }.min { $0.short < $1.short }
    }

    /// `logs`: today's toilet, walk and water counts.
    func taskProgress(_ index: Int, logs: [Int]) -> Int {
        func log(_ k: Int) -> Int { logs.indices.contains(k) ? logs[k] : 0 }
        switch Self.tasks[index].kind {
        case "water": return log(2)
        case "walk": return log(1)
        case "toilet": return log(0)
        case "play": return daily["games"] ?? 0
        case "feed": return daily["fed"] ?? 0
        case "fish": return daily["fish"] ?? 0
        case "till": return daily["till"] ?? 0
        default: return daily["won"] ?? 0
        }
    }
    func taskClaimed(_ index: Int) -> Bool { daily["task\(index)"] == 1 }
    var allTasksClaimed: Bool { daily["taskAll"] == 1 }
    func taskReady(_ index: Int, logs: [Int]) -> Bool {
        todayTasks.contains(index) && !taskClaimed(index) && taskProgress(index, logs: logs) >= Self.tasks[index].goal
    }
    var allTasksReady: Bool { !allTasksClaimed && todayTasks.allSatisfy { taskClaimed($0) } }
    /// Something is waiting to be collected.
    func giftWaiting(logs: [Int]) -> Bool {
        eventChestReady || eventMissions.indices.contains { eventReady($0) } || checkInReady || ordersWaiting() == 3 || Self.badges.contains { badgeReady($0.id) }
    }

    // MARK: Daily check-in

    /// Days in a row the owner has checked in.
    var streak: Int { d.integer(forKey: "game.streak") }
    private var lastCheckIn: String? { d.string(forKey: "game.checkIn") }
    var checkInReady: Bool { lastCheckIn != today() }
    /// The day before a "yyyy-MM-dd" day.
    static func dayBefore(_ day: String) -> String? {
        let format = DateFormatter(); format.locale = Locale(identifier: "en_US_POSIX"); format.timeZone = TimeZone(identifier: "UTC"); format.dateFormat = "yyyy-MM-dd"
        return format.date(from: day).map { format.string(from: $0.addingTimeInterval(-86400)) }
    }
    /// The streak a check-in today would reach.
    var nextStreak: Int { lastCheckIn != nil && lastCheckIn == Self.dayBefore(today()) ? streak + 1 : 1 }
    /// 1 coin on day 1, rising to 5; every seventh day adds 5 coins and 1 energy.
    static func checkInCoins(day: Int) -> Int { min(5, max(1, day)) + (day > 0 && day % 7 == 0 ? 5 : 0) }
    @discardableResult func claimCheckIn() -> Int {
        guard checkInReady else { return 0 }
        let day = nextStreak, paid = Self.checkInCoins(day: day)
        d.set(day, forKey: "game.streak"); d.set(today(), forKey: "game.checkIn")
        var values = daily; values["energy"] = min(Self.energyCap, (values["energy"] ?? startEnergy) + Self.checkInEnergy(day: day)); daily = values
        return creditCoins(paid)
    }

    // MARK: Badges

    static let badges = [Badge(id: "fish", icon: "🐟", name: "First catch", need: "Catch a fish", coins: 5),
                         Badge(id: "whale", icon: "🐳", name: "Whale!", need: "Catch a whale", coins: 30),
                         Badge(id: "net", icon: "🎣", name: "Full net", need: "Catch all 8 kinds of fish", coins: 40),
                         Badge(id: "mine", icon: "⛏️", name: "Gold rush", need: "Dig up 20 coins in one go", coins: 15),
                         Badge(id: "snake", icon: "🐍", name: "Long snake", need: "Eat 15 bites in one Snake game", coins: 15),
                         Badge(id: "match", icon: "🃏", name: "Memory", need: "Finish Match in 10 tries or fewer", coins: 15),
                         Badge(id: "sudoku", icon: "🧩", name: "Solver", need: "Solve 5 patch puzzles", coins: 15),
                         Badge(id: "gomoku", icon: "⚫", name: "Strategist", need: "Win 3 Gomoku games", coins: 20),
                         Badge(id: "grab", icon: "🧺", name: "Quick paws", need: "Grab 20 treats in one game", coins: 15),
                         Badge(id: "2048", icon: "🔢", name: "2048!", need: "Make the 2048 tile", coins: 50),
                         Badge(id: "level", icon: "⭐️", name: "Grown up", need: "Reach pet level 5", coins: 25),
                         Badge(id: "streak", icon: "🔥", name: "Regular", need: "Check in 7 days in a row", coins: 30)]
    private var claimedBadges: [String] { d.stringArray(forKey: "game.badges") ?? [] }
    func badgeClaimed(_ id: String) -> Bool { claimedBadges.contains(id) }
    func badgeEarned(_ id: String) -> Bool {
        let kinds = Fishing.all.filter { $0.coins > 0 }
        switch id {
        case "fish": return kinds.contains { (fish[$0.icon] ?? 0) > 0 }
        case "whale": return (fish["🐳"] ?? 0) > 0
        case "net": return kinds.allSatisfy { (fish[$0.icon] ?? 0) > 0 }
        case "mine": return record("mine") >= 20
        case "snake": return record("snake") >= 15
        case "match": return (1...10).contains(record("match"))
        case "sudoku": return record("sudoku") >= 5
        case "gomoku": return record("gomokuWon") >= 3
        case "grab": return record("grab") >= 20
        case "2048": return bestTile >= 2048
        case "level": return level >= 5
        case "streak": return streak >= 7
        default: return false
        }
    }
    /// How far along a counted badge is, such as (3, 5). Nil for badges that are simply done or not.
    func badgeProgress(_ id: String) -> (have: Int, need: Int)? {
        switch id {
        case "net": return (Fishing.all.filter { $0.coins > 0 && (fish[$0.icon] ?? 0) > 0 }.count, 8)
        case "mine": return (min(20, record("mine")), 20)
        case "snake": return (min(15, record("snake")), 15)
        case "sudoku": return (min(5, record("sudoku")), 5)
        case "gomoku": return (min(3, record("gomokuWon")), 3)
        case "grab": return (min(20, record("grab")), 20)
        case "level": return (min(5, level), 5)
        case "streak": return (min(7, streak), 7)
        default: return nil
        }
    }
    func badgeReady(_ id: String) -> Bool { badgeEarned(id) && !badgeClaimed(id) }
    @discardableResult func claimBadge(_ id: String) -> Int {
        guard badgeReady(id), let badge = Self.badges.first(where: { $0.id == id }) else { return 0 }
        d.set(claimedBadges + [id], forKey: "game.badges")
        return creditCoins(badge.coins)
    }
    /// Collects a finished task. Returns the coins paid.
    @discardableResult func claimTask(_ index: Int, logs: [Int]) -> Int {
        guard taskReady(index, logs: logs) else { return 0 }
        var values = daily; values["task\(index)"] = 1; values["energy"] = min(Self.energyCap, (values["energy"] ?? startEnergy) + Self.taskEnergy); daily = values
        return creditCoins(Self.tasks[index].coins)
    }
    /// All four done: 6 coins and 1 energy.
    @discardableResult func claimAllTasks() -> Int {
        guard allTasksReady else { return 0 }
        var values = daily; values["taskAll"] = 1; values["energy"] = min(Self.energyCap, (values["energy"] ?? startEnergy) + Self.allTasksEnergy); daily = values
        return creditCoins(Self.allTasksCoins)
    }

    /// Personal records, such as the longest snake.
    func record(_ name: String) -> Int { d.integer(forKey: "game.record.\(name)") }
    func setRecord(_ name: String, _ value: Int) { d.set(value, forKey: "game.record.\(name)") }

    /// Puzzle records are saved only for completed boards. The two free games never pay coins or energy.
    @discardableResult func recordLanternSolve(_ round: LanternFlip) -> Bool {
        guard round.solved, round.moves > 0 else { return false }
        return improvePuzzleRecord(round.recordKey, moves: round.moves)
    }

    @discardableResult func recordCourierSolve(_ round: CourierTrail) -> Bool {
        guard round.solved, round.moves > 0 else { return false }
        return improvePuzzleRecord(round.recordKey, moves: round.moves)
    }

    private func improvePuzzleRecord(_ key: String, moves: Int) -> Bool {
        let best = record(key)
        guard best <= 0 || moves < best else { return false }
        setRecord(key, moves)
        return true
    }

    /// Record a completed cafe shift, including practice, without changing coins or energy.
    @discardableResult func recordCafeShift(_ shift: CafeRush) -> Bool {
        guard shift.over, shift.served > 0 else { return false }
        let orders = record(shift.mode.ordersRecord), combo = record(shift.mode.comboRecord)
        let improved = shift.served > orders || shift.bestCombo > combo
        if shift.served > orders { setRecord(shift.mode.ordersRecord, shift.served) }
        if shift.bestCombo > combo { setRecord(shift.mode.comboRecord, shift.bestCombo) }
        return improved
    }
    /// The next 2048 tile that pays in this game, and what it pays before any bonus.
    func nextTilePay(top: Int) -> (tile: Int, coins: Int)? {
        Self.tilePay.first { $0.0 > max(top, boardPaid) }.map { (tile: $0.0, coins: $0.1) }
    }
    /// Highest tile already paid for in the 2048 game on the board.
    var boardPaid: Int {
        get { d.integer(forKey: "game.boardPaid") }
        set { d.set(newValue, forKey: "game.boardPaid") }
    }
    static let tilePay = [(512, 3), (1024, 8), (2048, 25)]
    static let daily2048CoinLimit = 500
    var remaining2048Coins: Int { max(0, Self.daily2048CoinLimit - (daily["2048Coins"] ?? 0)) }
    /// Every 2048 game pays when it first reaches 512, 1024 and 2048. Returns the coins paid, with the bonus of a full pet.
    func gameTile(_ tile: Int, now: Date = Date()) -> Int {
        let due = Self.tilePay.filter { $0.0 <= tile && $0.0 > boardPaid }.reduce(0) { $0 + $1.1 }
        guard due > 0 else { return 0 }
        boardPaid = tile
        let paid = min(remaining2048Coins, arcadePay(due, now: now), Int.max - coins)
        guard paid > 0 else { return 0 }
        var values = daily
        values["2048Coins"] = (values["2048Coins"] ?? 0) + paid
        daily = values
        coins += paid
        recordGameFinish(baseCoins: due)
        return paid
    }
    static func reward(forTile tile: Int) -> Int { [128: 3, 256: 5, 512: 8, 1024: 12][tile] ?? (tile >= 2048 ? 20 : 0) }
    /// Pays once each time 2048 reaches a new highest tile. Returns the coins paid.
    func tileReached(_ tile: Int) -> Int {
        guard tile > bestTile else { return 0 }
        bestTile = tile
        return creditCoins(Self.reward(forTile: tile))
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
    var level: Int { PetCare.level(xp: xp) }
    var careJournal: CareJournal {
        let saved = d.dictionary(forKey: "game.careJournal") ?? [:]
        return CareJournal(lastDay: saved["lastDay"] as? String, total: max(0, saved["total"] as? Int ?? 0),
                           streak: max(0, saved["streak"] as? Int ?? 0), best: max(0, saved["best"] as? Int ?? 0))
    }
    var canBrushPet: Bool { careJournal.canBrush(day: today()) }
    @discardableResult func brushPet() -> Bool {
        var journal = careJournal
        guard journal.brush(day: today()), let last = journal.lastDay else { return false }
        d.set(["lastDay": last, "total": journal.total, "streak": journal.streak, "best": journal.best] as [String: Any], forKey: "game.careJournal")
        onChange?()
        return true
    }
    var careStreak: Int { careJournal.currentStreak(day: today()) }
    /// A larger daily pool, plus permanent pet-level bonuses.
    var startEnergy: Int { 10 + PetCare.perk(level: level) }
    var energyRegenLimit: Int { 12 + PetCare.perk(level: level) }
    static let energyCap = 30
    static let dailyFeedingLimit = 5
    static let dailyFeedingEnergyLimit = 40
    var feedingsToday: Int { min(Self.dailyFeedingLimit, max(0, daily["feedingCount"] ?? (daily["fed"] ?? 0))) }
    var feedingEnergyToday: Int { min(Self.dailyFeedingEnergyLimit, max(0, daily["feedingEnergy"] ?? 0)) }

    /// Feeding energy may exceed the ordinary pool cap; excess is stored as bonus energy.
    func feedingEnergyReward(_ index: Int) -> Int {
        guard PetCare.snacks.indices.contains(index), feedingsToday < Self.dailyFeedingLimit else { return 0 }
        return max(0, min(PetCare.snacks[index].energy, Self.dailyFeedingEnergyLimit - feedingEnergyToday))
    }
    static let regenInterval = 600
    static let fortuneEnergy = 2
    static let taskEnergy = 1
    static let allTasksEnergy = 3
    static func checkInEnergy(day: Int) -> Int { day % 7 == 0 ? 5 : 3 }

    /// Restore energy from elapsed real time; a fed pet recharges twice as fast.
    /// Other sources can exceed the natural recharge limit and are never removed by it.
    @discardableResult func regenerateEnergy(now: Date = Date()) -> Int {
        var values = daily
        let current = values["energy"] ?? startEnergy
        let time = Int(now.timeIntervalSince1970)
        let anchor = values["regenAt"] ?? 0
        if current >= energyRegenLimit {
            if anchor != 0 { values["regenAt"] = 0; daily = values }
            return 0
        }
        guard anchor > 0, time >= anchor else {
            values["regenAt"] = time; daily = values; return 0
        }
        let elapsed = time - anchor
        let fedSpan = min(elapsed, max(0, fedUntil - anchor))
        let credit = elapsed + fedSpan
        let gain = min(energyRegenLimit - current, credit / Self.regenInterval)
        guard gain > 0 else { return 0 }
        let used = gain * Self.regenInterval
        let consumed = used <= 2 * fedSpan ? used / 2 : used - fedSpan
        values["regenAt"] = current + gain >= energyRegenLimit ? 0 : anchor + consumed
        values["energy"] = min(Self.energyCap, current + gain)
        daily = values; onChange?()
        return gain
    }
    func nextEnergySeconds(now: Date = Date()) -> Int? {
        guard regularEnergy < energyRegenLimit else { return nil }
        let time = Int(now.timeIntervalSince1970)
        let savedAnchor = daily["regenAt"] ?? 0
        let anchor = savedAnchor > 0 ? savedAnchor : time
        let elapsed = max(0, time - anchor)
        let credit = elapsed + min(elapsed, max(0, fedUntil - anchor))
        let needed = max(0, Self.regenInterval - credit)
        let fedRemaining = max(0, fedUntil - time)
        return needed <= 2 * fedRemaining ? (needed + 1) / 2 : needed - fedRemaining
    }
    /// Spend one point after applying any due natural recovery.
    @discardableResult func consumeEnergy(now: Date = Date()) -> Bool {
        regenerateEnergy(now: now)
        var values = daily
        guard deductEnergy(1, values: &values, now: now) else { return false }
        daily = values; onChange?(); return true
    }

    /// Spend today's ordinary energy first, then the persistent bonus energy balance.
    private func deductEnergy(_ cost: Int, values: inout [String: Int], now: Date) -> Bool {
        let regular = min(Self.energyCap, max(0, values["energy"] ?? startEnergy))
        guard regular + updateBonusEnergy >= cost else { return false }
        let spent = min(regular, cost)
        values["energy"] = regular - spent
        if cost > spent {
            var state = updateEnergyState
            state["balance"] = updateBonusEnergy - (cost - spent)
            updateEnergyState = state
        }
        if values["energy"]! < energyRegenLimit && (values["regenAt"] ?? 0) == 0 {
            values["regenAt"] = Int(now.timeIntervalSince1970)
        }
        return true
    }
    /// Reward actual success, not starting and immediately quitting a game.
    /// Two qualifying rounds or 2048 milestones earn one energy, up to six daily.
    @discardableResult func recordGameFinish(baseCoins: Int) -> Int {
        guard baseCoins >= 3 else { return 0 }
        var values = daily
        let count = min(12, (values["rewardRounds"] ?? 0) + 1)
        guard count > (values["rewardRounds"] ?? 0) else { return 0 }
        values["rewardRounds"] = count
        let gain = count % 2 == 0 ? 1 : 0
        values["energy"] = min(Self.energyCap, (values["energy"] ?? startEnergy) + gain)
        daily = values
        if gain > 0 { onChange?() }
        return gain
    }
    var earnedGameEnergy: Int { (daily["rewardRounds"] ?? 0) / 2 }

    /// The pet stays full until this moment (seconds since 1970).
    private var fedUntil: Int {
        get { d.integer(forKey: "game.fedUntil") }
        set { d.set(newValue, forKey: "game.fedUntil") }
    }
    /// Seconds of fullness left; 0 means hungry.
    func fullSeconds(now: Date = Date()) -> Int { max(0, fedUntil - Int(now.timeIntervalSince1970)) }
    func isFull(now: Date = Date()) -> Bool { fullSeconds(now: now) > 0 }
    /// Coins after the bonus a full pet brings.
    func withBonus(_ coins: Int, now: Date = Date()) -> Int { isFull(now: now) ? PetCare.boost(coins) : coins }
    /// What the basket sells for right now.
    func sellValue(now: Date = Date()) -> Int { arcadePay(basketValue, now: now) }

    /// Saved bonus energy (including old update gifts and feeding overflow) survives midnight and the ordinary cap.
    private var updateEnergyState: [String: Int] {
        get { d.dictionary(forKey: "game.updateEnergy") as? [String: Int] ?? [:] }
        set { d.set(newValue, forKey: "game.updateEnergy") }
    }
    var updateBonusEnergy: Int { max(0, updateEnergyState["balance"] ?? 0) }
    private var regularEnergy: Int { min(Self.energyCap, max(0, daily["energy"] ?? startEnergy)) }

    enum V7Choice: String { case keep, restart }
    static let v7KeepGift = 88_000_000_000_000
    static let v7RestartGift = 188_000_000_000_000
    var v7Choice: V7Choice? { d.string(forKey: "game.v7.choice").flatMap(V7Choice.init(rawValue:)) }
    /// One irreversible choice per installation. A restart clears game progress only,
    /// keeping app settings, activity/payroll records, reminders and old gift receipts.
    @discardableResult func claimV7WelcomeGift(_ choice: V7Choice) -> Int {
        guard v7Choice == nil, !d.bool(forKey: "game.updateCoinGift.7.0.0") else { return 0 }
        d.set(choice.rawValue, forKey: "game.v7.choice")
        if choice == .restart {
            let previousBuild = updateEnergyState["build"] ?? 0
            let keepKeys: Set<String> = ["game.v7.choice", "game.economy.v2", "game.economy.v7", "game.basketMigrated"]
            for key in d.dictionaryRepresentation().keys where key.hasPrefix("game.") && !key.hasPrefix("game.updateCoinGift.") && !keepKeys.contains(key) {
                d.removeObject(forKey: key)
            }
            updateEnergyState = ["build": previousBuild, "balance": 0]
            d.set(Self.v7RestartGift, forKey: "game.coins")
            d.set(true, forKey: "game.updateCoinGift.7.0.0")
            onChange?()
            return Self.v7RestartGift
        }
        return grantUpdateCoinGift(version: "7.0.0", amount: Self.v7KeepGift, existingInstall: true)
    }

    /// A versioned one-time coin gift for people updating an existing installation.
    @discardableResult func grantUpdateCoinGift(version: String, amount: Int, existingInstall: Bool) -> Int {
        let key = "game.updateCoinGift.\(version)"
        guard existingInstall, amount > 0, !d.bool(forKey: key) else { return 0 }
        d.set(true, forKey: key)
        let current = coins
        let (balance, overflow) = current.addingReportingOverflow(amount)
        let granted = overflow ? max(0, Int.max - max(0, current)) : amount
        d.set(overflow ? Int.max : balance, forKey: "game.coins")
        if granted > 0 { onChange?() }
        return granted
    }

    /// Record the latest build without awarding energy. Previously saved bonus energy is untouched.
    func recordUpdateBuild(_ build: Int) {
        var state = updateEnergyState
        guard build > (state["build"] ?? 0) else { return }
        state["build"] = build
        updateEnergyState = state
    }

    /// Total spendable energy: ordinary daily energy plus saved bonus energy.
    var energy: Int {
        get { regularEnergy + updateBonusEnergy }
        set {
            let total = max(0, newValue)
            var state = updateEnergyState
            let bonus = min(updateBonusEnergy, total)
            if bonus != updateBonusEnergy { state["balance"] = bonus; updateEnergyState = state }
            var values = daily
            values["energy"] = min(Self.energyCap, total - bonus)
            daily = values; onChange?()
        }
    }
    /// Fish caught but not sold yet.
    var basket: [String: Int] {
        get { d.dictionary(forKey: "game.basket") as? [String: Int] ?? [:] }
        set { d.set(newValue, forKey: "game.basket") }
    }
    /// Coins taken off the basket for fish caught without energy.
    private var basketDiscount: Int {
        get { d.integer(forKey: "game.basketDiscount") }
        set { d.set(newValue, forKey: "game.basketDiscount") }
    }
    var basketValue: Int {
        var total = 0
        for fish in Fishing.all {
            let count = max(0, basket[fish.icon] ?? 0)
            let (value, overflow) = fish.coins.multipliedReportingOverflow(by: count)
            total += min(overflow ? Int.max : value, Int.max - total)
        }
        return total - min(total, max(0, basketDiscount))
    }
    var earnedToday: Int { daily["earned"] ?? 0 }
    var fortune: Int? { daily["fortune"] }

    /// Seconds between energy from logging, whichever activity is logged.
    static let cooldown = 30 * 60

    /// Seconds until logging can earn again; 0 when it can. One clock for all three activities.
    func wait(for index: Int, now: Date = Date()) -> Int {
        max(0, (daily["last"] ?? 0) + Self.cooldown - Int(now.timeIntervalSince1970))
    }

    /// A logged toilet break, walk or water earns 1 energy, but only once every 30 minutes
    /// in total and 15 times a day, so extra clicks earn nothing. Coins come from playing.
    @discardableResult func recordActivity(_ index: Int, now: Date = Date()) -> Bool {
        var values = daily
        let earned = values["earned"] ?? 0
        guard earned < 15, wait(for: index, now: now) == 0 else {
            values["paid\(index)"] = 0; daily = values
            return false
        }
        values["earned"] = earned + 1
        let earnedEnergy = (values["energy"] ?? startEnergy) < Self.energyCap
        values["energy"] = min(Self.energyCap, (values["energy"] ?? startEnergy) + 1)
        values["last"] = Int(now.timeIntervalSince1970)
        values["paid\(index)"] = earnedEnergy ? 1 : 0
        daily = values
        onChange?()
        return true
    }

    /// Taking a log back also takes back the energy it earned.
    func undoActivity(_ index: Int) {
        var values = daily
        guard values["paid\(index)"] == 1 else { return }
        values["paid\(index)"] = 0; values["last"] = 0
        values["earned"] = max(0, (values["earned"] ?? 1) - 1)
        values["energy"] = max(0, (values["energy"] ?? startEnergy + 1) - 1)
        daily = values
        onChange?()
    }

    /// A snack gives XP and keeps the pet full for some hours, up to 48 hours ahead.
    func feed(_ index: Int, now: Date = Date()) -> Bool {
        guard PetCare.snacks.indices.contains(index) else { return false }
        let snack = PetCare.snacks[index]
        guard feedingsToday < Self.dailyFeedingLimit, coins >= snack.cost else { return false }
        regenerateEnergy(now: now)
        let reward = feedingEnergyReward(index)
        let time = Int(now.timeIntervalSince1970)
        fedUntil = min(time + 48 * 3600, max(fedUntil, time) + snack.hours * 3600)
        var values = daily
        values["feedingCount"] = feedingsToday + 1
        values["feedingEnergy"] = feedingEnergyToday + reward
        values["fed"] = 1
        let regular = min(Self.energyCap, max(0, values["energy"] ?? startEnergy))
        let regularReward = min(reward, Self.energyCap - regular)
        values["energy"] = regular + regularReward
        let bonusReward = reward - regularReward
        if bonusReward > 0 {
            var state = updateEnergyState
            state["balance"] = updateBonusEnergy + bonusReward
            updateEnergyState = state
        }
        // Do not apply the new fed multiplier retroactively to time before feeding.
        values["regenAt"] = values["energy"]! >= energyRegenLimit ? 0 : time
        daily = values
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

    /// A catch goes into the collection and the basket. It pays only when sold.
    /// `half`: caught without energy, so it sells for half, rounded down.
    func catchFish(_ caught: Fish, half: Bool = false) {
        var all = fish; all[caught.icon, default: 0] += 1; fish = all
        var unsold = basket; unsold[caught.icon, default: 0] += 1; basket = unsold
        if caught.coins > 0 { var values = daily; values["fish"] = (values["fish"] ?? 0) + 1; daily = values }
        if half { basketDiscount += caught.coins - caught.coins / 2 }
    }

    /// Sells everything in the basket. Returns the coins paid.
    @discardableResult func sellFish(now: Date = Date()) -> Int {
        let paid = sellValue(now: now)
        basket = [:]; basketDiscount = 0
        return creditCoins(paid)
    }

    /// Keep the last thirty draws across days; old saved indices stay valid.
    var fortuneHistory: [Int] { d.array(forKey: "game.fortuneHistory") as? [Int] ?? [] }
    func drawDailyFortune(_ roll: (Int) -> Int) -> Int {
        if let drawn = fortune { return drawn }
        let available = Fortune.lines.indices.filter { !fortuneHistory.contains($0) }
        return drawFortune(available.isEmpty ? roll(Fortune.lines.count) : available[roll(available.count)])
    }
    func drawFortune(_ roll: Int) -> Int {
        if let drawn = fortune { return drawn }
        let index = Fortune.lines.indices.contains(roll) ? roll : 0
        d.set(Array((fortuneHistory + [index]).suffix(30)), forKey: "game.fortuneHistory")
        var values = daily; values["fortune"] = index
        values["energy"] = min(Self.energyCap, (values["energy"] ?? startEnergy) + Self.fortuneEnergy)
        daily = values; onChange?()
        return index
    }
}
