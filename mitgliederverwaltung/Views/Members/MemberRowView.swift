//
//  MemberRowView.swift
//  mitgliederverwaltung
//

import SwiftUI

struct MemberRowView: View {
    let member: Member

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(member.fullName)
                    .font(.headline)

                HStack(spacing: 8) {
                    if let birthDate = member.birthDate {
                        Text(birthDate.formatted(.dateTime.day(.twoDigits).month(.twoDigits).year()))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    if let group = member.currentGroup {
                        Text(group.name)
                            .font(.caption)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.accentColor.opacity(0.2))
                            .clipShape(Capsule())
                    }

                    if member.hasClubMembership {
                        Image(systemName: "checkmark.seal.fill")
                            .foregroundStyle(.green)
                            .font(.caption)
                    }
                }
            }

            Spacer()
        }
        .padding(.vertical, 4)
    }
}

#Preview {
    List {
        MemberRowView(member: Member(firstName: "Max", lastName: "Mustermann", gender: .male, hasClubMembership: true))
        MemberRowView(member: Member(firstName: "Anna", lastName: "Schmidt", gender: .female))
    }
}
