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
            Tab(String.localized("tab.swimmers"), systemImage: "person.3.fill", value: 0) {
                NavigationStack {
                    SwimmersListView()
                        .id(localizationManager.refreshTrigger)
                }
            }

            Tab(String.localized("tab.groups"), systemImage: "rectangle.3.group.fill", value: 1) {
                NavigationStack {
                    GroupsListView()
                        .id(localizationManager.refreshTrigger)
                }
            }

            Tab(String.localized("tab.attendance"), systemImage: "checklist", value: 2) {
                NavigationStack {
                    AttendanceOverviewView()
                        .id(localizationManager.refreshTrigger)
                }
            }

            Tab(String.localized("tab.settings"), systemImage: "gearshape.fill", value: 3) {
                NavigationStack {
                    SettingsView()
                }
            }
        }
        .environment(\.locale, localizationManager.currentLocale)
    }
}

#Preview {
    MainTabView()
        .environment(LocalizationManager.shared)
}
