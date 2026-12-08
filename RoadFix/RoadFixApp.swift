//
//  RoadFixApp.swift
//  RoadFix
//
//  Created by Vlad Buliga on 22/09/2026.
//

import SwiftUI
import FirebaseCore

@main
struct RoadFixApp: App {
    init() {
        CrashReporting.start()
        let plist = AppEnvironment.current.firebasePlist
        if let path = Bundle.main.path(forResource: plist, ofType: "plist"),
           let options = FirebaseOptions(contentsOfFile: path) {
            FirebaseApp.configure(options: options)
        } else {
            FirebaseApp.configure()
        }
    }

    var body: some Scene {
        WindowGroup {
            RootView()
        }
    }
}
