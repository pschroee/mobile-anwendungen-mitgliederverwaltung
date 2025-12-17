//
//  SessionGeneratorService.swift
//  mitgliederverwaltung
//

import Foundation
import SwiftData

@MainActor
final class SessionGeneratorService {
    private let modelContext: ModelContext

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }

    /// Generate training sessions for the next N weeks for all active schedules
    func generateUpcomingSessions(weeksAhead: Int = 4) {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let endDate = calendar.date(byAdding: .weekOfYear, value: weeksAhead, to: today) ?? today

        // Fetch all active schedules
        let descriptor = FetchDescriptor<TrainingSchedule>(
            predicate: #Predicate<TrainingSchedule> { $0.isActive }
        )

        guard let schedules = try? modelContext.fetch(descriptor) else { return }

        for schedule in schedules {
            generateSessions(for: schedule, from: today, to: endDate)
        }

        try? modelContext.save()
    }

    /// Generate sessions for a specific schedule within a date range
    func generateSessions(for schedule: TrainingSchedule, from startDate: Date, to endDate: Date) {
        let calendar = Calendar.current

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
        let existingDates = Set(schedule.sessions.map { calendar.startOfDay(for: $0.date) })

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
                let session = TrainingSession(schedule: schedule, date: sessionDate)
                modelContext.insert(session)
            }

            // Move to next week
            guard let nextWeek = calendar.date(byAdding: .weekOfYear, value: 1, to: currentDate) else { break }
            currentDate = nextWeek
        }
    }

    /// Get upcoming sessions for a group
    func getUpcomingSessions(for group: Group, limit: Int = 10) -> [TrainingSession] {
        let today = Calendar.current.startOfDay(for: Date())

        var allSessions: [TrainingSession] = []

        for schedule in group.trainingSchedules where schedule.isActive {
            let upcomingSessions = schedule.sessions
                .filter { !$0.isCancelled && $0.date >= today }
                .sorted { $0.date < $1.date }

            allSessions.append(contentsOf: upcomingSessions)
        }

        return Array(allSessions.sorted { $0.date < $1.date }.prefix(limit))
    }

    /// Get today's sessions across all groups
    func getTodaysSessions() -> [TrainingSession] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: today) ?? today

        let descriptor = FetchDescriptor<TrainingSession>(
            predicate: #Predicate<TrainingSession> { session in
                session.date >= today && session.date < tomorrow && !session.isCancelled
            },
            sortBy: [SortDescriptor(\TrainingSession.date)]
        )

        return (try? modelContext.fetch(descriptor)) ?? []
    }
}
