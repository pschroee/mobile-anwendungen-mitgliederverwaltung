# Firebase Synchronisation & Konfliktauflösung - Design

**Datum:** 2026-01-08
**Status:** Approved
**Forschungskontext:** Synchronization and Conflict Resolution Strategies for Mobile Training Management Apps in Swim Clubs

---

## 1. Architektur-Übersicht

### Grundarchitektur: Offline-First mit Firestore

Die App behält SwiftUI als Frontend, ersetzt aber SwiftData komplett durch Firestore. Firestore's eingebauter Offline-Cache (`PersistenceEnabled = true`) übernimmt die lokale Datenhaltung.

```
┌─────────────────────────────────────────────────────────────┐
│                        iOS App                               │
├─────────────────────────────────────────────────────────────┤
│  SwiftUI Views                                               │
│       ↓                                                      │
│  FirebaseService (neu)                                       │
│       ↓                                                      │
│  Firestore SDK (mit Offline-Cache)                          │
└─────────────────────────────────────────────────────────────┘
                            ↕ Sync
┌─────────────────────────────────────────────────────────────┐
│                     Firebase Backend                         │
├─────────────────────────────────────────────────────────────┤
│  Firebase Auth        → Coach-Login (Email/Password)        │
│  Firestore            → Datenspeicherung                    │
│  Cloud Functions      → Konflikt-Erkennung, Validierung     │
└─────────────────────────────────────────────────────────────┘
```

### Änderungen am bestehenden Code

| Komponente | Aktuell | Neu |
|------------|---------|-----|
| Persistenz | SwiftData `@Model` | Firestore Documents |
| Auth | Hardcoded `test@test.de` | Firebase Auth |
| Sync | Keine | Firestore Realtime + Offline |
| ModelContext | SwiftData | Entfällt komplett |

### Neue Services

- `FirebaseService` - Zentrale Firestore-Operationen
- `SyncService` - CRDT-Logik für Konfliktauflösung
- `AuthService` - Firebase Authentication Wrapper

---

## 2. Firestore Collection-Struktur

Flache Collection-Struktur (empfohlen für Firestore):

```
firestore/
├── coaches/
│   └── {coachId}
│       ├── id: string
│       ├── firstName: string
│       ├── lastName: string
│       ├── email: string
│       ├── isAdmin: boolean
│       ├── isActive: boolean
│       ├── assignedGroups: string[]        ← OR-Set CRDT
│       ├── assignedGroups_tombstones: []   ← OR-Set Lösch-Marker
│       ├── createdAt: timestamp
│       └── updatedAt: timestamp
│
├── members/
│   └── {memberId}
│       ├── id, firstName, lastName, gender, birthDate
│       ├── createdAt, updatedAt
│       └── (LWW - einfach)
│
├── groups/
│   └── {groupId}
│       ├── id, name, colorHex, displayOrder, isActive
│       ├── createdAt, updatedAt
│       └── (LWW - einfach)
│
├── groupMemberships/
│   └── {membershipId}
│       ├── id, memberId, groupId
│       ├── startDate, endDate, notes
│       ├── _orset_add_id: string           ← OR-Set Add-Marker
│       ├── _orset_removed: boolean         ← OR-Set Status
│       └── updatedAt: timestamp
│
├── trainingSchedules/
│   └── {scheduleId}
│       ├── id, groupId, dayOfWeek
│       ├── startTime, endTime
│       ├── validFrom, validUntil, isActive
│       └── (LWW - einfach)
│
├── trainingSessions/
│   └── {sessionId}
│       ├── id, scheduleId, date
│       ├── isCancelled, actualStartTime, actualEndTime
│       ├── notes: [{text, coachId, timestamp}]  ← G-Set
│       └── updatedAt: timestamp
│
└── attendances/
    └── {attendanceId}
        ├── id, memberId, sessionId
        ├── status: string                  ← LWW-Register
        ├── _lww_timestamp: timestamp       ← Vektor-Timestamp
        ├── _lww_coachId: string            ← Wer hat geändert
        ├── history: [{status, coachId, timestamp}]  ← G-Set Audit
        └── updatedAt: timestamp
```

