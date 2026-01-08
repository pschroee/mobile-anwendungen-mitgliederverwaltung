//
//  AttendanceCheckView.swift
//  mitgliederverwaltung
//

import SwiftUI
import FirebaseAuth

struct AttendanceCheckView: View {
    @Environment(\.dismiss) private var dismiss

    let sessionId: String

    @State private var session: TrainingSession?
    @State private var group: TrainingGroup?
    @State private var groupMembers: [Member] = []
    @State private var groupMemberships: [GroupMembership] = []
    @State private var attendanceRecords: [Attendance] = []
    @State private var attendanceStates: [String: AttendanceStatus] = [:]
    @State private var isLoading = true
    @State private var attendanceTask: Task<Void, Never>?
    @State private var membersTask: Task<Void, Never>?
    @State private var scheduleTask: Task<Void, Never>?
    @State private var schedules: [TrainingSchedule] = []

    private let firebaseService = FirebaseService.shared
    private let syncService = SyncService.shared
    private let authService = AuthService.shared

    /// Count of active members who were in the group at the session date
    private var activeMemberCount: Int {
        guard let sessionDate = session?.date else { return 0 }
        return groupMembers.filter { member in
            guard let memberId = member.id else { return false }
            return !member.isDeleted && wasMemberInGroupAtDate(memberId: memberId, date: sessionDate)
        }.count
    }

    /// Members to display: members who were in the group at session date + deleted members with existing attendance records
    private var displayableMembers: [Member] {
        guard let sessionDate = session?.date else { return [] }
        let memberIdsWithAttendance = Set(attendanceRecords.map { $0.memberId })

        return groupMembers.filter { member in
            guard let memberId = member.id else { return false }

            if member.isDeleted {
                // Deleted members: only show if they have attendance records for this session
                return memberIdsWithAttendance.contains(memberId)
            } else {
                // Active members: only show if their membership was valid at session date
                return wasMemberInGroupAtDate(memberId: memberId, date: sessionDate)
            }
        }
    }

    /// Check if a member was in the group at a specific date based on membership period
    private func wasMemberInGroupAtDate(memberId: String, date: Date) -> Bool {
        let memberMemberships = groupMemberships.filter { $0.memberId == memberId }

        return memberMemberships.contains { membership in
            let startOfSessionDay = Calendar.current.startOfDay(for: date)
            let startOfMembershipDay = Calendar.current.startOfDay(for: membership.startDate)

            // Member had joined by session date
            guard startOfMembershipDay <= startOfSessionDay else { return false }

            // Member hadn't left yet (endDate is nil or >= session date)
            if let endDate = membership.endDate {
                let startOfEndDay = Calendar.current.startOfDay(for: endDate)
                return startOfEndDay >= startOfSessionDay
            }

            return true
        }
    }

    private var presentCount: Int {
        guard let sessionDate = session?.date else { return 0 }
        // Only count attendance for active (non-deleted) members who were in group at session date
        return groupMembers
            .filter { member in
                guard let memberId = member.id else { return false }
                return !member.isDeleted && wasMemberInGroupAtDate(memberId: memberId, date: sessionDate)
            }
            .compactMap { $0.id }
            .filter { memberId in
                let status = attendanceStates[memberId]
                return status == .present || status == .late
            }
            .count
    }

    private var currentCoachId: String {
        authService.currentCoachId ?? authService.currentUser?.uid ?? "unknown"
    }

    private var currentSchedule: TrainingSchedule? {
        guard let session = session else { return nil }
        return schedules.first { $0.id == session.scheduleId }
    }

