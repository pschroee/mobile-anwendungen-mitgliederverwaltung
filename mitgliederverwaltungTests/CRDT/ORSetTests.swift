import XCTest
@testable import mitgliederverwaltung

final class ORSetTests: XCTestCase {

    func test_add_elementIsActive() {
        var orset = ORSet<String>()

        orset.add("member1")

        XCTAssertTrue(orset.contains("member1"))
    }

    func test_remove_elementIsNotActive() {
        var orset = ORSet<String>()
        orset.add("member1")

        orset.remove("member1")

        XCTAssertFalse(orset.contains("member1"))
    }

    func test_merge_addWinsOverConcurrentRemove() {
        var orset1 = ORSet<String>()
        orset1.add("member1")
        let addId = orset1.elements[0].addId

        var orset2 = ORSet<String>()
        orset2.elements = [ORSetElement(value: "member1", addId: addId, removed: true)]

        let merged = orset1.merge(with: orset2)

        XCTAssertTrue(merged.contains("member1"))
    }

    func test_merge_isCommutative() {
        var orset1 = ORSet<String>()
        orset1.add("a")

        var orset2 = ORSet<String>()
        orset2.add("b")

        let merged1 = orset1.merge(with: orset2)
        let merged2 = orset2.merge(with: orset1)

        XCTAssertEqual(Set(merged1.activeElements), Set(merged2.activeElements))
    }
}
