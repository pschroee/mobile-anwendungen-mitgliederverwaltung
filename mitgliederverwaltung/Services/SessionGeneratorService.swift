//
//  SessionGeneratorService.swift
//  mitgliederverwaltung
//

import Foundation

@MainActor
final class SessionGeneratorService {
    static let shared = SessionGeneratorService()

    private init() {}

    /// Generate training sessions for the next N weeks for all active schedules
    func generateUpcomingSessions(weeksAhead: Int = 52) async {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let endDate = calendar.date(byAdding: .weekOfYear, value: weeksAhead, to: today) ?? today

        // Fetch all schedules once
        var allSchedules: [TrainingSchedule] = []
        for await schedules in FirebaseService.shared.observeSchedules() {
            allSchedules = schedules.filter { $0.isActive }
            break // Only need first emission
        }

        // Fetch all sessions once
        var allSessions: [TrainingSession] = []
        for await sessions in FirebaseService.shared.observeTrainingSessions() {
            allSessions = sessions
            break // Only need first emission
        }

        for schedule in allSchedules {
            await generateSessions(for: schedule, from: today, to: endDate, existingSessions: allSessions)
        }
    }

    /// Generate sessions for a specific schedule within a date range
    func generateSessions(
        for schedule: TrainingSchedule,
        from startDate: Date,
        to endDate: Date,
        existingSessions: [TrainingSession]
    ) async {
        let calendar = Calendar.current
        guard let scheduleId = schedule.id else { return }

        // Determine the actual start date (max of schedule.validFrom and startDate)
        let effectiveStart = max(schedule.validFrom, startDate)

        // Determine the actual end date (min of schedule.validUntil and endDate)
        let effectiveEnd: Date
        if let validUntil = schedule.validUntil {
            effectiveEnd = min(validUntil, endDate)
        } else {
            effectiveEnd = endDate
        }

        guard effectiveStart <= effectiveEnd else { return }

        // Get existing session dates for this schedule to avoid duplicates
        let scheduleSessions = existingSessions.filter { $0.scheduleId == scheduleId }
        let existingDates = Set(scheduleSessions.map { calendar.startOfDay(for: $0.date) })

        // Find all dates matching the day of week within the range
        var currentDate = effectiveStart

        // Move to the first occurrence of the target day of week
        while calendar.component(.weekday, from: currentDate) != schedule.dayOfWeek {
            guard let nextDay = calendar.date(byAdding: .day, value: 1, to: currentDate) else { break }
            currentDate = nextDay
        }

        // Generate sessions for each matching day
        while currentDate <= effectiveEnd {
            let sessionDate = calendar.startOfDay(for: currentDate)

            // Only create if session doesn't already exist
            if !existingDates.contains(sessionDate) {
                let session = TrainingSession(scheduleId: scheduleId, date: sessionDate)
                try? await FirebaseService.shared.saveTrainingSession(session)
            }

            // Move to next week
            guard let nextWeek = calendar.date(byAdding: .weekOfYear, value: 1, to: currentDate) else { break }
            currentDate = nextWeek
        }
    }

    /// Get upcoming sessions for a group
    func getUpcomingSessions(for groupId: String, limit: Int = 10) async -> [TrainingSession] {
        let today = Calendar.current.startOfDay(for: Date())

        // Fetch schedules for this group
        var groupSchedules: [TrainingSchedule] = []
        for await schedules in FirebaseService.shared.observeSchedules() {
            groupSchedules = schedules.filter { $0.groupId == groupId && $0.isActive }
            break
        }

        let scheduleIds = Set(groupSchedules.compactMap { $0.id })

        // Fetch all sessions
        var allSessions: [TrainingSession] = []
        for await sessions in FirebaseService.shared.observeTrainingSessions() {
            allSessions = sessions
            break
        }

        // Filter and sort
        let upcomingSessions = allSessions
            .filter { scheduleIds.contains($0.scheduleId) && !$0.isCancelled && $0.date >= today }
            .sorted { $0.date < $1.date }

        return Array(upcomingSessions.prefix(limit))
    }

    /// Get today's sessions across all groups
    func getTodaysSessions() async -> [TrainingSession] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: today) ?? today

        // Fetch all sessions
        var allSessions: [TrainingSession] = []
        for await sessions in FirebaseService.shared.observeTrainingSessions() {
            allSessions = sessions
            break
        }

        return allSessions
            .filter { $0.date >= today && $0.date < tomorrow && !$0.isCancelled }
            .sorted { $0.date < $1.date }
    }
}
