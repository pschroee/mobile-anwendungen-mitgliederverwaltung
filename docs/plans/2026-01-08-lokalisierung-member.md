# Lokalisierung "Schwimmer" → "Mitglied" Implementation Plan

> **For Claude:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Alle verbleibenden Referenzen zu "Schwimmer/Swimmer" auf "Mitglied/Member" umstellen.

**Architecture:** String-Ersetzungen in Swift-Dateien (Lokalisierungs-Keys) und Localizable.xcstrings (Keys + deutsche Übersetzungen). Zusätzlich Icon-Ersetzung in LoginView und Bundle Display Name in Xcode-Projekt.

**Tech Stack:** SwiftUI, SwiftData, Xcode Localization (.xcstrings)

---

## Task 1: MemberFormView.swift - Lokalisierungs-Keys aktualisieren

**Files:**
- Modify: `mitgliederverwaltung/Views/Members/MemberFormView.swift`

**Step 1: Ersetze alle `swimmer.*` Keys durch `member.*`**

Folgende Ersetzungen durchführen:
- `"swimmer.personalInfo"` → `"member.personalInfo"`
- `"swimmer.firstName"` → `"member.firstName"`
- `"swimmer.lastName"` → `"member.lastName"`
- `"swimmer.gender"` → `"member.gender"`
- `"swimmer.birthDate"` → `"member.birthDate"`
- `"swimmer.membership"` → `"member.membership"`
- `"swimmer.group"` → `"member.group"`
- `"swimmer.group.label"` → `"member.group.label"`
- `"swimmer.noGroup"` → `"member.noGroup"` (2x)
- `"swimmer.groupStartDate"` → `"member.groupStartDate"` (2x)
- `"swimmer.changeGroup"` → `"member.changeGroup"`
- `"swimmer.selectGroup"` → `"member.selectGroup"`
- `"swimmer.groupHistory"` → `"member.groupHistory"`
- `"swimmer.groupHistory.current"` → `"member.groupHistory.current"`
- `"swimmer.add"` → `"member.add"`
- `"delete.swimmer.title"` → `"delete.member.title"`
- `"delete.swimmer.message %@"` → `"delete.member.message %@"`

**Step 2: Commit**

```bash
git add mitgliederverwaltung/Views/Members/MemberFormView.swift
git commit -m "refactor: Update MemberFormView localization keys swimmer→member"
```

---

## Task 2: MembersListView.swift - Lokalisierungs-Keys aktualisieren

**Files:**
- Modify: `mitgliederverwaltung/Views/Members/MembersListView.swift`

**Step 1: Ersetze alle `swimmers.*` Keys durch `members.*`**

Folgende Ersetzungen durchführen:
- `"swimmers.search.prompt"` → `"members.search.prompt"`
- `"swimmers.empty.title"` → `"members.empty.title"`
- `"swimmers.empty.description"` → `"members.empty.description"`
- `"swimmers.count %lld %lld"` → `"members.count %lld %lld"`
- `"swimmers.title"` → `"members.title"`
- `"delete.swimmer.title"` → `"delete.member.title"`
- `"delete.swimmer.message %@"` → `"delete.member.message %@"`

**Step 2: Commit**

```bash
git add mitgliederverwaltung/Views/Members/MembersListView.swift
git commit -m "refactor: Update MembersListView localization keys swimmers→members"
```

---

## Task 3: LoginView.swift - Schwimmer-Icon ersetzen

**Files:**
- Modify: `mitgliederverwaltung/Views/Authentication/LoginView.swift:26`

**Step 1: Ersetze das Schwimmer-Icon**

Von:
```swift
Image(systemName: "figure.pool.swim")
```

Nach:
```swift
Image(systemName: "person.3.fill")
```

**Step 2: Commit**

```bash
git add mitgliederverwaltung/Views/Authentication/LoginView.swift
git commit -m "refactor: Replace swim icon with generic group icon in LoginView"
```

---

## Task 4: Localizable.xcstrings - Keys umbenennen und Übersetzungen anpassen

**Files:**
- Modify: `mitgliederverwaltung/Resources/Localizable.xcstrings`

**Step 1: Keys umbenennen**

