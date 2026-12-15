import Foundation

struct Shift {
    /// Start/end are distinct local minutes in 0..<1440. Rate is per elapsed hour.
    static func snapshot(now: Date, start: Int, end: Int, rate: Double, calendar: Calendar = .current)
        -> (earnings: Double, seconds: Int, status: String) {
        precondition((0..<1440).contains(start) && (0..<1440).contains(end) && start != end)
        let today = calendar.startOfDay(for: now)
        // Choose the first occurrence in a repeated hour; advance a nonexistent
        // time to the first valid instant after the clock change.
        func boundary(_ minute: Int, on day: Date) -> Date {
            if minute == 0 { return day }
            return calendar.date(bySettingHour: minute / 60, minute: minute % 60, second: 0,
                                 of: day, matchingPolicy: .nextTime, repeatedTimePolicy: .first)!
        }
        let begin = boundary(start, on: today)
        let finish = boundary(end, on: today)
        func remaining(_ target: Date) -> Int { Int(ceil(max(0, target.timeIntervalSince(now)))) }
        func elapsed(_ from: Date, _ until: Date) -> Double {
            max(0, min(now, until).timeIntervalSince(from))
        }
        if start < end {
            let earnings = elapsed(begin, finish) * rate / 3600
            let status = now < begin ? "Before shift" : now < finish ? "On shift" : "Shift ended"
            return (earnings, remaining(finish), status)
        }
        // Overnight shifts contribute two disjoint portions to today's pay.
        let secondsWorked = elapsed(today, finish) + max(0, now.timeIntervalSince(begin))
        let earnings = secondsWorked * rate / 3600
        if now < finish { return (earnings, remaining(finish), "On shift") }
        let tomorrow = calendar.dateInterval(of: .day, for: now)!.end
        return (earnings, remaining(boundary(end, on: tomorrow)), now < begin ? "Before shift" : "On shift")
    }
}
