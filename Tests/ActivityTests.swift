import Foundation

@main
enum ActivityTests {
    static func main() {
        let suite = "ActivityTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        let log = ActivityLog(defaults: defaults)

        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        let morning = calendar.date(from: DateComponents(year: 2024, month: 12, day: 31, hour: 8))!
        let evening = calendar.date(from: DateComponents(year: 2024, month: 12, day: 31, hour: 23, minute: 59, second: 59))!
        let midnight = evening.addingTimeInterval(1)

        precondition(log.counts(on: morning) == [0, 0, 0])
        for _ in 0..<7 { log.record(0, on: morning) }
        log.record(1, on: evening)
        log.record(2, on: evening)
        log.record(-1, on: evening)
        log.undo(3, on: evening)
        precondition(log.counts(on: evening) == [7, 1, 1])
        log.undo(0, on: evening)
        log.undo(2, on: evening)
        log.undo(2, on: evening)
        precondition(log.counts(on: morning) == [6, 1, 0])

        precondition(log.counts(on: midnight) == [0, 0, 0])
        log.record(2, on: midnight)
        let restored = ActivityLog(defaults: UserDefaults(suiteName: suite)!)
        precondition(restored.counts(on: evening) == [6, 1, 0])
        precondition(restored.counts(on: midnight) == [0, 0, 1])
        print("ActivityTests passed")
    }
}
