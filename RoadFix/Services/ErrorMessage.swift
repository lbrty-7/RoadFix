//
//  ErrorMessage.swift
//  RoadFix
//

import Foundation
import FirebaseAuth
import FirebaseFirestore

/// The message shown for an error from Firebase or the network, picked by
/// where the error came from (its domain) rather than by its code alone,
/// because the same number means different things in Auth and Firestore.
///
/// Only unexpected errors go to Sentry: a lost connection is the user's
/// network, and Auth's own mapper records the auth errors it doesn't know.
///
/// nonisolated so it can run inside Firebase's Sendable callbacks.
nonisolated enum ErrorMessage {
    /// `action` is the short, data-free description Sentry gets, e.g.
    /// "delete account".
    static func describe(_ error: Error, action: String) -> String {
        if CrashReporting.isConnectionProblem(error) {
            return String(localized: "Network error. Check your connection and try again.")
        }
        let nsError = error as NSError
        switch nsError.domain {
        case AuthErrorDomain:
            return AuthViewModel.mapAuthError(error)
        case FirestoreErrorDomain where FirestoreErrorCode.Code(rawValue: nsError.code) == .permissionDenied:
            // The rules refused something the app thought was allowed, which
            // is worth hearing about.
            CrashReporting.record(error, action: action)
            return String(localized: "You don't have permission to do that.")
        default:
            CrashReporting.record(error, action: action)
            return String(localized: "Something went wrong, try again.")
        }
    }
}
