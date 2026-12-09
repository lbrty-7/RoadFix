//
//  AppEnvironment.swift
//  RoadFix
//

import Foundation

// nonisolated: only constants, read by CrashReporting from any thread.
nonisolated enum AppEnvironment {
    case debug
    case production

    static var current: AppEnvironment {
        #if DEBUG
        return .debug
        #else
        return .production
        #endif
    }

    var firebasePlist: String {
        switch self {
        case .debug: "GoogleService-Info-Debug"
        case .production: "GoogleService-Info"
        }
    }

    var sentryPlist: String {
        switch self {
        case .debug: "Sentry-Info-Debug"
        case .production: "Sentry-Info"
        }
    }

    var sentryEnvironment: String {
        switch self {
        case .debug: "debug"
        case .production: "production"
        }
    }
}
