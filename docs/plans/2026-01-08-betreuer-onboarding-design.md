# Betreuer-Onboarding Design

## Ziel

Betreuer sollen sich mit Firebase Auth (Email/Passwort) einloggen können. Beim ersten Login müssen sie ihr Profil (Vorname, Nachname) vervollständigen. Bis dahin werden sie als "Ausstehend" angezeigt.

## Änderungen

### 1. Coach Model vereinfachen

**Entfernen:**
- `phone` - Nicht mehr benötigt
- `isAdmin` - Alle Betreuer haben gleiche Rechte

**Hinzufügen:**
- `isOnboarded: Bool` - `false` bis Profil ausgefüllt

**Beibehalten:**
- `id` - Jetzt immer = Firebase Auth UID
- `firstName`, `lastName` - Pflichtfelder (nach Onboarding)
- `email` - Aus Firebase Auth
- `isActive` - Für Deaktivierung
- `createdAt`
- `assignedGroupIds`, `assignedGroupsTombstones` - CRDT

### 2. Auth Flow ändern

```
Login (Email/Passwort)
    │
    ▼
Firebase Auth erfolgreich?
    │
    ├─ Nein → Fehlermeldung
    │
    ▼ Ja
Coach Dokument für UID laden
    │
    ├─ Existiert nicht → Coach mit isOnboarded=false anlegen
    │
    ▼
isOnboarded == true?
    │
    ├─ Nein → OnboardingView (Name eingeben)
    │
    ▼ Ja
MainTabView
```

### 3. Neue Views

**OnboardingView:**
- Zeigt: "Willkommen! Bitte vervollständige dein Profil"
- Felder: Vorname (Pflicht), Nachname (Pflicht)
- Button: "Speichern" → setzt `isOnboarded = true`
- Kein Zurück/Abbrechen möglich

**RootView Anpassung:**
```
if !isAuthenticated → LoginView
else if !currentCoach.isOnboarded → OnboardingView
else → MainTabView
```

### 4. CoachesListView Anpassung

**Anzeige:**
- Onboarded: "Max Mustermann" mit normalem Icon
- Ausstehend: "max@example.com" mit Badge "Ausstehend" und anderem Icon

### 5. Profil bearbeiten

In SettingsView oder eigenem ProfilView:
- Vorname ändern
- Nachname ändern

### 6. Entfernen

- `CoachAccountFormView` - Admin legt keine Coaches mehr an
- `isAdmin` Checks in allen Views
- `phone` Felder in allen Views

## Firestore Struktur

```
coaches/{firebaseAuthUID}
├── firstName: String
├── lastName: String
├── email: String
├── isActive: Bool
├── isOnboarded: Bool
├── createdAt: Timestamp
├── assignedGroupIds: [String]
└── assignedGroupsTombstones: [String]
```

## Migration

Bestehende Coach-Dokumente:
- Haben kein `isOnboarded` Feld → Default zu `true` (sind bereits vollständig)
- `phone` und `isAdmin` Felder werden ignoriert (Codable skippt sie)
