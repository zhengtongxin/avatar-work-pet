import Foundation

struct PayrollConfig {
    let monthlySalary: Double
    let start, end: Int
    let lunchEnabled: Bool
    let lunchStart, lunchEnd: Int

    var isValid: Bool {
        monthlySalary.isFinite && monthlySalary > 0 && monthlySalary <= 1_000_000_000 &&
        start >= 0 && start < end && end < 1440 && (!lunchEnabled ||
        (start <= lunchStart && lunchStart < lunchEnd && lunchEnd <= end && lunchEnd - lunchStart < end - start))
    }
}

struct PayrollSnapshot {
    let earned: Double, remaining: Int, status: String, progress: Double
    let hourly: Double, perSecond: Double, workdays: Int, nextHoliday: String

    func secondsToEarn(_ price: Double) -> Double? {
        guard price.isFinite, price >= 0, perSecond > 0 else { return nil }
        let seconds = price / perSecond
        return seconds.isFinite ? seconds : nil
    }
}

enum Payroll {
    /// Accepts amounts as people type them: 4800, 4,800.50, S$4,800.
    static func amount(_ text: String) -> Double? {
        var t = text.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        for prefix in ["S$", "SGD", "$"] where t.hasPrefix(prefix) { t = String(t.dropFirst(prefix.count)); break }
        t = t.trimmingCharacters(in: .whitespaces)
        guard t.range(of: #"^([0-9]+|[0-9]{1,3}(,[0-9]{3})+)(\.[0-9]*)?$"#, options: .regularExpression) != nil else { return nil }
        return Double(t.replacingOccurrences(of: ",", with: ""))
    }

    private static let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian); c.locale = Locale(identifier: "en_US_POSIX"); c.timeZone = TimeZone(identifier: "Asia/Singapore")!; return c
    }()

    static func snapshot(_ c: PayrollConfig, now: Date = Date()) -> PayrollSnapshot {
        precondition(c.isValid)
        let cal = calendar, date = cal.dateComponents([.year, .month, .day, .weekday], from: now)
        let y = date.year!, m = date.month!
        let firstWeekday = cal.component(.weekday, from: cal.date(from: DateComponents(year: y, month: m, day: 1))!)
        let days = cal.range(of: .day, in: .month, for: now)!.filter { d in
            let weekday = (firstWeekday - 1 + d - 1) % 7 + 1
            return (2...6).contains(weekday) && !SGHolidays.isHoliday(year: y, month: m, day: d)
        }.count
        let shiftStart = Double(c.start * 60), shiftEnd = Double(c.end * 60)
        let lunch = c.lunchEnabled ? Double((c.lunchEnd - c.lunchStart) * 60) : 0
        let duration = shiftEnd - shiftStart - lunch
        let rate = c.monthlySalary / Double(days) / duration
        let seconds = now.timeIntervalSince(cal.startOfDay(for: now))
        let holiday = SGHolidays.isHoliday(now), off = holiday || !(2...6).contains(date.weekday!)
        let elapsed = min(duration, max(0, min(seconds, shiftEnd) - shiftStart - (c.lunchEnabled ? min(lunch, max(0, seconds - Double(c.lunchStart * 60))) : 0)))
        let worked = off ? 0 : elapsed
        let status: String
        if holiday { status = "Public holiday" } else if off { status = "Weekend" } else if seconds < shiftStart { status = "Before shift" } else if seconds >= shiftEnd { status = "Shift ended" } else if c.lunchEnabled && seconds >= Double(c.lunchStart * 60) && seconds < Double(c.lunchEnd * 60) { status = "Unpaid lunch" } else { status = "On shift" }
        let upcoming = SGHolidays.nextHoliday(onOrAfter: now).map { h in
            let md = cal.dateComponents([.day, .month, .year], from: h.date)
            return "\(h.name) · \(md.day!) \(cal.shortMonthSymbols[md.month! - 1]) \(md.year!)"
        } ?? "No upcoming holiday in bundled calendar (2025–2027)"
        return PayrollSnapshot(earned: worked * rate, remaining: off ? 0 : Int(ceil(max(0, shiftEnd - seconds))), status: status, progress: worked / duration, hourly: rate * 3600, perSecond: rate, workdays: days, nextHoliday: upcoming)
    }
}
