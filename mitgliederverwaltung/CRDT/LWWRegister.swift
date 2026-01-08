import Foundation

struct LWWValue<T: Equatable>: Equatable {
    let value: T
    let timestamp: Date
    let coachId: String
    let deviceId: String
}

enum LWWRegister {
    static func merge<T>(local: LWWValue<T>, remote: LWWValue<T>) -> LWWValue<T> {
        if local.timestamp > remote.timestamp {
            return local
        } else if remote.timestamp > local.timestamp {
            return remote
        } else {
            // Tie-breaker: deviceId (lexicographic)
            return local.deviceId > remote.deviceId ? local : remote
        }
    }
}
