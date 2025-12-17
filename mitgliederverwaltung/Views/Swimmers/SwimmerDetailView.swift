//
//  SwimmerDetailView.swift
//  mitgliederverwaltung
//

import SwiftUI

struct SwimmerDetailView: View {
    let swimmer: Swimmer

    var body: some View {
        List {
            Section(String(localized: "swimmer.info")) {
                LabeledContent(String(localized: "swimmer.firstName"), value: swimmer.firstName)
                LabeledContent(String(localized: "swimmer.lastName"), value: swimmer.lastName)
                LabeledContent(String(localized: "swimmer.gender"), value: swimmer.gender.localizedName)
                LabeledContent(String(localized: "swimmer.membership")) {
                    Image(systemName: swimmer.hasClubMembership ? "checkmark.circle.fill" : "xmark.circle")
                        .foregroundStyle(swimmer.hasClubMembership ? .green : .red)
                }
            }

            if let currentGroup = swimmer.currentGroup {
                Section(String(localized: "swimmer.currentGroup")) {
                    Text(currentGroup.name)
                }
            }

            if !swimmer.earnedBadges.isEmpty {
                Section(String(localized: "swimmer.badges")) {
                    ForEach(swimmer.badgeAwards) { award in
                        if let badge = award.badge {
                            HStack {
                                if let iconName = badge.iconName {
                                    Image(systemName: iconName)
                                        .foregroundStyle(.orange)
                                }
                                Text(badge.name)
                                Spacer()
                                Text(award.awardDate, style: .date)
                                    .foregroundStyle(.secondary)
                                    .font(.caption)
                            }
                        }
                    }
                }
            }

            if !swimmer.groupMemberships.isEmpty {
                Section(String(localized: "swimmer.groupHistory")) {
                    ForEach(swimmer.groupMemberships.sorted(by: { $0.startDate > $1.startDate })) { membership in
                        if let group = membership.group {
                            HStack {
                                Text(group.name)
                                Spacer()
                                VStack(alignment: .trailing) {
                                    Text(membership.startDate, style: .date)
                                    if let endDate = membership.endDate {
                                        Text("- \(endDate, style: .date)")
                                    } else {
                                        Text(String(localized: "swimmer.groupHistory.current"))
                                            .foregroundStyle(.green)
                                    }
                                }
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle(swimmer.fullName)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                NavigationLink {
                    SwimmerFormView(swimmer: swimmer)
                } label: {
                    Text(String(localized: "edit"))
                }
            }
        }
    }
}

#Preview {
    NavigationStack {
        SwimmerDetailView(swimmer: Swimmer(firstName: "Max", lastName: "Mustermann", gender: .male, hasClubMembership: true))
    }
}
