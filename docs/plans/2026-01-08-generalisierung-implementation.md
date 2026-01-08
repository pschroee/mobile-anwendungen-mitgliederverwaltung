# Generalisierung zur Sportverein-App - Implementierungsplan

> **For Claude:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Umbau der Schwimmverein-App zu einer generellen Sportverein-App durch Entfernen der Badge-Funktionalität und Umbenennen von Swimmer zu Member.

**Architecture:** Das bestehende SwiftData-Schema wird angepasst: Badge/BadgeAward werden entfernt, Swimmer wird zu Member. Alle Views und Referenzen werden entsprechend aktualisiert.

**Tech Stack:** Swift, SwiftUI, SwiftData

---

## Task 1: Badge-Models löschen

**Files:**
- Delete: `mitgliederverwaltung/Models/Badge.swift`
- Delete: `mitgliederverwaltung/Models/BadgeAward.swift`

**Step 1: Dateien löschen**

```bash
rm mitgliederverwaltung/Models/Badge.swift
rm mitgliederverwaltung/Models/BadgeAward.swift
```

**Step 2: Commit**

```bash
git add -A && git commit -m "chore: Remove Badge and BadgeAward models"
```

---

## Task 2: Badge-Views löschen

**Files:**
- Delete: `mitgliederverwaltung/Views/Badges/BadgesListView.swift`
- Delete: `mitgliederverwaltung/Views/Badges/` (Ordner)
- Delete: `mitgliederverwaltung/Views/Swimmers/BadgeAwardSheet.swift`

**Step 1: Dateien und Ordner löschen**

```bash
rm -rf mitgliederverwaltung/Views/Badges/
rm mitgliederverwaltung/Views/Swimmers/BadgeAwardSheet.swift
```

**Step 2: Commit**

```bash
git add -A && git commit -m "chore: Remove Badge views and BadgeAwardSheet"
```

---

## Task 3: SeedDataService aufräumen

**Files:**
- Modify: `mitgliederverwaltung/Services/SeedDataService.swift`

**Step 1: SeedDataService komplett vereinfachen**

Ersetze den gesamten Inhalt von `SeedDataService.swift` mit:

```swift
//
//  SeedDataService.swift
//  mitgliederverwaltung
//

import Foundation
import SwiftData

@MainActor
final class SeedDataService {
    private let modelContext: ModelContext

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }

    func seedInitialDataIfNeeded() {
        // App startet ohne Seed-Daten
        // Gruppen und Mitglieder werden vom Benutzer erstellt
        AppSettings.shared.hasCompletedInitialSetup = true
    }
}
```

**Step 2: Commit**

```bash
git add mitgliederverwaltung/Services/SeedDataService.swift && git commit -m "chore: Simplify SeedDataService - no seed data"
```

---

## Task 4: Swimmer Model zu Member umbenennen

**Files:**
- Rename: `mitgliederverwaltung/Models/Swimmer.swift` → `mitgliederverwaltung/Models/Member.swift`
- Modify: `mitgliederverwaltung/Models/Member.swift`

**Step 1: Datei umbenennen**

```bash
mv mitgliederverwaltung/Models/Swimmer.swift mitgliederverwaltung/Models/Member.swift
```

**Step 2: Inhalt der Member.swift anpassen**

Ersetze den Inhalt von `Member.swift` mit:

```swift
//
//  Member.swift
//  mitgliederverwaltung
//

import Foundation
import SwiftData

@Model
final class Member {
    var id: UUID
    var firstName: String
    var lastName: String
    var gender: Gender
    var birthDate: Date?
    var hasClubMembership: Bool
    var createdAt: Date
    var updatedAt: Date

    @Relationship(deleteRule: .cascade, inverse: \GroupMembership.member)
    var groupMemberships: [GroupMembership] = []

    @Relationship(deleteRule: .cascade, inverse: \Attendance.member)
    var attendanceRecords: [Attendance] = []

    var fullName: String {
        "\(firstName) \(lastName)"
    }

    var currentGroup: Group? {
        groupMemberships
            .filter { $0.endDate == nil }
            .sorted { $0.startDate > $1.startDate }
            .first?.group
    }

    var age: Int? {
        guard let birthDate else { return nil }
        let calendar = Calendar.current
        let ageComponents = calendar.dateComponents([.year], from: birthDate, to: Date())
        return ageComponents.year
    }

    init(firstName: String, lastName: String, gender: Gender, birthDate: Date? = nil, hasClubMembership: Bool = false) {
        self.id = UUID()
        self.firstName = firstName
        self.lastName = lastName
        self.gender = gender
        self.birthDate = birthDate
        self.hasClubMembership = hasClubMembership
        self.createdAt = Date()
        self.updatedAt = Date()
    }
}
```