**Warum flach statt verschachtelt?**
- Einfachere Queries über alle Attendances
- Bessere Offline-Sync Performance
- Firestore-Best-Practice für häufig abgefragte Daten

---

## 3. Konfliktauflösungs-Strategien

### Übersicht

| Strategie | Datentyp | Beschreibung |
|-----------|----------|--------------|
| **LWW-Register CRDT** | Attendance.status | Last-Write-Wins mit Vektor-Timestamps + Konflikt-Log |
| **G-Set CRDT** | Attendance.history, TrainingSession.notes | Append-Only, konfliktfrei |
| **OR-Set CRDT** | GroupMembership, Coach.assignedGroups | Add/Remove mit Add-wins Semantik |
| **Simple LWW** | Member, Group, Coach, TrainingSchedule | Firestore-Timestamps |

### Warum kein Operational Transform?

OT wurde evaluiert, aber für die Domäne Trainingsmanagement als nicht geeignet befunden:
- Keine Echtzeit-Textkollaboration
- TrainingSchedule hat nur 5-6 Felder, wird selten parallel bearbeitet
- Unnötige Komplexität ohne Mehrwert

### 3.1 LWW-Register für Attendance.status

```swift
struct AttendanceUpdate {
    let status: AttendanceStatus
    let timestamp: Date
    let coachId: String
    let deviceId: String  // Für Vektor-Clock
}

func mergeLWW(local: AttendanceUpdate, remote: AttendanceUpdate) -> AttendanceUpdate {
    if local.timestamp > remote.timestamp {
        return local
    } else if remote.timestamp > local.timestamp {
        return remote
    } else {
        // Gleichzeitig: DeviceId als Tie-Breaker
        return local.deviceId > remote.deviceId ? local : remote
    }
}
```

### 3.2 G-Set für Notizen und History

```swift
struct GSet<T: Hashable> {
    var elements: Set<T>

    mutating func add(_ element: T) {
        elements.insert(element)
    }

    func merge(with other: GSet<T>) -> GSet<T> {
        GSet(elements: elements.union(other.elements))
    }
}
```

### 3.3 OR-Set für GroupMembership

```swift
struct ORSetElement {
    let value: String      // memberId-groupId
    let addId: String      // Eindeutige Add-Operation-ID
    let removed: Bool      // Tombstone-Marker
}

func mergeORSet(local: [ORSetElement], remote: [ORSetElement]) -> [ORSetElement] {
    var merged = Dictionary(grouping: local + remote, by: \.addId)

    return merged.values.map { versions in
        versions.contains { !$0.removed }
            ? ORSetElement(value: versions[0].value, addId: versions[0].addId, removed: false)
            : versions[0]
    }
}
```

---

## 4. Cloud Functions

### Übersicht

| Function | Trigger | Zweck |
|----------|---------|-------|
| `onAttendanceWrite` | Firestore Write | Konflikt-Erkennung bei parallelen Attendance-Änderungen |
| `validateGroupMembership` | Firestore Write | OR-Set Merge-Logik serverseitig |
| `mergeSessionNotes` | Firestore Write | G-Set Merge für Notizen |
| `auditLog` | Firestore Write | Alle Änderungen protokollieren |

### Projektstruktur

```
functions/
├── src/
│   ├── index.ts                 # Exports
│   ├── attendance.ts            # onAttendanceWrite
│   ├── groupMembership.ts       # validateGroupMembership
│   ├── sessionNotes.ts          # mergeSessionNotes
│   └── auditLog.ts              # auditLog
├── test/
│   ├── attendance.test.ts
│   ├── groupMembership.test.ts
│   ├── sessionNotes.test.ts
│   └── auditLog.test.ts
├── package.json
└── tsconfig.json
```

