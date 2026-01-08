//
//  Group.swift
//  mitgliederverwaltung
//

import Foundation
import FirebaseFirestore

struct TrainingGroup: Codable, Identifiable, Hashable {
    @DocumentID var id: String?
    var name: String
    var displayOrder: Int
    var colorHex: String?
    var isActive: Bool
    var createdAt: Date

    init(id: String? = nil, name: String, displayOrder: Int = 0, colorHex: String? = nil, isActive: Bool = true, createdAt: Date = Date()) {
        self.id = id
        self.name = name
        self.displayOrder = displayOrder
        self.colorHex = colorHex
        self.isActive = isActive
        self.createdAt = createdAt
    }
}
