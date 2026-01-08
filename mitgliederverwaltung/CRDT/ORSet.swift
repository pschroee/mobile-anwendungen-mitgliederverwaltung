import Foundation

struct ORSetElement<T: Hashable>: Hashable {
    let value: T
    let addId: String  // Unique ID for this add operation
    var removed: Bool
}

struct ORSet<Element: Hashable> {
    private(set) var elements: [ORSetElement<Element>] = []

    mutating func add(_ element: Element) {
        let addId = UUID().uuidString
        elements.append(ORSetElement(value: element, addId: addId, removed: false))
    }

    mutating func remove(_ element: Element) {
        for i in elements.indices {
            if elements[i].value == element && !elements[i].removed {
                elements[i].removed = true
            }
        }
    }

    func contains(_ element: Element) -> Bool {
        elements.contains { $0.value == element && !$0.removed }
    }

    func merge(with other: ORSet<Element>) -> ORSet<Element> {
        var mergedDict: [String: ORSetElement<Element>] = [:]

        // Add all local elements
        for elem in elements {
            mergedDict[elem.addId] = elem
        }

        // Merge remote elements - Add wins over Remove for same addId
        for elem in other.elements {
            if let existing = mergedDict[elem.addId] {
                // If either is NOT removed, it's active (Add wins)
                let isRemoved = existing.removed && elem.removed
                mergedDict[elem.addId] = ORSetElement(
                    value: elem.value,
                    addId: elem.addId,
                    removed: isRemoved
                )
            } else {
                mergedDict[elem.addId] = elem
            }
        }

        return ORSet(elements: Array(mergedDict.values))
    }

    var activeElements: [Element] {
        elements.filter { !$0.removed }.map { $0.value }
    }
}
