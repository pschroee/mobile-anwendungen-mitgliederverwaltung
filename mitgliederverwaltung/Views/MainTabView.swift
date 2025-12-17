//
//  MainTabView.swift
//  mitgliederverwaltung
//

import SwiftUI

struct MainTabView: View {
    @Environment(LocalizationManager.self) private var localizationManager
    @State private var selectedTab = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            Tab(tabTitle("tab.swimmers"), systemImage: "person.3.fill", value: 0) {
                NavigationStack {
                    SwimmersListView()
                        .id(localizationManager.refreshTrigger)
                }
            }

            Tab(tabTitle("tab.groups"), systemImage: "rectangle.3.group.fill", value: 1) {
                NavigationStack {
                    GroupsListView()
                        .id(localizationManager.refreshTrigger)
                }
            }

            Tab(tabTitle("tab.attendance"), systemImage: "checklist", value: 2) {
                NavigationStack {
                    AttendanceOverviewView()
                        .id(localizationManager.refreshTrigger)
                }
            }

            Tab(tabTitle("tab.settings"), systemImage: "gearshape.fill", value: 3) {
                NavigationStack {
                    SettingsView()
                        .id(localizationManager.refreshTrigger)
                }
            }
        }
        .environment(\.locale, localizationManager.currentLocale)
    }

    private func tabTitle(_ key: String.LocalizationValue) -> String {
        String(localized: key, locale: localizationManager.currentLocale)
    }
}

#Preview {
    MainTabView()
        .environment(LocalizationManager.shared)
}
