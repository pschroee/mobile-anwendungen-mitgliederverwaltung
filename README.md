# Mitgliederverwaltung - Sports Club Management App

iOS app for managing sports club members with offline-first synchronization and domain-aware conflict resolution.

## Status

**Firebase Migration Complete** - SwiftData has been fully replaced with Firebase/Firestore.

| Component | Status |
|-----------|--------|
| Firebase Auth | Implemented |
| Firestore Persistence | Implemented |
| CRDT Conflict Resolution | Implemented |
| Cloud Functions | Deployed (europe-west1, Node 22) |
| Offline-First Sync | Implemented |

## Services & Technologies

### Firebase Services

| Service | Usage |
|---------|-------|
| **Firebase Authentication** | Coach login (Email/Password) |
| **Cloud Firestore** | Data storage, offline cache, realtime sync |
| **Cloud Functions** | Server-side conflict detection, validation, audit log |

### Conflict Resolution Strategies

| Strategy | Data Type | Description |
|----------|-----------|-------------|
| **LWW-Register CRDT** | Attendance.status | Last-Write-Wins with timestamp + deviceId tiebreaker |
| **G-Set CRDT** | Attendance.history, TrainingSession.notes | Append-only, conflict-free |
| **OR-Set CRDT** | GroupMembership | Add/Remove with add-wins semantics |
| **Simple LWW** | Member, Coach, TrainingGroup, TrainingSchedule | Firestore timestamps |
| **Soft-Delete** | Member | `isDeleted` flag instead of physical deletion - preserves historical attendance data |

### iOS Technologies

| Technology | Usage |
|------------|-------|
| **SwiftUI** | UI Framework |
| **Firebase iOS SDK** | Firestore, Auth integration |
| **Swift Concurrency** | async/await, AsyncStream for Firebase operations |

## Architecture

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

### Project Structure

```
mitgliederverwaltung/
├── Models/           # Codable structs with CRDT fields
├── Views/            # SwiftUI views with Firebase observers
├── Services/         # FirebaseService, AuthService, SyncService
├── CRDT/             # LWWRegister, GSet, ORSet
├── Extensions/       # String+Localization, Error+Logging
functions/            # Cloud Functions (TypeScript)
├── src/
│   ├── attendance.ts     # LWW merge
│   ├── groupMembership.ts # OR-Set validation
│   ├── sessionNotes.ts   # G-Set merge
│   └── auditLog.ts       # Audit trail
```

## Setup

### Prerequisites

- Xcode 15+
- iOS 17+
- Firebase CLI (`npm install -g firebase-tools`)
- Node.js 18+ (for Cloud Functions)
- Firebase project (free Spark plan sufficient for development)
- Firebase Blaze plan (pay-as-you-go) for Cloud Functions deployment

### Firebase Project Setup

#### 1. Create New Firebase Project

