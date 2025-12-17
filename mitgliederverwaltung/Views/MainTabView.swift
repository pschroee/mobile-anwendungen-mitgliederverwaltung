//
//  MainTabView.swift
//  mitgliederverwaltung
//

import SwiftUI

struct MainTabView: View {
    @Environment(LocalizationManager.self) private var localizationManager

    var body: some View {
        TabView {
            Tab(String(localized: "tab.swimmers"), systemImage: "person.3.fill") {
                NavigationStack {
                    SwimmersListView()
                }
            }

            Tab(String(localized: "tab.groups"), systemImage: "rectangle.3.group.fill") {
                NavigationStack {
                    GroupsListView()
                }
            }

            Tab(String(localized: "tab.attendance"), systemImage: "checklist") {
                NavigationStack {
                    AttendanceOverviewView()
                }
            }

            Tab(String(localized: "tab.settings"), systemImage: "gearshape.fill") {
                NavigationStack {
                    SettingsView()
                }
            }
        }
        .id(localizationManager.refreshTrigger)
    }
}

#Preview {
    MainTabView()
        .environment(LocalizationManager.shared)
}
