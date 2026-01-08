import Foundation
import UIKit

struct AttendanceUpdate {
    let status: AttendanceStatus
    let timestamp: Date
    let coachId: String
    let deviceId: String
}

@Observable
class SyncService {
    static let shared = SyncService()

    private var deviceId: String {
        UIDevice.current.identifierForVendor?.uuidString ?? UUID().uuidString
    }

    private init() {}

    func createAttendanceUpdate(status: AttendanceStatus, coachId: String) -> AttendanceUpdate {
        AttendanceUpdate(status: status, timestamp: Date(), coachId: coachId, deviceId: deviceId)
    }

    func applyAttendanceUpdate(to attendance: inout Attendance, update: AttendanceUpdate) {
        let entry = AttendanceHistoryEntry(status: update.status, coachId: update.coachId, deviceId: update.deviceId, timestamp: update.timestamp)
        attendance.addHistoryEntry(entry)

        if update.timestamp > attendance.lwwTimestamp || (update.timestamp == attendance.lwwTimestamp && update.deviceId > attendance.lwwDeviceId) {
            attendance.status = update.status
            attendance.lwwTimestamp = update.timestamp
            attendance.lwwCoachId = update.coachId
            attendance.lwwDeviceId = update.deviceId
        }
    }

    func createSessionNote(text: String, coachId: String) -> SessionNote {
        SessionNote(text: text, coachId: coachId)
    }

    func createMembershipAdd(memberId: String, groupId: String) -> GroupMembership {
        GroupMembership(memberId: memberId, groupId: groupId)
    }

    func markMembershipRemoved(_ membership: inout GroupMembership) {
        membership.orsetRemoved = true
        membership.endDate = Date()
        membership.updatedAt = Date()
    }
}
