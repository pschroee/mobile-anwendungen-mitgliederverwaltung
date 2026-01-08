# Betreuer-Onboarding Implementation Plan

> **For Claude:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Betreuer können sich mit Email/Passwort einloggen und vervollständigen beim ersten Login ihr Profil. Bis dahin werden sie als "Ausstehend" angezeigt.

**Architecture:** Coach-ID = Firebase Auth UID. Nach Login wird Coach-Dokument geladen oder erstellt. `isOnboarded` steuert ob OnboardingView oder MainTabView gezeigt wird. isAdmin und phone werden entfernt.

**Tech Stack:** SwiftUI, Firebase Auth, Firestore

---

## Task 1: Coach Model aktualisieren

**Files:**
- Modify: `mitgliederverwaltung/Models/Coach.swift`

**Step 1: Entferne phone und isAdmin, füge isOnboarded hinzu**

```swift
//
//  Coach.swift
//  mitgliederverwaltung
//

import Foundation
import FirebaseFirestore

struct Coach: Codable, Identifiable, Hashable {
    @DocumentID var id: String?
    var firstName: String
    var lastName: String
    var email: String
    var isActive: Bool
    var isOnboarded: Bool
    var createdAt: Date
    var assignedGroupIds: [String]
    var assignedGroupsTombstones: [String]

    var fullName: String { "\(firstName) \(lastName)" }

    /// Anzeigename: fullName wenn onboarded, sonst email
    var displayName: String {
        isOnboarded ? fullName : email
    }

    init(
        id: String? = nil,
        firstName: String = "",
        lastName: String = "",
        email: String,
        isActive: Bool = true,
        isOnboarded: Bool = false,
        createdAt: Date = Date(),
        assignedGroupIds: [String] = [],
        assignedGroupsTombstones: [String] = []
    ) {
        self.id = id
        self.firstName = firstName
        self.lastName = lastName
        self.email = email
        self.isActive = isActive
        self.isOnboarded = isOnboarded
        self.createdAt = createdAt
        self.assignedGroupIds = assignedGroupIds
        self.assignedGroupsTombstones = assignedGroupsTombstones
    }
}
```

**Step 2: Build um Compile-Fehler zu finden**

Run: `xcodebuild -project mitgliederverwaltung.xcodeproj -scheme mitgliederverwaltung -destination 'platform=iOS Simulator,name=iPhone 17 Pro' build 2>&1 | head -100`

Expected: Compile-Fehler in Views die `phone`, `isAdmin`, `canLogin` verwenden

**Step 3: Commit**

```bash
git add mitgliederverwaltung/Models/Coach.swift
git commit -m "refactor(Coach): Remove phone/isAdmin, add isOnboarded

- Remove phone field (not needed)
- Remove isAdmin field (all coaches have same rights)
- Add isOnboarded field for profile completion tracking
- Add displayName computed property
- Make email required (non-optional)
- BREAKING: Causes compile errors in Views (will fix next)"
```

---

## Task 2: AuthService erweitern

**Files:**
- Modify: `mitgliederverwaltung/Services/AuthService.swift`

**Step 1: currentCoach Property hinzufügen**

```swift
import Foundation
import FirebaseAuth

enum AuthError: Error, LocalizedError {
    case invalidCredentials
    case userNotFound
    case accountDisabled
    case networkError
    case unknown(Error)

    var errorDescription: String? {
        switch self {
        case .invalidCredentials: return "Invalid email or password"
        case .userNotFound: return "User not found"
        case .accountDisabled: return "Account is disabled"
        case .networkError: return "Network error"
        case .unknown(let error): return error.localizedDescription
        }
    }
}

@Observable
@MainActor
class AuthService {
    static let shared = AuthService()

    var isAuthenticated: Bool = false
    var currentUser: User?
    var currentCoach: Coach?

    private var authStateListener: AuthStateDidChangeListenerHandle?

    private init() {}

    var currentCoachId: String? {
        currentUser?.uid
    }

    func login(email: String, password: String) async throws {
        do {
            let result = try await Auth.auth().signIn(withEmail: email, password: password)
            currentUser = result.user
            isAuthenticated = true

            // Load or create coach document
            await loadOrCreateCoach()
        } catch let error as NSError {
            switch error.code {
            case AuthErrorCode.wrongPassword.rawValue, AuthErrorCode.invalidEmail.rawValue:
                throw AuthError.invalidCredentials
            case AuthErrorCode.userNotFound.rawValue:
                throw AuthError.userNotFound
            case AuthErrorCode.userDisabled.rawValue:
                throw AuthError.accountDisabled
            case AuthErrorCode.networkError.rawValue:
                throw AuthError.networkError
            default:
                throw AuthError.unknown(error)
            }
        }
    }

    func logout() throws {
        try Auth.auth().signOut()
        currentUser = nil
        currentCoach = nil
        isAuthenticated = false
    }

    func setupAuthStateListener() {
        authStateListener = Auth.auth().addStateDidChangeListener { [weak self] _, user in
            Task { @MainActor in
                self?.currentUser = user
                self?.isAuthenticated = user != nil
                if user != nil {
                    await self?.loadOrCreateCoach()
                } else {
                    self?.currentCoach = nil
                }
            }
        }
    }

    private func loadOrCreateCoach() async {
        guard let uid = currentUser?.uid, let email = currentUser?.email else { return }

        do {
            if let coach = try await FirebaseService.shared.getCoach(byId: uid) {
                currentCoach = coach
            } else {
                // Create new coach with isOnboarded = false
                let newCoach = Coach(
                    id: uid,
                    email: email,
                    isOnboarded: false
                )
                try await FirebaseService.shared.saveCoach(newCoach)
                currentCoach = newCoach
            }
        } catch {
            print("Error loading/creating coach: \(error)")
        }
    }

    func completeOnboarding(firstName: String, lastName: String) async throws {
        guard var coach = currentCoach else { return }
        coach.firstName = firstName
        coach.lastName = lastName
        coach.isOnboarded = true
        try await FirebaseService.shared.saveCoach(coach)
        currentCoach = coach
    }
}
```

