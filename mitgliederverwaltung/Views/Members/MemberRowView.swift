//
//  MemberRowView.swift
//  mitgliederverwaltung
//

import SwiftUI

struct MemberRowView: View {
    let member: Member
    var groupName: String?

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

                    if let groupName {
                        Text(groupName)
                            .font(.caption)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.accentColor.opacity(0.2))
                            .clipShape(Capsule())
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
        MemberRowView(member: Member(firstName: "Max", lastName: "Mustermann", gender: .male, birthDate: Date()))
        MemberRowView(member: Member(firstName: "Anna", lastName: "Schmidt", gender: .female, birthDate: Date()), groupName: "Gold")
    }
}
