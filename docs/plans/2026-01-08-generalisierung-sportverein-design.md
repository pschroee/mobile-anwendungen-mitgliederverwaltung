# Design: Generalisierung zur Sportverein-App

**Datum:** 2026-01-08
**Status:** Genehmigt

## Ziel

Umbau der Schwimmverein-App zu einer generellen Sportverein-App für Mitgliederverwaltung, Gruppentracking und Anwesenheitserfassung. Schwimm-spezifische Features (Badges) werden entfernt.

## Entscheidungen

| Thema | Entscheidung |
|-------|--------------|
| Terminologie | Member/Mitglied (statt Swimmer) |
| App-Name | Bleibt "Mitgliederverwaltung" |
| Seed-Daten | Keine - App startet leer |
| Filter | Nur Badge-Filter entfernen, Rest bleibt |
| Tab-Struktur | Beibehalten (4 Tabs) |

## Änderungen

### 1. Zu entfernende Komponenten

**Models (komplett löschen):**
- `Badge.swift`
- `BadgeAward.swift`

**Views (komplett löschen):**
- `Views/Badges/` (gesamter Ordner)
- `Views/Swimmers/BadgeAwardSheet.swift`

**Aus Swimmer-Model entfernen:**
- `badgeAwards: [BadgeAward]` Relationship
- `earnedBadges: [Badge]` Computed Property

**Aus SeedDataService entfernen:**
- Badge-Seed-Daten
- Gruppen-Seed-Daten

### 2. Umbenennungen (Swimmer → Member)

**Model:**
- `Swimmer.swift` → `Member.swift`
- Klasse `Swimmer` → `Member`

**Views:**
- `SwimmersListView.swift` → `MembersListView.swift`
- `SwimmerFormView.swift` → `MemberFormView.swift`
- `SwimmerRowView.swift` → `MemberRowView.swift`
- `SwimmersFilterSheet.swift` → `MembersFilterSheet.swift`
- `SwimmersSortSheet.swift` → `MembersSortSheet.swift`
- `Views/Swimmers/` → `Views/Members/`

**Lokalisierung:**
- `swimmer.*` Keys → `member.*`
- `swimmers.*` Keys → `members.*`
- DE: "Schwimmer" → "Mitglied/Mitglieder"
- EN: "Swimmer" → "Member/Members"

**Referenzen aktualisieren:**
- `GroupMembership.swimmer` → `GroupMembership.member`
- `Attendance.swimmer` → `Attendance.member`
- Alle Views mit Swimmer-Referenzen

### 3. View-Anpassungen

**MembersListView:**
- Badge-Filter aus FilterSheet entfernen
- Badge-Count aus MemberRowView entfernen

**MemberFormView:**
- Badge-Awards-Sektion entfernen
- BadgeAwardSheet-Integration entfernen

**MainTabView:**
- Tab-Label: "Schwimmer" → "Mitglieder" / "Swimmers" → "Members"

**GlobalSearchView:**
- Badge-Suchergebnisse entfernen

### 4. Daten & Migration

**SeedDataService:**
- Badge-Seeds entfernen
- Gruppen-Seeds entfernen
- Service vereinfachen

**SwiftData Schema:**
- Badge/BadgeAward aus Schema entfernen
- Swimmer → Member umbenennen

**Tests:**
- Badge-bezogene Tests entfernen
- Swimmer → Member Referenzen aktualisieren

## Beibehaltene Features

- Mitgliederverwaltung (Name, Geschlecht, Geburtsdatum)
- Gruppenverwaltung mit Trainingszeiten
- Betreuerverwaltung mit Authentifizierung
- Anwesenheitserfassung pro Training
- Gruppenhistorie (GroupMembership mit Start/End-Datum)
- Mehrsprachigkeit (DE/EN)
- Filter: Gruppe, Betreuer, Geschlecht, Geburtstag
