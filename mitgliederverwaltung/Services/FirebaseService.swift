import Foundation
import FirebaseFirestore

@Observable
@MainActor
class FirebaseService {
    static let shared = FirebaseService()
    private var db: Firestore!

    private init() {
        db = Firestore.firestore()
    }

    /// Key for storing Firebase Emulator preference in UserDefaults
    private static let useEmulatorKey = "useFirebaseEmulator"
    private static let useEmulatorKeyWasSet = "useFirebaseEmulatorWasSet"

    /// Whether to use Firebase Emulator (stored in UserDefaults, defaults to true)
    static var useEmulator: Bool {
        get {
            // Default to true (emulator) if never explicitly set
            if !UserDefaults.standard.bool(forKey: useEmulatorKeyWasSet) {
                return true
            }
            return UserDefaults.standard.bool(forKey: useEmulatorKey)
        }
        set {
            UserDefaults.standard.set(true, forKey: useEmulatorKeyWasSet)
            UserDefaults.standard.set(newValue, forKey: useEmulatorKey)
        }
    }

    func configure() {
        applySettings()
    }

    /// Reconfigure Firestore after Firebase reset (call when emulator toggle changes)
    func reconfigure() {
        // Get fresh Firestore instance after Firebase was deleted and recreated
        db = Firestore.firestore()
        applySettings()
    }