**Step 2: Build zur Verifikation**

Run: `xcodebuild -project mitgliederverwaltung.xcodeproj -scheme mitgliederverwaltung -destination 'platform=iOS Simulator,name=iPhone 17 Pro' build 2>&1 | head -50`

**Step 3: Commit**

```bash
git add mitgliederverwaltung/Services/AuthService.swift
git commit -m "feat(AuthService): Add coach loading and onboarding support

- Add currentCoach property
- Change currentCoachId to computed property from Firebase UID
- Add loadOrCreateCoach() after login
- Add completeOnboarding() for profile completion
- Setup auth state listener to reload coach"
```

---

## Task 3: OnboardingView erstellen

**Files:**
- Create: `mitgliederverwaltung/Views/Authentication/OnboardingView.swift`

**Step 1: OnboardingView implementieren**

```swift
//
//  OnboardingView.swift
//  mitgliederverwaltung
//

import SwiftUI

struct OnboardingView: View {
    @State private var authService = AuthService.shared

    @State private var firstName = ""
    @State private var lastName = ""
    @State private var isLoading = false
    @State private var showError = false
    @State private var errorMessage = ""

    private var isFormValid: Bool {
        !firstName.trimmingCharacters(in: .whitespaces).isEmpty &&
        !lastName.trimmingCharacters(in: .whitespaces).isEmpty
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 32) {
                // Header
                VStack(spacing: 16) {
                    Image(systemName: "person.crop.circle.badge.checkmark")
                        .font(.system(size: 80))
                        .foregroundStyle(.blue)

                    Text(String.localized("onboarding.welcome"))
                        .font(.title)
                        .fontWeight(.bold)

                    Text(String.localized("onboarding.subtitle"))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.top, 40)

                // Form
                VStack(spacing: 20) {
                    TextField(String.localized("coach.firstName"), text: $firstName)
                        .textContentType(.givenName)
                        .font(.body)
                        .padding()
                        .background(Color(.systemGray6))
                        .cornerRadius(10)

                    TextField(String.localized("coach.lastName"), text: $lastName)
                        .textContentType(.familyName)
                        .font(.body)
                        .padding()
                        .background(Color(.systemGray6))
                        .cornerRadius(10)

                    Button(action: completeOnboarding) {
                        if isLoading {
                            ProgressView()
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 4)
                        } else {
                            Text(String.localized("save"))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 4)
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    .disabled(!isFormValid || isLoading)
                }
                .padding(.horizontal, 32)

                Spacer()

                // Email info
                if let email = authService.currentCoach?.email {
                    Text(String.localized("onboarding.loggedInAs %@", email))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .padding(.bottom, 16)
                }
            }
            .navigationBarHidden(true)
            .contentShape(Rectangle())
            .onTapGesture {
                UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
            }
            .alert(String.localized("error"), isPresented: $showError) {
                Button(String.localized("ok"), role: .cancel) {}
            } message: {
                Text(errorMessage)
            }
        }
    }

    private func completeOnboarding() {
        isLoading = true

        Task {
            do {
                try await authService.completeOnboarding(
                    firstName: firstName.trimmingCharacters(in: .whitespaces),
                    lastName: lastName.trimmingCharacters(in: .whitespaces)
                )
            } catch {
                await MainActor.run {
                    errorMessage = error.localizedDescription
                    showError = true
                }
            }

            await MainActor.run {
                isLoading = false
            }
        }
    }
}

#Preview {
    OnboardingView()
}
```

