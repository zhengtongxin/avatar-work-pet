import Foundation

struct ActivityLog {
    private let defaults: UserDefaults
    private static let categoryCount = 3
    private static let limit = 9999

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func counts(on date: Date = Date()) -> [Int] {
        read(key(for: date))
    }

    func record(_ index: Int, on date: Date = Date()) {
        change(index, by: 1, on: date)
    }

    func undo(_ index: Int, on date: Date = Date()) {
        change(index, by: -1, on: date)
    }

    private func change(_ index: Int, by delta: Int, on date: Date) {
        guard (0..<Self.categoryCount).contains(index) else { return }
        let day = key(for: date)
        var counts = read(day)
        let next = counts[index] + delta
        guard (0...Self.limit).contains(next) else { return }
        counts[index] = next
        defaults.set(counts, forKey: day)
    }

    private func read(_ key: String) -> [Int] {
        guard let saved = defaults.array(forKey: key) as? [Int],
              saved.count == Self.categoryCount else {
            return Array(repeating: 0, count: Self.categoryCount)
        }
        return saved.map { min(Self.limit, max(0, $0)) }
    }

    // Stable civil-date keys even if the user's display calendar changes.
    private func key(for date: Date) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        let day = calendar.dateComponents([.era, .year, .month, .day], from: date)
        return "activityLog.v1.\(day.era!)-\(day.year!)-\(day.month!)-\(day.day!)"
    }
}
