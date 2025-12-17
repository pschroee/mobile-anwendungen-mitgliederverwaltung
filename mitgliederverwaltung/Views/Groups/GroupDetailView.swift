//
//  GroupDetailView.swift
//  mitgliederverwaltung
//

import SwiftUI

struct GroupDetailView: View {
    let group: Group

    var body: some View {
        List {
            Section(String(localized: "group.info")) {
                LabeledContent(String(localized: "group.name"), value: group.name)
                LabeledContent(String(localized: "group.memberCount"), value: "\(group.memberCount)")
            }

            if !group.coaches.isEmpty {
                Section(String(localized: "group.coaches")) {
                    ForEach(group.coaches) { coach in
                        Text(coach.fullName)
                    }
                }
            }

            if !group.currentMembers.isEmpty {
                Section(String(localized: "group.members")) {
                    ForEach(group.currentMembers) { swimmer in
                        NavigationLink(value: swimmer) {
                            Text(swimmer.fullName)
                        }
                    }
                }
            }

            if !group.trainingSchedules.isEmpty {
                Section(String(localized: "group.schedule")) {
                    ForEach(group.trainingSchedules) { schedule in
                        HStack {
                            Text(schedule.dayOfWeekName)
                            Spacer()
                            Text(schedule.timeRangeFormatted)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
        .navigationTitle(group.name)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                NavigationLink {
                    GroupFormView(group: group)
                } label: {
                    Text(String(localized: "edit"))
                }
            }
        }
        .navigationDestination(for: Swimmer.self) { swimmer in
            SwimmerDetailView(swimmer: swimmer)
        }
    }
}

#Preview {
    NavigationStack {
        GroupDetailView(group: Group(name: "Gold", displayOrder: 1, colorHex: "#FFD700"))
    }
}