**Step 2: Commit**

```bash
git add mitgliederverwaltung/Views/Authentication/OnboardingView.swift
git commit -m "feat(OnboardingView): Add profile completion screen

- Shows after first login when isOnboarded=false
- Requires firstName and lastName
- Calls AuthService.completeOnboarding on save
- No cancel/back - must complete profile"
```

---

## Task 4: RootView für Onboarding erweitern

**Files:**
- Modify: `mitgliederverwaltung/Views/RootView.swift`

**Step 1: Routing nach isOnboarded erweitern**

```swift
//
//  RootView.swift
//  mitgliederverwaltung
//

import SwiftUI

struct RootView: View {
    @State private var authService = AuthService.shared
    @Environment(LocalizationManager.self) private var localizationManager

    var body: some View {
        ZStack {
            if authService.isAuthenticated {
                if let coach = authService.currentCoach {
                    if coach.isOnboarded {
                        MainTabView()
                            .id(localizationManager.refreshTrigger)
                    } else {
                        OnboardingView()
                    }
                } else {
                    // Loading coach data
                    ProgressView()
                }
            } else {
                LoginView()
            }
        }
        .animation(.easeInOut, value: authService.isAuthenticated)
        .animation(.easeInOut, value: authService.currentCoach?.isOnboarded)
    }
}

#Preview {
    RootView()
        .environment(LocalizationManager.shared)
}
```

**Step 2: Commit**

```bash
git add mitgliederverwaltung/Views/RootView.swift
git commit -m "feat(RootView): Add onboarding routing

- Check isOnboarded after authentication
- Show OnboardingView if not onboarded
- Show loading state while coach data loads"
```

---

## Task 5: LoginView vereinfachen

**Files:**
- Modify: `mitgliederverwaltung/Views/Authentication/LoginView.swift`

**Step 1: Coach-Loading entfernen (macht jetzt AuthService)**

```swift
//
//  LoginView.swift
//  mitgliederverwaltung
//

import SwiftUI

struct LoginView: View {
    @Environment(LocalizationManager.self) private var localizationManager

    @State private var email = ""
    @State private var password = ""
    @State private var showError = false
    @State private var errorMessage = ""
    @State private var isLoading = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 32) {
                // Logo / Header
                VStack(spacing: 16) {
                    Image(systemName: "person.3.fill")
                        .font(.system(size: 80))
                        .foregroundStyle(.blue)

                    Text(String.localized("auth.welcome"))
                        .font(.title)
                        .fontWeight(.bold)

                    Text(String.localized("auth.subtitle"))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.top, 40)

                // Login Form
                VStack(spacing: 20) {
                    TextField(String.localized("auth.email"), text: $email)
                        .textContentType(.emailAddress)
                        .keyboardType(.emailAddress)
                        .autocapitalization(.none)
                        .font(.body)
                        .padding()
                        .background(Color(.systemGray6))
                        .cornerRadius(10)

                    SecureField(String.localized("auth.password"), text: $password)
                        .textContentType(.password)
                        .font(.body)
                        .padding()
                        .background(Color(.systemGray6))
                        .cornerRadius(10)

                    Button(action: performLogin) {
                        if isLoading {
                            ProgressView()
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 4)
                        } else {
                            Text(String.localized("auth.login"))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 4)
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    .disabled(email.isEmpty || password.isEmpty || isLoading)
                }
                .padding(.horizontal, 32)

                Spacer()

                #if DEBUG
                VStack(spacing: 4) {
                    Text("Debug: Nutze Firebase Auth Credentials")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(.bottom, 16)
                #endif
            }
            .navigationBarHidden(true)
            .contentShape(Rectangle())
            .onTapGesture {
                UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
            }
            .alert(String.localized("auth.error.title"), isPresented: $showError) {
                Button(String.localized("ok"), role: .cancel) {}
            } message: {
                Text(errorMessage)
            }
        }
    }

    private func performLogin() {
        isLoading = true

        Task {
            do {
                try await AuthService.shared.login(email: email, password: password)
                // Coach loading is now handled by AuthService
            } catch {
                await MainActor.run {
                    errorMessage = error.localizedDescription
                    showError = true
                }
            }

            await MainActor.run {
                isLoading = false
            }
        }
    }
}

#Preview {
    LoginView()
        .environment(LocalizationManager.shared)
}
```

**Step 2: Commit**

```bash
git add mitgliederverwaltung/Views/Authentication/LoginView.swift
git commit -m "refactor(LoginView): Remove coach loading

Coach loading is now handled by AuthService.login()"
```

