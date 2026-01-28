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

## Firebase Commands

```bash
# Build Cloud Functions
cd functions && npm run build

# Deploy Cloud Functions (requires Blaze plan)
firebase deploy --only functions

# Start Firebase Emulator (for local testing)
firebase emulators:start --only firestore,auth,functions

# View Firebase logs
firebase functions:log

# Run Cloud Functions linter
cd functions && npm run lint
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

Uses `String.localized("key")` extension with `LocalizationManager.currentBundle`. Strings in `Localizable.xcstrings`. Supported: German, English.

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

## Code Style Guidelines

### Language: English Only
All code, comments, documentation, and commit messages must be in English. This includes:
- Source code comments (Swift, TypeScript, shell scripts)
- Documentation files (README, markdown files)
- Commit messages
- Error messages and log output
- New plan documents

Exceptions:
- Localization files (Localizable.xcstrings) which contain translations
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