**Step 3: Commit**

```bash
git add -A && git commit -m "refactor: Rename Swimmer to Member model"
```

---

## Task 5: GroupMembership Model aktualisieren

**Files:**
- Modify: `mitgliederverwaltung/Models/GroupMembership.swift`

**Step 1: swimmer zu member umbenennen**

Ersetze den Inhalt von `GroupMembership.swift` mit:

```swift
//
//  GroupMembership.swift
//  mitgliederverwaltung
//

import Foundation
import SwiftData

@Model
final class GroupMembership {
    var id: UUID
    var startDate: Date
    var endDate: Date?
    var notes: String?

    var member: Member?
    var group: Group?

    var isActive: Bool {
        endDate == nil
    }

    init(member: Member, group: Group, startDate: Date = Date()) {
        self.id = UUID()
        self.member = member
        self.group = group
        self.startDate = startDate
    }
}
```

**Step 2: Commit**

```bash
git add mitgliederverwaltung/Models/GroupMembership.swift && git commit -m "refactor: Update GroupMembership - swimmer to member"
```

---

## Task 6: Attendance Model aktualisieren

**Files:**
- Modify: `mitgliederverwaltung/Models/Attendance.swift`

**Step 1: swimmer zu member umbenennen**

Ersetze den Inhalt von `Attendance.swift` mit:

```swift
//
//  Attendance.swift
//  mitgliederverwaltung
//

import Foundation
import SwiftData

@Model
final class Attendance {
    var id: UUID
    var status: AttendanceStatus
    var notes: String?
    var recordedAt: Date

    var member: Member?
    var session: TrainingSession?

    init(member: Member, session: TrainingSession, status: AttendanceStatus = .present) {
        self.id = UUID()
        self.member = member
        self.session = session
        self.status = status
        self.recordedAt = Date()
    }
}
```

**Step 2: Commit**

```bash
git add mitgliederverwaltung/Models/Attendance.swift && git commit -m "refactor: Update Attendance - swimmer to member"
```

---

## Task 7: Group Model aktualisieren (currentMembers)

**Files:**
- Modify: `mitgliederverwaltung/Models/Group.swift`

**Step 1: Prüfen ob currentMembers existiert und Swimmer referenziert**

Lies die Datei und ersetze alle `Swimmer` Referenzen mit `Member`. Die computed property `currentMembers` sollte `[Member]` zurückgeben.

**Step 2: Commit**

```bash
git add mitgliederverwaltung/Models/Group.swift && git commit -m "refactor: Update Group model - Swimmer to Member"
```

---

## Task 8: Views umbenennen - Ordner und Dateien

**Files:**
- Rename: `mitgliederverwaltung/Views/Swimmers/` → `mitgliederverwaltung/Views/Members/`
- Rename: `SwimmersListView.swift` → `MembersListView.swift`
- Rename: `SwimmerFormView.swift` → `MemberFormView.swift`
- Rename: `SwimmerRowView.swift` → `MemberRowView.swift`
- Rename: `GroupChangeSheet.swift` bleibt (verwendet aber Member)

**Step 1: Ordner und Dateien umbenennen**

