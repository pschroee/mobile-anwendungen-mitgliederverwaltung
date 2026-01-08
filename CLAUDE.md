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

## Architecture Overview

SwiftUI iOS app for managing swimming club members (Schwimmverein). Uses SwiftData for local persistence with no CloudKit sync.

### Data Flow

```
mitgliederverwaltungApp.swift
    └── Creates ModelContainer with schema
    └── RootView (auth gate)
            ├── LoginView (if !authenticated)
            └── MainTabView (if authenticated)
                    ├── SwimmersListView
                    ├── GroupsListView
                    ├── AttendanceOverviewView
                    └── SettingsView
```

### Core Domain Models (SwiftData @Model)

- **Swimmer**: Members with badge awards, group memberships, attendance records
- **Group**: Training groups with coaches and schedules
- **Coach**: Staff with auth credentials (email/password), can be admin
- **GroupMembership**: Links swimmers to groups with start/end dates (supports group history)
- **TrainingSchedule**: Recurring training times per group (weekday + time)
- **TrainingSession**: Actual training instances
- **Attendance**: Per-swimmer attendance for sessions
- **Badge/BadgeAward**: Swimming badges earned by members

### Key Services (Singletons via `@Observable`)

- **AuthenticationService.shared**: Login state, persisted to UserDefaults. Test credentials: `test@test.de` / `test`
- **LocalizationManager.shared**: Runtime language switching (DE/EN) via `refreshTrigger` pattern
- **AppSettings.shared**: App preferences
- **SeedDataService**: Populates initial data on first launch

### Localization

Uses `String.localized("key")` extension with `LocalizationManager.currentBundle`. Strings in `Localizable.xcstrings`. Supported: German, English.

## Project Structure

```
mitgliederverwaltung/
├── Models/           # SwiftData models
│   └── Enums/        # Gender, AttendanceStatus, AppLanguage
├── Views/            # SwiftUI views organized by feature
│   ├── Swimmers/     # Swimmer list, form, row, badge/group sheets
│   ├── Groups/       # Group management, training schedules
│   ├── Coaches/      # Coach accounts
│   ├── Attendance/   # Check-in and history views
│   ├── Settings/     # App settings
│   └── Authentication/
├── Services/         # Business logic singletons
└── Extensions/       # View modifiers, String+Localization
```
