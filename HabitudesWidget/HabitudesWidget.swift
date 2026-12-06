import AppIntents
import SwiftUI
import WidgetKit

struct HabitWidgetEntry: TimelineEntry {
    var date: Date
    var state: BridgeState
}

struct HabitudesProvider: TimelineProvider {
    func placeholder(in context: Context) -> HabitWidgetEntry {
        HabitWidgetEntry(date: Date(), state: WidgetSample.state)
    }

    func getSnapshot(in context: Context, completion: @escaping (HabitWidgetEntry) -> Void) {
        let state = context.isPreview ? WidgetSample.state : WidgetBridge.loadNormalized()
        completion(HabitWidgetEntry(date: Date(), state: state))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<HabitWidgetEntry>) -> Void) {
        let now = Date()
        let entry = HabitWidgetEntry(date: now, state: WidgetBridge.loadNormalized(now: now))
        let calendar = HabitCalendar.french
        let next = calendar.nextDate(
            after: now,
            matching: DateComponents(hour: 0, minute: 5),
            matchingPolicy: .nextTime
        ) ?? now.addingTimeInterval(30 * 60)
        completion(Timeline(entries: [entry], policy: .after(next)))
    }
}

struct HabitudesWidgetView: View {
    @Environment(\.widgetFamily) private var family
    var entry: HabitWidgetEntry

    private var calendar: Calendar { HabitCalendar.french }
    private var items: [WidgetHabit] { entry.state.items }
    private var done: Int { items.filter(\.complete).count }

