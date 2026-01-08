# Filter-System für Mitgliederliste - Implementierungsplan

> **For Claude:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Filter- und Sortierfunktionen für MembersListView wiederherstellen

**Architecture:** Filter-Sheet und Sort-Sheet als separate Views, Filter-States in MembersListView, Firebase-Observers bleiben bestehen

**Tech Stack:** SwiftUI, Firebase/Firestore

---

## Übersicht

Die Filter-Funktionen wurden bei der Firebase-Migration entfernt und sollen wiederhergestellt werden.

### Gewünschte Filter

| Filter | Beschreibung |
|--------|--------------|
| **Gruppe** | Mitglieder nach Trainingsgruppe filtern |
| **Geschlecht** | Nach Geschlecht filtern (männlich/weiblich/divers) |
| **Geburtstag** | Nach Datum oder Datumsbereich filtern |
| **Sortierung** | Nach Name (auf/ab), Vorname (auf/ab) |

### UI-Elemente

- **Filter-Button** in Toolbar (links) mit ausgefülltem Icon wenn Filter aktiv
- **Sort-Button** in Toolbar (links neben Filter)
- **Filter-Sheet** als Modal mit allen Filteroptionen
- **Sort-Sheet** als Modal mit Sortieroptionen
- **`.searchable`** Modifier statt manueller TextField-Suche

---

## Tasks

### Task 1: Filter-States zu MembersListView hinzufügen

**Datei:** `mitgliederverwaltung/Views/Members/MembersListView.swift`

**Step 1:** Filter- und Sort-States hinzufügen

```swift
// Nach den bestehenden @State Variablen hinzufügen:
@State private var showingFilterSheet = false
@State private var showingSortSheet = false

// Filter states
@State private var selectedGroupFilter: String?
@State private var selectedGenderFilter: Gender?
@State private var birthdayFilterType: BirthdayFilterType = .none
@State private var birthdayFilterDate: Date = Date()
@State private var birthdayFilterStartDate: Date = Calendar.current.date(byAdding: .year, value: -10, to: Date()) ?? Date()
@State private var birthdayFilterEndDate: Date = Date()

// Sort state
@State private var sortOption: SortOption = .lastNameAsc

// Enums innerhalb der Struct
enum BirthdayFilterType: String, CaseIterable, Identifiable {
    case none
    case exactDate
    case dateRange

    var id: String { rawValue }

    var localizedName: String {
        switch self {
        case .none: return String.localized("filter.birthday.none")
        case .exactDate: return String.localized("filter.birthday.exactDate")
        case .dateRange: return String.localized("filter.birthday.dateRange")
        }
    }
}

enum SortOption: String, CaseIterable, Identifiable {
    case lastNameAsc
    case lastNameDesc
    case firstNameAsc
    case firstNameDesc

    var id: String { rawValue }

    var localizedName: String {
        switch self {
        case .lastNameAsc: return String.localized("sort.lastName.asc")
        case .lastNameDesc: return String.localized("sort.lastName.desc")
        case .firstNameAsc: return String.localized("sort.firstName.asc")
        case .firstNameDesc: return String.localized("sort.firstName.desc")
        }
    }
}
```

**Step 2:** Computed property für aktive Filter

```swift
private var hasActiveFilters: Bool {
    selectedGroupFilter != nil ||
    selectedGenderFilter != nil ||
    birthdayFilterType != .none
}

private var activeFilterCount: Int {
    var count = 0
    if selectedGroupFilter != nil { count += 1 }
    if selectedGenderFilter != nil { count += 1 }
    if birthdayFilterType != .none { count += 1 }
    return count
}
```

---

### Task 2: filteredMembers erweitern

**Datei:** `mitgliederverwaltung/Views/Members/MembersListView.swift`

**Step 1:** Bestehende `filteredMembers` computed property erweitern

