import Foundation

let iso = ISO8601DateFormatter()
var calendar = Calendar(identifier: .gregorian)
calendar.timeZone = TimeZone(identifier: "America/New_York")!
var checks = 0

// An hourly rate of 36 makes one second worth 0.01 currency units.
func check(_ stamp: String, _ start: Int, _ end: Int, _ worked: Double, _ left: Int, _ status: String,
           fraction: Double = 0) {
    let now = iso.date(from: stamp)!.addingTimeInterval(fraction)
    let value = Shift.snapshot(now: now, start: start, end: end, rate: 36, calendar: calendar)
    precondition(abs(value.earnings - worked * 0.01) < 0.000001 && value.seconds == left && value.status == status,
                 "\(stamp): expected \(worked * 0.01), \(left), \(status); got \(value)")
    checks += 1
}

let hour = 3600
check("2026-01-12T08:00:00-05:00", 540, 1020, 0, 9 * hour, "Before shift")
check("2026-01-12T09:00:00-05:00", 540, 1020, 0, 8 * hour, "On shift")
check("2026-01-12T16:59:59-05:00", 540, 1020, 28799.5, 1, "On shift", fraction: 0.5)
check("2026-01-12T17:00:00-05:00", 540, 1020, 28800, 0, "Shift ended")
check("2026-01-12T23:59:00-05:00", 540, 1020, 28800, 0, "Shift ended")

check("2026-01-12T00:00:00-05:00", 1320, 360, 0, 6 * hour, "On shift")
check("2026-01-12T05:00:00-05:00", 1320, 360, 18000, hour, "On shift")
check("2026-01-12T06:00:00-05:00", 1320, 360, 21600, 24 * hour, "Before shift")
check("2026-01-12T22:00:00-05:00", 1320, 360, 21600, 8 * hour, "On shift")
check("2026-01-12T23:00:00-05:00", 1320, 360, 25200, 7 * hour, "On shift")
check("2026-01-12T00:00:00-05:00", 1320, 0, 0, 24 * hour, "Before shift")

// The spring 02:00 hour is missing. The autumn 01:00 hour occurs twice.
check("2026-03-08T04:00:00-04:00", 60, 240, 7200, 0, "Shift ended")
check("2026-03-08T03:00:00-04:00", 150, 240, 0, hour, "On shift")
check("2026-03-07T22:00:00-05:00", 1320, 360, 21600, 7 * hour, "On shift")
check("2026-03-08T05:00:00-04:00", 1320, 360, 14400, hour, "On shift")
check("2026-11-01T01:30:00-05:00", 90, 180, 3600, 5400, "On shift")
check("2026-11-01T06:00:00-05:00", 1320, 360, 25200, 24 * hour, "Before shift")
print("Passed \(checks) shift snapshots.")
