import XCTest
@testable import mitgliederverwaltung

final class LWWRegisterTests: XCTestCase {

    func test_merge_newerTimestampWins() {
        let older = LWWValue(
            value: "anwesend",
            timestamp: Date(timeIntervalSince1970: 1000),
            coachId: "coach1",
            deviceId: "device1"
        )
        let newer = LWWValue(
            value: "entschuldigt",
            timestamp: Date(timeIntervalSince1970: 2000),
            coachId: "coach2",
            deviceId: "device2"
        )

        let result = LWWRegister.merge(local: older, remote: newer)

        XCTAssertEqual(result.value, "entschuldigt")
        XCTAssertEqual(result.coachId, "coach2")
    }

    func test_merge_equalTimestamp_deviceIdTiebreaker() {
        let sameTime = Date(timeIntervalSince1970: 1000)
        let local = LWWValue(
            value: "anwesend",
            timestamp: sameTime,
            coachId: "coach1",
            deviceId: "deviceB"
        )
        let remote = LWWValue(
            value: "entschuldigt",
            timestamp: sameTime,
            coachId: "coach2",
            deviceId: "deviceA"
        )

        let result = LWWRegister.merge(local: local, remote: remote)

        XCTAssertEqual(result.value, "anwesend") // deviceB > deviceA
    }

    func test_merge_isIdempotent() {
        let value = LWWValue(
            value: "anwesend",
            timestamp: Date(),
            coachId: "coach1",
            deviceId: "device1"
        )

        let result = LWWRegister.merge(local: value, remote: value)

        XCTAssertEqual(result, value)
    }
}