Alle `swimmer.*` Keys zu `member.*` umbenennen:
- `swimmer.add` → `member.add`
- `swimmer.edit` → `member.edit`
- `swimmer.personalInfo` → `member.personalInfo`
- `swimmer.firstName` → `member.firstName`
- `swimmer.lastName` → `member.lastName`
- `swimmer.gender` → `member.gender`
- `swimmer.birthDate` → `member.birthDate`
- `swimmer.membership` → `member.membership`
- `swimmer.group` → `member.group`
- `swimmer.group.label` → `member.group.label`
- `swimmer.noGroup` → `member.noGroup`
- `swimmer.selectGroup` → `member.selectGroup`
- `swimmer.groupStartDate` → `member.groupStartDate`
- `swimmer.changeGroup` → `member.changeGroup`
- `swimmer.groupHistory` → `member.groupHistory`
- `swimmer.groupHistory.current` → `member.groupHistory.current`
- `swimmer.info` → `member.info`
- `swimmers.title` → `members.title`
- `swimmers.search.prompt` → `members.search.prompt`
- `swimmers.empty.title` → `members.empty.title`
- `swimmers.empty.description` → `members.empty.description`
- `swimmers.count %lld %lld` → `members.count %lld %lld`
- `delete.swimmer.title` → `delete.member.title`
- `delete.swimmer.message %@` → `delete.member.message %@`

**Step 2: Badge-bezogene Keys entfernen**

Diese Keys komplett entfernen:
- `swimmer.awardBadge`
- `swimmer.badges`
- `swimmer.noBadges`
- `swimmer.hasBirthDate`

**Step 3: Deutsche Übersetzungen anpassen**

- `app.title`: "Schwimmverein Mitgliederverwaltung" → "Sportverein Mitgliederverwaltung"
- `delete.member.title`: "Schwimmer löschen?" → "Mitglied löschen?"
- `members.title`: "Schwimmer" → "Mitglieder"
- `members.search.prompt`: "Schwimmer suchen..." → "Mitglieder suchen..."
- `members.empty.title`: "Keine Schwimmer" → "Keine Mitglieder"
- `members.empty.description`: "Füge einen neuen Schwimmer hinzu..." → "Füge ein neues Mitglied hinzu..."
- `members.count`: "%1$lld von %2$lld Schwimmer" → "%1$lld von %2$lld Mitglieder"
- `member.add`: "Schwimmer hinzufügen" → "Mitglied hinzufügen"
- `member.edit`: "Schwimmer bearbeiten" → "Mitglied bearbeiten"
- `member.section.title`: "Schwimmer" → "Mitglied"
- `search.placeholder`: "Schwimmer, Gruppen, Betreuer..." → "Mitglieder, Gruppen, Betreuer..."
- `search.empty`: "...Schwimmer..." → "...Mitglieder..."

**Step 4: Commit**

```bash
git add mitgliederverwaltung/Resources/Localizable.xcstrings
git commit -m "refactor: Rename swimmer localization keys to member and update German translations"
```

---

## Task 5: project.pbxproj - Bundle Display Name ändern

**Files:**
- Modify: `mitgliederverwaltung.xcodeproj/project.pbxproj`

**Step 1: Ersetze Bundle Display Name**

Beide Vorkommen (Debug und Release) ändern:

Von:
```
INFOPLIST_KEY_CFBundleDisplayName = Schwimmer;
```

Nach:
```
INFOPLIST_KEY_CFBundleDisplayName = Mitglieder;
```

**Step 2: Commit**

```bash
git add mitgliederverwaltung.xcodeproj/project.pbxproj
git commit -m "refactor: Update app display name from Schwimmer to Mitglieder"
```

---

## Task 6: CLAUDE.md - Dokumentation aktualisieren

**Files:**
- Modify: `CLAUDE.md`

**Step 1: Aktualisiere Beschreibung**

Von:
```markdown
SwiftUI iOS app for managing swimming club members (Schwimmverein).
```

Nach:
```markdown
SwiftUI iOS app for managing sports club members (Sportverein).
```

**Step 2: Aktualisiere Model-Beschreibung**

Von:
```markdown
- **Swimmer**: Members with badge awards, group memberships, attendance records
```

Nach:
```markdown
- **Member**: Club members with group memberships and attendance records
```

**Step 3: Entferne Badge-Referenzen**

Entferne:
```markdown
- **Badge/BadgeAward**: Swimming badges earned by members
```

**Step 4: Aktualisiere View-Struktur**

Von:
```markdown
├── SwimmersListView
```

Nach:
```markdown
├── MembersListView
```

**Step 5: Aktualisiere Ordnerstruktur**

Von:
```markdown
│   ├── Swimmers/     # Swimmer list, form, row, badge/group sheets
```

Nach:
```markdown
│   ├── Members/      # Member list, form, row, group sheets
```

**Step 6: Commit**

```bash
git add CLAUDE.md
git commit -m "docs: Update CLAUDE.md for sports club generalization"
```

---

## Task 7: Build verifizieren

**Step 1: Build ausführen**

```bash
xcodebuild -project mitgliederverwaltung.xcodeproj -scheme mitgliederverwaltung -destination 'platform=iOS Simulator,name=iPhone 17 Pro' build
```

Expected: BUILD SUCCEEDED

**Step 2: Bei Erfolg - finalen Commit erstellen**

```bash
git add -A
git commit -m "feat: Complete swimmer→member localization migration"
```
