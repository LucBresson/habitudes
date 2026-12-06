import Foundation
import WidgetKit

struct WidgetHabit: Codable, Equatable, Identifiable {
    var id: UUID
    var name: String
    var symbolName: String
    var colorKey: String
    var cadence: String
    var target: Int
    var todayCount: Int
    var periodCount: Int
    var complete: Bool
}

struct PendingWrite: Codable, Equatable {
    var habitID: UUID
    var day: Date
    var count: Int
}

struct BridgeState: Codable, Equatable {
    var hasPublished: Bool
    var snapshotDay: Date
    var items: [WidgetHabit]
    var pending: [PendingWrite]

    static let empty = BridgeState(
        hasPublished: false,
        snapshotDay: .distantPast,
        items: [],
        pending: []
    )
}

/// Fichier partagé (App Group) entre l’app et le widget.
/// L’extension n’ouvre pas SwiftData : elle note une validation en attente,
/// que l’app reprend à son ouverture.
enum WidgetBridge {
    static func load() -> BridgeState {
        guard let url = fileURL else { return .empty }
        var state = BridgeState.empty
        let coordinator = NSFileCoordinator(filePresenter: nil)
        var coordinationError: NSError?
        coordinator.coordinate(readingItemAt: url, options: [], error: &coordinationError) { readURL in
            state = readState(at: readURL)
        }
        return state
    }

    static func loadNormalized(now: Date = Date(), calendar: Calendar = HabitCalendar.french) -> BridgeState {
        normalized(load(), now: now, calendar: calendar)
    }

    static func normalized(_ state: BridgeState, now: Date, calendar: Calendar) -> BridgeState {
        var copy = state
        let today = calendar.startOfDay(for: now)
        let snapshot = calendar.startOfDay(for: copy.snapshotDay)
        guard snapshot != today else { return copy }
        let sameWeek = HabitCalendar.isSameWeek(snapshot, today, calendar: calendar)
        for index in copy.items.indices {
            var item = copy.items[index]
            let weekly = item.cadence == Cadence.weekly.rawValue
            item.todayCount = 0
            if !(weekly && sameWeek) {
                item.periodCount = 0
            }
            item.complete = item.periodCount >= max(1, item.target)
            copy.items[index] = item
        }
        copy.snapshotDay = today
        return copy
    }

    static func publish(items: [WidgetHabit], day: Date, calendar: Calendar = HabitCalendar.french) {
        guard let url = fileURL else { return }
        update(url) { state in
            state.hasPublished = true
            state.snapshotDay = calendar.startOfDay(for: day)
            state.items = items
        }
        WidgetCenter.shared.reloadAllTimelines()
    }

    static func consumePending() -> [PendingWrite] {
        guard let url = fileURL else { return [] }
        var pending: [PendingWrite] = []
        update(url) { state in
            pending = state.pending
            state.pending = []
        }
        return pending
    }

    static func enqueueToggle(habitID: UUID, now: Date = Date(), calendar: Calendar = HabitCalendar.french) {
        guard let url = fileURL else { return }
        update(url) { state in
            state = normalized(state, now: now, calendar: calendar)
            guard let index = state.items.firstIndex(where: { $0.id == habitID }) else { return }
            var item = state.items[index]
            let weekly = item.cadence == Cadence.weekly.rawValue
            let previous = item.todayCount
            let next = CheckInRules.nextCount(current: previous, target: item.target, weekly: weekly)
            if weekly {
                if previous == 0 && next > 0 {
                    item.periodCount += 1
                } else if previous > 0 && next == 0 {
                    item.periodCount = max(0, item.periodCount - 1)
                }
                item.todayCount = next
            } else {
                item.todayCount = next
                item.periodCount = next
            }
            item.complete = item.periodCount >= max(1, item.target)
            state.items[index] = item
            let day = calendar.startOfDay(for: now)
            state.pending.removeAll { write in
                write.habitID == habitID && calendar.isDate(write.day, inSameDayAs: day)
            }
            state.pending.append(PendingWrite(habitID: habitID, day: day, count: item.todayCount))
        }
        WidgetCenter.shared.reloadAllTimelines()
    }

    private static var fileURL: URL? {
        FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: AppGroup.id)?
            .appendingPathComponent("bridge.json", isDirectory: false)
    }

    private static func update(_ url: URL, _ body: (inout BridgeState) -> Void) {
        let coordinator = NSFileCoordinator(filePresenter: nil)
        var coordinationError: NSError?
        coordinator.coordinate(writingItemAt: url, options: [], error: &coordinationError) { writeURL in
            var state = readState(at: writeURL)
            body(&state)
            writeState(state, to: writeURL)
        }
    }

    private static func readState(at url: URL) -> BridgeState {
        guard let data = try? Data(contentsOf: url), !data.isEmpty else { return .empty }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return (try? decoder.decode(BridgeState.self, from: data)) ?? .empty
    }

    private static func writeState(_ state: BridgeState, to url: URL) {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.sortedKeys]
        guard let data = try? encoder.encode(state) else { return }
        try? data.write(to: url, options: .atomic)
    }
}
