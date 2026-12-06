import XCTest
@testable import Habitudes

final class HabitMathTests: XCTestCase {
    private var calendar: Calendar!

    override func setUp() {
        super.setUp()
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = Locale(identifier: "fr_FR")
        calendar.firstWeekday = 2
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        self.calendar = calendar
    }

    func testSemaineCommenceLundi() {
        let sunday = day(2026, 12, 6)
        let start = HabitCalendar.startOfWeek(for: sunday, calendar: calendar)
        let parts = calendar.dateComponents([.year, .month, .day, .weekday], from: start)
        XCTAssertEqual(parts.year, 2026)
        XCTAssertEqual(parts.month, 11)
        XCTAssertEqual(parts.day, 30)
        XCTAssertEqual(parts.weekday, 2)
    }

    func testSerieQuotidienneIgnoreAujourdhuiIncomplet() {
        let today = day(2026, 12, 6)
        var counts: [Date: Int] = [:]
        for offset in 1...4 {
            counts[shift(today, -offset)] = 1
        }
        let streak = HabitMath.currentStreak(
            cadence: .daily,
            target: 1,
            counts: counts,
            today: today,
            calendar: calendar
        )
        XCTAssertEqual(streak, 4)
    }

    func testSerieQuotidienneCompteAujourdhuiSilEstTenu() {
        let today = day(2026, 12, 6)
        var counts: [Date: Int] = [today: 1]
        counts[shift(today, -1)] = 1
        let streak = HabitMath.currentStreak(
            cadence: .daily,
            target: 1,
            counts: counts,
            today: today,
            calendar: calendar
        )
        XCTAssertEqual(streak, 2)
    }

    func testRecordQuotidien() {
        let today = day(2026, 12, 6)
        var counts: [Date: Int] = [:]
        for offset in [0, 1, 3, 4, 5] {
            counts[shift(today, -offset)] = 1
        }
        XCTAssertEqual(
            HabitMath.bestStreak(cadence: .daily, target: 1, counts: counts, today: today, calendar: calendar),
            3
        )
        XCTAssertEqual(
            HabitMath.currentStreak(cadence: .daily, target: 1, counts: counts, today: today, calendar: calendar),
            2
        )
    }

    func testObjectifEau() {
        let today = day(2026, 12, 6)
        let counts = [today: 2]
        let progress = HabitMath.periodProgress(cadence: .daily, target: 6, counts: counts, on: today, calendar: calendar)
        XCTAssertEqual(progress.done, 2)
        XCTAssertEqual(progress.target, 6)
        XCTAssertFalse(HabitMath.isComplete(cadence: .daily, target: 6, counts: counts, on: today, calendar: calendar))
        XCTAssertEqual(HabitMath.ratio(cadence: .daily, target: 6, count: 2), 2.0 / 6.0, accuracy: 0.001)
    }

    func testSerieHebdomadaireLaisseLaSemaineEnCours() {
        let today = day(2026, 12, 6)
        let thisWeek = HabitCalendar.startOfWeek(for: today, calendar: calendar)
        var counts: [Date: Int] = [:]
        counts[thisWeek] = 1
        let previous = shift(thisWeek, -7)
        let before = shift(thisWeek, -14)
        for offset in [0, 2, 4] {
            counts[shift(previous, offset)] = 1
            counts[shift(before, offset)] = 1
        }
        XCTAssertEqual(
            HabitMath.currentStreak(cadence: .weekly, target: 3, counts: counts, today: today, calendar: calendar),
            2
        )
    }

    func testSemaineRateeCasseLaSerie() {
        let today = day(2026, 12, 6)
        let thisWeek = HabitCalendar.startOfWeek(for: today, calendar: calendar)
        let previous = shift(thisWeek, -7)
        var counts: [Date: Int] = [previous: 1]
        let older = shift(thisWeek, -14)
        for offset in [0, 1, 2] {
            counts[shift(older, offset)] = 1
        }
        XCTAssertEqual(
            HabitMath.currentStreak(cadence: .weekly, target: 3, counts: counts, today: today, calendar: calendar),
            0
        )
    }