```swift
private var filteredMembers: [Member] {
    var result = members.filter { !$0.isDeleted }

    // Search filter
    if !searchText.isEmpty {
        result = result.filter { member in
            member.firstName.localizedCaseInsensitiveContains(searchText) ||
            member.lastName.localizedCaseInsensitiveContains(searchText)
        }
    }

    // Initial group filter (from navigation)
    if let groupFilter = initialGroupFilter {
        let memberIdsInGroup = memberships
            .filter { $0.groupId == groupFilter && !$0.orsetRemoved && $0.endDate == nil }
            .map { $0.memberId }
        result = result.filter { memberIdsInGroup.contains($0.id ?? "") }
    }

    // Group filter (from filter sheet)
    if let selectedGroup = selectedGroupFilter, initialGroupFilter == nil {
        let memberIdsInGroup = memberships
            .filter { $0.groupId == selectedGroup && !$0.orsetRemoved && $0.endDate == nil }
            .map { $0.memberId }
        result = result.filter { memberIdsInGroup.contains($0.id ?? "") }
    }

    // Gender filter
    if let gender = selectedGenderFilter {
        result = result.filter { $0.gender == gender }
    }

    // Birthday filter
    switch birthdayFilterType {
    case .none:
        break
    case .exactDate:
        let calendar = Calendar.current
        result = result.filter { member in
            guard let birthDate = member.birthDate else { return false }
            return calendar.isDate(birthDate, inSameDayAs: birthdayFilterDate)
        }
    case .dateRange:
        result = result.filter { member in
            guard let birthDate = member.birthDate else { return false }
            return birthDate >= birthdayFilterStartDate && birthDate <= birthdayFilterEndDate
        }
    }

    // Sorting
    switch sortOption {
    case .lastNameAsc:
        result.sort { $0.lastName.localizedCompare($1.lastName) == .orderedAscending }
    case .lastNameDesc:
        result.sort { $0.lastName.localizedCompare($1.lastName) == .orderedDescending }
    case .firstNameAsc:
        result.sort { $0.firstName.localizedCompare($1.firstName) == .orderedAscending }
    case .firstNameDesc:
        result.sort { $0.firstName.localizedCompare($1.firstName) == .orderedDescending }
    }

    return result
}
```

---

### Task 3: Toolbar und Sheets hinzufügen

**Datei:** `mitgliederverwaltung/Views/Members/MembersListView.swift`

**Step 1:** Manuelle Suche durch `.searchable` ersetzen

Entferne die Section mit dem manuellen TextField und füge `.searchable` Modifier hinzu:

```swift
.searchable(text: $searchText, placement: .toolbar, prompt: String.localized("members.search.prompt"))
```

**Step 2:** Toolbar erweitern

```swift
.toolbar {
    ToolbarItem(placement: .topBarLeading) {
        HStack(spacing: 16) {
            Button {
                showingFilterSheet = true
            } label: {
                Image(systemName: hasActiveFilters ? "line.3.horizontal.decrease.circle.fill" : "line.3.horizontal.decrease.circle")
            }

            Button {
                showingSortSheet = true
            } label: {
                Image(systemName: "arrow.up.arrow.down.circle")
            }
        }
    }
    ToolbarItem(placement: .primaryAction) {
        NavigationLink {
            MemberFormView(initialGroupId: initialGroupFilter)
        } label: {
            Image(systemName: "plus")
        }
    }
}
```

**Step 3:** Sheets hinzufügen

```swift
.sheet(isPresented: $showingFilterSheet) {
    MembersFilterSheet(
        groups: groups,
        selectedGroupFilter: $selectedGroupFilter,
        selectedGenderFilter: $selectedGenderFilter,
        birthdayFilterType: $birthdayFilterType,
        birthdayFilterDate: $birthdayFilterDate,
        birthdayFilterStartDate: $birthdayFilterStartDate,
        birthdayFilterEndDate: $birthdayFilterEndDate
    )
}
.sheet(isPresented: $showingSortSheet) {
    MembersSortSheet(sortOption: $sortOption)
}
```

---

### Task 4: MembersFilterSheet erstellen

**Datei:** `mitgliederverwaltung/Views/Members/MembersFilterSheet.swift` (neue Datei)

