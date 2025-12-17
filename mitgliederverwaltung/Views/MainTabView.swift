//
//  MainTabView.swift
//  mitgliederverwaltung
//

import SwiftUI

struct MainTabView: View {
    @Environment(LocalizationManager.self) private var localizationManager

    var body: some View {
        TabView {
            Tab(tabTitle("tab.swimmers"), systemImage: "person.3.fill") {
                NavigationStack {
                    SwimmersListView()
                }
            }

            Tab(tabTitle("tab.groups"), systemImage: "rectangle.3.group.fill") {
                NavigationStack {
                    GroupsListView()
                }
            }

            Tab(tabTitle("tab.attendance"), systemImage: "checklist") {
                NavigationStack {
                    AttendanceOverviewView()
                }
            }

            Tab(tabTitle("tab.settings"), systemImage: "gearshape.fill") {
                NavigationStack {
                    SettingsView()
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
