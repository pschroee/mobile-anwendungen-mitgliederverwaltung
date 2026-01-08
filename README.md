# Mitgliederverwaltung - Sportverein App

iOS App für Sportvereins-Mitgliederverwaltung mit Offline-First Synchronisation und domänenbewusster Konfliktauflösung.

## Verwendete Services & Technologien

### Firebase Services

| Service | Verwendung |
|---------|------------|
| **Firebase Authentication** | Coach-Login (Email/Password) |
| **Cloud Firestore** | Datenspeicherung, Offline-Cache, Realtime Sync |
| **Cloud Functions** | Serverseitige Konflikt-Erkennung, Validierung, Audit-Log |

### Konfliktauflösungs-Strategien

| Strategie | Datentyp | Beschreibung |
|-----------|----------|--------------|
| **LWW-Register CRDT** | Attendance.status | Last-Write-Wins mit Vektor-Timestamps |
| **G-Set CRDT** | Attendance.history, TrainingSession.notes | Append-Only, konfliktfrei |
| **OR-Set CRDT** | GroupMembership, Coach.assignedGroups | Add/Remove mit Add-wins Semantik |
| **Simple LWW** | Member, Group, Coach, TrainingSchedule | Firestore-Timestamps |

### iOS Technologien

| Technologie | Verwendung |
|-------------|------------|
| **SwiftUI** | UI Framework |
| **Firebase iOS SDK** | Firestore, Auth Integration |
| **Swift Concurrency** | async/await für Firebase-Operationen |

## Architektur

```
┌─────────────────┐     ┌─────────────────┐
│    iOS App      │ ←→  │    Firebase     │
├─────────────────┤     ├─────────────────┤
│ SwiftUI Views   │     │ Authentication  │
│ FirebaseService │     │ Firestore       │
│ SyncService     │     │ Cloud Functions │
│ AuthService     │     │                 │
└─────────────────┘     └─────────────────┘
```

## Setup

### Voraussetzungen

- Xcode 15+
- Firebase CLI
- Node.js 18+ (für Cloud Functions)

### Installation

1. Firebase Projekt erstellen
2. `GoogleService-Info.plist` herunterladen und ins Projekt einfügen
3. Cloud Functions deployen:
   ```bash
   cd functions && firebase deploy
   ```
4. App bauen:
   ```bash
   xcodebuild -project mitgliederverwaltung.xcodeproj \
     -scheme mitgliederverwaltung \
     -destination 'platform=iOS Simulator,name=iPhone 17 Pro' build
   ```

### Tests ausführen

```bash
# Firebase Emulator starten
firebase emulators:start --only firestore,auth,functions

# iOS Tests
xcodebuild test -project mitgliederverwaltung.xcodeproj \
  -scheme mitgliederverwaltung \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro'

# Cloud Functions Tests
cd functions && npm test
```

## Forschungskontext

Diese App ist Teil der Forschungsarbeit:

> **Synchronization and Conflict Resolution Strategies for Mobile Training Management Apps in Swim Clubs**

### Evaluierte Ansätze

| Ansatz | Verwendet | Begründung |
|--------|-----------|------------|
| CRDTs | Ja | Automatischer Merge bei Attendance, Memberships |
| Operational Transform | Nein | Nicht geeignet - keine Echtzeit-Textkollaboration |
| Last-Write-Wins | Ja | Für selten parallel bearbeitete Stammdaten |

## Dokumentation

- [Design-Dokument](docs/plans/2026-01-08-firebase-sync-design.md) - Vollständige technische Spezifikation