### Function Details

**1. onAttendanceWrite**
- Trigger: `attendances/{id}` - onCreate, onUpdate
- Prüft ob parallele Änderung (anderer Coach, <5 Min Differenz)
- Führt LWW-Register Merge aus
- Schreibt Konflikt in history[] (G-Set)

**2. validateGroupMembership**
- Trigger: `groupMemberships/{id}` - onCreate, onUpdate
- OR-Set Merge bei Add/Remove Konflikt
- Prüft: Member existiert? Gruppe existiert?
- Verhindert doppelte aktive Memberships

**3. mergeSessionNotes**
- Trigger: `trainingSessions/{id}` - onUpdate
- G-Set Union aller notes[]
- Deduplizierung nach noteId

**4. auditLog**
- Trigger: Alle Collections - onWrite
- Schreibt Änderung in audit_logs Collection
- Speichert: docId, collection, before, after, coachId, timestamp

---

## 5. Firebase Authentication

### AuthService

```swift
@Observable
class AuthService {
    static let shared = AuthService()

    var isAuthenticated: Bool = false
    var currentCoachId: String?
    var currentUser: FirebaseAuth.User?

    func login(email: String, password: String) async throws {
        // 1. Firebase Auth Login
        let result = try await Auth.auth().signIn(withEmail: email, password: password)

        // 2. Coach-Dokument in Firestore laden
        let coach = try await FirebaseService.shared.getCoach(byEmail: email)
        guard let coach, coach.isActive else {
            throw AuthError.accountDisabled
        }

        // 3. State setzen
        currentUser = result.user
        currentCoachId = coach.id
        isAuthenticated = true
    }

    func logout() throws {
        try Auth.auth().signOut()
        currentUser = nil
        currentCoachId = nil
        isAuthenticated = false
    }

    func setupAuthStateListener() {
        Auth.auth().addStateDidChangeListener { [weak self] _, user in
            self?.currentUser = user
            self?.isAuthenticated = user != nil
        }
    }
}
```

---

## 6. iOS Services

### Service-Architektur

```
Services/
├── AuthService.swift          # Firebase Auth
├── FirebaseService.swift      # CRUD Operationen
├── SyncService.swift          # CRDT-Logik lokal
└── ConflictResolver.swift     # Merge-Strategien
```

### FirebaseService

```swift
@Observable
class FirebaseService {
    static let shared = FirebaseService()
    private let db = Firestore.firestore()

    func configure() {
        let settings = FirestoreSettings()
        settings.cacheSettings = PersistentCacheSettings()
        db.settings = settings
    }

    // Realtime Listeners
    func observeMembers() -> AsyncStream<[Member]>
    func observeGroups() -> AsyncStream<[Group]>
    func observeAttendances(sessionId: String) -> AsyncStream<[Attendance]>

    // CRUD
    func saveMember(_ member: Member) async throws
    func saveAttendance(_ attendance: Attendance, coachId: String) async throws
    func saveGroupMembership(_ membership: GroupMembership) async throws
}
```

### SyncService

```swift
@Observable
class SyncService {
    static let shared = SyncService()

    func createAttendanceUpdate(
        status: AttendanceStatus,
        coachId: String
    ) -> AttendanceUpdate

    func createMembershipAdd(memberId: String, groupId: String) -> ORSetOperation
    func createMembershipRemove(membershipId: String) -> ORSetOperation
    func createNote(text: String, coachId: String) -> SessionNote
}
```

---

## 7. Model Migration

### SwiftData → Codable Structs

```swift
// VORHER: SwiftData @Model
@Model
class Member {
    var id: UUID
    var firstName: String
}

// NACHHER: Codable Struct für Firestore
struct Member: Codable, Identifiable, Hashable {
    @DocumentID var id: String?
    var firstName: String
    var lastName: String
    var gender: Gender
    var birthDate: Date
    var createdAt: Date
    var updatedAt: Date

    var fullName: String { "\(firstName) \(lastName)" }
}
```

