//
//  AttendanceOverviewView.swift
//  mitgliederverwaltung
//

import SwiftUI
import SwiftData

struct AttendanceOverviewView: View {
    @Query(sort: \Group.displayOrder) private var groups: [Group]

    var body: some View {
        List {
            if groups.isEmpty {
                ContentUnavailableView {
                    Label(String(localized: "attendance.empty.title"), systemImage: "checklist")
                } description: {
                    Text(String(localized: "attendance.empty.description"))
                }
            } else {
                Section(String(localized: "attendance.selectGroup")) {
                    ForEach(groups) { group in
                        NavigationLink {
                            AttendanceGroupView(group: group)
                        } label: {
                            HStack {
                                if let colorHex = group.colorHex {
                                    Circle()
                                        .fill(Color(hex: colorHex))
                                        .frame(width: 12, height: 12)
                                }
                                Text(group.name)
                                Spacer()
                                Text("\(group.memberCount)")
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle(String(localized: "attendance.title"))
    }
}

struct AttendanceGroupView: View {
    let group: Group

    var body: some View {
        List {
            if group.currentMembers.isEmpty {
                ContentUnavailableView {
                    Label(String(localized: "attendance.noMembers.title"), systemImage: "person.3")
                } description: {
                    Text(String(localized: "attendance.noMembers.description"))
                }
            } else {
                Section(String(localized: "attendance.members")) {
                    ForEach(group.currentMembers) { swimmer in
                        HStack {
                            Text(swimmer.fullName)
                            Spacer()
                            // Placeholder for attendance toggle
                            Image(systemName: "circle")
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
        .navigationTitle(group.name)
    }
}

#Preview {
    NavigationStack {
        AttendanceOverviewView()
    }
    .modelContainer(for: [Group.self, Swimmer.self], inMemory: true)
}
