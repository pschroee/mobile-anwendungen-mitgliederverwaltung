//
//  Error+Logging.swift
//  mitgliederverwaltung
//

import Foundation
import os

extension Error {
    func log(context: String, file: String = #file, function: String = #function, line: Int = #line) {
        let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "app", category: "Error")
        let fileName = (file as NSString).lastPathComponent
        logger.error("[\(fileName):\(line)] \(context): \(self.localizedDescription)")
    }
}

func logError(_ error: Error, context: String, file: String = #file, function: String = #function, line: Int = #line) {
    let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "app", category: "Error")
    let fileName = (file as NSString).lastPathComponent
    logger.error("[\(fileName):\(line)] \(context): \(error.localizedDescription)")
}