---

## Task 6: CoachesListView anpassen

**Files:**
- Modify: `mitgliederverwaltung/Views/Coaches/CoachesListView.swift`

**Step 1: isAdmin Checks entfernen, Email-Filter entfernen, Pending-Filter hinzufügen**

```swift
//
//  CoachesListView.swift
//  mitgliederverwaltung
//

import SwiftUI

enum CoachOnboardingFilter: String, CaseIterable {
    case all
    case onboarded
    case pending

    var displayName: String {
        switch self {
        case .all:
            return String.localized("coaches.filter.allStatus")
        case .onboarded:
            return String.localized("coaches.filter.onboarded")
        case .pending:
            return String.localized("coaches.filter.pending")
        }
    }
}

enum CoachActiveFilter: String, CaseIterable {
    case activeOnly
    case all
    case inactiveOnly

    var displayName: String {
        switch self {
        case .activeOnly:
            return String.localized("coaches.filter.activeOnly")
        case .all:
            return String.localized("coaches.filter.allStatus")
        case .inactiveOnly:
            return String.localized("coaches.filter.inactiveOnly")
        }
    }
}

struct CoachesListView: View {
    @State private var authService = AuthService.shared
    @State private var coaches: [Coach] = []
    @State private var groups: [TrainingGroup] = []
    @State private var observeTask: Task<Void, Never>?
    @State private var groupsTask: Task<Void, Never>?

    @State private var coachToDelete: Coach?
    @State private var showingDeleteConfirmation = false
    @State private var showingFilterSheet = false
    @State private var onboardingFilter: CoachOnboardingFilter = .all
    @State private var activeFilter: CoachActiveFilter = .activeOnly

    private var currentCoachId: String? {
        authService.currentCoachId
    }

    private var activeFilterCount: Int {
        var count = 0
        if onboardingFilter != .all { count += 1 }
        if activeFilter != .activeOnly { count += 1 }
        return count
    }

    private var filteredCoaches: [Coach] {
        var result = coaches

        switch onboardingFilter {
        case .all:
            break
        case .onboarded:
            result = result.filter { $0.isOnboarded }
        case .pending:
            result = result.filter { !$0.isOnboarded }
        }

        switch activeFilter {
        case .activeOnly:
            result = result.filter { $0.isActive }
        case .all:
            break
        case .inactiveOnly:
            result = result.filter { !$0.isActive }
        }

        return result
    }

    var body: some View {
        listContent
            .navigationTitle(String.localized("coaches.title"))
            .toolbar { toolbarContent }
            .sheet(isPresented: $showingFilterSheet) {
                CoachesFilterSheet(
                    onboardingFilter: $onboardingFilter,
                    activeFilter: $activeFilter
                )
            }
            .alert(
                String.localized("delete.coach.title"),
                isPresented: $showingDeleteConfirmation,
                presenting: coachToDelete
            ) { coach in
                Button(String.localized("cancel"), role: .cancel) {
                    coachToDelete = nil
                }
                Button(String.localized("delete"), role: .destructive) {
                    Task {
                        try? await FirebaseService.shared.deleteCoach(coach)
                    }
                    coachToDelete = nil
                }
            } message: { coach in
                Text(String.localized("delete.coach.message %@", coach.displayName))
            }
            .task {
                observeTask = Task {
                    for await updatedCoaches in FirebaseService.shared.observeCoaches() {
                        coaches = updatedCoaches
                    }
                }
                groupsTask = Task {
                    for await updatedGroups in FirebaseService.shared.observeGroups() {
                        groups = updatedGroups
                    }
                }
            }
            .onDisappear {
                observeTask?.cancel()
                groupsTask?.cancel()
            }
    }

    private var listContent: some View {
        List {
            if filteredCoaches.isEmpty {
                emptyContent
            } else {
                coachesContent
            }
        }
    }

    @ViewBuilder
    private var emptyContent: some View {
        if coaches.isEmpty {
            ContentUnavailableView(
                String.localized("coaches.empty.title"),
                systemImage: "person.2",
                description: Text(String.localized("coaches.empty.description"))
            )
        } else {
            ContentUnavailableView(
                String.localized("coaches.filter.empty"),
                systemImage: "line.3.horizontal.decrease.circle",
                description: Text(String.localized("coaches.filter.emptyDescription"))
            )
        }
    }

    private var coachesContent: some View {
        Section {
            ForEach(filteredCoaches) { coach in
                let isCurrent = coach.id == currentCoachId
                NavigationLink {
                    CoachAccountDetailView(coachId: coach.id ?? "")
                } label: {
                    CoachRowView(coach: coach, isCurrentUser: isCurrent, groups: groups)
                }
            }
            .onDelete(perform: deleteCoaches)
        } header: {
            Text(String.localized("coaches.count %lld %lld", Int64(filteredCoaches.count), Int64(coaches.count)))
        }
    }

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) {
            FilterButton(count: activeFilterCount) {
                showingFilterSheet = true
            }
        }
    }

    private func deleteCoaches(at offsets: IndexSet) {
        guard let index = offsets.first else { return }
        let coach = filteredCoaches[index]
        guard coach.id != currentCoachId else { return }
        coachToDelete = coach
        showingDeleteConfirmation = true
    }
}

// MARK: - Filter Sheet

struct CoachesFilterSheet: View {
    @Environment(\.dismiss) private var dismiss

    @Binding var onboardingFilter: CoachOnboardingFilter
    @Binding var activeFilter: CoachActiveFilter

    var body: some View {
        NavigationStack {
            Form {
                Section(String.localized("coaches.filter.onboarding")) {
                    Picker(String.localized("coaches.filter.onboarding"), selection: $onboardingFilter) {
                        ForEach(CoachOnboardingFilter.allCases, id: \.self) { filter in
                            Text(filter.displayName).tag(filter)
                        }
                    }
                    .pickerStyle(.navigationLink)
                }

                Section(String.localized("coaches.filter.status")) {
                    Picker(String.localized("coaches.filter.status"), selection: $activeFilter) {
                        ForEach(CoachActiveFilter.allCases, id: \.self) { filter in
                            Text(filter.displayName).tag(filter)
                        }
                    }
                    .pickerStyle(.navigationLink)
                }
            }
            .navigationTitle(String.localized("filter.title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(String.localized("filter.reset"), role: .destructive) {
                        onboardingFilter = .all
                        activeFilter = .activeOnly
                    }
                    .foregroundStyle(.red)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(String.localized("filter.apply")) {
                        dismiss()
                    }
                }
            }
        }
        .presentationDetents([.medium])
    }
}

// MARK: - Coach Row View

struct CoachRowView: View {
    let coach: Coach
    let isCurrentUser: Bool
    let groups: [TrainingGroup]

    private var assignedGroupNames: String {
        coach.assignedGroupIds
            .compactMap { groupId in
                groups.first { $0.id == groupId }?.name
            }
            .joined(separator: ", ")
    }

    var body: some View {
        HStack {
            Image(systemName: coach.isOnboarded ? "person.crop.circle.fill" : "person.crop.circle.badge.clock")
                .font(.title2)
                .foregroundStyle(coach.isActive ? (coach.isOnboarded ? .blue : .orange) : .red.opacity(0.5))

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(coach.displayName)
                        .font(.headline)
                        .foregroundStyle(coach.isActive ? .primary : .secondary)

                    if isCurrentUser {
                        BadgeCapsule(text: String.localized("coachManagement.you"), color: .blue)
                    }

                    if !coach.isOnboarded {
                        BadgeCapsule(text: String.localized("coaches.pending"), color: .orange)
                    }

                    if !coach.isActive {
                        BadgeCapsule(text: String.localized("coaches.inactive"), color: .red)
                    }
                }

                if coach.isOnboarded, !assignedGroupNames.isEmpty {
                    Text(assignedGroupNames)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                if !coach.isOnboarded {
                    Text(coach.email)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer()
        }
    }
}

struct BadgeCapsule: View {
    let text: String
    let color: Color

    var body: some View {
        Text(text)
            .font(.caption)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(color.opacity(0.2))
            .foregroundStyle(color)
            .clipShape(Capsule())
    }
}

struct FilterButton: View {
    let count: Int
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Image(systemName: count > 0 ? "line.3.horizontal.decrease.circle.fill" : "line.3.horizontal.decrease.circle")
                if count > 0 {
                    Text("\(count)")
                        .font(.caption2)
                        .fontWeight(.bold)
                        .foregroundStyle(.white)
                        .frame(width: 16, height: 16)
                        .background(Color.red)
                        .clipShape(Circle())
                }
            }
        }
    }
}

#Preview {
    NavigationStack {
        CoachesListView()
    }
}
```