    var body: some View {
        Group {
            if !entry.state.hasPublished {
                message("Ouvrez Habitudes", detail: "Une fois suffit pour remplir le widget.")
            } else if items.isEmpty {
                message("Aucune habitude", detail: "Ajoutez-en une dans l’app.")
            } else {
                switch family {
                case .systemMedium:
                    medium
                case .systemLarge:
                    large
                default:
                    small
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }

    private var small: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(French.dateCourte(entry.date, calendar: calendar))
                .font(.caption2)
                .foregroundStyle(.secondary)
            HStack(alignment: .center, spacing: 8) {
                VStack(alignment: .leading, spacing: 0) {
                    Text(French.sur(done, items.count))
                        .font(.system(.title3, design: .serif))
                    Text(done == items.count ? "Tout est noté." : "aujourd’hui")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
                ProgressRing(
                    progress: Double(done) / Double(max(items.count, 1)),
                    tint: HabitColor.sauge.color,
                    lineWidth: 6
                )
                .frame(width: 44, height: 44)
                .widgetAccentable()
            }
            Spacer(minLength: 0)
            if let next = items.first(where: { !$0.complete }) {
                Label(next.name, systemImage: next.symbolName)
                    .font(.caption.weight(.medium))
                    .lineLimit(1)
                    .labelStyle(.titleAndIcon)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Aujourd’hui, \(French.sur(done, items.count))")
    }

    private var medium: some View {
        HStack(alignment: .center, spacing: 14) {
            VStack(alignment: .leading, spacing: 8) {
                Text("Aujourd’hui")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                ProgressRing(
                    progress: Double(done) / Double(max(items.count, 1)),
                    tint: HabitColor.sauge.color,
                    lineWidth: 7
                )
                .frame(width: 52, height: 52)
                .widgetAccentable()
                Text(French.sur(done, items.count))
                    .font(.system(.headline, design: .serif))
            }
            .frame(width: 88, alignment: .leading)

            VStack(spacing: 8) {
                ForEach(Array(items.prefix(3))) { item in
                    row(item)
                }
                if items.count > 3 {
                    Text("+\(items.count - 3)")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
    }

    private var large: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(French.dateLongue(entry.date, calendar: calendar))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(French.sur(done, items.count))
                        .font(.system(.title2, design: .serif))
                    Text(done == items.count ? "Tout est noté." : "aujourd’hui")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                ProgressRing(
                    progress: Double(done) / Double(max(items.count, 1)),
                    tint: HabitColor.sauge.color,
                    lineWidth: 8
                )
                .frame(width: 56, height: 56)
                .widgetAccentable()
            }
            ForEach(Array(items.prefix(6))) { item in
                row(item)
            }
        }
    }

    private func row(_ item: WidgetHabit) -> some View {
        HStack(spacing: 8) {
            Image(systemName: item.symbolName)
                .font(.caption.weight(.semibold))
                .foregroundStyle(HabitColor.color(forKey: item.colorKey))
                .frame(width: 18)
            VStack(alignment: .leading, spacing: 0) {
                Text(item.name)
                    .font(.subheadline.weight(.medium))
                    .lineLimit(1)
                Text(French.ligneWidget(
                    cadence: item.cadence == Cadence.weekly.rawValue ? .weekly : .daily,
                    periodCount: item.periodCount,
                    target: max(1, item.target),
                    complete: item.complete
                ))
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)
            }
            Spacer(minLength: 4)
            Button(intent: ToggleHabitIntent(habitID: item.id)) {
                WidgetCheck(item: item)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(checkLabel(item))
        }
    }

    private func checkLabel(_ item: WidgetHabit) -> String {
        let doneToday = item.cadence == Cadence.weekly.rawValue
            ? item.todayCount > 0
            : item.todayCount >= max(1, item.target)
        return doneToday ? "Retirer \(item.name)" : "Valider \(item.name)"
    }

    private func message(_ title: String, detail: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.headline)
            Text(detail)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}

private struct WidgetCheck: View {
    var item: WidgetHabit

    private var todayDone: Bool {
        if item.cadence == Cadence.weekly.rawValue { return item.todayCount > 0 }
        return item.todayCount >= max(1, item.target)
    }

    var body: some View {
        ZStack {
            Circle()
                .fill(todayDone ? HabitColor.color(forKey: item.colorKey) : Color.clear)
            Circle()
                .strokeBorder(HabitColor.color(forKey: item.colorKey), lineWidth: todayDone ? 0 : 1.5)
            if todayDone {
                Image(systemName: "checkmark")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(HabitColor.onColor(forKey: item.colorKey))
            } else if item.cadence != Cadence.weekly.rawValue && item.target > 1 && item.todayCount > 0 {
                Text("\(item.todayCount)")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(HabitColor.color(forKey: item.colorKey))
            } else {
                Image(systemName: "plus")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(HabitColor.color(forKey: item.colorKey))
            }
        }
        .frame(width: 28, height: 28)
    }
}

enum WidgetSample {
    static let state = BridgeState(
        hasPublished: true,
        snapshotDay: Date(),
        items: [
            WidgetHabit(
                id: UUID(uuidString: "11111111-1111-1111-1111-111111111111") ?? UUID(),
                name: "Lecture",
                symbolName: "book.closed.fill",
                colorKey: HabitColor.prune.rawValue,
                cadence: Cadence.daily.rawValue,
                target: 1,
                todayCount: 1,
                periodCount: 1,
                complete: true
            ),
            WidgetHabit(
                id: UUID(uuidString: "22222222-2222-2222-2222-222222222222") ?? UUID(),
                name: "Course",
                symbolName: "figure.run",
                colorKey: HabitColor.terre.rawValue,
                cadence: Cadence.daily.rawValue,
                target: 1,
                todayCount: 0,
                periodCount: 0,
                complete: false
            ),
            WidgetHabit(
                id: UUID(uuidString: "33333333-3333-3333-3333-333333333333") ?? UUID(),
                name: "Eau",
                symbolName: "drop.fill",
                colorKey: HabitColor.ocean.rawValue,
                cadence: Cadence.daily.rawValue,
                target: 6,
                todayCount: 2,
                periodCount: 2,
                complete: false
            )
        ],
        pending: []
    )
}

struct ToggleHabitIntent: AppIntent {
    static var title: LocalizedStringResource = "Valider une habitude"
    static var description = IntentDescription("Ajoute ou retire la validation du jour.")
    static var isDiscoverable: Bool = false
    static var openAppWhenRun: Bool = false

    @Parameter(title: "Habitude")
    var habitID: String

    init() {
        self.habitID = ""
    }

    init(habitID: UUID) {
        self.habitID = habitID.uuidString
    }

    func perform() async throws -> some IntentResult {
        guard let id = UUID(uuidString: habitID) else { return .result() }
        WidgetBridge.enqueueToggle(habitID: id)
        return .result()
    }
}

struct HabitudesWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "aujourd-hui", provider: HabitudesProvider()) { entry in
            HabitudesWidgetView(entry: entry)
                .containerBackground(Color.surface, for: .widget)
        }
        .configurationDisplayName("Aujourd’hui")
        .description("La journée, et une validation rapide.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}

@main
struct HabitudesWidgetBundle: WidgetBundle {
    var body: some Widget {
        HabitudesWidget()
    }
}

#Preview(as: .systemSmall) {
    HabitudesWidget()
} timeline: {
    HabitWidgetEntry(date: .now, state: WidgetSample.state)
}

#Preview(as: .systemMedium) {
    HabitudesWidget()
} timeline: {
    HabitWidgetEntry(date: .now, state: WidgetSample.state)
}
