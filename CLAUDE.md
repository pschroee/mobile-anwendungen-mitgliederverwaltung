# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Build & Run Commands

```bash
# Build for iPhone 17 Pro simulator
xcodebuild -project mitgliederverwaltung.xcodeproj -scheme mitgliederverwaltung -destination 'platform=iOS Simulator,name=iPhone 17 Pro' build

# Run tests
xcodebuild -project mitgliederverwaltung.xcodeproj -scheme mitgliederverwaltung -destination 'platform=iOS Simulator,name=iPhone 17 Pro' test

# Run UI tests
xcodebuild -project mitgliederverwaltung.xcodeproj -scheme mitgliederverwaltungUITests -destination 'platform=iOS Simulator,name=iPhone 17 Pro' test
```

## iOS Simulator

### Available Simulators (iOS 26.1)

The project targets iOS 26.1. Available simulators include:
- **iPhone 17 Pro** - Primary development device
- **iPhone 17** - Secondary device for multi-device testing
- **iPhone 17 Pro Max**, **iPhone Air**, **iPhone 16e**
- Various iPads (Pro, Air, mini)

Note: Older simulators (iOS 18.4 and below) are NOT compatible with this project.

### Simulator Commands

```bash
# Boot a simulator
xcrun simctl boot "iPhone 17 Pro"

# Open Simulator app (shows booted devices)
open -a Simulator

# Build the app
xcodebuild -project mitgliederverwaltung.xcodeproj -scheme mitgliederverwaltung -destination 'platform=iOS Simulator,name=iPhone 17 Pro' build

# Install app on booted simulator (after building)
xcrun simctl install booted ~/Library/Developer/Xcode/DerivedData/mitgliederverwaltung-*/Build/Products/Debug-iphonesimulator/mitgliederverwaltung.app

# Launch app on booted simulator
xcrun simctl launch booted de.hsos.ma.mitgliederverwaltung

# Install and launch on a specific simulator by name
xcrun simctl install "iPhone 17" <path-to-app>
xcrun simctl launch "iPhone 17" de.hsos.ma.mitgliederverwaltung

# Shutdown all simulators
xcrun simctl shutdown all

# List all available simulators
xcrun simctl list devices available
```

### Multi-Device Testing

To test on multiple simulators simultaneously:
```bash
# Boot both devices
xcrun simctl boot "iPhone 17 Pro"
xcrun simctl boot "iPhone 17"

# Open Simulator app (will show both)
open -a Simulator

# Install app on both (after building once)
APP_PATH=~/Library/Developer/Xcode/DerivedData/mitgliederverwaltung-*/Build/Products/Debug-iphonesimulator/mitgliederverwaltung.app
xcrun simctl install "iPhone 17 Pro" "$APP_PATH"
xcrun simctl install "iPhone 17" "$APP_PATH"

# Launch on both
xcrun simctl launch "iPhone 17 Pro" de.hsos.ma.mitgliederverwaltung
xcrun simctl launch "iPhone 17" de.hsos.ma.mitgliederverwaltung
```

## Firebase Commands

### Cloud Functions Setup

```bash
# Install dependencies (first time or after pulling changes)
cd functions && npm install

# Build Cloud Functions (compiles TypeScript to JavaScript)
cd functions && npm run build

# Run Cloud Functions linter
cd functions && npm run lint

# Deploy Cloud Functions to production (requires Blaze plan)
firebase deploy --only functions
```

### Firebase Emulator

```bash
# Start Firebase Emulator (for local testing)
firebase emulators:start --only firestore,auth,functions

# View Firebase logs
firebase functions:log
```

### Firebase Emulator vs Production

The app can connect to either the **Firebase Emulator** (local development) or **Production Firebase**.

**Configuration via Launch Argument:**

| Launch Argument | Connection |
|-----------------|------------|
| (none) | Production Firebase |
| `-useFirebaseEmulator` | Local Firebase Emulator (localhost) |

**In Xcode:**
1. Edit Scheme (Cmd+Shift+,)
2. Select "Run" > "Arguments"
3. Add `-useFirebaseEmulator` to "Arguments Passed On Launch"
4. Enable/disable the checkbox to toggle

**Via Command Line:**
```bash
# Run with emulator (after installing via simctl)
xcrun simctl launch booted de.hsos.ma.mitgliederverwaltung -useFirebaseEmulator

# Run with production (default)
xcrun simctl launch booted de.hsos.ma.mitgliederverwaltung
```

**Emulator Ports:**
- Firestore: `localhost:8080`
- Auth: `localhost:9099`

Remember to start the emulator before launching the app in emulator mode:
```bash
firebase emulators:start --only firestore,auth,functions
```

## Architecture Overview

SwiftUI iOS app for managing sports club members (Sportverein). Uses Firebase Firestore for persistence with offline-first sync and CRDT-based conflict resolution.

### Data Flow

