import Foundation
import FirebaseFirestore

@Observable
@MainActor
class FirebaseService {
    static let shared = FirebaseService()
    private let db = Firestore.firestore()

    private init() {}

    func configure() {
        let settings = FirestoreSettings()
        settings.cacheSettings = PersistentCacheSettings(sizeBytes: 100_000_000)
        db.settings = settings
    }

    // MARK: - Members
    func observeMembers() -> AsyncStream<[Member]> {
        AsyncStream { continuation in
            let listener = db.collection("members").order(by: "lastName").addSnapshotListener { snapshot, _ in
                let members = snapshot?.documents.compactMap { try? $0.data(as: Member.self) } ?? []
                continuation.yield(members)
            }
            continuation.onTermination = { _ in listener.remove() }
        }
    }

    func saveMember(_ member: Member) async throws {
        var m = member
        m.updatedAt = Date()
        if let id = member.id {
            try db.collection("members").document(id).setData(from: m)
        } else {
            _ = try db.collection("members").addDocument(from: m)
        }
    }

    func deleteMember(_ member: Member) async throws {
        guard let id = member.id else { return }
        try await db.collection("members").document(id).delete()
    }

    // MARK: - Groups
    func observeGroups() -> AsyncStream<[Group]> {
        AsyncStream { continuation in
            let listener = db.collection("groups").order(by: "displayOrder").addSnapshotListener { snapshot, _ in
                let groups = snapshot?.documents.compactMap { try? $0.data(as: Group.self) } ?? []
                continuation.yield(groups)
            }
            continuation.onTermination = { _ in listener.remove() }
        }
    }

    func saveGroup(_ group: Group) async throws {
        if let id = group.id {
            try db.collection("groups").document(id).setData(from: group)
        } else {
            _ = try db.collection("groups").addDocument(from: group)
        }
    }

    // MARK: - Coaches
    func getCoach(byEmail email: String) async throws -> Coach? {
        let snapshot = try await db.collection("coaches").whereField("email", isEqualTo: email).limit(to: 1).getDocuments()
        return try snapshot.documents.first?.data(as: Coach.self)
    }

    // MARK: - Attendances
    func observeAttendances(sessionId: String) -> AsyncStream<[Attendance]> {
        AsyncStream { continuation in
            let listener = db.collection("attendances").whereField("sessionId", isEqualTo: sessionId).addSnapshotListener { snapshot, _ in
                let attendances = snapshot?.documents.compactMap { try? $0.data(as: Attendance.self) } ?? []
                continuation.yield(attendances)
            }
            continuation.onTermination = { _ in listener.remove() }
        }
    }

    func saveAttendance(_ attendance: Attendance) async throws {
        if let id = attendance.id {
            try db.collection("attendances").document(id).setData(from: attendance)
        } else {
            _ = try db.collection("attendances").addDocument(from: attendance)
        }
    }

    // MARK: - Group Memberships
    func saveGroupMembership(_ membership: GroupMembership) async throws {
        var m = membership
        m.updatedAt = Date()
        if let id = membership.id {
            try db.collection("groupMemberships").document(id).setData(from: m)
        } else {
            _ = try db.collection("groupMemberships").addDocument(from: m)
        }
    }

    // MARK: - Training Sessions
    func saveTrainingSession(_ session: TrainingSession) async throws {
        var s = session
        s.updatedAt = Date()
        if let id = session.id {
            try db.collection("trainingSessions").document(id).setData(from: s)
        } else {
            _ = try db.collection("trainingSessions").addDocument(from: s)
        }
    }
}
