import Foundation

/// Singapore public holidays for a Monday–Friday schedule with Sunday as the rest day.
/// Source: https://www.mom.gov.sg/employment-practices/public-holidays (2025–2027; checked 15 Dec 2026).
/// Rules: https://www.mom.gov.sg/employment-practices/public-holidays-entitlement-and-pay
/// Includes the announced Sunday observances. Saturday holidays are not shifted to another date:
/// an employee's agreed day off or salary in lieu cannot be inferred from the national calendar.
enum SGHolidays {
    static let supportedYears = 2025...2027
    private static let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Asia/Singapore")!
        return c
    }()

    // YYYYMMDD keys are Gregorian civil dates, not instants in the machine's time zone.
    private static let names: [Int: String] = [
        20250101: "New Year's Day",
        20250129: "Chinese New Year",
        20250130: "Chinese New Year",
        20250331: "Hari Raya Puasa",
        20250418: "Good Friday",
        20250501: "Labour Day",
        20250503: "Polling Day",
        20250512: "Vesak Day",
        20250607: "Hari Raya Haji",
        20250809: "National Day",
        20251020: "Deepavali",
        20251225: "Christmas Day",

        20260101: "New Year's Day",
        20260217: "Chinese New Year",
        20260218: "Chinese New Year",
        20260321: "Hari Raya Puasa",
        20260403: "Good Friday",
        20260501: "Labour Day",
        20260527: "Hari Raya Haji",
        20260531: "Vesak Day",
        20260601: "Vesak Day (observed)",
        20260809: "National Day",
        20260810: "National Day (observed)",
        20261108: "Deepavali",
        20261109: "Deepavali (observed)",
        20261225: "Christmas Day",

        20270101: "New Year's Day",
        20270206: "Chinese New Year",
        20270207: "Chinese New Year",
        20270208: "Chinese New Year (observed)",
        20270310: "Hari Raya Puasa",
        20270326: "Good Friday",
        20270501: "Labour Day",
        20270517: "Hari Raya Haji",
        20270520: "Vesak Day",
        20270809: "National Day",
        20271028: "Deepavali",
        20271225: "Christmas Day"
    ]
    private static let dates = names.keys.sorted()

    static func supports(year: Int) -> Bool { supportedYears.contains(year) }

    /// Outside supportedYears, false means no holiday data, not a verified working day.
    static func isHoliday(year: Int, month: Int, day: Int) -> Bool {
        guard supports(year: year), (1...12).contains(month), (1...31).contains(day) else { return false }
        return names[year * 10_000 + month * 100 + day] != nil
    }

    private static func key(for date: Date) -> Int? {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        guard let y = c.year, supports(year: y), let m = c.month, let d = c.day else { return nil }
        return y * 10_000 + m * 100 + d
    }

    static func isHoliday(_ date: Date) -> Bool {
        guard let k = key(for: date) else { return false }
        return names[k] != nil
    }

    /// Includes today, even after midnight. Returns nil outside coverage or after the last listed date.
    static func nextHoliday(onOrAfter date: Date) -> (date: Date, name: String)? {
        guard let k = key(for: date), let next = dates.first(where: { $0 >= k }), let name = names[next],
              let midnight = calendar.date(from: DateComponents(year: next / 10_000,
                                                                month: next / 100 % 100, day: next % 100))
        else { return nil }
        return (midnight, name)
    }
}
