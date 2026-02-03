# Mitgliederverwaltung - Sports Club Management App

iOS app for managing sports club members with offline-first synchronization and domain-aware conflict resolution.

## Getting Started

This section describes how to set up the project for local development using the Firebase Emulator. Production deployment is covered in a later section.

### Prerequisites

| Requirement | Version | Installation |
|-------------|---------|--------------|
| Xcode | 26+ | Mac App Store |
| iOS Target | 26.1 | Included with Xcode |
| Node.js | 22+ | `brew install node` or [nodejs.org](https://nodejs.org/) |
| Firebase CLI | Latest | `npm install -g firebase-tools` |

### Step 1: Install Firebase CLI

```bash
npm install -g firebase-tools
```

Verify the installation:

```bash
firebase --version
```

### Step 2: Configure Firebase Credentials

The app requires a `GoogleService-Info.plist` file to connect to Firebase services.

**Option A: Automatic download (recommended)**

If you have access to the Firebase project:

```bash
firebase login
./setup.sh
```

**Option B: Manual configuration**

1. Copy the example file:
   ```bash
   cp mitgliederverwaltung/GoogleService-Info.plist.example mitgliederverwaltung/GoogleService-Info.plist
   ```

2. Edit `mitgliederverwaltung/GoogleService-Info.plist` and replace the placeholder values with your Firebase project credentials.

**Security note**: The `GoogleService-Info.plist` contains API keys and is excluded from version control via `.gitignore`.

### Step 3: Build Cloud Functions

The Firebase Emulator requires the Cloud Functions to be compiled before starting:

```bash
cd functions
npm install
npm run build
cd ..
```

### Step 4: Start the Firebase Emulator

```bash
firebase emulators:start
```

After startup, the following services are available:

| Service | URL | Purpose |
|---------|-----|---------|
| Emulator UI | http://localhost:4000 | Web interface for all emulators |
| Auth | localhost:9099 | Authentication service |
| Firestore | localhost:8080 | Database |
| Functions | localhost:5001 | Cloud Functions |

### Step 5: Create a Test User in Firebase Auth Emulator

**Important**: The iOS app requires authentication. Before running the app, you must create a user account in the Auth Emulator.

1. Open the Emulator UI: http://localhost:4000/auth
2. Click "Add user"
3. Enter an email address (e.g., `test@example.com`)
4. Enter a password (e.g., `password123`)
5. Click "Save"

This user can then log in to the iOS app.

### Step 6: Build and Run the App

The Xcode scheme is pre-configured to connect to the local Firebase Emulator via the `-useFirebaseEmulator` launch argument.

**Via Xcode:**

1. Open `mitgliederverwaltung.xcodeproj` in Xcode
2. Select the "iPhone 17 Pro" simulator
3. Press Cmd+R to build and run

**Via command line:**

```bash
# Build for simulator
xcodebuild -project mitgliederverwaltung.xcodeproj \
  -scheme mitgliederverwaltung \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' \
  build

# Boot simulator and install
xcrun simctl boot "iPhone 17 Pro"
xcrun simctl install booted ~/Library/Developer/Xcode/DerivedData/mitgliederverwaltung-*/Build/Products/Debug-iphonesimulator/mitgliederverwaltung.app

# Launch with emulator connection
xcrun simctl launch booted de.hsos.ma.mitgliederverwaltung -useFirebaseEmulator
```

### Step 7: First Login

1. Open the app in the simulator
2. Enter the credentials created in Step 5
3. On first login, a coach document is automatically created in Firestore

To grant admin privileges to this coach:

1. Open the Emulator UI: http://localhost:4000/firestore
2. Navigate to the `coaches` collection
3. Find the document with your user's UID
4. Edit the document and set `isAdmin: true`

Admin privileges are required to create additional coach accounts.

---

## Development Workflow

### Switching Between Emulator and Production

| Mode | Configuration |
|------|---------------|
| **Emulator** (default) | `-useFirebaseEmulator` argument enabled in Xcode scheme |
| **Production** | Disable the `-useFirebaseEmulator` checkbox in Edit Scheme |

To change the configuration:

1. Open Edit Scheme: Product -> Scheme -> Edit Scheme (or Cmd+Shift+,)
2. Select "Run" in the left sidebar
3. Go to the "Arguments" tab
4. Toggle the checkbox next to `-useFirebaseEmulator`

### Emulator Data Persistence

By default, emulator data is cleared on restart. To persist data across restarts:

```bash
firebase emulators:start --import=./emulator-data --export-on-exit=./emulator-data
```

### Cloud Functions Development

When modifying Cloud Functions, rebuild them to see changes in the emulator:

```bash
cd functions
npm run build
```

For automatic rebuilding during development:

```bash
cd functions
npm run build:watch
```

### Running Tests

```bash
# Start emulator in terminal 1
firebase emulators:start

# Run tests in terminal 2
xcodebuild test -project mitgliederverwaltung.xcodeproj \
  -scheme mitgliederverwaltung \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro'
```

---

## Production Deployment

This section describes how to deploy the app with a production Firebase backend.

### Firebase Project Setup

#### 1. Create Firebase Project

1. Go to [Firebase Console](https://console.firebase.google.com/)
2. Click "Add project"
3. Enter project name (e.g., "mitgliederverwaltung-app")
4. Create project

#### 2. Enable Authentication

1. Navigate to Build -> Authentication
2. Click "Get started"
3. Enable "Email/Password" sign-in method

#### 3. Create Firestore Database

1. Navigate to Build -> Firestore Database
2. Click "Create database"
3. Select location: `europe-west1` (or your preferred region)
4. Choose security rules mode (Production mode recommended)

#### 4. Add iOS App

1. Navigate to Project Settings (gear icon)
2. Under "Your apps", click "Add iOS app"
3. Enter Bundle ID: `de.hsos.ma.mitgliederverwaltung`
4. Download `GoogleService-Info.plist`
5. Place the file in `mitgliederverwaltung/GoogleService-Info.plist`

#### 5. Deploy Security Rules

```bash
firebase deploy --only firestore:rules
```

#### 6. Deploy Cloud Functions (requires Blaze plan)

Cloud Functions require the Firebase Blaze plan (pay-as-you-go). They provide server-side CRDT conflict resolution:

```bash
cd functions
npm install
npm run build
firebase deploy --only functions
```

#### 7. Create First Admin Coach

1. In Firebase Console, go to Authentication -> Users -> Add user
2. Enter email and password
3. Copy the User UID
4. Go to Firestore Database -> coaches collection
5. Create a document with the User UID as document ID
6. Add the following fields:
   - `email`: (user's email)
   - `firstName`: (coach's first name)
   - `lastName`: (coach's last name)
   - `isAdmin`: `true`
   - `isActive`: `true`
   - `createdAt`: (current timestamp)

---

## Architecture

```
+---------------------+     +-----------------+
|      iOS App        | <-> |    Firebase     |
+---------------------+     +-----------------+
| SwiftUI Views       |     | Authentication  |
| FirebaseService     |     | Firestore       |
| SyncService (CRDT)  |     | Cloud Functions |
| AuthService         |     |                 |
+---------------------+     +-----------------+
```

### Project Structure

```
mitgliederverwaltung/
  Models/           # Codable structs with CRDT fields
  Views/            # SwiftUI views with Firebase observers
  Services/         # FirebaseService, AuthService, SyncService
  CRDT/             # LWWRegister, GSet, ORSet
  Extensions/       # String+Localization, Error+Logging

functions/          # Cloud Functions (TypeScript)
  src/
    index.ts            # Exports all functions
    attendance.ts       # LWW merge for attendance conflicts
    coachAuth.ts        # Sync coach.isActive to Firebase Auth disabled status
    groupMembership.ts  # OR-Set validation
    sessionNotes.ts     # G-Set merge for TrainingSession.notes
    auditLog.ts         # Audit trail logging
```

### Services

| Service | Responsibility |
|---------|----------------|
| **AuthService** | Firebase Auth login state management |
| **FirebaseService** | All Firestore CRUD operations with AsyncStream observers |
| **SyncService** | CRDT merge logic for conflict resolution |
| **LocalizationManager** | Runtime language switching (English only) |
| **AppSettings** | App preferences |

### Firestore Collections

| Collection | Description |
|------------|-------------|
| **coaches** | Coach/admin accounts with `isAdmin` flag |
| **members** | Club members with soft-delete support |
| **groups** | Training groups with coach assignments |
| **groupMemberships** | Member-group mapping using OR-Set CRDT |
| **schedules** | Recurring training times per group |
| **sessions** | Concrete training sessions with G-Set notes |
| **attendance** | Attendance records using LWW-Register CRDT |

Collections are automatically created on first write operation.

---

## Conflict Resolution

The app implements domain-specific conflict resolution using Conflict-free Replicated Data Types (CRDTs):

| Data Type | Strategy | Description |
|-----------|----------|-------------|
| Attendance.status | LWW-Register | Last-Write-Wins with timestamp + deviceId tiebreaker |
| Attendance.history | G-Set | Append-only audit trail |
| TrainingSession.notes | G-Set | Append-only, conflict-free |
| GroupMembership | OR-Set | Add/Remove with add-wins semantics |
| Member, Coach, TrainingGroup | Simple LWW | Firestore server timestamps |

---

## Attendance Status

| Status | SF Symbol | Color | Description |
|--------|-----------|-------|-------------|
| unknown | questionmark.circle | Gray | Not yet recorded (default) |
| present | checkmark.circle.fill | Green | Member attended |
| absent | xmark.circle.fill | Red | Member did not attend |
| excused | e.circle.fill | Blue | Absent but excused |
| late | clock.fill | Orange | Arrived late |

The statuses `present` and `late` count toward the attendance rate.

---

## Training Session Generation

The `SessionGeneratorService` automatically creates `TrainingSession` documents from defined `TrainingSchedule` entries:

| Parameter | Value |
|-----------|-------|
| Advance planning | 1 year (52 weeks) |
| Trigger | App start (attendance tab) |
| Duplicate handling | Existing sessions are skipped |

---

## Troubleshooting

| Issue | Solution |
|-------|----------|
| "Connection refused" | Start the Firebase Emulator before launching the app |
| "EADDRINUSE" (port conflict) | Stop other emulator instances: `pkill -f firebase` |
| Functions not triggering | Ensure functions are built: `cd functions && npm run build` |
| Data not persisting | Use `--export-on-exit` flag when starting emulator |
| App connects to production | Verify `-useFirebaseEmulator` is enabled in Xcode scheme |
| Login fails in emulator | Create a user in Auth Emulator UI first |

---

## Research Context

This app is part of the research project:

> **Synchronization and Conflict Resolution Strategies for Mobile Training Management Apps in Swim Clubs**

### Evaluated Approaches

| Approach | Used | Rationale |
|----------|------|-----------|
| CRDTs | Yes | Automatic merge for attendance, memberships |
| Operational Transform | No | Not suitable - no real-time text collaboration |
| Last-Write-Wins | Yes | For master data rarely edited in parallel |
