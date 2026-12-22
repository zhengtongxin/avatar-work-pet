import Foundation

/// A reminder the owner set for a time of day, such as "15:00 Go for a walk".
struct Reminder: Codable, Equatable {
    enum Repeat: Int, Codable { case everyDay, weekdays, once }
    var id: String
    var hour: Int
    var minute: Int
    var text: String
    var repeats: Repeat
    /// The day ("yyyy-MM-dd") this reminder last went off, so it rings once a day.
    var lastFired: String?

    var time: String { String(format: "%02d:%02d", hour, minute) }
}

/// The owner's list of timed reminders, kept on this Mac.
final class ReminderStore {
    static let limit = 20
    /// A reminder still rings if the Mac wakes up to this many minutes late; after that it waits for the next day.
    static let grace = 10
    private let d: UserDefaults
    init(defaults: UserDefaults = .standard) { d = defaults }

    var all: [Reminder] {
        get {
            guard let data = d.data(forKey: "reminders.v1"), let list = try? JSONDecoder().decode([Reminder].self, from: data) else { return [] }
            return list.sorted { ($0.hour, $0.minute) < ($1.hour, $1.minute) }
        }
        set { d.set(try? JSONEncoder().encode(newValue), forKey: "reminders.v1") }
    }

    /// Adds a reminder. False when the text is empty, the time is not a real time, or the list is full.
    @discardableResult func add(hour: Int, minute: Int, text: String, repeats: Reminder.Repeat, id: String = UUID().uuidString) -> Bool {
        let clean = String(text.trimmingCharacters(in: .whitespacesAndNewlines).prefix(60))
        guard !clean.isEmpty, (0..<24).contains(hour), (0..<60).contains(minute), all.count < Self.limit else { return false }
        all = all + [Reminder(id: id, hour: hour, minute: minute, text: clean, repeats: repeats, lastFired: nil)]
        return true
    }

    func remove(_ id: String) { all = all.filter { $0.id != id } }

    static func day(_ date: Date, _ calendar: Calendar) -> String {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }

    /// The reminders whose time has just come. Each is marked so it rings once; a one-time reminder is then removed.
    func due(now: Date = Date(), calendar: Calendar = .current) -> [Reminder] {
        let parts = calendar.dateComponents([.hour, .minute, .weekday], from: now)
        let minutes = (parts.hour ?? 0) * 60 + (parts.minute ?? 0), today = Self.day(now, calendar)
        let weekday = (2...6).contains(parts.weekday ?? 0)
        var list = all, ringing: [Reminder] = []
        for index in list.indices {
            let item = list[index], late = minutes - (item.hour * 60 + item.minute)
            guard late >= 0, late <= Self.grace, item.lastFired != today, item.repeats != .weekdays || weekday else { continue }
            list[index].lastFired = today
            ringing.append(item)
        }
        guard !ringing.isEmpty else { return [] }
        all = list.filter { item in !(item.repeats == .once && ringing.contains { $0.id == item.id }) }
        return ringing
    }
}
