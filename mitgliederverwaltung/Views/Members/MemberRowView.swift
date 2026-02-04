//
//  MemberRowView.swift
//  mitgliederverwaltung
//

import SwiftUI

struct MemberRowView: View {
    let member: Member
    var groupNames: [String]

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

                    ForEach(groupNames, id: \.self) { groupName in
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
        MemberRowView(member: Member(firstName: "Max", lastName: "Mustermann", gender: .male, birthDate: Date()), groupNames: [])
        MemberRowView(member: Member(firstName: "Anna", lastName: "Schmidt", gender: .female, birthDate: Date()), groupNames: ["Gold"])
        MemberRowView(member: Member(firstName: "Peter", lastName: "Mueller", gender: .male, birthDate: Date()), groupNames: ["Gold", "Silver"])
    }
}
