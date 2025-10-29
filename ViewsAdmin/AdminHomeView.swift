import SwiftUI
import Combine

struct AdminHomeView: View {
    let currentUser: AppUser
    
    var body: some View {
        NavigationStack {
            List {
                NavigationLink("Manage Jobs", destination: ManageJobsView(currentUser: currentUser))
                NavigationLink("Manage Tasks", destination: ManageTasksView())
                NavigationLink("Assign Employees", destination: AssignEmployeesView())
            }
            .navigationTitle("Admin")
        }
    }
}
