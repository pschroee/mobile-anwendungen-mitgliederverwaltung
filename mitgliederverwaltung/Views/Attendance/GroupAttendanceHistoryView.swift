//
//  GroupAttendanceHistoryView.swift
//  mitgliederverwaltung
//

import SwiftUI
import SwiftData

struct GroupAttendanceHistoryView: View {
    let group: Group

    private var allSessions: [TrainingSession] {
        var sessions: [TrainingSession] = []
        for schedule in group.trainingSchedules {
            sessions.append(contentsOf: schedule.sessions)
        }
        return sessions.sorted { $0.date > $1.date }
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
                Section(String(localized: "attendance.upcoming")) {
                    ForEach(upcomingSessions.prefix(5)) { session in
                        NavigationLink {
                            AttendanceCheckView(session: session)
                        } label: {
                            HistorySessionRow(session: session, memberCount: group.memberCount)
                        }
                    }
                }
            }

            if !pastSessions.isEmpty {
                Section(String(localized: "attendance.history")) {
                    ForEach(pastSessions) { session in
                        NavigationLink {
                            AttendanceCheckView(session: session)
                        } label: {
                            HistorySessionRow(session: session, memberCount: group.memberCount)
                        }
                    }
                }
            }

            if allSessions.isEmpty {
                ContentUnavailableView {
                    Label(String(localized: "attendance.noHistory.title"), systemImage: "calendar")
                } description: {
                    Text(String(localized: "attendance.noHistory.description"))
                }
            }
        }
        .navigationTitle(group.name)
    }
}

struct HistorySessionRow: View {
    let session: TrainingSession
    let memberCount: Int

    private var presentCount: Int {
        session.attendanceRecords.filter { $0.status == .present || $0.status == .late }.count
    }

    private var hasAttendance: Bool {
        !session.attendanceRecords.isEmpty
    }

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(session.date, style: .date)
                    .font(.subheadline)

                if let schedule = session.schedule {
                    Text(schedule.dayOfWeekName)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer()

            if session.isCancelled {
                Text(String(localized: "attendance.cancelled"))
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
                Text(String(localized: "attendance.notRecorded"))
                    .font(.caption)
                    .foregroundStyle(.orange)
            }
        }
    }
}

#Preview {
    NavigationStack {
        GroupAttendanceHistoryView(group: Group(name: "Gold"))
    }
}
