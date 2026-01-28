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
- iOS 17+
- Firebase CLI (`npm install -g firebase-tools`)
- Node.js 18+ (für Cloud Functions)
- Firebase Projekt (kostenloser Spark Plan reicht für Entwicklung)
- Firebase Blaze Plan (pay-as-you-go) für Cloud Functions Deployment

### Firebase Projekt einrichten

#### 1. Neues Firebase Projekt erstellen

1. Gehe zu [Firebase Console](https://console.firebase.google.com/)
2. Klicke auf "Projekt hinzufügen"
3. Projektnamen vergeben (z.B. "mitgliederverwaltung-app")
4. Google Analytics optional aktivieren
5. Projekt erstellen

#### 2. Firebase Authentication konfigurieren

1. In der Firebase Console: **Build → Authentication**
2. Klicke auf "Get started"
3. **Sign-in method** Tab → **E-Mail/Passwort** aktivieren
4. "E-Mail-Link (Passwordless sign-in)" muss **nicht** aktiviert werden

#### 3. Cloud Firestore einrichten

1. In der Firebase Console: **Build → Firestore Database**
2. Klicke auf "Create database"
3. **Standort wählen**: `europe-west1` (oder deine Region)
4. **Sicherheitsregeln**: Wähle "Production mode" (Start in test mode für Entwicklung möglich)
5. Datenbank erstellen

**Wichtig**: Die Firestore Security Rules werden später über `firestore.rules` deployed:
```bash
firebase deploy --only firestore:rules
```

Aktuelle Rules erlauben authentifizierten Benutzern vollen Zugriff:
```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /{document=**} {
      allow read, write: if request.auth != null;
    }
  }
}
```

#### 4. iOS App zum Projekt hinzufügen

1. In der Firebase Console: **Project Settings** (⚙️ Icon)
2. Unter "Deine Apps" → **iOS App hinzufügen**
3. **Bundle ID eingeben**: `de.hsos.ma.mitgliederverwaltung`
4. App-Name (optional): "Mitgliederverwaltung"
5. App Store ID (optional): Leer lassen für Entwicklung
6. `GoogleService-Info.plist` herunterladen (wird später durch Setup-Script verwendet)
7. Schritte "SDK hinzufügen" überspringen (bereits in Xcode-Projekt integriert)

#### 5. Cloud Functions aktivieren (Optional, für Produktion empfohlen)

Cloud Functions werden für serverseitige CRDT-Konfliktauflösung verwendet:
- `onAttendanceWrite`: LWW-Register Merge für Attendance.status
- `onGroupMembershipWrite`: OR-Set Validierung
- `onSessionNotesWrite`: G-Set Merge für TrainingSession.notes
- `onAnyWrite`: Audit-Log für alle Änderungen

**Aktivierung**:
1. In der Firebase Console: **Build → Functions**
2. Upgrade auf **Blaze Plan** (pay-as-you-go) erforderlich
3. Region wählen: `europe-west1`

**Deployment**:
```bash
cd functions
npm install
npm run build
firebase deploy --only functions
```

**Hinweis**: Für lokale Entwicklung ohne Cloud Functions, einfach diesen Schritt überspringen. Die App funktioniert auch ohne, allerdings ohne serverseitige Validierung.

#### 6. Firebase Storage (Optional)

Aktuell nicht verwendet, aber bereits konfiguriert in `GoogleService-Info.plist`:
1. In der Firebase Console: **Build → Storage**
2. Klicke auf "Get started"
3. Sicherheitsregeln wählen
4. Standort: `europe-west1`

### Installation

#### Schnellstart mit Setup-Script

```bash
# Automatisches Setup (empfohlen)
./setup.sh
```

Das Script versucht automatisch die Firebase-Konfiguration über Firebase CLI herunterzuladen. Falls nicht möglich, wird ein Template erstellt, das manuell ausgefüllt werden muss.

#### Manuelle Installation

1. **Firebase Projekt erstellen** auf [console.firebase.google.com](https://console.firebase.google.com)
2. **Authentication aktivieren** (Email/Password Provider)
3. **Firestore Database erstellen**
4. **`GoogleService-Info.plist` konfigurieren**:

   **Option A: Firebase CLI (automatisch)**
   ```bash
   # Firebase CLI installieren (falls noch nicht vorhanden)
   npm install -g firebase-tools

   # Login
   firebase login

   # Config herunterladen
   firebase apps:sdkconfig IOS --project mitgliederverwaltung-app \
     -o mitgliederverwaltung/GoogleService-Info.plist
   ```

   **Option B: Manueller Download**
   - Gehe zu Firebase Console → Project Settings → Your apps
   - Wähle oder erstelle iOS App mit Bundle ID: `de.hsos.ma.mitgliederverwaltung`
   - Lade `GoogleService-Info.plist` herunter
   - Kopiere nach: `mitgliederverwaltung/GoogleService-Info.plist`

   **⚠️ Sicherheitshinweis**: Die `GoogleService-Info.plist` enthält API-Schlüssel und darf NICHT ins Git-Repository committed werden! Sie ist bereits in `.gitignore` eingetragen.

5. **Cloud Functions deployen** (erfordert Blaze Plan):
   ```bash
   cd functions && npm install && firebase deploy --only functions
   ```
6. **Ersten Coach-Account erstellen**:

   Nach dem ersten Start der App musst du manuell einen Coach-Account in Firebase erstellen:

   **Option A: Über Firebase Console (manuell)**
   - Gehe zu **Authentication → Users → Add user**
   - E-Mail: z.B. `admin@beispiel.de`
   - Passwort: Sicheres Passwort vergeben
   - User ID kopieren
   - Gehe zu **Firestore Database → coaches** Collection (wird automatisch beim ersten Login erstellt)
   - Dokument manuell erstellen mit der User ID als Document ID

   **Option B: Über Firebase CLI**
   ```bash
   # User erstellen
   firebase auth:import --project mitgliederverwaltung-app user.json

   # user.json Beispiel:
   # {
   #   "users": [{
   #     "uid": "custom-uid",
   #     "email": "admin@beispiel.de",
   #     "passwordHash": "...",
   #     "emailVerified": true
   #   }]
   # }
   ```

   **Wichtig**: Der erste Coach muss `isAdmin: true` in Firestore haben, um weitere Coaches anlegen zu können.

7. **App bauen**:
   ```bash
   xcodebuild -project mitgliederverwaltung.xcodeproj \
     -scheme mitgliederverwaltung \
     -destination 'platform=iOS Simulator,name=iPhone 17 Pro' build
   ```

### Firestore Collections Struktur

Die App erstellt automatisch folgende Firestore Collections beim ersten Datenimport:

| Collection | Beschreibung | Felder |
|------------|--------------|--------|
| **coaches** | Trainer/Admin Accounts | `email`, `firstName`, `lastName`, `isAdmin`, `createdAt` |
| **members** | Vereinsmitglieder | `firstName`, `lastName`, `dateOfBirth`, `gender`, `isDeleted`, `updatedAt` |
| **groups** | Trainingsgruppen | `name`, `description`, `coachIds[]`, `updatedAt` |
| **groupMemberships** | Mitglied-Gruppen Zuordnung (OR-Set CRDT) | `memberId`, `groupId`, `addSet{}`, `removeSet{}`, `updatedAt` |
| **schedules** | Wiederkehrende Trainingszeiten | `groupId`, `weekday`, `startTime`, `endTime`, `location` |
| **sessions** | Konkrete Trainingseinheiten | `groupId`, `scheduleId`, `date`, `startTime`, `endTime`, `notes` (G-Set) |
| **attendance** | Anwesenheit | `sessionId`, `memberId`, `status` (LWW-Register), `history` (G-Set) |

**Wichtig**: Die Collections werden automatisch beim ersten Schreibvorgang erstellt. Es müssen keine Collections manuell angelegt werden.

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
