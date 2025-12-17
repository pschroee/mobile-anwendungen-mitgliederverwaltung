//
//  BadgeAwardSheet.swift
//  mitgliederverwaltung
//

import SwiftUI
import SwiftData

struct BadgeAwardSheet: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Badge.displayOrder) private var badges: [Badge]

    let swimmer: Swimmer

    @State private var selectedBadgeId: UUID?
    @State private var awardDate = Date()

    private var availableBadges: [Badge] {
        let earnedBadgeIds = Set(swimmer.badgeAwards.compactMap { $0.badge?.id })
        return badges.filter { !earnedBadgeIds.contains($0.id) }
    }

    var body: some View {
        NavigationStack {
            Form {
                if availableBadges.isEmpty {
                    ContentUnavailableView {
                        Label(String(localized: "badgeAward.noBadges.title"), systemImage: "medal")
                    } description: {
                        Text(String(localized: "badgeAward.noBadges.description"))
                    }
                } else {
                    Section(String(localized: "badgeAward.selectBadge")) {
                        ForEach(availableBadges) { badge in
                            Button {
                                selectedBadgeId = badge.id
                            } label: {
                                HStack {
                                    if let iconName = badge.iconName {
                                        Image(systemName: iconName)
                                            .foregroundStyle(.orange)
                                            .frame(width: 24)
                                    }
                                    VStack(alignment: .leading) {
                                        Text(badge.name)
                                            .foregroundStyle(.primary)
                                        if let description = badge.badgeDescription {
                                            Text(description)
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                        }
                                    }
                                    Spacer()
                                    if selectedBadgeId == badge.id {
                                        Image(systemName: "checkmark")
                                            .foregroundStyle(.blue)
                                    }
                                }
                            }
                        }
                    }

                    Section(String(localized: "badgeAward.date")) {
                        DatePicker(
                            String(localized: "badgeAward.awardDate"),
                            selection: $awardDate,
                            displayedComponents: .date
                        )
                    }
                }
            }
            .navigationTitle(String(localized: "badgeAward.title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(String(localized: "cancel")) {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "badgeAward.award")) {
                        awardBadge()
                    }
                    .disabled(selectedBadgeId == nil)
                }
            }
        }
    }

    private func awardBadge() {
        guard let selectedBadgeId,
              let badge = badges.first(where: { $0.id == selectedBadgeId }) else {
            return
        }

        let award = BadgeAward(swimmer: swimmer, badge: badge, awardDate: awardDate)
        modelContext.insert(award)
        try? modelContext.save()

        dismiss()
    }
}

#Preview {
    BadgeAwardSheet(swimmer: Swimmer(firstName: "Max", lastName: "Mustermann", gender: .male))
        .modelContainer(for: [Swimmer.self, Badge.self, BadgeAward.self], inMemory: true)
}
