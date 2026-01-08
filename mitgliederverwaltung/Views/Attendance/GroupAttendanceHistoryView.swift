//
//  GroupAttendanceHistoryView.swift
//  mitgliederverwaltung
//

import SwiftUI

struct GroupAttendanceHistoryView: View {
    let group: TrainingGroup

    @State private var sessions: [TrainingSession] = []
    @State private var schedules: [TrainingSchedule] = []
    @State private var attendances: [Attendance] = []
    @State private var memberships: [GroupMembership] = []
    @State private var members: [Member] = []
    @State private var observeTasks: [Task<Void, Never>] = []

    private var memberCount: Int {
        let activeMemberIds = memberships.filter { $0.isActive }.map { $0.memberId }
        return members.filter { member in
            guard let id = member.id else { return false }
            return activeMemberIds.contains(id) && !member.isDeleted
        }.count
    }

    private let firebaseService = FirebaseService.shared

    private var allSessions: [TrainingSession] {
        // Filter sessions by schedules that belong to this group
        let groupScheduleIds = schedules.filter { $0.groupId == group.id }.compactMap { $0.id }
        return sessions
            .filter { groupScheduleIds.contains($0.scheduleId) }
            .sorted { $0.date > $1.date }
    }

    private var pastSessions: [TrainingSession] {
        let today = Calendar.current.startOfDay(for: Date())
        return allSessions.filter { $0.date < today }
    }

    private var upcomingSessions: [TrainingSession] {
        let today = Calendar.current.startOfDay(for: Date())
        return allSessions.filter { $0.date >= today }.reversed()
    }

    var body: some View {
        List {
            if !upcomingSessions.isEmpty {
                Section(String.localized("attendance.upcoming")) {
                    ForEach(upcomingSessions.prefix(5), id: \.id) { session in
                        NavigationLink {
                            AttendanceCheckView(sessionId: session.id ?? "")
                        } label: {
                            HistorySessionRow(
                                session: session,
                                memberCount: memberCount,
                                attendances: attendancesForSession(session),
                                schedule: scheduleForSession(session)
                            )
                        }
                    }
                }
            }

            if !pastSessions.isEmpty {
                Section(String.localized("attendance.history")) {
                    ForEach(pastSessions, id: \.id) { session in
                        NavigationLink {
                            AttendanceCheckView(sessionId: session.id ?? "")
                        } label: {
                            HistorySessionRow(
                                session: session,
                                memberCount: memberCount,
                                attendances: attendancesForSession(session),
                                schedule: scheduleForSession(session)
                            )
                        }
                    }
                }
            }

            if allSessions.isEmpty {
                ContentUnavailableView {
                    Label(String.localized("attendance.noHistory.title"), systemImage: "calendar")
                } description: {
                    Text(String.localized("attendance.noHistory.description"))
                }
            }
        }
        .navigationTitle(group.name)
        .task {
            await observeData()
        }
        .onDisappear {
            observeTasks.forEach { $0.cancel() }
        }
    }

    private func attendancesForSession(_ session: TrainingSession) -> [Attendance] {
        guard let sessionId = session.id else { return [] }
        let deletedMemberIds = Set(members.filter { $0.isDeleted }.compactMap { $0.id })
        return attendances.filter {
            $0.sessionId == sessionId && !deletedMemberIds.contains($0.memberId)
        }
    }

    private func scheduleForSession(_ session: TrainingSession) -> TrainingSchedule? {
        schedules.first { $0.id == session.scheduleId }
    }

    private func observeData() async {
        // Cancel and clear existing tasks before starting new ones
        observeTasks.forEach { $0.cancel() }
        observeTasks.removeAll()

        // Observe sessions
        let sessionsTask = Task {
            for await sessionList in firebaseService.observeTrainingSessions() {
                await MainActor.run {
                    sessions = sessionList
                }
            }
        }
        observeTasks.append(sessionsTask)

        // Observe schedules
        let schedulesTask = Task {
            for await scheduleList in firebaseService.observeSchedules() {
                await MainActor.run {
                    schedules = scheduleList
                }
            }
        }
        observeTasks.append(schedulesTask)

        // Observe all attendances
        let attendancesTask = Task {
            for await attendanceList in firebaseService.observeAllAttendances() {
                await MainActor.run {
                    attendances = attendanceList
                }
            }
        }
        observeTasks.append(attendancesTask)

        // Observe group memberships
        if let groupId = group.id {
            let membershipsTask = Task {
                for await membershipList in firebaseService.observeGroupMemberships(groupId: groupId) {
                    await MainActor.run {
                        memberships = membershipList
                    }
                }
            }
            observeTasks.append(membershipsTask)
        }

        // Observe members
        let membersTask = Task {
            for await memberList in firebaseService.observeMembers() {
                await MainActor.run {
                    members = memberList
                }
            }
        }
        observeTasks.append(membersTask)
    }
}

struct HistorySessionRow: View {
    let session: TrainingSession
    let memberCount: Int
    let attendances: [Attendance]
    let schedule: TrainingSchedule?

    private var presentCount: Int {
        attendances.filter { $0.status == .present || $0.status == .late }.count
    }

    private var hasAttendance: Bool {
        !attendances.isEmpty
    }

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(session.date, style: .date)
                    .font(.subheadline)

                if let schedule = schedule {
                    Text(schedule.dayOfWeekName)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer()

            if session.isCancelled {
                Text(String.localized("attendance.cancelled"))
                    .font(.caption)
                    .foregroundStyle(.red)
            } else if hasAttendance {
                HStack(spacing: 4) {
                    Text("\(presentCount)/\(memberCount)")
                        .font(.subheadline)
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                        .font(.caption)
                }
            } else {
                Text(String.localized("attendance.notRecorded"))
                    .font(.caption)
                    .foregroundStyle(.orange)
            }
        }
    }
}

#Preview {
    NavigationStack {
        GroupAttendanceHistoryView(group: TrainingGroup(name: "Gold"))
    }
}
