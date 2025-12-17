//
//  SettingsView.swift
//  mitgliederverwaltung
//

import SwiftUI
import SwiftData

struct SettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(LocalizationManager.self) private var localizationManager
    @Query(sort: \Coach.lastName) private var coaches: [Coach]

    @State private var selectedLanguage: AppLanguage = .system
    @State private var selectedCoachId: UUID?
    @State private var showOnlyMyGroups = true
    @State private var showingDeleteConfirmation = false

    var body: some View {
        Form {
            Section(String.localized("settings.coach")) {
                Picker(String.localized("settings.selectCoach"), selection: $selectedCoachId) {
                    Text(String.localized("settings.noCoach")).tag(nil as UUID?)
                    ForEach(coaches) { coach in
                        Text(coach.fullName).tag(coach.id as UUID?)
                    }
                }

                Toggle(String.localized("settings.showOnlyMyGroups"), isOn: $showOnlyMyGroups)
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

            Section(String.localized("settings.manage")) {
                NavigationLink {
                    CoachesListView()
                } label: {
                    Label(String.localized("settings.manageCoaches"), systemImage: "person.2.fill")
                }

                NavigationLink {
                    BadgesListView()
                } label: {
                    Label(String.localized("settings.manageBadges"), systemImage: "medal.fill")
                }
            }

            Section(String.localized("settings.about")) {
                LabeledContent(String.localized("settings.version"), value: "1.0.0")
            }

            Section {
                Button {
                    showingDeleteConfirmation = true
                } label: {
                    HStack {
                        Image(systemName: "trash.fill")
                            .foregroundStyle(.red)
                        Text(String.localized("settings.deleteAllData"))
                            .foregroundStyle(.red)
                    }
                }
            }
        }
        .navigationTitle(String.localized("settings.title"))
        .alert(
            String.localized("settings.deleteAllData.title"),
            isPresented: $showingDeleteConfirmation
        ) {
            Button(String.localized("cancel"), role: .cancel) {}
            Button(String.localized("settings.deleteAllData.confirm"), role: .destructive) {
                deleteAllData()
            }
        } message: {
            Text(String.localized("settings.deleteAllData.message"))
        }
        .onAppear {
            selectedLanguage = localizationManager.currentLanguage
            selectedCoachId = AppSettings.shared.selectedCoachId
            showOnlyMyGroups = AppSettings.shared.showOnlyMyGroups
        }
        .onChange(of: selectedCoachId) { _, newValue in
            AppSettings.shared.selectedCoachId = newValue
        }
        .onChange(of: showOnlyMyGroups) { _, newValue in
            AppSettings.shared.showOnlyMyGroups = newValue
        }
    }

    private func deleteAllData() {
        do {
            // Fetch and delete all entities individually
            let attendances = try modelContext.fetch(FetchDescriptor<Attendance>())
            attendances.forEach { modelContext.delete($0) }

            let sessions = try modelContext.fetch(FetchDescriptor<TrainingSession>())
            sessions.forEach { modelContext.delete($0) }

            let schedules = try modelContext.fetch(FetchDescriptor<TrainingSchedule>())
            schedules.forEach { modelContext.delete($0) }

            let badgeAwards = try modelContext.fetch(FetchDescriptor<BadgeAward>())
            badgeAwards.forEach { modelContext.delete($0) }

            let memberships = try modelContext.fetch(FetchDescriptor<GroupMembership>())
            memberships.forEach { modelContext.delete($0) }

            let swimmers = try modelContext.fetch(FetchDescriptor<Swimmer>())
            swimmers.forEach { modelContext.delete($0) }

            let fetchedCoaches = try modelContext.fetch(FetchDescriptor<Coach>())
            fetchedCoaches.forEach { modelContext.delete($0) }

            let groups = try modelContext.fetch(FetchDescriptor<Group>())
            groups.forEach { modelContext.delete($0) }

            let badges = try modelContext.fetch(FetchDescriptor<Badge>())
            badges.forEach { modelContext.delete($0) }

            try modelContext.save()

            // Reset settings
            AppSettings.shared.selectedCoachId = nil
            selectedCoachId = nil
        } catch {
            print("Failed to delete data: \(error)")
        }
    }
}

#Preview {
    NavigationStack {
        SettingsView()
    }
    .environment(LocalizationManager.shared)
    .modelContainer(for: Coach.self, inMemory: true)
}
