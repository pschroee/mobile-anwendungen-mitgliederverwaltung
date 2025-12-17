//
//  BadgesListView.swift
//  mitgliederverwaltung
//

import SwiftUI
import SwiftData

struct BadgesListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Badge.displayOrder) private var badges: [Badge]

    var body: some View {
        List {
            if badges.isEmpty {
                ContentUnavailableView {
                    Label(String.localized("badges.empty.title"), systemImage: "medal")
                } description: {
                    Text(String.localized("badges.empty.description"))
                }
            } else {
                ForEach(badges) { badge in
                    NavigationLink {
                        BadgeFormView(badge: badge)
                    } label: {
                        HStack {
                            if let iconName = badge.iconName {
                                Image(systemName: iconName)
                                    .foregroundStyle(.orange)
                                    .frame(width: 24)
                            }
                            VStack(alignment: .leading) {
                                Text(badge.name)
                                    .font(.headline)
                                if let description = badge.badgeDescription {
                                    Text(description)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                }
                .onDelete(perform: deleteBadges)
                .onMove(perform: moveBadges)
            }
        }
        .navigationTitle(String.localized("badges.title"))
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                EditButton()
            }
            ToolbarItem(placement: .primaryAction) {
                NavigationLink {
                    BadgeFormView()
                } label: {
                    Image(systemName: "plus")
                }
            }
        }
    }

    private func deleteBadges(at offsets: IndexSet) {
        for index in offsets {
            let badge = badges[index]
            modelContext.delete(badge)
        }
    }

    private func moveBadges(from source: IndexSet, to destination: Int) {
        var reorderedBadges = badges
        reorderedBadges.move(fromOffsets: source, toOffset: destination)

        for (index, badge) in reorderedBadges.enumerated() {
            badge.displayOrder = index
        }

        try? modelContext.save()
    }
}

struct BadgeFormView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    var badge: Badge?

    @State private var name = ""
    @State private var badgeDescription = ""
    @State private var iconName = "medal.fill"
    @State private var displayOrder = 0

    private var isEditing: Bool {
        badge != nil
    }

    private let availableIcons = [
        "medal.fill",
        "star.fill",
        "flag.fill",
        "trophy.fill",
        "rosette",
        "seal.fill",
        "figure.pool.swim"
    ]

    var body: some View {
        Form {
            Section(String.localized("badge.details")) {
                TextField(String.localized("badge.name"), text: $name)
                TextField(String.localized("badge.description"), text: $badgeDescription)

                Stepper(value: $displayOrder, in: 0...100) {
                    HStack {
                        Text(String.localized("badge.displayOrder"))
                        Spacer()
                        Text("\(displayOrder)")
                            .foregroundStyle(.secondary)
                    }
                }
            }

            Section(String.localized("badge.icon")) {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 50))], spacing: 12) {
                    ForEach(availableIcons, id: \.self) { icon in
                        Button {
                            iconName = icon
                        } label: {
                            Image(systemName: icon)
                                .font(.title2)
                                .frame(width: 44, height: 44)
                                .background(iconName == icon ? Color.blue.opacity(0.2) : Color.clear)
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .navigationTitle(isEditing ? String.localized("badge.edit") : String.localized("badge.add"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button(String.localized("cancel")) {
                    dismiss()
                }
            }

            ToolbarItem(placement: .confirmationAction) {
                Button(String.localized("save")) {
                    save()
                }
                .disabled(name.isEmpty)
            }
        }
        .onAppear {
            if let badge {
                name = badge.name
                badgeDescription = badge.badgeDescription ?? ""
                iconName = badge.iconName ?? "medal.fill"
                displayOrder = badge.displayOrder
            }
        }
    }

    private func save() {
        if let badge {
            badge.name = name
            badge.badgeDescription = badgeDescription.isEmpty ? nil : badgeDescription
            badge.iconName = iconName
            badge.displayOrder = displayOrder
        } else {
            let newBadge = Badge(
                name: name,
                description: badgeDescription.isEmpty ? nil : badgeDescription,
                iconName: iconName,
                displayOrder: displayOrder
            )
            modelContext.insert(newBadge)
        }

        dismiss()
    }
}

#Preview {
    NavigationStack {
        BadgesListView()
    }
    .modelContainer(for: Badge.self, inMemory: true)
}
