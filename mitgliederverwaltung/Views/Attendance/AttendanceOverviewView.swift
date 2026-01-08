//
//  AttendanceOverviewView.swift
//  mitgliederverwaltung
//

import SwiftUI

struct AttendanceOverviewView: View {
    @State private var groups: [TrainingGroup] = []
    @State private var sessions: [TrainingSession] = []
    @State private var schedules: [TrainingSchedule] = []
    @State private var selectedDate = Date()

    private var firebaseService: FirebaseService { FirebaseService.shared }

    var body: some View {
        List {
            Section {
                DatePicker(selection: $selectedDate, displayedComponents: .date) {
                    Label(String.localized("attendance.date"), systemImage: "calendar")
                }
                .datePickerStyle(.compact)
            }

            Section(String.localized("attendance.sessionsForDate")) {
                let sessionsForDate = getSessionsForDate(selectedDate)

                if sessionsForDate.isEmpty {
                    if schedules.isEmpty {
                        Text(String.localized("attendance.noSchedules"))
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical)
                    } else {
                        Text(String.localized("attendance.noSessions"))
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical)
                    }
                } else {
                    ForEach(sessionsForDate, id: \.id) { session in
                        if let schedule = getSchedule(for: session),
                           let group = getGroup(for: schedule) {
                            NavigationLink {
                                AttendanceCheckView(sessionId: session.id ?? "")
                            } label: {
                                SessionRowView(
                                    session: session,
                                    group: group,
                                    schedule: schedule
                                )
                            }
                        }
                    }
                }
            }

            Section(String.localized("attendance.quickAccess")) {
                ForEach(groups) { group in
                    NavigationLink {
                        GroupAttendanceHistoryView(group: group)
                    } label: {
                        HStack {
                            if let colorHex = group.colorHex {
                                Circle()
                                    .fill(Color(hex: colorHex))
                                    .frame(width: 12, height: 12)
                            }
                            Text(group.name)
                            Spacer()
                        }
                    }
                }
            }
        }
        .navigationTitle(String.localized("attendance.title"))
        .task {
            await SessionGeneratorService.shared.generateUpcomingSessions()
        }
        .task {
            await observeGroups()
        }
        .task {
            await observeSessions()
        }
        .task {
            await observeSchedules()
        }
    }

    private func getSessionsForDate(_ date: Date) -> [TrainingSession] {
        let calendar = Calendar.current
        let startOfDay = calendar.startOfDay(for: date)
        let endOfDay = calendar.date(byAdding: .day, value: 1, to: startOfDay) ?? startOfDay

        return sessions
            .filter { session in
                return session.date >= startOfDay &&
                       session.date < endOfDay
            }
            .sorted { session1, session2 in
                // Cancelled sessions at the end
                if session1.isCancelled != session2.isCancelled {
                    return !session1.isCancelled
                }
                let schedule1 = getSchedule(for: session1)
                let schedule2 = getSchedule(for: session2)
                return (schedule1?.startTime ?? Date()) < (schedule2?.startTime ?? Date())
            }
    }

    private func getSchedule(for session: TrainingSession) -> TrainingSchedule? {
        schedules.first { $0.id == session.scheduleId }
    }

    private func getGroup(for schedule: TrainingSchedule) -> TrainingGroup? {
        groups.first { $0.id == schedule.groupId }
    }

    private func observeGroups() async {
        for await groupList in firebaseService.observeGroups() {
            groups = groupList
        }
    }

    private func observeSessions() async {
        for await sessionList in firebaseService.observeTrainingSessions() {
            sessions = sessionList
        }
    }

    private func observeSchedules() async {
        for await scheduleList in firebaseService.observeSchedules() {
            schedules = scheduleList
        }
    }
}

struct SessionRowView: View {
    let session: TrainingSession
    let group: TrainingGroup
    let schedule: TrainingSchedule

    var body: some View {
        HStack {
            if let colorHex = group.colorHex {
                Circle()
                    .fill(Color(hex: colorHex))
                    .opacity(session.isCancelled ? 0.4 : 1.0)
                    .frame(width: 12, height: 12)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(group.name)
                    .font(.headline)
                    .strikethrough(session.isCancelled)
                    .foregroundStyle(session.isCancelled ? .secondary : .primary)

                Text(schedule.timeRangeFormatted)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            if session.isCancelled {
                Text(String.localized("attendance.cancelled"))
                    .font(.caption)
                    .foregroundStyle(.red)
            } else {
                Text(String.localized("attendance.notRecorded"))
                    .font(.caption)
                    .foregroundStyle(.orange)
            }
        }
    }
}

// MARK: - TrainingSchedule Helpers

extension TrainingSchedule {
    var timeRangeFormatted: String {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        formatter.dateStyle = .none
        return "\(formatter.string(from: startTime)) - \(formatter.string(from: endTime))"
    }

    var dayOfWeekName: String {
        let calendar = Calendar.current
        return calendar.weekdaySymbols[dayOfWeek - 1]
    }
}

#Preview {
    NavigationStack {
        AttendanceOverviewView()
    }
}
