//
//  GroupDetailView.swift
//  mitgliederverwaltung
//

import SwiftUI
import SwiftData

struct GroupDetailView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    let group: Group
    @State private var showingAddSchedule = false
    @State private var showAllSchedules = false
    @State private var showingDeleteConfirmation = false
    @Query private var allMemberships: [GroupMembership]
    @Query private var allSessions: [TrainingSession]

    private var currentMembers: [Swimmer] {
        allMemberships
            .filter { $0.group?.id == group.id && $0.endDate == nil }
            .compactMap { $0.swimmer }
            .sorted { $0.lastName < $1.lastName }
    }

    private var filteredSchedules: [TrainingSchedule] {
        let today = Calendar.current.startOfDay(for: Date())
        return group.trainingSchedules
            .filter { schedule in
                if showAllSchedules {
                    return true
                }
                guard let validUntil = schedule.validUntil else {
                    return true
                }
                return validUntil >= today
            }
            .sorted(by: { $0.dayOfWeek < $1.dayOfWeek })
    }

    private var upcomingSessions: [TrainingSession] {
        let today = Calendar.current.startOfDay(for: Date())
        return allSessions
            .filter { $0.group?.id == group.id && $0.date >= today && !$0.isCancelled }
            .sorted { $0.date < $1.date }
    }

    var body: some View {
        List {
            Section(String.localized("group.info")) {
                NavigationLink {
                    GroupFormView(group: group)
                } label: {
                    HStack {
                        Text(String.localized("group.name"))
                        Spacer()
                        if let colorHex = group.colorHex {
                            Circle()
                                .fill(Color(hex: colorHex))
                                .frame(width: 16, height: 16)
                        }
                        Text(group.name)
                            .foregroundStyle(.secondary)
                    }
                }
                NavigationLink {
                    SwimmersListView(initialGroupFilter: group.id)
                } label: {
                    LabeledContent(String.localized("group.memberCount"), value: "\(currentMembers.count)")
                }
            }

            if !group.coaches.isEmpty {
                Section(String.localized("group.coaches")) {
                    ForEach(group.coaches) { coach in
                        Text(coach.fullName)
                    }
                }
            }

            Section {
                if group.trainingSchedules.isEmpty {
                    Text(String.localized("schedule.empty"))
                        .foregroundStyle(.secondary)
                } else {
                    Toggle(String.localized("schedule.showAll"), isOn: $showAllSchedules)

                    ForEach(filteredSchedules) { schedule in
                        ScheduleRowView(schedule: schedule, group: group)
                    }
                    .onDelete(perform: deleteSchedules)
                }

                Button {
                    showingAddSchedule = true
                } label: {
                    Label(String.localized("schedule.add"), systemImage: "plus.circle")
                }
            } header: {
                Text(String.localized("group.schedule"))
            }

            if !upcomingSessions.isEmpty {
                Section(String.localized("attendance.upcoming")) {
                    ForEach(upcomingSessions.prefix(5)) { session in
                        NavigationLink {
                            AttendanceCheckView(session: session)
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(session.date, style: .date)
                                        .font(.subheadline)
                                    if let schedule = session.schedule {
                                        Text(schedule.timeRangeFormatted)
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                }
                                Spacer()
                                if !session.attendanceRecords.isEmpty {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(.green)
                                } else {
                                    Text(String.localized("attendance.notRecorded"))
                                        .font(.caption)
                                        .foregroundStyle(.orange)
                                }
                            }
                        }
                    }
                }
            }

        }
        .navigationTitle(group.name)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showingDeleteConfirmation = true
                } label: {
                    Image(systemName: "trash")
                        .foregroundStyle(.red)
                }
            }
        }
        .alert(
            String.localized("delete.group.title"),
            isPresented: $showingDeleteConfirmation
        ) {
            Button(String.localized("cancel"), role: .cancel) {}
            Button(String.localized("delete"), role: .destructive) {
                modelContext.delete(group)
                try? modelContext.save()
                dismiss()
            }
        } message: {
            Text(String.localized("delete.group.message %@", group.name))
        }
        .navigationDestination(for: Swimmer.self) { swimmer in
            SwimmerFormView(swimmer: swimmer)
        }
        .sheet(isPresented: $showingAddSchedule) {
            TrainingScheduleFormView(group: group)
        }
    }

    private func deleteSchedules(at offsets: IndexSet) {
        for index in offsets {
            let schedule = filteredSchedules[index]
            modelContext.delete(schedule)
        }
    }
}

struct ScheduleRowView: View {
    let schedule: TrainingSchedule
    let group: Group
    @State private var showingEditSheet = false

    var body: some View {
        Button {
            showingEditSheet = true
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(schedule.dayOfWeekName)
                        .foregroundStyle(.primary)
                    Text(schedule.timeRangeFormatted)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                if let validUntil = schedule.validUntil {
                    Text(String.localized("schedule.until %@", validUntil.formatted(date: .abbreviated, time: .omitted)))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }

                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }
        }
        .sheet(isPresented: $showingEditSheet) {
            TrainingScheduleFormView(group: group, schedule: schedule)
        }
    }
}

#Preview {
    NavigationStack {
        GroupDetailView(group: Group(name: "Gold", displayOrder: 1, colorHex: "#FFD700"))
    }
    .modelContainer(for: [Group.self, TrainingSchedule.self], inMemory: true)
}
