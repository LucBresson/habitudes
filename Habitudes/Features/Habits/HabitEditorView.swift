import SwiftData
import SwiftUI
import UIKit

struct HabitDraft {
    var name: String
    var symbolName: String
    var color: HabitColor
    var cadence: Cadence
    var targetCount: Int
    var reminderEnabled: Bool
    var reminderHour: Int
    var reminderMinute: Int
    var reminderWeekdayMask: Int

    init(habit: Habit?) {
        if let habit {
            name = habit.name
            symbolName = habit.symbolName
            color = habit.habitColor
            cadence = habit.cadence
            targetCount = habit.goal
            reminderEnabled = habit.reminderEnabled
            reminderHour = habit.reminderHour
            reminderMinute = habit.reminderMinute
            reminderWeekdayMask = habit.reminderWeekdayMask == 0 ? Weekdays.everyDay : habit.reminderWeekdayMask
        } else {
            name = ""
            symbolName = "leaf.fill"
            color = .sauge
            cadence = .daily
            targetCount = 1
            reminderEnabled = false
            reminderHour = 8
            reminderMinute = 0
            reminderWeekdayMask = Weekdays.everyDay
        }
    }

    var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var canSave: Bool { !trimmedName.isEmpty }

    var clampedTarget: Int {
        let upper = cadence == .daily ? 12 : 7
        return min(max(targetCount, 1), upper)
    }
}

struct HabitEditorView: View {
    var habit: Habit?

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Environment(\.openURL) private var openURL
    @Query(sort: \Habit.sortOrder) private var habits: [Habit]

    @State private var draft: HabitDraft
    @State private var permissionDenied = false
    @State private var confirmDelete = false
    @FocusState private var nameFocused: Bool

    init(habit: Habit?) {
        self.habit = habit
        _draft = State(initialValue: HabitDraft(habit: habit))
    }

    private var calendar: Calendar { HabitCalendar.french }

    private var reminderBinding: Binding<Date> {
        Binding(
            get: {
                HabitCalendar.date(hour: draft.reminderHour, minute: draft.reminderMinute, calendar: calendar)
            },
            set: { newValue in
                let parts = calendar.dateComponents([.hour, .minute], from: newValue)
                draft.reminderHour = parts.hour ?? 8
                draft.reminderMinute = parts.minute ?? 0
            }
        )
    }

    private var reminderToggle: Binding<Bool> {
        Binding(
            get: { draft.reminderEnabled },
            set: { enabled in
                if enabled {
                    Task { await enableReminder() }
                } else {
                    draft.reminderEnabled = false
                    permissionDenied = false
                }
            }
        )
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Lecture, marche, eau…", text: $draft.name)
                        .focused($nameFocused)
                        .submitLabel(.done)
                        .onChange(of: draft.name) { _, newValue in
                            if newValue.count > 40 {
                                draft.name = String(newValue.prefix(40))
                            }
                        }
                } header: {
                    Text("Nom")
                }

