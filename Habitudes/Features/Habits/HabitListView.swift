import SwiftData
import SwiftUI

struct HabitListView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Habit.sortOrder) private var habits: [Habit]

    @State private var path: [UUID] = []
    @State private var editMode: EditMode = .inactive
    @State private var showCreate = false
    @State private var editingUUID: UUID?
    @State private var pendingDelete: Habit?

    private var calendar: Calendar { HabitCalendar.french }
    private var ordered: [Habit] { habits.bySortOrder() }

    var body: some View {
        NavigationStack(path: $path) {
            Group {
                if ordered.isEmpty {
                    ContentUnavailableView {
                        Label("Aucune habitude", systemImage: "leaf")
                    } description: {
                        Text("Ajoutez-en une. Une seule suffit pour commencer.")
                    } actions: {
                        Button("Ajouter une habitude") { showCreate = true }
                            .buttonStyle(.borderedProminent)
                    }
                } else {
                    list
                }
            }
            .background(Color.page)
            .navigationTitle("Habitudes")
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
                    if !ordered.isEmpty {
                        Button(editMode == .active ? "OK" : "Réordonner") {
                            withAnimation(.spring(duration: 0.3, bounce: 0.15)) {
                                editMode = editMode == .active ? .inactive : .active
                            }
                        }
                    }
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
            .environment(\.editMode, $editMode)
            .sheet(isPresented: $showCreate) {
                HabitEditorView(habit: nil)
            }
            .sheet(isPresented: editingPresented) {
                if let editingUUID, let habit = ordered.first(where: { $0.uuid == editingUUID }) {
                    HabitEditorView(habit: habit)
                }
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

    private var list: some View {
        List {
            ForEach(ordered) { habit in
                NavigationLink(value: habit.uuid) {
                    row(habit)
                }
                .listRowInsets(EdgeInsets(top: 10, leading: 16, bottom: 10, trailing: 16))
                .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                    Button(role: .destructive) {
                        pendingDelete = habit
                    } label: {
                        Label("Supprimer", systemImage: "trash")
                    }
                }
                .swipeActions(edge: .leading, allowsFullSwipe: false) {
                    Button {
                        editingUUID = habit.uuid
                    } label: {
                        Label("Modifier", systemImage: "square.and.pencil")
                    }
                    .tint(Color.accentColor)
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
            .onMove { offsets, destination in
                HabitActions.move(ordered, from: offsets, to: destination, context: context, calendar: calendar)
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .columnWidth()
    }

    private func row(_ habit: Habit) -> some View {
        HStack(spacing: 12) {
            IconBadge(symbol: habit.symbolName, tint: habit.habitColor.color)
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(habit.name)
                        .font(.body.weight(.medium))
                        .foregroundStyle(.primary)
                    if habit.reminderEnabled {
                        Image(systemName: "bell.fill")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .accessibilityLabel("Rappel à \(French.heure(hour: habit.reminderHour, minute: habit.reminderMinute))")
                    }
                }
                Text(French.rythme(cadence: habit.cadence, target: habit.goal))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
    }

    private var editingPresented: Binding<Bool> {
        Binding(get: { editingUUID != nil }, set: { if !$0 { editingUUID = nil } })
    }

    private var deletePresented: Binding<Bool> {
        Binding(get: { pendingDelete != nil }, set: { if !$0 { pendingDelete = nil } })
    }
}

#Preview("Habitudes") {
    PreviewRoot { HabitListView() }
}