**Step 2: Commit**

```bash
git add mitgliederverwaltung/Views/Coaches/CoachesListView.swift
git commit -m "refactor(CoachesListView): Remove isAdmin, add pending filter

- Remove isAdmin checks (all coaches equal)
- Remove Email filter (all coaches have email now)
- Add Onboarding filter (all/onboarded/pending)
- Update CoachRowView to show pending badge
- Show email for pending coaches
- Remove add coach button (coaches self-register)"
```

---

## Task 7: CoachAccountDetailView anpassen

**Files:**
- Modify: `mitgliederverwaltung/Views/Coaches/CoachAccountDetailView.swift`

**Step 1: phone und isAdmin entfernen, alle können bearbeiten**

```swift
//
//  CoachAccountDetailView.swift
//  mitgliederverwaltung
//

import SwiftUI

struct CoachAccountDetailView: View {
    @State private var authService = AuthService.shared

    let coachId: String

    @State private var coach: Coach?
    @State private var allGroups: [TrainingGroup] = []
    @State private var assignedGroups: [TrainingGroup] = []
    @State private var isLoading = true
    @State private var isSaving = false

    @State private var showingDeactivateConfirmation = false
    @State private var showingGroupPicker = false

    // Editable fields
    @State private var firstName: String = ""
    @State private var lastName: String = ""
    @State private var isActive: Bool = true

    private var isCurrentUser: Bool {
        coachId == authService.currentCoachId
    }

    var body: some View {
        SwiftUI.Group {
            if isLoading {
                ProgressView()
            } else if let coach = coach {
                formContent(coach: coach)
            } else {
                ContentUnavailableView(
                    String.localized("coach.notFound"),
                    systemImage: "person.crop.circle.badge.xmark"
                )
            }
        }
        .navigationTitle(coach?.displayName ?? "")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if isCurrentUser, let coach = coach {
                ToolbarItem(placement: .principal) {
                    HStack(spacing: 8) {
                        Text(coach.displayName)
                            .font(.headline)
                        Text(String.localized("coachManagement.you"))
                            .font(.caption)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(.blue.opacity(0.2))
                            .foregroundStyle(.blue)
                            .clipShape(Capsule())
                    }
                }
            }
        }
        .sheet(isPresented: $showingGroupPicker) {
            CoachGroupPickerSheet(
                selectedGroupIds: Binding(
                    get: { Set(coach?.assignedGroupIds ?? []) },
                    set: { newIds in
                        if var updatedCoach = coach {
                            updatedCoach.assignedGroupIds = Array(newIds)
                            coach = updatedCoach
                            updateAssignedGroups()
                            saveCoach()
                        }
                    }
                ),
                allGroups: allGroups
            )
        }
        .alert(
            String.localized("coachManagement.deactivate.title"),
            isPresented: $showingDeactivateConfirmation
        ) {
            Button(String.localized("cancel"), role: .cancel) {}
            Button(String.localized("coachManagement.deactivate.confirm"), role: .destructive) {
                isActive = false
                if var updatedCoach = coach {
                    updatedCoach.isActive = false
                    coach = updatedCoach
                    saveCoach()
                    try? authService.logout()
                }
            }
        } message: {
            Text(String.localized("coachManagement.deactivate.message"))
        }
        .task {
            await loadData()
        }
    }

    @ViewBuilder
    private func formContent(coach: Coach) -> some View {
        Form {
            // Personal Info - editable by current user only
            Section(String.localized("coach.info")) {
                if isCurrentUser {
                    LabeledContent(String.localized("coach.firstName")) {
                        TextField("", text: $firstName)
                            .multilineTextAlignment(.trailing)
                            .onChange(of: firstName) { _, newValue in
                                if var updatedCoach = self.coach {
                                    updatedCoach.firstName = newValue
                                    self.coach = updatedCoach
                                    saveCoachDebounced()
                                }
                            }
                    }
                    LabeledContent(String.localized("coach.lastName")) {
                        TextField("", text: $lastName)
                            .multilineTextAlignment(.trailing)
                            .onChange(of: lastName) { _, newValue in
                                if var updatedCoach = self.coach {
                                    updatedCoach.lastName = newValue
                                    self.coach = updatedCoach
                                    saveCoachDebounced()
                                }
                            }
                    }
                } else {
                    if coach.isOnboarded {
                        LabeledContent(String.localized("coach.firstName"), value: coach.firstName)
                        LabeledContent(String.localized("coach.lastName"), value: coach.lastName)
                    }
                }

                LabeledContent(String.localized("coach.email"), value: coach.email)
            }

            // Account Settings - only for current user
            if isCurrentUser {
                Section(String.localized("coachManagement.accountSettings")) {
                    Toggle(String.localized("coachManagement.isActive"), isOn: Binding(
                        get: { isActive },
                        set: { newValue in
                            if !newValue {
                                showingDeactivateConfirmation = true
                            }
                        }
                    ))
                }
            }

            // Assigned Groups
            Section(String.localized("coach.assignedGroups")) {
                if assignedGroups.isEmpty {
                    Text(String.localized("coach.noAssignedGroups"))
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(assignedGroups) { group in
                        HStack {
                            if let colorHex = group.colorHex {
                                Circle()
                                    .fill(Color(hex: colorHex))
                                    .frame(width: 12, height: 12)
                            }
                            Text(group.name)
                        }
                    }
                }

                Button {
                    showingGroupPicker = true
                } label: {
                    Label(String.localized("coach.editGroups"), systemImage: "pencil")
                }
            }
        }
    }

    private func loadData() async {
        isLoading = true

        // Load coach
        do {
            if let loadedCoach = try await FirebaseService.shared.getCoach(byId: coachId) {
                coach = loadedCoach
                firstName = loadedCoach.firstName
                lastName = loadedCoach.lastName
                isActive = loadedCoach.isActive
            }
        } catch {
            print("Error loading coach: \(error)")
        }

        // Load groups
        Task {
            for await updatedGroups in FirebaseService.shared.observeGroups() {
                await MainActor.run {
                    allGroups = updatedGroups
                    updateAssignedGroups()
                    isLoading = false
                }
            }
        }
    }

    private func updateAssignedGroups() {
        guard let coach = coach else {
            assignedGroups = []
            return
        }
        assignedGroups = allGroups.filter { group in
            guard let groupId = group.id else { return false }
            return coach.assignedGroupIds.contains(groupId)
        }
    }

    @State private var saveTask: Task<Void, Never>?

    private func saveCoachDebounced() {
        saveTask?.cancel()
        saveTask = Task {
            try? await Task.sleep(nanoseconds: 500_000_000)
            guard !Task.isCancelled else { return }
            saveCoach()
        }
    }

    private func saveCoach() {
        guard let coach = coach else { return }
        isSaving = true
        Task {
            do {
                try await FirebaseService.shared.saveCoach(coach)
                // Update AuthService if this is current user
                if isCurrentUser {
                    await MainActor.run {
                        authService.currentCoach = coach
                    }
                }
            } catch {
                print("Error saving coach: \(error)")
            }
            await MainActor.run {
                isSaving = false
            }
        }
    }
}

// MARK: - Group Picker Sheet

struct CoachGroupPickerSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var selectedGroupIds: Set<String>
    let allGroups: [TrainingGroup]

    @State private var localSelectedIds: Set<String> = []

    var body: some View {
        NavigationStack {
            List {
                ForEach(allGroups) { group in
                    if let groupId = group.id {
                        Button {
                            if localSelectedIds.contains(groupId) {
                                localSelectedIds.remove(groupId)
                            } else {
                                localSelectedIds.insert(groupId)
                            }
                        } label: {
                            HStack {
                                if let colorHex = group.colorHex {
                                    Circle()
                                        .fill(Color(hex: colorHex))
                                        .frame(width: 12, height: 12)
                                }
                                Text(group.name)
                                    .foregroundStyle(.primary)
                                Spacer()
                                if localSelectedIds.contains(groupId) {
                                    Image(systemName: "checkmark")
                                        .foregroundStyle(.blue)
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle(String.localized("coach.assignedGroups"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(String.localized("cancel")) {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(String.localized("save")) {
                        selectedGroupIds = localSelectedIds
                        dismiss()
                    }
                }
            }
            .onAppear {
                localSelectedIds = selectedGroupIds
            }
        }
    }
}

#Preview {
    NavigationStack {
        CoachAccountDetailView(coachId: "preview-coach-id")
    }
}
```

