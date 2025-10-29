//
//  MUD_TrackerApp.swift
//  MUD Tracker
//
//  Created by Jake From State Farm on 10/29/25.
//
import SwiftUI
import FirebaseCore

@main
struct WorkTimerApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @StateObject private var authVM = AuthViewModel()
    
    //init() { FirebaseApp.configure() }
    
    var body: some Scene {
        WindowGroup {
            RoleGateView().environmentObject(authVM)    // <- use the real router
        }
    }
}

/*final class AppDelegate: NSObject, UIApplicationDelegate {
 func application(_ application: UIApplication,
                  didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
     FirebaseApp.configure()   // <-- must run once, before any Firestore call
     return true
 }
}
}*/
    
    