### Models mit CRDT-Feldern

```swift
// Attendance mit LWW-Register
struct Attendance: Codable, Identifiable {
    @DocumentID var id: String?
    var memberId: String
    var sessionId: String
    var status: AttendanceStatus

    // LWW-Register Metadaten
    var lwwTimestamp: Date
    var lwwCoachId: String
    var lwwDeviceId: String

    // G-Set History
    var history: [AttendanceHistoryEntry]
}

// GroupMembership mit OR-Set
struct GroupMembership: Codable, Identifiable {
    @DocumentID var id: String?
    var memberId: String
    var groupId: String
    var startDate: Date
    var endDate: Date?

    // OR-Set Metadaten
    var orsetAddId: String
    var orsetRemoved: Bool
}

// TrainingSession mit G-Set Notes
struct TrainingSession: Codable, Identifiable {
    @DocumentID var id: String?
    var scheduleId: String
    var date: Date
    var isCancelled: Bool

    // G-Set Notes
    var notes: [SessionNote]
}
```

---

## 8. View-Anpassungen

### Hauptänderung

```swift
// VORHER: SwiftData
struct MembersListView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Member.lastName) private var members: [Member]
}

// NACHHER: FirebaseService
struct MembersListView: View {
    @State private var members: [Member] = []

    var body: some View {
        List(members) { member in
            MemberRowView(member: member)
        }
        .task {
            for await updatedMembers in FirebaseService.shared.observeMembers() {
                members = updatedMembers
            }
        }
    }
}
```

### App Entry Point

```swift
@main
struct mitgliederverwaltungApp: App {
    init() {
        FirebaseApp.configure()
        FirebaseService.shared.configure()
        AuthService.shared.setupAuthStateListener()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
        }
    }
}
```

---

## 9. Test-Strategie

### Test-Pyramide

```
                    ┌─────────────┐
                    │  UI Tests   │  5-10 Tests
                    └─────────────┘
                  ┌─────────────────┐
                  │ Integration     │  20-30 Tests
                  └─────────────────┘
              ┌─────────────────────────┐
              │     Unit Tests          │  50+ Tests
              └─────────────────────────┘
```

### Unit Tests (Swift)

```
mitgliederverwaltungTests/
├── Models/
│   ├── MemberTests.swift
│   ├── AttendanceTests.swift
│   └── GroupMembershipTests.swift
│
├── CRDT/
│   ├── LWWRegisterTests.swift
│   ├── GSetTests.swift
│   └── ORSetTests.swift
│
├── Services/
│   ├── AuthServiceTests.swift
│   ├── SyncServiceTests.swift
│   └── ConflictResolverTests.swift
```

### Integration Tests (Firebase Emulator)

```
mitgliederverwaltungIntegrationTests/
├── FirebaseServiceTests.swift
├── ConflictScenarioTests.swift
└── AuthIntegrationTests.swift
```

### Cloud Functions Tests

```
functions/test/
├── attendance.test.ts
├── groupMembership.test.ts
├── sessionNotes.test.ts
└── auditLog.test.ts
```

### UI Tests

```
mitgliederverwaltungUITests/
├── LoginFlowTests.swift
├── AttendanceFlowTests.swift
└── OfflineFlowTests.swift
```

### Test-Befehle

```bash
# Firebase Emulator
firebase emulators:start --only firestore,auth,functions

# iOS Tests
xcodebuild test -scheme mitgliederverwaltung \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro'

# Cloud Functions Tests
cd functions && npm test
```

---

## 10. Implementierungsreihenfolge

1. Firebase Projekt Setup + GoogleService-Info.plist
2. Models migrieren (SwiftData → Codable)
3. CRDT-Implementierungen + Unit Tests
4. FirebaseService + AuthService
5. Cloud Functions + Tests
6. Views anpassen
7. Integration Tests
8. UI Tests