```
mitgliederverwaltungApp.swift
    └── Configures Firebase
    └── RootView (auth gate)
            ├── LoginView (if !authenticated) → AuthService
            └── MainTabView (if authenticated)
                    ├── MembersListView → FirebaseService.observeMembers()
                    ├── GroupsListView → FirebaseService.observeGroups()
                    ├── AttendanceOverviewView → FirebaseService.observeSessions()
                    └── SettingsView
```

### Core Domain Models (Codable structs)

- **Member**: Club members with group memberships and attendance records
- **TrainingGroup**: Training groups with coaches and schedules (renamed from Group to avoid SwiftUI.Group conflict)
- **Coach**: Staff with Firebase Auth credentials, can be admin
- **GroupMembership**: Links members to groups with OR-Set CRDT fields for conflict resolution
- **TrainingSchedule**: Recurring training times per group (weekday + time)
- **TrainingSession**: Actual training instances with G-Set notes
- **Attendance**: Per-member attendance with LWW-Register CRDT for status conflicts

### Key Services (Singletons via `@Observable`)

- **AuthService.shared**: Firebase Auth login state
- **FirebaseService.shared**: All Firestore CRUD operations with AsyncStream observers
- **SyncService.shared**: CRDT merge logic for conflict resolution
- **LocalizationManager.shared**: Runtime language switching (DE/EN)
- **AppSettings.shared**: App preferences

### CRDT Implementations (`mitgliederverwaltung/CRDT/`)

- **LWWRegister**: Last-Write-Wins for Attendance.status (timestamp + deviceId tiebreaker)
- **GSet**: Grow-only set for TrainingSession.notes, Attendance.history
- **ORSet**: Observed-Remove set for GroupMembership (add-wins semantics)

### Localization

Uses `String.localized("key")` extension with `LocalizationManager.currentBundle`. Strings in `Localizable.xcstrings`. **English only** - no other languages supported.

## Project Structure

```
mitgliederverwaltung/
├── Models/           # Codable structs with CRDT fields
│   └── Enums/        # Gender, AttendanceStatus, AppLanguage
├── Views/            # SwiftUI views organized by feature
│   ├── Members/      # Member list, form, row, group sheets
│   ├── Groups/       # Group management, training schedules
│   ├── Coaches/      # Coach accounts
│   ├── Attendance/   # Check-in and history views
│   ├── Settings/     # App settings
│   └── Authentication/
├── Services/         # FirebaseService, AuthService, SyncService
├── CRDT/             # LWWRegister, GSet, ORSet implementations
└── Extensions/       # View modifiers, String+Localization, Error+Logging
functions/            # Cloud Functions (TypeScript)
├── src/
│   ├── index.ts      # Exports all functions
│   ├── attendance.ts # LWW merge for attendance conflicts
│   ├── coachAuth.ts  # Sync coach.isActive to Firebase Auth disabled status
│   ├── groupMembership.ts # OR-Set validation
│   ├── sessionNotes.ts    # G-Set merge for notes
│   └── auditLog.ts   # Audit trail logging
```

## Conflict Resolution Strategy

| Data Type | Strategy | Implementation |
|-----------|----------|----------------|
| Attendance.status | LWW-Register | Timestamp + deviceId tiebreaker |
| TrainingSession.notes | G-Set | Append-only, merge by union |
| Attendance.history | G-Set | Append-only audit trail |
| GroupMembership | OR-Set | Add-wins semantics |
| Member, Coach, Group | Simple LWW | Firestore timestamps |

## Attendance Status Icons

Members can be marked with the following attendance statuses during training sessions:

| Status | Icon | SF Symbol | Description |
|--------|------|-----------|-------------|
| Unknown | ? | `questionmark.circle` | Attendance not yet recorded |
| Present | Checkmark (filled) | `checkmark.circle.fill` | Member attended the session |
| Absent | X (filled) | `xmark.circle.fill` | Member did not attend |
| Excused | E (filled) | `e.circle.fill` | Member absent but excused |
| Late | Clock (filled) | `clock.fill` | Member arrived late |

The default status for all members is "Unknown" until a coach records their attendance.

## Code Style Guidelines

### Language: English Only
All code, comments, documentation, and commit messages must be in English. This includes:
- Source code comments (Swift, TypeScript, shell scripts)
- Documentation files (README, markdown files)
- Commit messages
- Error messages and log output
- New plan documents

Exceptions:
- Historical plan documents in docs/plans/ (keep as-is)
- Author names with umlauts (e.g., "Schröer")

### No Emojis
Do not use emojis in code, comments, documentation, or output. This includes:
- Source code comments
- Documentation files (README, markdown files)
- Shell scripts and output messages
- Log messages
- Error messages

Use plain text alternatives instead:
- [OK] or [Success] instead of ✅
- [Error] instead of ❌
- [Warning] instead of ⚠️
- [Info] instead of ℹ️
- Letters or symbols instead of pictographic emojis

This keeps the codebase professional and ensures it doesn't appear AI-generated.