```swift
import SwiftUI

struct MembersFilterSheet: View {
    @Environment(\.dismiss) private var dismiss

    let groups: [TrainingGroup]

    @Binding var selectedGroupFilter: String?
    @Binding var selectedGenderFilter: Gender?
    @Binding var birthdayFilterType: MembersListView.BirthdayFilterType
    @Binding var birthdayFilterDate: Date
    @Binding var birthdayFilterStartDate: Date
    @Binding var birthdayFilterEndDate: Date

    var body: some View {
        NavigationStack {
            Form {
                Section(String.localized("filter.group")) {
                    Picker(String.localized("filter.group"), selection: $selectedGroupFilter) {
                        Text(String.localized("filter.allGroups")).tag(nil as String?)
                        ForEach(groups) { group in
                            HStack {
                                if let colorHex = group.colorHex {
                                    Circle()
                                        .fill(Color(hex: colorHex))
                                        .frame(width: 10, height: 10)
                                }
                                Text(group.name)
                            }
                            .tag(group.id as String?)
                        }
                    }
                    .pickerStyle(.navigationLink)
                }

                Section(String.localized("filter.gender")) {
                    Picker(String.localized("filter.gender"), selection: $selectedGenderFilter) {
                        Text(String.localized("filter.allGenders")).tag(nil as Gender?)
                        ForEach(Gender.allCases) { gender in
                            Text(gender.localizedName).tag(gender as Gender?)
                        }
                    }
                    .pickerStyle(.navigationLink)
                }

                Section(String.localized("filter.birthday")) {
                    Picker(String.localized("filter.birthday.type"), selection: $birthdayFilterType) {
                        ForEach(MembersListView.BirthdayFilterType.allCases) { type in
                            Text(type.localizedName).tag(type)
                        }
                    }
                    .pickerStyle(.navigationLink)

                    if birthdayFilterType == .exactDate {
                        DatePicker(
                            String.localized("filter.birthday.date"),
                            selection: $birthdayFilterDate,
                            displayedComponents: .date
                        )
                    }

                    if birthdayFilterType == .dateRange {
                        DatePicker(
                            String.localized("filter.birthday.from"),
                            selection: $birthdayFilterStartDate,
                            displayedComponents: .date
                        )
                        DatePicker(
                            String.localized("filter.birthday.to"),
                            selection: $birthdayFilterEndDate,
                            displayedComponents: .date
                        )
                    }
                }

                Section {
                    Button(role: .destructive) {
                        resetAllFilters()
                    } label: {
                        HStack {
                            Spacer()
                            Text(String.localized("filter.resetAll"))
                            Spacer()
                        }
                    }
                }
            }
            .navigationTitle(String.localized("filter.title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(String.localized("done")) {
                        dismiss()
                    }
                }
            }
        }
        .presentationDetents([.large])
    }

    private func resetAllFilters() {
        selectedGroupFilter = nil
        selectedGenderFilter = nil
        birthdayFilterType = .none
    }
}
```

---

### Task 5: MembersSortSheet erstellen

**Datei:** `mitgliederverwaltung/Views/Members/MembersSortSheet.swift` (neue Datei)

```swift
import SwiftUI

struct MembersSortSheet: View {
    @Environment(\.dismiss) private var dismiss

    @Binding var sortOption: MembersListView.SortOption

    var body: some View {
        NavigationStack {
            List {
                ForEach(MembersListView.SortOption.allCases) { option in
                    Button {
                        sortOption = option
                        dismiss()
                    } label: {
                        HStack {
                            Text(option.localizedName)
                                .foregroundStyle(.primary)
                            Spacer()
                            if sortOption == option {
                                Image(systemName: "checkmark")
                                    .foregroundStyle(.blue)
                            }
                        }
                    }
                }
            }
            .navigationTitle(String.localized("sort.title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(String.localized("cancel")) {
                        dismiss()
                    }
                }
            }
        }
        .presentationDetents([.medium])
    }
}
```

---

### Task 6: Lokalisierung hinzufügen

**Datei:** `mitgliederverwaltung/Resources/Localizable.xcstrings`

Fehlende Strings hinzufügen (falls nicht vorhanden):