    func testHeatmapAligneeSurLundi() {
        let today = day(2026, 12, 6)
        let columns = HabitMath.heatmap(
            cadence: .daily,
            target: 1,
            counts: [today: 1],
            today: today,
            weeks: 18,
            calendar: calendar
        )
        XCTAssertEqual(columns.count, 18)
        XCTAssertEqual(columns.last?.days.count, 7)
        let weekday = calendar.component(.weekday, from: columns[0].days[0].date)
        XCTAssertEqual(weekday, 2)
        XCTAssertEqual(columns.last?.days.last?.isToday, true)
        XCTAssertEqual(columns.last?.days.last?.isFuture, false)
        XCTAssertNotNil(columns.first?.monthLabel)
    }

    func testRegulariteIgnoreLaSemaineEnCours() {
        let today = day(2026, 12, 6)
        let thisWeek = HabitCalendar.startOfWeek(for: today, calendar: calendar)
        var counts: [Date: Int] = [:]
        for weekOffset in 1...4 {
            let week = shift(thisWeek, -7 * weekOffset)
            for dayOffset in 0..<3 {
                counts[shift(week, dayOffset)] = 1
            }
        }
        let rate = HabitMath.regularity(
            cadence: .weekly,
            target: 3,
            counts: counts,
            today: today,
            createdAt: shift(today, -120),
            calendar: calendar
        )
        XCTAssertEqual(rate ?? -1, 1, accuracy: 0.001)
    }

    func testPlurielFrancais() {
        XCTAssertEqual(French.jours(0), "0 jour")
        XCTAssertEqual(French.jours(1), "1 jour")
        XCTAssertEqual(French.jours(2), "2 jours")
        XCTAssertEqual(French.semaines(1), "1 semaine")
        XCTAssertEqual(French.pourcent(0.724), "72 %")
        XCTAssertEqual(French.heure(hour: 8, minute: 5), "8 h 05")
    }

    func testProchaineValidation() {
        XCTAssertEqual(CheckInRules.nextCount(current: 0, target: 1, weekly: false), 1)
        XCTAssertEqual(CheckInRules.nextCount(current: 1, target: 1, weekly: false), 0)
        XCTAssertEqual(CheckInRules.nextCount(current: 5, target: 6, weekly: false), 6)
        XCTAssertEqual(CheckInRules.nextCount(current: 6, target: 6, weekly: false), 5)
        XCTAssertEqual(CheckInRules.nextCount(current: 0, target: 3, weekly: true), 1)
        XCTAssertEqual(CheckInRules.nextCount(current: 1, target: 3, weekly: true), 0)
    }

    func testMasqueGardeUnJour() {
        XCTAssertEqual(Weekdays.toggled(0b1, index: 0), 0b1)
        XCTAssertEqual(Weekdays.toggled(0b11, index: 0), 0b10)
        XCTAssertEqual(Weekdays.summary(Weekdays.everyDay), "tous les jours")
        XCTAssertEqual(Weekdays.calendarWeekday(mondayIndex: 0), 2)
        XCTAssertEqual(Weekdays.calendarWeekday(mondayIndex: 6), 1)
    }

    func testNormalizationChangeDeJour() {
        let monday = day(2026, 11, 30)
        let tuesday = shift(monday, 1)
        let item = WidgetHabit(
            id: UUID(),
            name: "Lecture",
            symbolName: "book.closed.fill",
            colorKey: "prune",
            cadence: Cadence.daily.rawValue,
            target: 1,
            todayCount: 1,
            periodCount: 1,
            complete: true
        )
        let weekly = WidgetHabit(
            id: UUID(),
            name: "Méditation",
            symbolName: "figure.mind.and.body",
            colorKey: "sauge",
            cadence: Cadence.weekly.rawValue,
            target: 3,
            todayCount: 1,
            periodCount: 2,
            complete: false
        )
        let state = BridgeState(hasPublished: true, snapshotDay: monday, items: [item, weekly], pending: [])
        let normalized = WidgetBridge.normalized(state, now: tuesday, calendar: calendar)
        XCTAssertEqual(normalized.items[0].todayCount, 0)
        XCTAssertEqual(normalized.items[0].periodCount, 0)
        XCTAssertFalse(normalized.items[0].complete)
        XCTAssertEqual(normalized.items[1].todayCount, 0)
        XCTAssertEqual(normalized.items[1].periodCount, 2)
        XCTAssertFalse(normalized.items[1].complete)
    }

    private func day(_ year: Int, _ month: Int, _ day: Int) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day))!
    }

    private func shift(_ date: Date, _ days: Int) -> Date {
        calendar.startOfDay(for: calendar.date(byAdding: .day, value: days, to: date)!)
    }
}
