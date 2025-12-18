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

    @State private var currentSchedule: TrainingSchedule?
    @State private var selectedDayOfWeek = 2 // Monday
    @State private var startTime = Calendar.current.date(from: DateComponents(hour: 18, minute: 0)) ?? Date()
    @State private var endTime = Calendar.current.date(from: DateComponents(hour: 20, minute: 0)) ?? Date()
    @State private var validFrom = Date()
    @State private var hasEndDate = false
    @State private var validUntil = Calendar.current.date(byAdding: .month, value: 6, to: Date()) ?? Date()
    @State private var showingDeleteConfirmation = false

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
            .navigationTitle(schedule != nil ? String.localized("schedule.edit") : String.localized("schedule.add"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "chevron.left")
                    }
                }

                if schedule != nil {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button {
                            showingDeleteConfirmation = true
                        } label: {
                            Image(systemName: "trash")
                                .foregroundStyle(.red)
                        }
                    }
                } else {
                    ToolbarItem(placement: .confirmationAction) {
                        Button(String.localized("add")) {
                            createNewSchedule()
                        }
                    }
                }
            }
            .alert(
                String.localized("delete.schedule.title"),
                isPresented: $showingDeleteConfirmation
            ) {
                Button(String.localized("cancel"), role: .cancel) {}
                Button(String.localized("delete"), role: .destructive) {
                    if let currentSchedule {
                        modelContext.delete(currentSchedule)
                        try? modelContext.save()
                        dismiss()
                    }
                }
            } message: {
                Text(String.localized("delete.schedule.message"))
            }
            .onAppear {
                if let schedule {
                    currentSchedule = schedule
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
            .onChange(of: selectedDayOfWeek) { saveChanges() }
            .onChange(of: startTime) { saveChanges() }
            .onChange(of: endTime) { saveChanges() }
            .onChange(of: validFrom) { saveChanges() }
            .onChange(of: hasEndDate) { saveChanges() }
            .onChange(of: validUntil) { saveChanges() }
        }
    }

    private func saveChanges() {
        guard let currentSchedule else { return }
        currentSchedule.dayOfWeek = selectedDayOfWeek
        currentSchedule.startTime = startTime
        currentSchedule.endTime = endTime
        currentSchedule.validFrom = validFrom
        currentSchedule.validUntil = hasEndDate ? validUntil : nil
        try? modelContext.save()
    }

    private func createNewSchedule() {
        let newSchedule = TrainingSchedule(
            group: group,
            dayOfWeek: selectedDayOfWeek,
            startTime: startTime,
            endTime: endTime,
            validFrom: validFrom,
            validUntil: hasEndDate ? validUntil : nil
        )
        modelContext.insert(newSchedule)
        try? modelContext.save()

        // Generate sessions for the new schedule
        let service = SessionGeneratorService(modelContext: modelContext)
        service.generateUpcomingSessions(weeksAhead: 8)

        dismiss()
    }
}

#Preview {
    TrainingScheduleFormView(group: Group(name: "Gold"))
        .modelContainer(for: [Group.self, TrainingSchedule.self], inMemory: true)
}
