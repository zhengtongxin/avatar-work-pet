import Foundation

@main enum PayrollTests {
    static func main() {
        let c = PayrollConfig(monthlySalary: 4400, start: 540, end: 1080, lunchEnabled: true, lunchStart: 720, lunchEnd: 780)
        func at(_ iso: String) -> PayrollSnapshot { Payroll.snapshot(c, now: ISO8601DateFormatter().date(from: iso)!) }
        let before = at("2026-12-15T08:59:59+08:00"), lunch = at("2026-12-15T12:30:00+08:00"), end = at("2026-12-15T18:00:00+08:00")
        precondition(c.isValid && before.earned == 0 && before.remaining == 32401)
        precondition(lunch.workdays == 22 && lunch.status == "Unpaid lunch" && lunch.hourly == 25)
        precondition(lunch.earned == 75 && lunch.progress == 3.0/8 && lunch.remaining == 19800)
        precondition(end.earned == 200 && end.remaining == 0 && end.progress == 1)
        precondition(end.secondsToEarn(50) == 7200 && end.secondsToEarn(-1) == nil && end.secondsToEarn(.nan) == nil)
        precondition(at("2026-12-25T06:00:00Z").status == "Public holiday" && lunch.nextHoliday == "Christmas Day · 25 Dec 2026")
        precondition(at("2026-12-19T15:00:00+08:00").earned == 0)
        precondition(at("2026-08-10T15:00:00+08:00").status == "Public holiday")
        precondition(at("2026-12-14T16:01:00Z").workdays == 22)
        precondition(!PayrollConfig(monthlySalary: 1, start: 600, end: 700, lunchEnabled: true, lunchStart: 600, lunchEnd: 700).isValid)
        for (text, value) in [("4800", 4800.0), (" 4,800.50 ", 4800.5), ("S$4,800", 4800), ("SGD 1,234,567", 1234567)] { precondition(Payroll.amount(text) == value, text) }
        for text in ["", "abc", "-5", "4,80", "1e9", "nan", "4.800,50"] { precondition(Payroll.amount(text) == nil, text) }
        print("Monthly payroll, holidays, unpaid lunch and price conversion passed.")
    }
}