```bash
mv mitgliederverwaltung/Views/Swimmers mitgliederverwaltung/Views/Members
mv mitgliederverwaltung/Views/Members/SwimmersListView.swift mitgliederverwaltung/Views/Members/MembersListView.swift
mv mitgliederverwaltung/Views/Members/SwimmerFormView.swift mitgliederverwaltung/Views/Members/MemberFormView.swift
mv mitgliederverwaltung/Views/Members/SwimmerRowView.swift mitgliederverwaltung/Views/Members/MemberRowView.swift
```

**Step 2: Commit**

```bash
git add -A && git commit -m "refactor: Rename Swimmers views to Members"
```

---

## Task 9: MembersListView aktualisieren

**Files:**
- Modify: `mitgliederverwaltung/Views/Members/MembersListView.swift`

**Step 1: Alle Swimmer-Referenzen zu Member ändern**

Wichtige Änderungen:
- `struct SwimmersListView` → `struct MembersListView`
- `@Query private var swimmers: [Swimmer]` → `@Query private var members: [Member]`
- `@Query private var badges: [Badge]` → ENTFERNEN
- `@State private var swimmerToDelete: Swimmer?` → `@State private var memberToDelete: Member?`
- `@State private var selectedBadgeFilter: UUID?` → ENTFERNEN
- `filteredAndSortedSwimmers` → `filteredAndSortedMembers`
- Badge-Filter-Logik entfernen (Zeilen 150-155)
- `activeFilterCount`: Badge-Zeile entfernen
- `SwimmersFilterSheet` → `MembersFilterSheet` (badges Parameter entfernen)
- `SwimmersSortSheet` → `MembersSortSheet`
- Alle `swimmer` Variablen → `member`
- Preview anpassen

**Step 2: Commit**

```bash
git add mitgliederverwaltung/Views/Members/MembersListView.swift && git commit -m "refactor: Update MembersListView - remove badges, rename to Member"
```

---

## Task 10: MemberFormView aktualisieren

**Files:**
- Modify: `mitgliederverwaltung/Views/Members/MemberFormView.swift`

**Step 1: Alle Swimmer-Referenzen zu Member ändern**

Wichtige Änderungen:
- `struct SwimmerFormView` → `struct MemberFormView`
- `var swimmer: Swimmer?` → `var member: Member?`
- `@Query private var allBadgeAwards: [BadgeAward]` → ENTFERNEN
- `@State private var showingBadgeAwardSheet` → ENTFERNEN
- `@State private var badgeAwardToDelete` → ENTFERNEN
- `@State private var showingDeleteBadgeConfirmation` → ENTFERNEN
- `@State private var showingDeleteSwimmerConfirmation` → `@State private var showingDeleteMemberConfirmation`
- `swimmerBadgeAwards` computed property → ENTFERNEN
- Badge-Section in Form entfernen (Zeilen 173-212)
- BadgeAwardSheet Sheet entfernen
- Badge-Delete-Alert entfernen
- Alle `swimmer` Variablen → `member`
- `Swimmer(...)` Konstruktor → `Member(...)`

**Step 2: Commit**

```bash
git add mitgliederverwaltung/Views/Members/MemberFormView.swift && git commit -m "refactor: Update MemberFormView - remove badges, rename to Member"
```

---

## Task 11: MemberRowView aktualisieren

**Files:**
- Modify: `mitgliederverwaltung/Views/Members/MemberRowView.swift`

**Step 1: Alle Swimmer-Referenzen zu Member ändern**

Wichtige Änderungen:
- `struct SwimmerRowView` → `struct MemberRowView`
- `let swimmer: Swimmer` → `let member: Member`
- Badge-Count HStack entfernen (Zeilen 43-50: `if !swimmer.earnedBadges.isEmpty`)
- Alle `swimmer.` → `member.`
- Preview anpassen mit `Member(...)`

**Step 2: Commit**

```bash
git add mitgliederverwaltung/Views/Members/MemberRowView.swift && git commit -m "refactor: Update MemberRowView - remove badges, rename to Member"
```

---

## Task 12: GroupChangeSheet aktualisieren

**Files:**
- Modify: `mitgliederverwaltung/Views/Members/GroupChangeSheet.swift`

**Step 1: Swimmer zu Member ändern**

