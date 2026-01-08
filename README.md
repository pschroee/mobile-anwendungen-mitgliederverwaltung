# Mitgliederverwaltung - Sportverein App

iOS App für Sportvereins-Mitgliederverwaltung mit Offline-First Synchronisation und domänenbewusster Konfliktauflösung.

## Status

✅ **Firebase Migration abgeschlossen** - SwiftData wurde vollständig durch Firebase/Firestore ersetzt.

| Komponente | Status |
|------------|--------|
| Firebase Auth | ✅ Implementiert |
| Firestore Persistence | ✅ Implementiert |
| CRDT Konfliktauflösung | ✅ Implementiert |
| Cloud Functions | ✅ Deployed (europe-west1, Node 22) |
| Offline-First Sync | ✅ Implementiert |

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
| **LWW-Register CRDT** | Attendance.status | Last-Write-Wins mit Timestamp + deviceId Tiebreaker |
| **G-Set CRDT** | Attendance.history, TrainingSession.notes | Append-Only, konfliktfrei |
| **OR-Set CRDT** | GroupMembership | Add/Remove mit Add-wins Semantik |
| **Simple LWW** | Member, Coach, TrainingGroup, TrainingSchedule | Firestore-Timestamps |
| **Soft-Delete** | Member | `isDeleted` Flag statt physischer Löschung - erhält historische Anwesenheitsdaten |

### iOS Technologien

| Technologie | Verwendung |
|-------------|------------|
| **SwiftUI** | UI Framework |
| **Firebase iOS SDK** | Firestore, Auth Integration |
| **Swift Concurrency** | async/await, AsyncStream für Firebase-Operationen |

## Architektur

```
┌─────────────────────┐     ┌─────────────────┐
│      iOS App        │ ←→  │    Firebase     │
├─────────────────────┤     ├─────────────────┤
│ SwiftUI Views       │     │ Authentication  │
│ FirebaseService     │     │ Firestore       │
│ SyncService (CRDT)  │     │ Cloud Functions │
│ AuthService         │     │                 │
└─────────────────────┘     └─────────────────┘
```

### Projektstruktur

```
mitgliederverwaltung/
├── Models/           # Codable structs mit CRDT-Feldern
├── Views/            # SwiftUI Views mit Firebase Observers
├── Services/         # FirebaseService, AuthService, SyncService
├── CRDT/             # LWWRegister, GSet, ORSet
├── Extensions/       # String+Localization, Error+Logging
functions/            # Cloud Functions (TypeScript)
├── src/
│   ├── attendance.ts     # LWW Merge
│   ├── groupMembership.ts # OR-Set Validation
│   ├── sessionNotes.ts   # G-Set Merge
│   └── auditLog.ts       # Audit Trail
```

## Setup

### Voraussetzungen

- Xcode 15+
- Firebase CLI (`npm install -g firebase-tools`)
- Node.js 18+ (für Cloud Functions)

### Installation

1. **Firebase Projekt erstellen** auf [console.firebase.google.com](https://console.firebase.google.com)
2. **Authentication aktivieren** (Email/Password Provider)
3. **Firestore Database erstellen**
4. **`GoogleService-Info.plist`** herunterladen und ins Xcode-Projekt einfügen
5. **Cloud Functions deployen** (erfordert Blaze Plan):
   ```bash
   cd functions && npm install && firebase deploy --only functions
   ```
6. **App bauen**:
   ```bash
   xcodebuild -project mitgliederverwaltung.xcodeproj \
     -scheme mitgliederverwaltung \
     -destination 'platform=iOS Simulator,name=iPhone 17 Pro' build
   ```

### Lokale Entwicklung mit Emulator

```bash
# Firebase Emulator starten
firebase emulators:start --only firestore,auth,functions

# iOS Tests
xcodebuild test -project mitgliederverwaltung.xcodeproj \
  -scheme mitgliederverwaltung \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro'

# Cloud Functions linter
cd functions && npm run lint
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

## Trainingseinheiten-Generierung

Der `SessionGeneratorService` erstellt automatisch `TrainingSession`-Dokumente aus den definierten `TrainingSchedule`-Einträgen.

| Parameter | Wert | Beschreibung |
|-----------|------|--------------|
| **Vorausplanung** | 1 Jahr (52 Wochen) | Sessions werden ein Jahr im Voraus generiert |
| **Trigger** | App-Start (Anwesenheits-Tab) | Generierung bei jedem Öffnen der Anwesenheits-Übersicht |
| **Duplikat-Prüfung** | Ja | Existierende Sessions werden übersprungen |

**Funktionsweise:**
- Beim Öffnen der Anwesenheits-Übersicht wird `generateUpcomingSessions()` aufgerufen
- Der Service prüft alle aktiven Schedules und erstellt fehlende Sessions
- Rollendes Fenster: Immer 1 Jahr ab dem aktuellen Datum

## Anwesenheitsstatus

| Status | Icon | Farbe | Beschreibung |
|--------|------|-------|--------------|
| **unknown** | ? | Grau | Noch nicht erfasst (Standardwert) |
| **present** | ✓ | Grün | Anwesend |
| **absent** | ✗ | Rot | Abwesend |
| **excused** | E | Blau | Entschuldigt |
| **late** | 🕐 | Orange | Verspätet |

`present` und `late` zählen zur Anwesenheitsquote.

## Dokumentation

- [Firebase Sync Design](docs/plans/2026-01-08-firebase-sync-design.md) - Technische Spezifikation der Sync-Architektur
