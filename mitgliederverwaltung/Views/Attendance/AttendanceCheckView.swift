//
//  AttendanceCheckView.swift
//  mitgliederverwaltung
//

import SwiftUI
import SwiftData

struct AttendanceCheckView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let session: TrainingSession

    @State private var attendanceStates: [UUID: AttendanceStatus] = [:]

    private var group: Group? {
        session.group
    }

    private var groupMembers: [Member] {
        group?.currentMembers.sorted { $0.lastName < $1.lastName } ?? []
    }

    private var presentCount: Int {
        attendanceStates.values.filter { $0 == .present || $0 == .late }.count
    }

    var body: some View {
        List {
            if session.isCancelled {
                Section {
                    HStack {
                        Image(systemName: "xmark.circle.fill")
                        Text(String.localized("attendance.sessionCancelled"))
                            .fontWeight(.semibold)
                    }
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .listRowBackground(Color.red)
                }
            }

            Section {
                HStack {
                    VStack(alignment: .leading) {
                        Text(session.date, style: .date)
                            .font(.headline)
                        if let schedule = session.schedule {
                            Text(schedule.timeRangeFormatted)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    }

                    Spacer()

                    VStack(alignment: .trailing) {
                        Text("\(presentCount)/\(groupMembers.count)")
                            .font(.title2)
                            .fontWeight(.semibold)
                        Text(String.localized("attendance.present"))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            Section(String.localized("attendance.members")) {
                if groupMembers.isEmpty {
                    Text(String.localized("attendance.noMembers.description"))
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(groupMembers) { member in
                        AttendanceRowView(
                            member: member,
                            status: attendanceStates[member.id] ?? .absent,
                            onStatusChange: { newStatus in
                                attendanceStates[member.id] = newStatus
                                saveAttendance(for: member, status: newStatus)
                            }
                        )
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

            Section {
                Button {
                    toggleCancelled()
                } label: {
                    Label(
                        session.isCancelled ? String.localized("attendance.reactivateSession") : String.localized("attendance.cancelSession"),
                        systemImage: session.isCancelled ? "arrow.uturn.backward.circle" : "xmark.circle.fill"
                    )
                    .foregroundStyle(session.isCancelled ? .blue : .red)
                }
            }
        }
        .navigationTitle(group?.name ?? "")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            loadExistingAttendance()
        }
    }

    private func loadExistingAttendance() {
        // Load existing attendance records
        for record in session.attendanceRecords {
            if let swimmerId = record.swimmer?.id {
                attendanceStates[swimmerId] = record.status
            }
        }

        // Initialize missing members as absent
        for swimmer in members {
            if attendanceStates[swimmer.id] == nil {
                attendanceStates[swimmer.id] = .absent
            }
        }
    }

    private func markAllPresent() {
        for swimmer in members {
            attendanceStates[swimmer.id] = .present
        }
        saveAllAttendance()
    }

    private func markAllAbsent() {
        for swimmer in members {
            attendanceStates[swimmer.id] = .absent
        }
        saveAllAttendance()
    }

    private func saveAttendance(for swimmer: Swimmer, status: AttendanceStatus) {
        // Remove existing record for this swimmer
        if let existingRecord = session.attendanceRecords.first(where: { $0.swimmer?.id == swimmer.id }) {
            modelContext.delete(existingRecord)
        }

        // Create new record
        let attendance = Attendance(swimmer: swimmer, session: session, status: status)
        modelContext.insert(attendance)

        try? modelContext.save()
    }

    private func saveAllAttendance() {
        // Remove all existing records
        for record in session.attendanceRecords {
            modelContext.delete(record)
        }

        // Create new records for all members
        for swimmer in members {
            if let status = attendanceStates[swimmer.id] {
                let attendance = Attendance(swimmer: swimmer, session: session, status: status)
                modelContext.insert(attendance)
            }
        }

        try? modelContext.save()
    }

    private func toggleCancelled() {
        session.isCancelled.toggle()
        try? modelContext.save()
    }
}

struct AttendanceRowView: View {
    let swimmer: Swimmer
    let status: AttendanceStatus
    let onStatusChange: (AttendanceStatus) -> Void

    var body: some View {
        HStack {
            Text(swimmer.fullName)

            Spacer()

            HStack(spacing: 12) {
                ForEach([AttendanceStatus.present, .absent, .excused, .late], id: \.self) { statusOption in
                    Button {
                        onStatusChange(statusOption)
                    } label: {
                        Image(systemName: statusOption.iconName)
                            .font(.title3)
                            .foregroundStyle(statusColor(for: statusOption))
                            .opacity(status == statusOption ? 1.0 : 0.3)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(.vertical, 4)
    }

    private func statusColor(for status: AttendanceStatus) -> Color {
        switch status {
        case .present: return .green
        case .absent: return .red
        case .excused: return .blue
        case .late: return .orange
        }
    }
}

#Preview {
    let config = ModelConfiguration(isStoredInMemoryOnly: true)
    let container = try! ModelContainer(for: TrainingSession.self, configurations: config)

    let group = Group(name: "Gold")
    let schedule = TrainingSchedule(group: group, dayOfWeek: 2, startTime: Date(), endTime: Date())
    let session = TrainingSession(schedule: schedule, date: Date())

    return NavigationStack {
        AttendanceCheckView(session: session)
    }
    .modelContainer(container)
}
