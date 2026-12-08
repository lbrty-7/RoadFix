//
//  Log.swift
//  RoadFix
//

import OSLog

enum Log {
    static let location = Logger(subsystem: Bundle.main.bundleIdentifier ?? "RoadFix", category: "location")
    static let reports = Logger(subsystem: Bundle.main.bundleIdentifier ?? "RoadFix", category: "reports")
}