| Key | DE | EN |
|-----|----|----|
| `filter.title` | Filter | Filters |
| `filter.group` | Gruppe | Group |
| `filter.allGroups` | Alle Gruppen | All Groups |
| `filter.gender` | Geschlecht | Gender |
| `filter.allGenders` | Alle | All |
| `filter.birthday` | Geburtstag | Birthday |
| `filter.birthday.type` | Filtertyp | Filter Type |
| `filter.birthday.none` | Kein Filter | No Filter |
| `filter.birthday.exactDate` | Exaktes Datum | Exact Date |
| `filter.birthday.dateRange` | Datumsbereich | Date Range |
| `filter.birthday.date` | Datum | Date |
| `filter.birthday.from` | Von | From |
| `filter.birthday.to` | Bis | To |
| `filter.resetAll` | Alle Filter zurücksetzen | Reset All Filters |
| `sort.title` | Sortierung | Sort |
| `sort.lastName.asc` | Nachname (A-Z) | Last Name (A-Z) |
| `sort.lastName.desc` | Nachname (Z-A) | Last Name (Z-A) |
| `sort.firstName.asc` | Vorname (A-Z) | First Name (A-Z) |
| `sort.firstName.desc` | Vorname (Z-A) | First Name (Z-A) |

---

---

## Teil 2: Firebase Observable-Verbesserungen

### Bekannte Probleme

Einige Stellen laden Daten nur einmalig statt kontinuierlich zu beobachten:

| Datei | Problem |
|-------|---------|
| `AttendanceCheckView.swift:255` | `loadScheduleAndGroup` nutzt `break` nach erstem Load |
| `SessionGeneratorService.swift` | Alle Methoden nutzen `break` - korrekt für Generierung |

### Task 8: AttendanceCheckView - Schedule Observer verbessern

**Datei:** `mitgliederverwaltung/Views/Attendance/AttendanceCheckView.swift`

**Problem:** Wenn ein Schedule geändert wird während die AttendanceCheckView offen ist, wird das nicht reflektiert.

**Step 1:** `loadScheduleAndGroup` zu kontinuierlichem Observer ändern

Statt:
```swift
for await schedules in firebaseService.observeSchedules() {
    foundSchedule = schedules.first { $0.id == session.scheduleId }
    break // Only need first emission
}
```

Besser: Schedule und Group als eigene Tasks observen (ähnlich wie attendanceTask und membersTask).

---

### Task 9: Views-Audit - Alle Observer prüfen

**Checkliste für jede View:**

| View | Groups | Members | Memberships | Schedules | Sessions | Attendances |
|------|--------|---------|-------------|-----------|----------|-------------|
| MembersListView | ✅ | ✅ | ✅ | - | - | - |
| GroupsListView | ✅ | ✅ | ✅ | - | - | - |
| GroupDetailView | - | ✅ | ✅ | ✅ | ✅ | ✅ |
| AttendanceOverviewView | ✅ | - | - | ✅ | ✅ | - |
| AttendanceCheckView | - | ✅ | ✅ | ⚠️ | - | ✅ |
| GroupAttendanceHistoryView | - | ✅ | ✅ | ✅ | ✅ | ✅ |

Legende: ✅ = Kontinuierlich, ⚠️ = Nur einmalig, - = Nicht benötigt

---

### Task 7: Build & Test

**Step 1:** Projekt bauen

```bash
xcodebuild -project mitgliederverwaltung.xcodeproj \
  -scheme mitgliederverwaltung \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' build
```

**Step 2:** Manuell testen

- [ ] Filter-Button in Toolbar sichtbar
- [ ] Filter-Sheet öffnet sich
- [ ] Gruppenfilter funktioniert
- [ ] Geschlechtsfilter funktioniert
- [ ] Geburtstagsfilter (exakt) funktioniert
- [ ] Geburtstagsfilter (Bereich) funktioniert
- [ ] Filter zurücksetzen funktioniert
- [ ] Sort-Sheet öffnet sich
- [ ] Sortierung funktioniert
- [ ] Filter-Icon wechselt zu "filled" wenn Filter aktiv

**Step 3:** Committen

```bash
git add -A && git commit -m "feat: Restore filter and sort system for MembersListView"
```
