import SwiftData
import SwiftUI

struct StatsView: View {
    @Query(sort: \Habit.sortOrder) private var habits: [Habit]
    @State private var path: [UUID] = []

    @ScaledMetric(relativeTo: .largeTitle) private var heroSize: CGFloat = 64

    private var calendar: Calendar { HabitCalendar.french }
    private var today: Date { Date() }
    private var ordered: [Habit] { habits.bySortOrder() }

    var body: some View {
        NavigationStack(path: $path) {
            Group {
                if ordered.isEmpty {
                    ContentUnavailableView {
                        Label("Aucune habitude", systemImage: "chart.bar")
                    } description: {
                        Text("Le bilan se remplit avec les validations.")
                    }
                } else {
                    content
                }
            }
            .background(Color.page)
            .navigationTitle("Bilan")
            .navigationBarTitleDisplayMode(.large)
            .navigationDestination(for: UUID.self) { uuid in
                if let habit = ordered.first(where: { $0.uuid == uuid }) {
                    HabitDetailView(habit: habit)
                }
            }
            .onChange(of: ordered.map(\.uuid)) { _, ids in
                path.removeAll { !ids.contains($0) }
            }
        }
    }

    private var content: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                hero
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .top, spacing: 12) {
                        regularityCard
                        monthCard
                    }
                    VStack(spacing: 12) {
                        regularityCard
                        monthCard
                    }
                }
                VStack(alignment: .leading, spacing: 8) {
                    Text("Par habitude")
                        .font(.subheadline.weight(.semibold))
                    VStack(spacing: 0) {
                        ForEach(Array(ordered.enumerated()), id: \.element.uuid) { index, habit in
                            VStack(spacing: 0) {
                                Button {
                                    path.append(habit.uuid)
                                } label: {
                                    habitRow(habit)
                                        .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                                .accessibilityHint("Affiche le détail")
                                if index < ordered.count - 1 {
                                    Divider().padding(.leading, 56)
                                }
                            }
                        }
                    }
                    .background(Color.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    Text("Le quotidien est calculé sur 30 jours. L’hebdomadaire, sur les 4 dernières semaines terminées.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 28)
            .columnWidth()
        }
    }

    private var hero: some View {
        let summary = longestCurrent
        return VStack(alignment: .leading, spacing: 4) {
            if summary.value == 0 {
                Text("—")
                    .font(.system(size: heroSize, weight: .regular, design: .serif))
                Text("Aucune série en cours.")
                    .font(.body)
                    .foregroundStyle(.secondary)
            } else {
                Text("\(summary.value)")
                    .font(.system(size: heroSize, weight: .regular, design: .serif))
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)
                Text(summary.unit)
                    .font(.title3)
                Text("La plus longue série en cours.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(summary.value == 0 ? "Aucune série en cours" : "Série en cours, \(summary.value) \(summary.unit)")
    }

    private var regularityCard: some View {
        card(title: "Régularité", value: rateText, caption: "sur 30 jours")
    }

    private var monthCard: some View {
        card(title: "Ce mois", value: "\(monthCount)", caption: monthCount > 1 ? "validations" : "validation")
    }

    private func card(title: String, value: String, caption: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.system(.title2, design: .serif))
                .foregroundStyle(.primary)
                .minimumScaleFactor(0.7)
                .lineLimit(1)
            Text(caption)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardPadding()
        .accessibilityElement(children: .combine)
    }

    private func habitRow(_ habit: Habit) -> some View {
        let counts = habit.counts(calendar: calendar)
        let streak = HabitMath.currentStreak(
            cadence: habit.cadence,
            target: habit.goal,
            counts: counts,
            today: today,
            calendar: calendar
        )
        let rate = HabitMath.regularity(
            cadence: habit.cadence,
            target: habit.goal,
            counts: counts,
            today: today,
            createdAt: habit.createdAt,
            calendar: calendar
        )
        let streakText = streak == 0
            ? "Pas de série"
            : (habit.cadence == .weekly ? French.semaines(streak) : French.jours(streak))

        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 12) {
                IconBadge(symbol: habit.symbolName, tint: habit.habitColor.color)
                VStack(alignment: .leading, spacing: 2) {
                    Text(habit.name)
                        .font(.body.weight(.medium))
                        .foregroundStyle(.primary)
                    Text(streakText)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 8)
                Text(rate.map(French.pourcent) ?? "—")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
            }
            rateBar(rate ?? 0, tint: habit.habitColor.color)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(habit.name), \(streakText), \(rate.map(French.pourcent) ?? "pas encore de régularité")")
    }

    private func rateBar(_ rate: Double, tint: Color) -> some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.primary.opacity(0.08))
                Capsule()
                    .fill(tint)
                    .frame(width: max(0, geo.size.width * CGFloat(min(max(rate, 0), 1))))
            }
        }
        .frame(height: 6)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private var longestCurrent: (value: Int, unit: String) {
        var bestDays = 0
        var bestValue = 0
        var weekly = false
        for habit in ordered {
            let streak = HabitMath.currentStreak(
                cadence: habit.cadence,
                target: habit.goal,
                counts: habit.counts(calendar: calendar),
                today: today,
                calendar: calendar
            )
            let days = habit.cadence == .weekly ? streak * 7 : streak
            if days > bestDays {
                bestDays = days
                bestValue = streak
                weekly = habit.cadence == .weekly
            }
        }
        if bestValue == 0 { return (0, "") }
        let unit = weekly
            ? (bestValue > 1 ? "semaines de suite" : "semaine de suite")
            : (bestValue > 1 ? "jours de suite" : "jour de suite")
        return (bestValue, unit)
    }

    private var rateText: String {
        let rates = ordered.compactMap { habit in
            HabitMath.regularity(
                cadence: habit.cadence,
                target: habit.goal,
                counts: habit.counts(calendar: calendar),
                today: today,
                createdAt: habit.createdAt,
                calendar: calendar
            )
        }
        guard !rates.isEmpty else { return "—" }
        let average = rates.reduce(0, +) / Double(rates.count)
        return French.pourcent(average)
    }

    private var monthCount: Int {
        ordered.reduce(0) { partial, habit in
            partial + HabitMath.validationsThisMonth(
                counts: habit.counts(calendar: calendar),
                today: today,
                calendar: calendar
            )
        }
    }
}

#Preview("Bilan") {
    PreviewRoot { StatsView() }
}
