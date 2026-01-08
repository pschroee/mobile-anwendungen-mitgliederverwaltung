//
//  GroupDetailView.swift
//  mitgliederverwaltung
//

import SwiftUI

struct GroupDetailView: View {
    @Environment(\.dismiss) private var dismiss
    let groupId: String

    @State private var group: TrainingGroup?
    @State private var memberships: [GroupMembership] = []
    @State private var members: [Member] = []
    @State private var schedules: [TrainingSchedule] = []
    @State private var sessions: [TrainingSession] = []
    @State private var coaches: [Coach] = []
    @State private var attendances: [Attendance] = []

    @State private var showingAddSchedule = false
    @State private var showAllSchedules = false
    @State private var showingDeleteConfirmation = false
    @State private var isLoading = true
    @State private var observeTasks: [Task<Void, Never>] = []

    private var currentMembers: [Member] {
        let activeMemberIds = memberships
            .filter { $0.groupId == groupId && !$0.orsetRemoved && $0.endDate == nil }
            .map { $0.memberId }
        return members
            .filter { activeMemberIds.contains($0.id ?? "") && !$0.isDeleted }
            .sorted { $0.lastName < $1.lastName }
    }

    private var groupCoaches: [Coach] {
        coaches.filter { coach in
            guard let coachId = coach.id else { return false }
            return coach.assignedGroupIds.contains(groupId) &&
                   !coach.assignedGroupsTombstones.contains(groupId)
        }
    }

    private var filteredSchedules: [TrainingSchedule] {
        let today = Calendar.current.startOfDay(for: Date())
        return schedules
            .filter { $0.groupId == groupId }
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
        let groupScheduleIds = schedules.filter { $0.groupId == groupId }.compactMap { $0.id }
        return sessions
            .filter { groupScheduleIds.contains($0.scheduleId) && $0.date >= today && !$0.isCancelled }
            .sorted { $0.date < $1.date }
    }

    private func getSchedule(for session: TrainingSession) -> TrainingSchedule? {
        schedules.first { $0.id == session.scheduleId }
    }

    private func hasAttendanceRecords(for session: TrainingSession) -> Bool {
        guard let sessionId = session.id else { return false }
        return attendances.contains { $0.sessionId == sessionId }
    }

    var body: some View {
        List {
            if let group {
                Section(String.localized("group.info")) {
                    NavigationLink {
                        GroupFormView(groupId: groupId)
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
                        MembersListView(initialGroupFilter: groupId)
                    } label: {
                        LabeledContent(String.localized("group.members"), value: "\(currentMembers.count)")
                    }
                }

                if !groupCoaches.isEmpty {
                    Section(String.localized("group.coaches")) {
                        ForEach(groupCoaches) { coach in
                            Text(coach.fullName)
                        }
                    }
                }

                Section {
                    let allGroupSchedules = schedules.filter { $0.groupId == groupId }

                    if allGroupSchedules.isEmpty {
                        Text(String.localized("schedule.empty"))
                            .foregroundStyle(.secondary)
                    } else {
                        Toggle(String.localized("schedule.showAll"), isOn: $showAllSchedules)

                        if filteredSchedules.isEmpty {
                            Text(String.localized("schedule.allExpired"))
                                .foregroundStyle(.secondary)
                        } else {
                            ForEach(filteredSchedules) { schedule in
                                ScheduleRowView(schedule: schedule, groupId: groupId)
                            }
                            .onDelete(perform: deleteSchedules)
                        }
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
                    Section {
                        ForEach(upcomingSessions.prefix(14)) { session in
                            NavigationLink {
                                AttendanceCheckView(sessionId: session.id ?? "")
                            } label: {
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(session.date, style: .date)
                                            .font(.subheadline)
                                        if let schedule = getSchedule(for: session) {
                                            Text(schedule.timeRangeFormatted)
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                        }
                                    }
                                    Spacer()
                                    if hasAttendanceRecords(for: session) {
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
                    } header: {
                        Text(String.localized("attendance.upcoming"))
                    } footer: {
                        Text(String.localized("attendance.upcoming.hint"))
                    }
                }
            } else if isLoading {
                Section {
                    HStack {
                        Spacer()
                        ProgressView()
                        Spacer()
                    }
                }
            }
        }
        .navigationTitle(group?.name ?? "")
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
                if let group {
                    Task {
                        try? await FirebaseService.shared.deleteGroup(group)
                        dismiss()
                    }
                }
            }
        } message: {
            Text(String.localized("delete.group.message %@", group?.name ?? ""))
        }
        .sheet(isPresented: $showingAddSchedule) {
            TrainingScheduleFormView(groupId: groupId)
        }
        .task {
            await loadData()
        }
        .onDisappear {
            observeTasks.forEach { $0.cancel() }
        }
    }

    private func loadData() async {
        // Cancel and clear existing tasks before starting new ones
        observeTasks.forEach { $0.cancel() }
        observeTasks.removeAll()

        isLoading = true

        // Load group
        let groupTask = Task {
            if let loadedGroup = try? await FirebaseService.shared.getGroup(byId: groupId) {
                await MainActor.run {
                    group = loadedGroup
                    isLoading = false
                }
            }
        }
        observeTasks.append(groupTask)

        // Observe memberships for this group
        let membershipsTask = Task {
            for await updatedMemberships in FirebaseService.shared.observeGroupMemberships(groupId: groupId) {
                await MainActor.run {
                    memberships = updatedMemberships
                }
            }
        }
        observeTasks.append(membershipsTask)

        // Observe all members
        let membersTask = Task {
            for await updatedMembers in FirebaseService.shared.observeMembers() {
                await MainActor.run {
                    members = updatedMembers
                }
            }
        }
        observeTasks.append(membersTask)

        // Observe schedules
        let schedulesTask = Task {
            for await updatedSchedules in FirebaseService.shared.observeSchedules() {
                await MainActor.run {
                    schedules = updatedSchedules.filter { $0.groupId == groupId }
                }
            }
        }
        observeTasks.append(schedulesTask)

        // Observe sessions
        let sessionsTask = Task {
            for await updatedSessions in FirebaseService.shared.observeTrainingSessions() {
                await MainActor.run {
                    sessions = updatedSessions
                }
            }
        }
        observeTasks.append(sessionsTask)

        // Observe coaches
        let coachesTask = Task {
            for await updatedCoaches in FirebaseService.shared.observeCoaches() {
                await MainActor.run {
                    coaches = updatedCoaches
                }
            }
        }
        observeTasks.append(coachesTask)

        // Observe all attendances (for checking if sessions have records)
        let attendancesTask = Task {
            for await updatedAttendances in FirebaseService.shared.observeAllAttendances() {
                await MainActor.run {
                    attendances = updatedAttendances
                }
            }
        }
        observeTasks.append(attendancesTask)
    }

    private func deleteSchedules(at offsets: IndexSet) {
        for index in offsets {
            let schedule = filteredSchedules[index]
            Task {
                try? await FirebaseService.shared.deleteSchedule(schedule)
            }
        }
    }
}

struct ScheduleRowView: View {
    let schedule: TrainingSchedule
    let groupId: String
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
            TrainingScheduleFormView(groupId: groupId, schedule: schedule)
        }
    }
}

#Preview {
    NavigationStack {
        GroupDetailView(groupId: "preview-group-id")
    }
}
