//
//  MainShellView.swift
//  MUD Tracker
//
//  Created by Jake From State Farm on 10/30/25.
//
import SwiftUI

struct MainShellView: View {
    let currentUser: AppUser
    @State private var selected: Tab = .admin

    enum Tab: Hashable { case employee, admin }

    var body: some View {
        if currentUser.role == .admin {
            TabView(selection: $selected) {
                EmployeeHomeView(currentUser: currentUser)
                    .tabItem { Label("My Timer", systemImage: "clock") }
                    .tag(Tab.employee)

                AdminHomeView(currentUser: currentUser)
                    .tabItem { Label("Admin", systemImage: "person.2.badge.gearshape") }
                    .tag(Tab.admin)
            }
        } else {
            // Employees only get their view
            EmployeeHomeView(currentUser: currentUser)
        }
    }
}