Wichtige Änderungen:
- `let swimmer: Swimmer` → `let member: Member`
- `swimmer.groupMemberships` → `member.groupMemberships`
- `GroupMembership(swimmer: swimmer, ...)` → `GroupMembership(member: member, ...)`
- Preview anpassen

**Step 2: Commit**

```bash
git add mitgliederverwaltung/Views/Members/GroupChangeSheet.swift && git commit -m "refactor: Update GroupChangeSheet - Swimmer to Member"
```

---

## Task 13: AttendanceCheckView aktualisieren

**Files:**
- Modify: `mitgliederverwaltung/Views/Attendance/AttendanceCheckView.swift`

**Step 1: Swimmer zu Member ändern**

Wichtige Änderungen:
- `private var members: [Swimmer]` → `private var groupMembers: [Member]`
- `ForEach(members)` → `ForEach(groupMembers)`
- `AttendanceRowView(swimmer:` → `AttendanceRowView(member:`
- `struct AttendanceRowView` Parameter: `let swimmer: Swimmer` → `let member: Member`
- `swimmer.fullName` → `member.fullName`
- `Attendance(swimmer: swimmer, ...)` → `Attendance(member: member, ...)`
- `for swimmer in members` → `for member in groupMembers`

**Step 2: Commit**

```bash
git add mitgliederverwaltung/Views/Attendance/AttendanceCheckView.swift && git commit -m "refactor: Update AttendanceCheckView - Swimmer to Member"
```

---

## Task 14: GroupDetailView aktualisieren

**Files:**
- Modify: `mitgliederverwaltung/Views/Groups/GroupDetailView.swift`

**Step 1: Swimmer zu Member ändern**

Wichtige Änderungen:
- `private var currentMembers: [Swimmer]` → `private var currentMembers: [Member]`
- `SwimmersListView(initialGroupFilter:` → `MembersListView(initialGroupFilter:`
- `navigationDestination(for: Swimmer.self)` → `navigationDestination(for: Member.self)`
- `SwimmerFormView(swimmer:` → `MemberFormView(member:`

**Step 2: Commit**

```bash
git add mitgliederverwaltung/Views/Groups/GroupDetailView.swift && git commit -m "refactor: Update GroupDetailView - Swimmer to Member"
```

---

## Task 15: GlobalSearchView aktualisieren

**Files:**
- Modify: `mitgliederverwaltung/Views/Search/GlobalSearchView.swift`

**Step 1: Swimmer zu Member ändern**

Wichtige Änderungen:
- `@Query private var swimmers: [Swimmer]` → `@Query private var members: [Member]`
- `case swimmers` → `case members`
- `filteredSwimmers` → `filteredMembers`
- `SwimmerSearchRow` → `MemberSearchRow`
- `navigationDestination(for: Swimmer.self)` → `navigationDestination(for: Member.self)`
- `SwimmerFormView(swimmer:` → `MemberFormView(member:`
- Alle `swimmer` Referenzen in SearchRow → `member`

**Step 2: Commit**

```bash
git add mitgliederverwaltung/Views/Search/GlobalSearchView.swift && git commit -m "refactor: Update GlobalSearchView - Swimmer to Member"
```

---

## Task 16: MainTabView aktualisieren

**Files:**
- Modify: `mitgliederverwaltung/Views/MainTabView.swift`

**Step 1: SwimmersListView zu MembersListView ändern**

Wichtige Änderungen:
- `Tab(String.localized("tab.swimmers")` → `Tab(String.localized("tab.members")`
- `SwimmersListView()` → `MembersListView()`

**Step 2: Commit**

```bash
git add mitgliederverwaltung/Views/MainTabView.swift && git commit -m "refactor: Update MainTabView - SwimmersListView to MembersListView"
```

---

## Task 17: App-Schema aktualisieren

**Files:**
- Modify: `mitgliederverwaltung/mitgliederverwaltungApp.swift`

**Step 1: Schema anpassen**

Ändere das Schema:
- `Swimmer.self` → `Member.self`
- `Badge.self` → ENTFERNEN
- `BadgeAward.self` → ENTFERNEN