    private func applySettings() {
        let settings = FirestoreSettings()
        settings.cacheSettings = PersistentCacheSettings(sizeBytes: 100_000_000)

        if FirebaseService.useEmulator {
            // Use Firebase Emulator for local development
            // Start emulator with: firebase emulators:start --only firestore,auth
            settings.host = "localhost:8080"
            settings.isSSLEnabled = false
            print("[Firestore] Using local emulator at localhost:8080")
        } else {
            print("[Firestore] Using production Firebase")
        }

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

    @discardableResult
    func saveMember(_ member: Member) async throws -> String {
        var m = member
        m.updatedAt = Date()
        if let id = member.id {
            try db.collection("members").document(id).setData(from: m)
            return id
        } else {
            let docRef = try db.collection("members").addDocument(from: m)
            return docRef.documentID
        }
    }

    func deleteMember(_ member: Member) async throws {
        var m = member
        m.isDeleted = true
        m.updatedAt = Date()
        try await saveMember(m)
    }

    func restoreMember(_ member: Member) async throws {
        var m = member
        m.isDeleted = false
        m.updatedAt = Date()
        try await saveMember(m)
    }

    // MARK: - Groups
    func observeGroups() -> AsyncStream<[TrainingGroup]> {
        AsyncStream { continuation in
            let listener = db.collection("groups").order(by: "displayOrder").addSnapshotListener { snapshot, _ in
                let groups = snapshot?.documents.compactMap { try? $0.data(as: TrainingGroup.self) } ?? []
                continuation.yield(groups)
            }
            continuation.onTermination = { _ in listener.remove() }
        }
    }

    func saveGroup(_ group: TrainingGroup) async throws {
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

    func observeTrainingSessions() -> AsyncStream<[TrainingSession]> {
        AsyncStream { continuation in
            let listener = db.collection("trainingSessions").order(by: "date", descending: true).addSnapshotListener { snapshot, _ in
                let sessions = snapshot?.documents.compactMap { try? $0.data(as: TrainingSession.self) } ?? []
                continuation.yield(sessions)
            }
            continuation.onTermination = { _ in listener.remove() }
        }
    }

    func getTrainingSession(byId id: String) async throws -> TrainingSession? {
        let doc = try await db.collection("trainingSessions").document(id).getDocument()
        return try doc.data(as: TrainingSession.self)
    }

    // MARK: - Training Schedules
    func observeSchedules() -> AsyncStream<[TrainingSchedule]> {
        AsyncStream { continuation in
            let listener = db.collection("trainingSchedules").addSnapshotListener { snapshot, _ in
                let schedules = snapshot?.documents.compactMap { try? $0.data(as: TrainingSchedule.self) } ?? []
                continuation.yield(schedules)
            }
            continuation.onTermination = { _ in listener.remove() }
        }
    }

    func saveSchedule(_ schedule: TrainingSchedule) async throws {
        var s = schedule
        s.updatedAt = Date()
        if let id = schedule.id {
            try db.collection("trainingSchedules").document(id).setData(from: s)
        } else {
            _ = try db.collection("trainingSchedules").addDocument(from: s)
        }
    }

    func deleteSchedule(_ schedule: TrainingSchedule) async throws {
        guard let id = schedule.id else { return }
        try await db.collection("trainingSchedules").document(id).delete()
    }

    // MARK: - Members (additional)
    func getMember(byId id: String) async throws -> Member? {
        let doc = try await db.collection("members").document(id).getDocument()
        return try doc.data(as: Member.self)
    }

    // MARK: - Groups (additional)
    func getGroup(byId id: String) async throws -> TrainingGroup? {
        let doc = try await db.collection("groups").document(id).getDocument()
        return try doc.data(as: TrainingGroup.self)
    }

    func deleteGroup(_ group: TrainingGroup) async throws {
        guard let id = group.id else { return }
        try await db.collection("groups").document(id).delete()
    }

    // MARK: - Coaches (additional)
    func getCoach(byId id: String) async throws -> Coach? {
        let doc = try await db.collection("coaches").document(id).getDocument()
        guard doc.exists else { return nil }
        return try doc.data(as: Coach.self)
    }

    func observeCoaches() -> AsyncStream<[Coach]> {
        AsyncStream { continuation in
            let listener = db.collection("coaches").order(by: "lastName").addSnapshotListener { snapshot, _ in
                let coaches = snapshot?.documents.compactMap { try? $0.data(as: Coach.self) } ?? []
                continuation.yield(coaches)
            }
            continuation.onTermination = { _ in listener.remove() }
        }
    }

    func observeCoach(byId id: String) -> AsyncStream<Coach?> {
        AsyncStream { continuation in
            let listener = db.collection("coaches").document(id).addSnapshotListener { snapshot, _ in
                let coach = try? snapshot?.data(as: Coach.self)
                continuation.yield(coach)
            }
            continuation.onTermination = { _ in listener.remove() }
        }
    }

    func saveCoach(_ coach: Coach) async throws {
        if let id = coach.id {
            try db.collection("coaches").document(id).setData(from: coach)
        } else {
            _ = try db.collection("coaches").addDocument(from: coach)
        }
    }

    func deleteCoach(_ coach: Coach) async throws {
        guard let id = coach.id else { return }
        try await db.collection("coaches").document(id).delete()
    }

    // MARK: - Group Memberships (additional)
    func observeAllGroupMemberships() -> AsyncStream<[GroupMembership]> {
        AsyncStream { continuation in
            let listener = db.collection("groupMemberships").addSnapshotListener { snapshot, _ in
                let memberships = snapshot?.documents.compactMap { try? $0.data(as: GroupMembership.self) } ?? []
                continuation.yield(memberships)
            }
            continuation.onTermination = { _ in listener.remove() }
        }
    }

    func observeGroupMemberships(memberId: String) -> AsyncStream<[GroupMembership]> {
        AsyncStream { continuation in
            let listener = db.collection("groupMemberships")
                .whereField("memberId", isEqualTo: memberId)
                .addSnapshotListener { snapshot, _ in
                    let memberships = snapshot?.documents.compactMap { try? $0.data(as: GroupMembership.self) } ?? []
                    continuation.yield(memberships)
                }
            continuation.onTermination = { _ in listener.remove() }
        }
    }

    func observeGroupMemberships(groupId: String) -> AsyncStream<[GroupMembership]> {
        AsyncStream { continuation in
            let listener = db.collection("groupMemberships")
                .whereField("groupId", isEqualTo: groupId)
                .addSnapshotListener { snapshot, _ in
                    let memberships = snapshot?.documents.compactMap { try? $0.data(as: GroupMembership.self) } ?? []
                    continuation.yield(memberships)
                }
            continuation.onTermination = { _ in listener.remove() }
        }
    }

    func observeAllAttendances() -> AsyncStream<[Attendance]> {
        AsyncStream { continuation in
            let listener = db.collection("attendances").addSnapshotListener { snapshot, _ in
                let attendances = snapshot?.documents.compactMap { try? $0.data(as: Attendance.self) } ?? []
                continuation.yield(attendances)
            }
            continuation.onTermination = { _ in listener.remove() }
        }
    }
}
