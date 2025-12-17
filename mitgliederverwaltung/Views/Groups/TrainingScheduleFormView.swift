//
//  TrainingScheduleFormView.swift
//  mitgliederverwaltung
//

import SwiftUI
import SwiftData

struct TrainingScheduleFormView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let group: Group
    var schedule: TrainingSchedule?

    @State private var selectedDayOfWeek = 2 // Monday
    @State private var startTime = Calendar.current.date(from: DateComponents(hour: 18, minute: 0)) ?? Date()
    @State private var endTime = Calendar.current.date(from: DateComponents(hour: 20, minute: 0)) ?? Date()
    @State private var validFrom = Date()
    @State private var hasEndDate = false
    @State private var validUntil = Calendar.current.date(byAdding: .month, value: 6, to: Date()) ?? Date()
    @State private var showingDeleteConfirmation = false

    private var isEditing: Bool {
        schedule != nil
    }

    private var weekdays: [(Int, String)] {
        let formatter = DateFormatter()
        formatter.locale = LocalizationManager.shared.currentLocale
        let symbols = formatter.weekdaySymbols ?? []
        // Reorder to start with Monday (index 2 in Calendar)
        return [
            (2, symbols[1]), // Monday
            (3, symbols[2]), // Tuesday
            (4, symbols[3]), // Wednesday
            (5, symbols[4]), // Thursday
            (6, symbols[5]), // Friday
            (7, symbols[6]), // Saturday
            (1, symbols[0])  // Sunday
        ]
    }

    var body: some View {
        NavigationStack {
            Form {
                Section(String.localized("schedule.time")) {
                    Picker(String.localized("schedule.dayOfWeek"), selection: $selectedDayOfWeek) {
                        ForEach(weekdays, id: \.0) { day in
                            Text(day.1).tag(day.0)
                        }
                    }

                    DatePicker(
                        String.localized("schedule.startTime"),
                        selection: $startTime,
                        displayedComponents: .hourAndMinute
                    )

                    DatePicker(
                        String.localized("schedule.endTime"),
                        selection: $endTime,
                        displayedComponents: .hourAndMinute
                    )
                }

                Section(String.localized("schedule.validity")) {
                    DatePicker(
                        String.localized("schedule.validFrom"),
                        selection: $validFrom,
                        displayedComponents: .date
                    )

                    Toggle(String.localized("schedule.hasEndDate"), isOn: $hasEndDate)

                    if hasEndDate {
                        DatePicker(
                            String.localized("schedule.validUntil"),
                            selection: $validUntil,
                            in: validFrom...,
                            displayedComponents: .date
                        )
                    }
                }
            }
            .navigationTitle(isEditing ? String.localized("schedule.edit") : String.localized("schedule.add"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(String.localized("cancel")) {
                        dismiss()
                    }
                }

                if isEditing {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button {
                            showingDeleteConfirmation = true
                        } label: {
                            Image(systemName: "trash")
                                .foregroundStyle(.red)
                        }
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button(String.localized("save")) {
                        save()
                    }
                }
            }
            .alert(
                String.localized("delete.schedule.title"),
                isPresented: $showingDeleteConfirmation
            ) {
                Button(String.localized("cancel"), role: .cancel) {}
                Button(String.localized("delete"), role: .destructive) {
                    if let schedule {
                        modelContext.delete(schedule)
                        try? modelContext.save()
                        dismiss()
                    }
                }
            } message: {
                Text(String.localized("delete.schedule.message"))
            }
            .onAppear {
                if let schedule {
                    selectedDayOfWeek = schedule.dayOfWeek
                    startTime = schedule.startTime
                    endTime = schedule.endTime
                    validFrom = schedule.validFrom
                    if let until = schedule.validUntil {
                        hasEndDate = true
                        validUntil = until
                    }
                }
            }
        }
    }

    private func save() {
        if let schedule {
            schedule.dayOfWeek = selectedDayOfWeek
            schedule.startTime = startTime
            schedule.endTime = endTime
            schedule.validFrom = validFrom
            schedule.validUntil = hasEndDate ? validUntil : nil
        } else {
            let newSchedule = TrainingSchedule(
                group: group,
                dayOfWeek: selectedDayOfWeek,
                startTime: startTime,
                endTime: endTime,
                validFrom: validFrom,
                validUntil: hasEndDate ? validUntil : nil
            )
            modelContext.insert(newSchedule)
        }

        dismiss()
    }
}

#Preview {
    TrainingScheduleFormView(group: Group(name: "Gold"))
        .modelContainer(for: [Group.self, TrainingSchedule.self], inMemory: true)
}