**Step 2: Commit**

```bash
git add mitgliederverwaltung/Views/Coaches/CoachAccountDetailView.swift
git commit -m "refactor(CoachAccountDetailView): Remove phone/isAdmin

- Remove phone field display and editing
- Remove isAdmin toggle and checks
- Simplify to only show name (editable by self) and email
- Keep group assignment and active toggle"
```

---

## Task 8: CoachAccountFormView entfernen

**Files:**
- Delete: `mitgliederverwaltung/Views/Coaches/CoachAccountFormView.swift`

**Step 1: Datei löschen**

```bash
rm mitgliederverwaltung/Views/Coaches/CoachAccountFormView.swift
```

**Step 2: Commit**

```bash
git add -A
git commit -m "refactor: Remove CoachAccountFormView

Coaches now self-register via Firebase Auth.
Admin no longer creates coach accounts manually."
```

---

## Task 9: SettingsView anpassen

**Files:**
- Modify: `mitgliederverwaltung/Views/Settings/SettingsView.swift`

**Step 1: isAdmin Badge entfernen, currentCoach von AuthService nutzen**

```swift
//
//  SettingsView.swift
//  mitgliederverwaltung
//

import SwiftUI

struct SettingsView: View {
    @Environment(LocalizationManager.self) private var localizationManager
    @State private var authService = AuthService.shared

    @State private var selectedLanguage: AppLanguage = .system
    @State private var showingLogoutConfirmation = false

    var body: some View {
        Form {
            if let coach = authService.currentCoach {
                Section(String.localized("settings.currentCoach")) {
                    NavigationLink {
                        CoachAccountDetailView(coachId: coach.id ?? "")
                    } label: {
                        HStack {
                            VStack(alignment: .leading) {
                                Text(coach.displayName)
                                    .font(.headline)
                                Text(coach.email)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                        }
                    }
                }
            }

            Section(String.localized("settings.manage")) {
                NavigationLink {
                    CoachesListView()
                } label: {
                    Label(String.localized("coaches.title"), systemImage: "person.2.fill")
                }
            }

            Section(String.localized("settings.language")) {
                Picker(String.localized("settings.selectLanguage"), selection: $selectedLanguage) {
                    ForEach(AppLanguage.allCases) { language in
                        Text(language.displayName).tag(language)
                    }
                }
                .onChange(of: selectedLanguage) { _, newValue in
                    localizationManager.setLanguage(newValue)
                }
            }

            Section {
                Button {
                    showingLogoutConfirmation = true
                } label: {
                    HStack {
                        Image(systemName: "rectangle.portrait.and.arrow.right")
                            .foregroundStyle(.red)
                        Text(String.localized("auth.logout"))
                            .foregroundStyle(.red)
                    }
                }
            }
        }
        .navigationTitle(String.localized("settings.title"))
        .alert(
            String.localized("auth.logout.title"),
            isPresented: $showingLogoutConfirmation
        ) {
            Button(String.localized("cancel"), role: .cancel) {}
            Button(String.localized("auth.logout.confirm"), role: .destructive) {
                try? authService.logout()
            }
        } message: {
            Text(String.localized("auth.logout.message"))
        }
        .onAppear {
            selectedLanguage = localizationManager.currentLanguage
        }
    }
}

#Preview {
    NavigationStack {
        SettingsView()
    }
    .environment(LocalizationManager.shared)
}
```

