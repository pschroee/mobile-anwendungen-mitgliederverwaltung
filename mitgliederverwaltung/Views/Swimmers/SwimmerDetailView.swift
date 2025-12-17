//
//  SwimmerDetailView.swift
//  mitgliederverwaltung
//

import SwiftUI
import SwiftData

struct SwimmerDetailView: View {
    let swimmer: Swimmer
    @State private var showingBadgeAwardSheet = false
    @Query private var allBadgeAwards: [BadgeAward]

    private var swimmerBadgeAwards: [BadgeAward] {
        allBadgeAwards
            .filter { $0.swimmer?.id == swimmer.id }
            .sorted { $0.awardDate > $1.awardDate }
    }

    var body: some View {
        List {
            Section(String.localized("swimmer.info")) {
                LabeledContent(String.localized("swimmer.firstName"), value: swimmer.firstName)
                LabeledContent(String.localized("swimmer.lastName"), value: swimmer.lastName)
                LabeledContent(String.localized("swimmer.gender"), value: swimmer.gender.localizedName)
                if let birthDate = swimmer.birthDate {
                    LabeledContent(String.localized("swimmer.birthDate")) {
                        HStack {
                            Text(birthDate, style: .date)
                            if let age = swimmer.age {
                                Text("(\(age))")
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
                LabeledContent(String.localized("swimmer.membership")) {
                    Image(systemName: swimmer.hasClubMembership ? "checkmark.circle.fill" : "xmark.circle")
                        .foregroundStyle(swimmer.hasClubMembership ? .green : .red)
                }
            }

            if let currentGroup = swimmer.currentGroup {
                Section(String.localized("swimmer.currentGroup")) {
                    HStack {
                        if let colorHex = currentGroup.colorHex {
                            Circle()
                                .fill(Color(hex: colorHex))
                                .frame(width: 12, height: 12)
                        }
                        Text(currentGroup.name)
                    }
                }
            }

            Section {
                if swimmerBadgeAwards.isEmpty {
                    Text(String.localized("swimmer.noBadges"))
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(swimmerBadgeAwards) { award in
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

                Button {
                    showingBadgeAwardSheet = true
                } label: {
                    Label(String.localized("swimmer.awardBadge"), systemImage: "plus.circle")
                }
            } header: {
                Text(String.localized("swimmer.badges"))
            }

            if !swimmer.groupMemberships.isEmpty {
                Section(String.localized("swimmer.groupHistory")) {
                    ForEach(swimmer.groupMemberships.sorted(by: { $0.startDate > $1.startDate })) { membership in
                        if let group = membership.group {
                            HStack {
                                if let colorHex = group.colorHex {
                                    Circle()
                                        .fill(Color(hex: colorHex))
                                        .frame(width: 10, height: 10)
                                }
                                Text(group.name)
                                Spacer()
                                VStack(alignment: .trailing) {
                                    Text(membership.startDate, style: .date)
                                    if let endDate = membership.endDate {
                                        Text("- \(endDate, style: .date)")
                                    } else {
                                        Text(String.localized("swimmer.groupHistory.current"))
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
                    Text(String.localized("edit"))
                }
            }
        }
        .sheet(isPresented: $showingBadgeAwardSheet) {
            BadgeAwardSheet(swimmer: swimmer)
        }
    }
}

#Preview {
    NavigationStack {
        SwimmerDetailView(swimmer: Swimmer(firstName: "Max", lastName: "Mustermann", gender: .male, hasClubMembership: true))
    }
}