1. Go to [Firebase Console](https://console.firebase.google.com/)
2. Click "Add project"
3. Enter project name (e.g., "mitgliederverwaltung-app")
4. Enable Google Analytics (optional)
5. Create project

#### 2. Configure Firebase Authentication

1. In Firebase Console: **Build → Authentication**
2. Click "Get started"
3. **Sign-in method** tab → Enable **Email/Password**
4. "Email link (passwordless sign-in)" does not need to be enabled

#### 3. Set Up Cloud Firestore

1. In Firebase Console: **Build → Firestore Database**
2. Click "Create database"
3. **Select location**: `europe-west1` (or your region)
4. **Security rules**: Choose "Production mode" (test mode for development is acceptable)
5. Create database

**Important**: Firestore Security Rules are deployed later via `firestore.rules`:
```bash
firebase deploy --only firestore:rules
```

Current rules allow full access for authenticated users:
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

#### 4. Add iOS App to Project

1. In Firebase Console: **Project Settings** (gear icon)
2. Under "Your apps" → **Add iOS app**
3. **Enter Bundle ID**: `de.hsos.ma.mitgliederverwaltung`
4. App name (optional): "Mitgliederverwaltung"
5. App Store ID (optional): Leave empty for development
6. Download `GoogleService-Info.plist` (used by setup script later)
7. Skip "Add SDK" steps (already integrated in Xcode project)

#### 5. Enable Cloud Functions (Optional, recommended for production)

Cloud Functions are used for server-side CRDT conflict resolution:
- `onAttendanceWrite`: LWW-Register merge for Attendance.status
- `onGroupMembershipWrite`: OR-Set validation
- `onSessionNotesWrite`: G-Set merge for TrainingSession.notes
- `onAnyWrite`: Audit log for all changes

**Activation**:
1. In Firebase Console: **Build → Functions**
2. Upgrade to **Blaze plan** (pay-as-you-go) required
3. Select region: `europe-west1`

**Deployment**:
```bash
cd functions
npm install
npm run build
firebase deploy --only functions
```

**Note**: For local development without Cloud Functions, skip this step. The app works without them, but lacks server-side validation.

#### 6. Firebase Storage (Optional)

Not currently used, but already configured in `GoogleService-Info.plist`:
1. In Firebase Console: **Build → Storage**
2. Click "Get started"
3. Choose security rules
4. Location: `europe-west1`

### Installation

#### Quick Start with Setup Script

```bash
# Automatic setup (recommended)
./setup.sh
```

The script attempts to automatically download the Firebase configuration via Firebase CLI. If not possible, it creates a template that must be filled manually.

#### Manual Installation

1. **Create Firebase project** at [console.firebase.google.com](https://console.firebase.google.com)
2. **Enable Authentication** (Email/Password provider)
3. **Create Firestore Database**
4. **Configure `GoogleService-Info.plist`**:

   **Option A: Firebase CLI (automatic)**
   ```bash
   # Install Firebase CLI (if not already installed)
   npm install -g firebase-tools

   # Login
   firebase login

   # Download config
   firebase apps:sdkconfig IOS --project mitgliederverwaltung-app \
     -o mitgliederverwaltung/GoogleService-Info.plist
   ```

   **Option B: Manual download**
   - Go to Firebase Console → Project Settings → Your apps
   - Select or create iOS app with Bundle ID: `de.hsos.ma.mitgliederverwaltung`
   - Download `GoogleService-Info.plist`
   - Copy to: `mitgliederverwaltung/GoogleService-Info.plist`

   **Security note**: The `GoogleService-Info.plist` contains API keys and must NOT be committed to the Git repository. It is already listed in `.gitignore`.

5. **Deploy Cloud Functions** (requires Blaze plan):
   ```bash
   cd functions && npm install && firebase deploy --only functions
   ```

6. **Create first coach account**:

   After first app launch, manually create a coach account in Firebase:

   **Option A: Via Firebase Console (manual)**
   - Go to **Authentication → Users → Add user**
   - Email: e.g., `admin@example.com`
   - Assign secure password
   - Copy User ID
   - Go to **Firestore Database → coaches** collection (automatically created on first login)
   - Manually create document with User ID as document ID

   **Option B: Via Firebase CLI**
   ```bash
   # Create user
   firebase auth:import --project mitgliederverwaltung-app user.json

   # user.json example:
   # {
   #   "users": [{
   #     "uid": "custom-uid",
   #     "email": "admin@example.com",
   #     "passwordHash": "...",
   #     "emailVerified": true
   #   }]
   # }
   ```

   **Important**: The first coach must have `isAdmin: true` in Firestore to be able to create additional coaches.

7. **Build app**:
   ```bash
   xcodebuild -project mitgliederverwaltung.xcodeproj \
     -scheme mitgliederverwaltung \
     -destination 'platform=iOS Simulator,name=iPhone 17 Pro' build
   ```

### Firestore Collections Structure

The app automatically creates the following Firestore collections on first data import:

| Collection | Description | Fields |
|------------|-------------|--------|
| **coaches** | Trainer/admin accounts | `email`, `firstName`, `lastName`, `isAdmin`, `createdAt` |
| **members** | Club members | `firstName`, `lastName`, `dateOfBirth`, `gender`, `isDeleted`, `updatedAt` |
| **groups** | Training groups | `name`, `description`, `coachIds[]`, `updatedAt` |
| **groupMemberships** | Member-group mapping (OR-Set CRDT) | `memberId`, `groupId`, `addSet{}`, `removeSet{}`, `updatedAt` |
| **schedules** | Recurring training times | `groupId`, `weekday`, `startTime`, `endTime`, `location` |
| **sessions** | Concrete training sessions | `groupId`, `scheduleId`, `date`, `startTime`, `endTime`, `notes` (G-Set) |
| **attendance** | Attendance records | `sessionId`, `memberId`, `status` (LWW-Register), `history` (G-Set) |

**Note**: Collections are automatically created on first write operation. No manual collection creation necessary.

### Local Development with Firebase Emulator

The app connects to the Firebase Emulator by default for local development without cloud costs and internet connectivity. The `-useFirebaseEmulator` launch argument is pre-configured in the Xcode scheme.

#### Prerequisites

- Firebase CLI installed: `npm install -g firebase-tools`
- Firebase emulator suite: `firebase setup:emulators:firestore` (run once)

#### Starting the Emulator

```bash
# Start all emulators (Firestore, Auth, Functions)
firebase emulators:start

# Or start specific emulators only
firebase emulators:start --only firestore,auth
```

Once started, you'll see:
```
┌─────────────┬────────────────┬─────────────────────────┐
│ Emulator    │ Host:Port      │ View in Emulator UI     │
├─────────────┼────────────────┼─────────────────────────┤
│ Auth        │ localhost:9099 │ http://localhost:4000   │
│ Firestore   │ localhost:8080 │ http://localhost:4000   │
│ Functions   │ localhost:5001 │ http://localhost:4000   │
└─────────────┴────────────────┴─────────────────────────┘
```

#### Configuring Emulator Connection

The iOS app connects to the Firebase Emulator when the `-useFirebaseEmulator` launch argument is enabled. **By default, this argument is enabled in the Xcode scheme**, so the app uses the local emulator out of the box.

| Checkbox State | Connection |
|----------------|------------|
| Enabled (default) | Local Firebase Emulator |
| Disabled | Production Firebase |

**Switching to Production Firebase:**

1. **Open Edit Scheme** (one of these methods):
   - Menu: **Product → Scheme → Edit Scheme...**
   - Keyboard shortcut: **Cmd + Shift + ,** (comma)
   - Click the scheme dropdown (top left, next to the play button) → **Edit Scheme...**

2. Select **Run** in the left sidebar
3. Go to the **Arguments** tab
4. Find `-useFirebaseEmulator` under "Arguments Passed On Launch"
5. **Uncheck the checkbox** next to `-useFirebaseEmulator` to use production Firebase
6. Re-enable the checkbox when you want to switch back to the emulator

**Implementation** (for reference):

**FirebaseService.swift** (Firestore):
```swift
static var useEmulator: Bool {
    ProcessInfo.processInfo.arguments.contains("-useFirebaseEmulator")
}

func configure() {
    if FirebaseService.useEmulator {
        settings.host = "localhost:8080"
        settings.isSSLEnabled = false
    }
}
```

**AuthService.swift** (Authentication):
```swift
if FirebaseService.useEmulator {
    Auth.auth().useEmulator(withHost: "localhost", port: 9099)
}
```

**Cloud Functions**: Automatically executed by the emulator when Firestore data changes (triggers).

#### Using the Emulator

1. **Start the emulator** (terminal window 1):
   ```bash
   firebase emulators:start
   ```

2. **Configure and run the app** (Xcode):
   - Edit Scheme → Run → Arguments
   - Enable `-useFirebaseEmulator` argument
   - Run the app (Cmd+R)

   Or via command line:
   ```bash
   # Build the app
   xcodebuild -project mitgliederverwaltung.xcodeproj \
     -scheme mitgliederverwaltung \
     -destination 'platform=iOS Simulator,name=iPhone 17 Pro' \
     build

   # Install and launch with emulator flag
   xcrun simctl install booted <path-to-app>
   xcrun simctl launch booted de.hsos.ma.mitgliederverwaltung -useFirebaseEmulator
   ```

3. **Access Emulator UI**: Open [http://localhost:4000](http://localhost:4000) to:
   - View Firestore data in real-time
   - Create test users in Authentication
   - See Cloud Functions execution logs
   - Export/import data for testing

#### Creating Test Data

**Option 1: Via Emulator UI**
1. Go to [http://localhost:4000/firestore](http://localhost:4000/firestore)
2. Manually create collections and documents

**Option 2: Via App**
1. Go to [http://localhost:4000/auth](http://localhost:4000/auth)
2. Add test user: `test@example.com` / `password123`
3. Launch app and login
4. Data created in app appears in Emulator UI

**Option 3: Import from production** (if available)
```bash
# Export from production
firebase firestore:export ./data

# Import to emulator (while emulator is running)
firebase emulators:start --import=./data
```

#### Switching Between Emulator and Production

The app uses the Firebase Emulator by default (the `-useFirebaseEmulator` argument is pre-configured and enabled).

| Mode | How to Enable |
|------|---------------|
| **Emulator** (default) | Keep `-useFirebaseEmulator` checkbox enabled |
| **Production** | Uncheck the `-useFirebaseEmulator` checkbox |

**Quick toggle in Xcode**: Edit Scheme (Cmd+Shift+,) → Run → Arguments → Toggle the checkbox next to `-useFirebaseEmulator`

#### Emulator Data Persistence

By default, emulator data is cleared on restart. To persist data:

```bash
# Export data on shutdown, import on startup
firebase emulators:start --import=./emulator-data --export-on-exit=./emulator-data
```

#### Running Tests with Emulator

```bash
# Terminal 1: Start emulator
firebase emulators:start

# Terminal 2: Run tests (automatically use emulator)
xcodebuild test -project mitgliederverwaltung.xcodeproj \
  -scheme mitgliederverwaltung \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro'
```

#### Cloud Functions Development

```bash
# Terminal 1: Start emulator with Functions
firebase emulators:start --only firestore,auth,functions

# Terminal 2: Watch Functions for changes (optional)
cd functions
npm run build:watch

# Functions are automatically triggered by Firestore changes
# View logs in Emulator UI or terminal
```

#### Troubleshooting

| Issue | Solution |
|-------|----------|
| "Connection refused" | Start emulator before launching app |
| "EADDRINUSE" (port conflict) | Stop other emulator instances: `pkill -f firebase` |
| Functions not triggering | Check `functions/lib` exists: `cd functions && npm run build` |
| Data not persisting | Use `--export-on-exit` flag |
| App uses production instead of emulator | Check `-useFirebaseEmulator` argument is enabled in Xcode scheme |
| App uses emulator instead of production | Disable or remove `-useFirebaseEmulator` argument from scheme |

## Research Context

This app is part of the research project:

> **Synchronization and Conflict Resolution Strategies for Mobile Training Management Apps in Swim Clubs**

### Evaluated Approaches

| Approach | Used | Rationale |
|----------|------|-----------|
| CRDTs | Yes | Automatic merge for attendance, memberships |
| Operational Transform | No | Not suitable - no real-time text collaboration |
| Last-Write-Wins | Yes | For master data rarely edited in parallel |

## Training Session Generation

The `SessionGeneratorService` automatically creates `TrainingSession` documents from defined `TrainingSchedule` entries.

| Parameter | Value | Description |
|-----------|-------|-------------|
| **Advance planning** | 1 year (52 weeks) | Sessions are generated one year in advance |
| **Trigger** | App start (attendance tab) | Generation on each opening of attendance overview |
| **Duplicate check** | Yes | Existing sessions are skipped |

**How it works:**
- When opening the attendance overview, `generateUpcomingSessions()` is called
- The service checks all active schedules and creates missing sessions
- Rolling window: Always 1 year from current date

## Attendance Status

| Status | Icon | SF Symbol | Color | Description |
|--------|------|-----------|-------|-------------|
| **unknown** | ? | `questionmark.circle` | Gray | Not yet recorded (default value) |
| **present** | Checkmark | `checkmark.circle.fill` | Green | Member attended the session |
| **absent** | X | `xmark.circle.fill` | Red | Member did not attend |
| **excused** | E | `e.circle.fill` | Blue | Member absent but excused |
| **late** | Clock | `clock.fill` | Orange | Member arrived late |

`present` and `late` count toward attendance rate.

## Documentation

- [Firebase Sync Design](docs/plans/2026-01-08-firebase-sync-design.md) - Technical specification of sync architecture
