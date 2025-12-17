//
//  SettingsView.swift
//  mitgliederverwaltung
//

import SwiftUI
import SwiftData

struct SettingsView: View {
    @Environment(LocalizationManager.self) private var localizationManager
    @Query(sort: \Coach.lastName) private var coaches: [Coach]

    @State private var selectedLanguage: AppLanguage = .system
    @State private var selectedCoachId: UUID?
    @State private var showOnlyMyGroups = true

    var body: some View {
        Form {
            Section(String(localized: "settings.coach")) {
                Picker(String(localized: "settings.selectCoach"), selection: $selectedCoachId) {
                    Text(String(localized: "settings.noCoach")).tag(nil as UUID?)
                    ForEach(coaches) { coach in
                        Text(coach.fullName).tag(coach.id as UUID?)
                    }
                }

                Toggle(String(localized: "settings.showOnlyMyGroups"), isOn: $showOnlyMyGroups)
            }

            Section(String(localized: "settings.language")) {
                Picker(String(localized: "settings.selectLanguage"), selection: $selectedLanguage) {
                    ForEach(AppLanguage.allCases) { language in
                        Text(language.displayName).tag(language)
                    }
                }
                .onChange(of: selectedLanguage) { _, newValue in
                    localizationManager.setLanguage(newValue)
                }
            }

            Section(String(localized: "settings.manage")) {
                NavigationLink {
                    CoachesListView()
                } label: {
                    Label(String(localized: "settings.manageCoaches"), systemImage: "person.2.fill")
                }

                NavigationLink {
                    BadgesListView()
                } label: {
                    Label(String(localized: "settings.manageBadges"), systemImage: "medal.fill")
                }
            }

            Section(String(localized: "settings.about")) {
                LabeledContent(String(localized: "settings.version"), value: "1.0.0")
            }
        }
        .navigationTitle(String(localized: "settings.title"))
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
}

#Preview {
    NavigationStack {
        SettingsView()
    }
    .environment(LocalizationManager.shared)
    .modelContainer(for: Coach.self, inMemory: true)
}