                Section {
                    VStack(alignment: .leading, spacing: 10) {
                        Text(SymbolCatalog.label(for: draft.symbolName))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(SymbolCatalog.all) { choice in
                                    symbolButton(choice)
                                }
                            }
                            .padding(.vertical, 2)
                        }
                    }
                    VStack(alignment: .leading, spacing: 10) {
                        Text(draft.color.titre)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 4) {
                                ForEach(HabitColor.allCases) { color in
                                    colorButton(color)
                                }
                            }
                            .padding(.vertical, 4)
                        }
                    }
                } header: {
                    Text("Apparence")
                }

                Section {
                    Picker("Rythme", selection: $draft.cadence) {
                        ForEach(Cadence.allCases) { cadence in
                            Text(cadence.titre).tag(cadence)
                        }
                    }
                    .pickerStyle(.segmented)
                    .onChange(of: draft.cadence) { _, cadence in
                        let upper = cadence == .daily ? 12 : 7
                        if draft.targetCount > upper { draft.targetCount = upper }
                        if draft.targetCount < 1 { draft.targetCount = 1 }
                    }

                    Stepper(value: $draft.targetCount, in: draft.cadence == .daily ? 1...12 : 1...7) {
                        Text(French.objectif(draft.cadence, target: draft.targetCount))
                    }
                } header: {
                    Text("Rythme")
                }

                Section {
                    Toggle("Rappel", isOn: reminderToggle)
                    if draft.reminderEnabled {
                        DatePicker("Heure", selection: reminderBinding, displayedComponents: .hourAndMinute)
                        if draft.cadence == .weekly {
                            WeekdaySelector(mask: $draft.reminderWeekdayMask)
                        }
                    }
                } header: {
                    Text("Rappel")
                } footer: {
                    VStack(alignment: .leading, spacing: 6) {
                        if draft.reminderEnabled {
                            Text(scheduleLine)
                        }
                        if permissionDenied {
                            Text("Les rappels sont refusés dans Réglages.")
                            Button("Ouvrir Réglages") { openSettings() }
                        }
                    }
                }

                if habit != nil {
                    Section {
                        Button("Supprimer l’habitude", role: .destructive) {
                            confirmDelete = true
                        }
                    }
                }
            }
            .navigationTitle(habit == nil ? "Nouvelle habitude" : "Modifier")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Annuler") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Enregistrer") { save() }
                        .disabled(!draft.canSave)
                }
            }
            .confirmationDialog(
                "Supprimer « \(habit?.name ?? "cette habitude") » ?",
                isPresented: $confirmDelete,
                titleVisibility: .visible
            ) {
                Button("Supprimer", role: .destructive) {
                    if let habit {
                        HabitActions.delete(habit, in: habits, context: context, calendar: calendar)
                    }
                    dismiss()
                }
                Button("Annuler", role: .cancel) {}
            } message: {
                Text("Les validations déjà notées seront effacées de cet iPhone.")
            }
        }
        .presentationDragIndicator(.visible)
        .onAppear {
            if habit == nil { nameFocused = true }
        }
    }

    private var scheduleLine: String {
        let hour = French.heure(hour: draft.reminderHour, minute: draft.reminderMinute)
        if draft.cadence == .weekly {
            return "Rappel à \(hour), \(Weekdays.summary(draft.reminderWeekdayMask))."
        }
        return "Rappel à \(hour), tous les jours."
    }

    private func symbolButton(_ choice: SymbolChoice) -> some View {
        let selected = draft.symbolName == choice.name
        return Button {
            draft.symbolName = choice.name
        } label: {
            Image(systemName: choice.name)
                .font(.body.weight(.semibold))
                .frame(width: 44, height: 44)
                .background(selected ? draft.color.color : Color.primary.opacity(0.06), in: Circle())
                .foregroundStyle(selected ? draft.color.onColor : Color.primary)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(choice.label)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func colorButton(_ color: HabitColor) -> some View {
        let selected = draft.color == color
        return Button {
            draft.color = color
        } label: {
            Circle()
                .fill(color.color)
                .frame(width: 28, height: 28)
                .overlay {
                    if selected {
                        Circle().strokeBorder(Color.primary, lineWidth: 2).padding(-4)
                    }
                }
                .frame(width: 44, height: 44)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(color.titre)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func enableReminder() async {
        let allowed = await ReminderScheduler.requestPermission()
        draft.reminderEnabled = allowed
        permissionDenied = !allowed
    }

    private func openSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        openURL(url)
    }

    private func save() {
        let name = draft.trimmedName
        guard !name.isEmpty else { return }
        let model: Habit
        if let habit {
            model = habit
        } else {
            let order = (habits.map(\.sortOrder).max() ?? -1) + 1
            model = Habit(
                uuid: UUID(),
                name: name,
                symbolName: draft.symbolName,
                colorKey: draft.color.rawValue,
                cadence: draft.cadence,
                targetCount: draft.clampedTarget,
                reminderEnabled: draft.reminderEnabled,
                reminderHour: draft.reminderHour,
                reminderMinute: draft.reminderMinute,
                reminderWeekdayMask: draft.reminderWeekdayMask,
                createdAt: Date(),
                sortOrder: order
            )
            context.insert(model)
        }
        model.name = name
        model.symbolName = draft.symbolName
        model.colorKey = draft.color.rawValue
        model.cadence = draft.cadence
        model.targetCount = draft.clampedTarget
        model.reminderEnabled = draft.reminderEnabled
        model.reminderHour = draft.reminderHour
        model.reminderMinute = draft.reminderMinute
        model.reminderWeekdayMask = draft.reminderWeekdayMask
        try? context.save()
        let refreshed = (try? context.fetch(FetchDescriptor<Habit>())) ?? habits
        HabitActions.publish(refreshed, calendar: calendar)
        Task { await ReminderScheduler.reschedule(refreshed) }
        dismiss()
    }
}

private struct WeekdaySelector: View {
    @Binding var mask: Int

    var body: some View {
        HStack(spacing: 6) {
            ForEach(0..<7, id: \.self) { index in
                let selected = Weekdays.contains(mask, index: index)
                Button {
                    mask = Weekdays.toggled(mask, index: index)
                } label: {
                    Text(Weekdays.symbols[index])
                        .font(.subheadline.weight(.semibold))
                        .frame(width: 32, height: 32)
                        .background(selected ? Color.accentColor : Color.primary.opacity(0.06), in: Circle())
                        .foregroundStyle(selected ? Color.surface : Color.primary)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Weekdays.names[index])
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .contain)
    }
}

#Preview("Nouvelle habitude") {
    PreviewRoot { HabitEditorView(habit: nil) }
}

#Preview("Modifier") {
    PreviewRoot { EditorPreview() }
}

private struct EditorPreview: View {
    @Query(sort: \Habit.sortOrder) private var habits: [Habit]

    var body: some View {
        if let habit = habits.first {
            HabitEditorView(habit: habit)
        }
    }
}