**Step 2: Commit**

```bash
git add mitgliederverwaltung/Views/Settings/SettingsView.swift
git commit -m "refactor(SettingsView): Use AuthService.currentCoach

- Remove separate coach loading (use AuthService)
- Remove isAdmin badge display
- Use displayName for profile"
```

---

## Task 10: Lokalisierung hinzufügen

**Files:**
- Modify: `mitgliederverwaltung/Resources/Localizable.xcstrings`

**Step 1: Neue Strings hinzufügen**

Die folgenden Keys müssen hinzugefügt werden:

```
onboarding.welcome = "Willkommen!" / "Welcome!"
onboarding.subtitle = "Bitte vervollständige dein Profil" / "Please complete your profile"
onboarding.loggedInAs %@ = "Angemeldet als %@" / "Logged in as %@"
coaches.filter.onboarding = "Onboarding" / "Onboarding"
coaches.filter.onboarded = "Abgeschlossen" / "Completed"
coaches.filter.pending = "Ausstehend" / "Pending"
coaches.pending = "Ausstehend" / "Pending"
error = "Fehler" / "Error"
```

**Step 2: Build und Test**

Run: `xcodebuild -project mitgliederverwaltung.xcodeproj -scheme mitgliederverwaltung -destination 'platform=iOS Simulator,name=iPhone 17 Pro' build`

