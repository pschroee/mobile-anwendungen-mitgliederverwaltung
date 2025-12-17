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
        // Delete all entities
        do {
            try modelContext.delete(model: Attendance.self)
            try modelContext.delete(model: TrainingSession.self)
            try modelContext.delete(model: TrainingSchedule.self)
            try modelContext.delete(model: BadgeAward.self)
            try modelContext.delete(model: GroupMembership.self)
            try modelContext.delete(model: Swimmer.self)
            try modelContext.delete(model: Coach.self)
            try modelContext.delete(model: Group.self)
            try modelContext.delete(model: Badge.self)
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