```swift
let schema = Schema([
    Member.self,
    Group.self,
    GroupMembership.self,
    Coach.self,
    TrainingSchedule.self,
    TrainingSession.self,
    Attendance.self
])
```

**Step 2: Commit**

```bash
git add mitgliederverwaltung/mitgliederverwaltungApp.swift && git commit -m "refactor: Update app schema - Member, remove Badge"
```

---

## Task 18: Lokalisierung aktualisieren

**Files:**
- Modify: `mitgliederverwaltung/Localizable.xcstrings`

**Step 1: Lokalisierungs-Keys aktualisieren**

Folgende Keys müssen geändert/hinzugefügt werden:

**Umbenennungen (DE/EN):**
- `tab.swimmers` → `tab.members`: "Mitglieder" / "Members"
- `swimmers.title` → `members.title`: "Mitglieder" / "Members"
- `swimmers.count` → `members.count`
- `swimmers.search.prompt` → `members.search.prompt`
- `swimmers.empty.title` → `members.empty.title`
- `swimmers.empty.description` → `members.empty.description`
- `swimmer.personalInfo` → `member.personalInfo`
- `swimmer.firstName` → `member.firstName`
- `swimmer.lastName` → `member.lastName`
- `swimmer.gender` → `member.gender`
- `swimmer.birthDate` → `member.birthDate`
- `swimmer.membership` → `member.membership`
- `swimmer.group` → `member.group`
- `swimmer.noGroup` → `member.noGroup`
- `swimmer.groupStartDate` → `member.groupStartDate`
- `swimmer.add` → `member.add`
- `swimmer.changeGroup` → `member.changeGroup`
- `swimmer.groupHistory` → `member.groupHistory`
- `delete.swimmer.title` → `delete.member.title`: "Mitglied löschen" / "Delete Member"
- `delete.swimmer.message` → `delete.member.message`
- `search.category.swimmers` → `search.category.members`

**Zu entfernende Keys (Badge-bezogen):**
- Alle `badge.*` Keys
- Alle `badgeAward.*` Keys
- `filter.badge`
- `filter.allBadges`
- `swimmer.badges`
- `swimmer.noBadges`
- `swimmer.awardBadge`
- `delete.badge.*`

**Step 2: Commit**

```bash
git add mitgliederverwaltung/Localizable.xcstrings && git commit -m "refactor: Update localization - Member terminology, remove Badge keys"
```

---

## Task 19: Build und Test

**Step 1: Build ausführen**

```bash
xcodebuild -project mitgliederverwaltung.xcodeproj -scheme mitgliederverwaltung -destination 'platform=iOS Simulator,name=iPhone 17 Pro' build
```

Expected: BUILD SUCCEEDED

**Step 2: Bei Fehlern - Fehler beheben**

Typische Fehler:
- Vergessene Swimmer-Referenzen → zu Member ändern
- Fehlende Imports → hinzufügen
- Badge-Referenzen in vergessenen Dateien → entfernen

**Step 3: Tests ausführen**

```bash
xcodebuild -project mitgliederverwaltung.xcodeproj -scheme mitgliederverwaltung -destination 'platform=iOS Simulator,name=iPhone 17 Pro' test
```

**Step 4: Final Commit**

```bash
git add -A && git commit -m "feat: Complete generalization to sports club app"
```

---

## Parallelisierbare Tasks

Die folgenden Task-Gruppen können parallel ausgeführt werden:

**Gruppe A (Models):**
- Task 1: Badge-Models löschen
- Task 2: Badge-Views löschen
- Task 3: SeedDataService aufräumen

**Gruppe B (nach Gruppe A):**
- Task 4: Swimmer → Member Model
- Task 5: GroupMembership aktualisieren
- Task 6: Attendance aktualisieren
- Task 7: Group aktualisieren

**Gruppe C (nach Gruppe B):**
- Task 8-16: Views aktualisieren (können teilweise parallel)

**Gruppe D (nach Gruppe C):**
- Task 17: App-Schema
- Task 18: Lokalisierung
- Task 19: Build und Test
