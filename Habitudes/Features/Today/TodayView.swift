import SwiftData
import SwiftUI

struct TodayView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Habit.sortOrder) private var habits: [Habit]

    @State private var path: [UUID] = []
    @State private var showCreate = false
    @State private var showSettings = false
    @State private var editingUUID: UUID?
    @State private var pendingDelete: Habit?

    private var calendar: Calendar { HabitCalendar.french }
    private var today: Date { Date() }
    private var ordered: [Habit] { habits.bySortOrder() }

    private var completed: Int {
        ordered.filter { habit in
            HabitMath.isComplete(
                cadence: habit.cadence,
                target: habit.goal,
                counts: habit.counts(calendar: calendar),
                on: today,
                calendar: calendar
            )
        }.count
    }

    var body: some View {
        NavigationStack(path: $path) {
            Group {
                if ordered.isEmpty {
                    empty
                } else {
                    list
                }
            }
            .background(Color.page)
            .navigationTitle(French.salutation(for: today, calendar: calendar))
            .navigationBarTitleDisplayMode(.large)
            .navigationDestination(for: UUID.self) { uuid in
                if let habit = ordered.first(where: { $0.uuid == uuid }) {
                    HabitDetailView(habit: habit)
                }
            }
            .onChange(of: ordered.map(\.uuid)) { _, ids in
                path.removeAll { !ids.contains($0) }
            }
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button {
                        showSettings = true
                    } label: {
                        Image(systemName: "gearshape")
                    }
                    .accessibilityLabel("Réglages")
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        showCreate = true
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("Nouvelle habitude")
                }
            }
            .sheet(isPresented: $showCreate) {
                HabitEditorView(habit: nil)
            }
            .sheet(isPresented: editingPresented) {
                if let editingUUID, let habit = ordered.first(where: { $0.uuid == editingUUID }) {
                    HabitEditorView(habit: habit)
                }
            }
            .sheet(isPresented: $showSettings) {
                SettingsView()
            }
            .confirmationDialog(
                pendingDelete.map { "Supprimer « \($0.name) » ?" } ?? "Supprimer l’habitude ?",
                isPresented: deletePresented,
                titleVisibility: .visible
            ) {
                Button("Supprimer", role: .destructive) {
                    if let pendingDelete {
                        HabitActions.delete(pendingDelete, in: ordered, context: context, calendar: calendar)
                    }
                    pendingDelete = nil
                }
                Button("Annuler", role: .cancel) { pendingDelete = nil }
            } message: {
                Text("Les validations déjà notées seront effacées de cet iPhone.")
            }
        }
    }

    private var editingPresented: Binding<Bool> {
        Binding(
            get: { editingUUID != nil },
            set: { if !$0 { editingUUID = nil } }
        )
    }

    private var deletePresented: Binding<Bool> {
        Binding(
            get: { pendingDelete != nil },
            set: { if !$0 { pendingDelete = nil } }
        )
    }

    private var list: some View {
        List {
            Section {
                header
                    .listRowInsets(EdgeInsets(top: 4, leading: 4, bottom: 12, trailing: 4))
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
            }
            Section {
                ForEach(ordered) { habit in
                    TodayHabitRow(habit: habit)
                        .listRowInsets(EdgeInsets(top: 10, leading: 16, bottom: 10, trailing: 16))
                        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                            Button(role: .destructive) {
                                pendingDelete = habit
                            } label: {
                                Label("Supprimer", systemImage: "trash")
                            }
                        }
                        .swipeActions(edge: .leading, allowsFullSwipe: true) {
                            Button {
                                _ = HabitActions.incrementToday(habit, context: context, habits: ordered, calendar: calendar)
                            } label: {
                                Label(todayDone(habit) ? "Retirer" : "Valider", systemImage: todayDone(habit) ? "arrow.uturn.backward" : "checkmark")
                            }
                            .tint(todayDone(habit) ? Color.secondary : habit.habitColor.color)
                        }
                        .contextMenu {
                            Button {
                                editingUUID = habit.uuid
                            } label: {
                                Label("Modifier", systemImage: "square.and.pencil")
                            }
                            Button(role: .destructive) {
                                pendingDelete = habit
                            } label: {
                                Label("Supprimer", systemImage: "trash")
                            }
                        }
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .columnWidth()
    }

    private var header: some View {
        ViewThatFits(in: .horizontal) {
            headerStack(horizontal: true)
            headerStack(horizontal: false)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Progression du jour")
        .accessibilityValue("\(French.dateLongue(today, calendar: calendar)), \(French.sur(completed, ordered.count))")
    }

    private func headerStack(horizontal: Bool) -> some View {
        let fraction = VStack(alignment: .leading, spacing: 2) {
            Text(French.dateLongue(today, calendar: calendar))
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Text(French.sur(completed, ordered.count))
                .font(.system(.title, design: .serif))
                .foregroundStyle(.primary)
            Text(completed == ordered.count ? "Tout est noté." : "aujourd’hui")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        let ring = ProgressRing(
            progress: ordered.isEmpty ? 0 : Double(completed) / Double(ordered.count),
            tint: Color.accentColor,
            lineWidth: 8,
            animated: true
        )
        .frame(width: 68, height: 68)

        return Group {
            if horizontal {
                HStack(alignment: .center, spacing: 16) {
                    fraction
                    Spacer(minLength: 8)
                    ring
                }
            } else {
                VStack(alignment: .leading, spacing: 12) {
                    fraction
                    ring
                }
            }
        }
    }

    private var empty: some View {
        ContentUnavailableView {
            Label("Aucune habitude", systemImage: "leaf")
        } description: {
            Text("Ajoutez-en une. Une seule suffit pour commencer.")
        } actions: {
            Button("Ajouter une habitude") { showCreate = true }
                .buttonStyle(.borderedProminent)
        }
    }

    private func todayDone(_ habit: Habit) -> Bool {
        if habit.cadence == .weekly {
            return habit.count(on: today, calendar: calendar) > 0
        }
        return habit.count(on: today, calendar: calendar) >= habit.goal
    }
}

#Preview("Aujourd’hui") {
    PreviewRoot {
        TodayView()
    }
}

#Preview("Aujourd’hui, sombre") {
    PreviewRoot {
        TodayView()
            .preferredColorScheme(.dark)
    }
}

#Preview("Aujourd’hui, vide") {
    PreviewRoot(empty: true) {
        TodayView()
    }
}