**Step 3: Commit**

```bash
git add mitgliederverwaltung/Resources/Localizable.xcstrings
git commit -m "feat(i18n): Add onboarding localization strings

- Add onboarding welcome and subtitle
- Add coach filter labels for pending/onboarded
- Add pending badge text"
```

---

## Task 11: Build und Test

**Step 1: Clean Build**

Run: `xcodebuild -project mitgliederverwaltung.xcodeproj -scheme mitgliederverwaltung -destination 'platform=iOS Simulator,name=iPhone 17 Pro' clean build`

**Step 2: Fix any remaining compile errors**

Prüfe und behebe alle Compile-Fehler.

**Step 3: Final Commit**

```bash
git add -A
git commit -m "fix: Resolve remaining compile errors from onboarding refactor"
```

---

## Summary

Nach Abschluss aller Tasks:

1. **Coach Model** hat `isOnboarded` statt `phone`/`isAdmin`
2. **AuthService** lädt/erstellt Coach nach Login, hat `completeOnboarding()`
3. **RootView** routet zu OnboardingView wenn `!isOnboarded`
4. **OnboardingView** sammelt firstName/lastName
5. **CoachesListView** zeigt ausstehende Coaches mit Badge
6. **CoachAccountFormView** wurde gelöscht
7. **SettingsView** zeigt keine Admin-Badges mehr