    var body: some View {
        SwiftUI.Group {
            if isLoading {
                ProgressView()
            } else if let session = session {
                attendanceContent(session: session)
            } else {
                ContentUnavailableView(
                    String.localized("attendance.sessionNotFound"),
                    systemImage: "exclamationmark.triangle"
                )
            }
        }
        .navigationTitle(group?.name ?? "")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await loadData()
        }
        .onDisappear {
            attendanceTask?.cancel()
            membersTask?.cancel()
            scheduleTask?.cancel()
        }
    }

    @ViewBuilder
    private func attendanceContent(session: TrainingSession) -> some View {
        List {
            Section {
                HStack {
                    VStack(alignment: .leading) {
                        Text(session.date, style: .date)
                            .font(.headline)
                        if let schedule = currentSchedule {
                            Text(schedule.timeRangeFormatted)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    }

                    Spacer()

                    if session.isCancelled {
                        Text(String.localized("attendance.cancelled"))
                            .font(.title3)
                            .foregroundStyle(.red)
                    } else {
                        VStack(alignment: .trailing) {
                            Text("\(presentCount)/\(activeMemberCount)")
                                .font(.title2)
                                .fontWeight(.semibold)
                            Text(String.localized("attendance.present"))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }

            if !session.isCancelled {
                Section(String.localized("attendance.members")) {
                    if displayableMembers.isEmpty {
                        Text(String.localized("attendance.noMembers.description"))
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(displayableMembers) { member in
                            if let memberId = member.id {
                                AttendanceRowView(
                                    member: member,
                                    status: attendanceStates[memberId] ?? .unknown,
                                    isDisabled: session.isCancelled,
                                    onStatusChange: { newStatus in
                                        attendanceStates[memberId] = newStatus
                                        Task {
                                            await saveAttendance(for: member, status: newStatus)
                                        }
                                    }
                                )
                            }
                        }
                    }
                }

                Section {
                    Button {
                        markAllPresent()
                    } label: {
                        Label(String.localized("attendance.markAllPresent"), systemImage: "checkmark.circle")
                    }

                    Button {
                        markAllAbsent()
                    } label: {
                        Label(String.localized("attendance.markAllAbsent"), systemImage: "xmark.circle")
                    }
                }
            }

            Section {
                Button {
                    Task {
                        await toggleCancelled()
                    }
                } label: {
                    Label(
                        session.isCancelled ? String.localized("attendance.reactivateSession") : String.localized("attendance.cancelSession"),
                        systemImage: session.isCancelled ? "arrow.uturn.backward.circle" : "xmark.circle.fill"
                    )
                    .foregroundStyle(session.isCancelled ? .blue : .red)
                }
            }
        }
    }

    private func loadData() async {
        isLoading = true

        // Load session
        do {
            session = try await firebaseService.getTrainingSession(byId: sessionId)
        } catch {
            print("Error loading session: \(error)")
        }

        guard let session = session else {
            isLoading = false
            return
        }

        // Start observing schedules
        scheduleTask = Task {
            for await scheduleList in firebaseService.observeSchedules() {
                self.schedules = scheduleList
                // Update group when schedule changes
                if let groupId = currentSchedule?.groupId {
                    do {
                        self.group = try await firebaseService.getGroup(byId: groupId)
                        // Start observing group members if not already observing
                        if membersTask == nil {
                            membersTask = Task {
                                for await memberships in firebaseService.observeGroupMemberships(groupId: groupId) {
                                    // Store all non-removed memberships for date filtering
                                    let validMemberships = memberships.filter { !$0.orsetRemoved }
                                    self.groupMemberships = validMemberships
                                    await loadMembers(for: validMemberships)
                                }
                            }
                        }
                    } catch {
                        print("Error loading group: \(error)")
                    }
                }
            }
        }

        // Start observing attendances
        attendanceTask = Task {
            for await attendances in firebaseService.observeAttendances(sessionId: sessionId) {
                self.attendanceRecords = attendances
                updateAttendanceStates()
            }
        }

        isLoading = false
    }

    private func loadMembers(for memberships: [GroupMembership]) async {
        var members: [Member] = []
        for membership in memberships {
            do {
                if let member = try await firebaseService.getMember(byId: membership.memberId) {
                    members.append(member)
                }
            } catch {
                print("Error loading member: \(error)")
            }
        }
        groupMembers = members.sorted { $0.lastName < $1.lastName }
        initializeMissingAttendanceStates()
    }

    private func updateAttendanceStates() {
        for record in attendanceRecords {
            attendanceStates[record.memberId] = record.status
        }
        initializeMissingAttendanceStates()
    }

    private func initializeMissingAttendanceStates() {
        // Only initialize states for displayable, non-deleted members
        // This prevents states from being set for members outside their membership period
        for member in displayableMembers where !member.isDeleted {
            if let memberId = member.id, attendanceStates[memberId] == nil {
                attendanceStates[memberId] = .unknown
            }
        }
    }

    private func markAllPresent() {
        // Only mark active (non-deleted) members who are valid at session date
        for member in displayableMembers where !member.isDeleted {
            if let memberId = member.id {
                attendanceStates[memberId] = .present
            }
        }
        Task {
            await saveAllAttendance()
        }
    }

    private func markAllAbsent() {
        // Only mark active (non-deleted) members who are valid at session date
        for member in displayableMembers where !member.isDeleted {
            if let memberId = member.id {
                attendanceStates[memberId] = .absent
            }
        }
        Task {
            await saveAllAttendance()
        }
    }

    private func saveAttendance(for member: Member, status: AttendanceStatus) async {
        guard let memberId = member.id else { return }

        let update = syncService.createAttendanceUpdate(status: status, coachId: currentCoachId)

        // Find existing attendance record
        if var existingAttendance = attendanceRecords.first(where: { $0.memberId == memberId }) {
            // Apply LWW-Register update
            syncService.applyAttendanceUpdate(to: &existingAttendance, update: update)

            do {
                try await firebaseService.saveAttendance(existingAttendance)
            } catch {
                print("Error saving attendance: \(error)")
            }
        } else {
            // Create new attendance record
            let historyEntry = AttendanceHistoryEntry(
                status: status,
                coachId: currentCoachId,
                deviceId: update.deviceId,
                timestamp: update.timestamp
            )

            let attendance = Attendance(
                memberId: memberId,
                sessionId: sessionId,
                status: status,
                lwwTimestamp: update.timestamp,
                lwwCoachId: currentCoachId,
                lwwDeviceId: update.deviceId,
                history: [historyEntry]
            )

            do {
                try await firebaseService.saveAttendance(attendance)
            } catch {
                print("Error saving attendance: \(error)")
            }
        }
    }

    private func saveAllAttendance() async {
        // Only save attendance for displayable, non-deleted members
        for member in displayableMembers where !member.isDeleted {
            if let memberId = member.id, let status = attendanceStates[memberId] {
                await saveAttendance(for: member, status: status)
            }
        }
    }

    private func toggleCancelled() async {
        guard var updatedSession = session else { return }
        updatedSession.isCancelled.toggle()
        updatedSession.updatedAt = Date()

        do {
            try await firebaseService.saveTrainingSession(updatedSession)
            session = updatedSession
        } catch {
            print("Error toggling session cancelled state: \(error)")
        }
    }
}

struct AttendanceRowView: View {
    let member: Member
    let status: AttendanceStatus
    let isDisabled: Bool
    let onStatusChange: (AttendanceStatus) -> Void

    private var isEffectivelyDisabled: Bool {
        isDisabled || member.isDeleted
    }

    var body: some View {
        HStack {
            if member.isDeleted {
                HStack(spacing: 4) {
                    Text(member.fullName)
                    Text("(\(String.localized("member.deleted")))")
                        .foregroundStyle(.secondary)
                }
            } else {
                Text(member.fullName)
                    .foregroundStyle(isDisabled ? .secondary : .primary)
            }

            Spacer()

            HStack(spacing: 12) {
                ForEach(AttendanceStatus.selectableStatuses, id: \.self) { statusOption in
                    if member.isDeleted {
                        // For deleted members: show status clearly without interaction
                        Image(systemName: statusOption.iconName)
                            .font(.title3)
                            .foregroundStyle(statusColor(for: statusOption))
                            .opacity(status == statusOption ? 1.0 : 0.3)
                    } else {
                        // For active members: interactive buttons
                        Button {
                            if !isDisabled {
                                onStatusChange(statusOption)
                            }
                        } label: {
                            Image(systemName: statusOption.iconName)
                                .font(.title3)
                                .foregroundStyle(statusColor(for: statusOption))
                                .opacity(status == statusOption ? 1.0 : 0.3)
                        }
                        .buttonStyle(.plain)
                        .disabled(isDisabled)
                    }
                }
            }
        }
        .padding(.vertical, 4)
    }

    private func statusColor(for status: AttendanceStatus) -> Color {
        switch status {
        case .unknown: return .gray
        case .present: return .green
        case .absent: return .red
        case .excused: return .blue
        case .late: return .orange
        }
    }
}

#Preview {
    NavigationStack {
        AttendanceCheckView(sessionId: "preview-session-id")
    }
}
