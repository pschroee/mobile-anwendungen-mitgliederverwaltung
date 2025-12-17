//
//  AttendanceOverviewView.swift
//  mitgliederverwaltung
//

import SwiftUI
import SwiftData

struct AttendanceOverviewView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(AppSettings.self) private var appSettings
    @Query(sort: \Group.displayOrder) private var groups: [Group]
    @Query private var coaches: [Coach]
    @Query private var allSessions: [TrainingSession]
    @Query private var allSchedules: [TrainingSchedule]

    @State private var selectedDate = Date()
    @State private var generatedSessions = false

    private var selectedCoach: Coach? {
        guard let coachId = appSettings.selectedCoachId else { return nil }
        return coaches.first { $0.id == coachId }
    }

    private var filteredGroups: [Group] {
        guard appSettings.showOnlyMyGroups,
              let coach = selectedCoach else {
            return groups
        }
        return groups.filter { group in
            coach.assignedGroups.contains { $0.id == group.id }
        }
    }

    var body: some View {
        List {
            if appSettings.showOnlyMyGroups && selectedCoach != nil {
                Section {
                    HStack {
                        Image(systemName: "person.fill")
                            .foregroundStyle(.blue)
                        Text(String.localized("groups.filterActive %@", selectedCoach?.fullName ?? ""))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            Section {
                DatePicker(
                    String.localized("attendance.date"),
                    selection: $selectedDate,
                    displayedComponents: .date
                )
                .datePickerStyle(.graphical)
            }

            Section(String.localized("attendance.sessionsForDate")) {
                let sessionsForDate = getSessionsForDate(selectedDate)

                if sessionsForDate.isEmpty {
                    VStack(spacing: 8) {
                        if allSchedules.isEmpty {
                            Text(String.localized("attendance.noSchedules"))
                                .foregroundStyle(.secondary)
                        } else {
                            Text(String.localized("attendance.noSessions"))
                                .foregroundStyle(.secondary)

                            Button {
                                generateSessions()
                            } label: {
                                Label(String.localized("attendance.generateSessions"), systemImage: "calendar.badge.plus")
                            }
                            .buttonStyle(.bordered)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical)
                } else {
                    ForEach(sessionsForDate) { session in
                        if let group = session.group {
                            NavigationLink {
                                AttendanceCheckView(session: session)
                            } label: {
                                SessionRowView(session: session, group: group)
                            }
                        }
                    }
                }
            }

            Section(String.localized("attendance.quickAccess")) {
                ForEach(filteredGroups) { group in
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
                            Text("\(group.memberCount)")
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
        .navigationTitle(String.localized("attendance.title"))
        .onAppear {
            if !generatedSessions {
                generateSessions()
                generatedSessions = true
            }
        }
    }

    private func getSessionsForDate(_ date: Date) -> [TrainingSession] {
        let calendar = Calendar.current
        let startOfDay = calendar.startOfDay(for: date)
        let endOfDay = calendar.date(byAdding: .day, value: 1, to: startOfDay) ?? startOfDay

        let filteredGroupIds = Set(filteredGroups.map { $0.id })

        return allSessions
            .filter { session in
                guard let groupId = session.group?.id else { return false }
                return session.date >= startOfDay &&
                       session.date < endOfDay &&
                       !session.isCancelled &&
                       filteredGroupIds.contains(groupId)
            }
            .sorted { ($0.schedule?.startTime ?? Date()) < ($1.schedule?.startTime ?? Date()) }
    }

    private func generateSessions() {
        let service = SessionGeneratorService(modelContext: modelContext)
        service.generateUpcomingSessions(weeksAhead: 8)
    }
}

struct SessionRowView: View {
    let session: TrainingSession
    let group: Group

    var attendanceCount: (present: Int, total: Int) {
        let present = session.attendanceRecords.filter { $0.status == .present || $0.status == .late }.count
        let total = group.memberCount
        return (present, total)
    }

    var body: some View {
        HStack {
            if let colorHex = group.colorHex {
                Circle()
                    .fill(Color(hex: colorHex))
                    .frame(width: 12, height: 12)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(group.name)
                    .font(.headline)

                if let schedule = session.schedule {
                    Text(schedule.timeRangeFormatted)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer()

            if !session.attendanceRecords.isEmpty {
                let counts = attendanceCount
                Text("\(counts.present)/\(counts.total)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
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

#Preview {
    NavigationStack {
        AttendanceOverviewView()
    }
    .environment(AppSettings.shared)
    .modelContainer(for: [Group.self, TrainingSession.self, Attendance.self, Coach.self], inMemory: true)
}
