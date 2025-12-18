# Plan: Login/Authentifizierung und Betreuerverwaltung

## Zusammenfassung
Implementierung eines Login-Systems mit Admin-Berechtigungen für die Schwimmverein-App. Die bestehende Coach-Entität wird um Login-Credentials und Admin-Rechte erweitert.

---

## Phase 1: Coach Model erweitern

**Datei:** `mitgliederverwaltung/Models/Coach.swift`

Neue Properties hinzufügen:
- `passwordHash: String?` (Platzhalter für spätere Firebase-Auth)
- `isAdmin: Bool` (Administratorrechte)

Init-Methode erweitern um `isAdmin` Parameter (default: `false`).

---

## Phase 2: AuthenticationService erstellen

**Neue Datei:** `mitgliederverwaltung/Services/AuthenticationService.swift`

- `@Observable` Singleton nach AppSettings-Pattern
- Hardcoded Login: `test@test.de` / `test`
- UserDefaults-Persistenz für Login-Status
- Methoden:
  - `login(email:password:modelContext:)` - Authentifiziert und erstellt/findet Test-Coach
  - `logout()` - Setzt Auth-State zurück
  - `currentCoach(in:)` - Gibt eingeloggten Coach zurück
  - `isCurrentUserAdmin(in:)` - Admin-Check

---

## Phase 3: LoginView erstellen

**Neue Datei:** `mitgliederverwaltung/Views/Authentication/LoginView.swift`

- Schwimm-Icon + Willkommenstext
- E-Mail und Passwort TextFields
- Login-Button mit Validierung
- Error-Alert bei fehlgeschlagenem Login
- Debug-Hint für Test-Credentials (#if DEBUG)

---

## Phase 4: App Entry Point anpassen

**Neue Datei:** `mitgliederverwaltung/Views/RootView.swift`
- Zeigt LoginView oder MainTabView basierend auf `authService.isAuthenticated`

**Ändern:** `mitgliederverwaltung/mitgliederverwaltungApp.swift`
- AuthenticationService als Environment hinzufügen
- `RootView()` statt `MainTabView()` als Entry Point

---

## Phase 5: SettingsView erweitern

**Datei:** `mitgliederverwaltung/Views/Settings/SettingsView.swift`

Hinzufügen:
- Anzeige des eingeloggten Betreuers (Name, E-Mail, Admin-Badge)
- NavigationLink zu CoachManagementView (nur wenn `isCurrentUserAdmin`)
- Logout-Button mit Bestätigungsdialog

---

## Phase 6: Betreuerverwaltung Views (Admin-only)

**Neue Dateien:**

1. `mitgliederverwaltung/Views/Coaches/CoachManagementView.swift`
   - Liste aller Coach-Accounts
   - Add-Button für neue Accounts
   - Swipe-to-Delete (nicht für sich selbst)

2. `mitgliederverwaltung/Views/Coaches/CoachAccountDetailView.swift`
   - Persönliche Info anzeigen
   - Toggle für isAdmin und isActive (disabled für sich selbst)
   - Zugeordnete Gruppen

3. `mitgliederverwaltung/Views/Coaches/CoachAccountFormView.swift`
   - Erstellen/Bearbeiten von Coach-Accounts
   - E-Mail-Validierung (required für Login)
   - Gruppenzuordnung

---

## Phase 7: Lokalisierung

**Datei:** `mitgliederverwaltung/Resources/Localizable.xcstrings`

Neue Keys für Deutsch/Englisch:
- `auth.welcome`, `auth.subtitle`, `auth.email`, `auth.password`, `auth.login`
- `auth.logout`, `auth.logout.title`, `auth.logout.message`, `auth.logout.confirm`
- `auth.error.title`, `auth.error.invalidCredentials`, `auth.error.accountDisabled`
- `settings.currentCoach`, `settings.admin`
- `coachManagement.title`, `coachManagement.coaches`, `coachManagement.isAdmin`
- `coachManagement.isActive`, `coachManagement.addAccount`, `coachManagement.editAccount`

---

## Phase 8: Firebase-Integration (Platzhalter - später)

**Outline für spätere Implementierung:**
1. Firebase SDK hinzufügen (Firebase/Auth)
2. AuthenticationService erweitern mit FirebaseAuth
3. `firebaseUserId: String?` zu Coach hinzufügen
4. Account-Erstellung über FirebaseAuth.createUser()
5. Passwort-Reset Funktion
6. Auth State Listener für Session-Persistenz

---

## Kritische Dateien

| Aktion | Datei |
|--------|-------|
| Ändern | `mitgliederverwaltung/Models/Coach.swift` |
| Ändern | `mitgliederverwaltung/mitgliederverwaltungApp.swift` |
| Ändern | `mitgliederverwaltung/Views/Settings/SettingsView.swift` |
| Ändern | `mitgliederverwaltung/Resources/Localizable.xcstrings` |
| Neu | `mitgliederverwaltung/Services/AuthenticationService.swift` |
| Neu | `mitgliederverwaltung/Views/RootView.swift` |
| Neu | `mitgliederverwaltung/Views/Authentication/LoginView.swift` |
| Neu | `mitgliederverwaltung/Views/Coaches/CoachManagementView.swift` |
| Neu | `mitgliederverwaltung/Views/Coaches/CoachAccountDetailView.swift` |
| Neu | `mitgliederverwaltung/Views/Coaches/CoachAccountFormView.swift` |

---

## Implementierungsreihenfolge

1. Coach Model erweitern
2. AuthenticationService erstellen
3. LoginView erstellen
4. RootView erstellen + App Entry Point anpassen
5. SettingsView erweitern (Logout + Admin-Check)
6. CoachManagementView + Detail/Form Views
7. Lokalisierung hinzufügen
8. Testen (Login, Logout, Admin-Funktionen)
