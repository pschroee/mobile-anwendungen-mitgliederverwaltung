//
//  SwimmerRowView.swift
//  mitgliederverwaltung
//

import SwiftUI

struct SwimmerRowView: View {
    let swimmer: Swimmer

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(swimmer.fullName)
                    .font(.headline)

                HStack(spacing: 8) {
                    if let birthDate = swimmer.birthDate {
                        Text(birthDate.formatted(.dateTime.day(.twoDigits).month(.twoDigits).year()))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    if let group = swimmer.currentGroup {
                        Text(group.name)
                            .font(.caption)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.accentColor.opacity(0.2))
                            .clipShape(Capsule())
                    }

                    if swimmer.hasClubMembership {
                        Image(systemName: "checkmark.seal.fill")
                            .foregroundStyle(.green)
                            .font(.caption)
                    }
                }
            }

            Spacer()

            if !swimmer.earnedBadges.isEmpty {
                Text("\(swimmer.earnedBadges.count)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Image(systemName: "medal.fill")
                    .foregroundStyle(.orange)
                    .font(.caption)
            }
        }
        .padding(.vertical, 4)
    }
}

#Preview {
    List {
        SwimmerRowView(swimmer: Swimmer(firstName: "Max", lastName: "Mustermann", gender: .male, hasClubMembership: true))
        SwimmerRowView(swimmer: Swimmer(firstName: "Anna", lastName: "Schmidt", gender: .female))
    }
}
